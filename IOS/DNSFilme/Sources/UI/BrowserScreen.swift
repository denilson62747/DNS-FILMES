import SwiftUI
import UIKit

private enum OnboardingRoute {
    case welcome
    case login
    case signUp
}

struct BrowserScreen: View {
    @ObservedObject var viewModel: BrowserViewModel
    @ObservedObject var authService: AuthAndRatingsService
    @State private var onboardingRoute: OnboardingRoute = .welcome

    var body: some View {
        Group {
            if authService.isCheckingInitialSession {
                ZStack {
                    CinemaTheme.obsidian.ignoresSafeArea()
                    VStack(spacing: 16) {
                        Image("DenflixLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 84, height: 84)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        ProgressView()
                            .tint(CinemaTheme.crimsonPrimary)
                    }
                }
            } else if !authService.isAuthenticated && !viewModel.hasCompletedInitialAccess {
                switch onboardingRoute {
                case .welcome:
                    InitialAccessView(
                        onSignInTap: { onboardingRoute = .login },
                        onCreateAccountTap: { onboardingRoute = .signUp },
                        onContinueWithoutLoginTap: { viewModel.enterGuestMode() }
                    )
                case .login:
                    LoginView(
                        authService: authService,
                        onSuccess: {
                            onboardingRoute = .welcome
                            viewModel.markInitialAccessCompleted()
                        },
                        onSwitchToSignUp: { onboardingRoute = .signUp },
                        onClose: { onboardingRoute = .welcome }
                    )
                case .signUp:
                    SignUpView(
                        authService: authService,
                        onSuccess: {
                            onboardingRoute = .welcome
                            viewModel.markInitialAccessCompleted()
                        },
                        onSwitchToLogin: { onboardingRoute = .login },
                        onClose: { onboardingRoute = .welcome }
                    )
                }
            } else {
                mainBrowserBody
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: authService.isAuthenticated) { authenticated in
            if authenticated {
                viewModel.markInitialAccessCompleted()
            }
        }
        .alert("Avaliar o DENFLIX", isPresented: $viewModel.showGuestRatingAlert) {
            Button("Entrar") {
                viewModel.openSheet(.login)
            }
            Button("Criar Conta") {
                viewModel.openSheet(.signUp)
            }
            Button("Agora não", role: .cancel) {}
        } message: {
            Text("Entre na sua conta ou crie gratuitamente uma conta para avaliar o DENFLIX.")
        }
    }

    private var mainBrowserBody: some View {
        ZStack {
            CinemaTheme.obsidian
                .ignoresSafeArea()

            VStack(spacing: 0) {
                if !viewModel.focusModeEnabled {
                    TopCinemaBar(
                        isLoading: viewModel.isLoading,
                        progress: viewModel.progress,
                        moviesWatched: viewModel.moviesWatched,
                        seriesWatched: viewModel.seriesWatched,
                        totalWatchedSeconds: viewModel.totalWatchedSeconds,
                        isAuthenticated: authService.isAuthenticated,
                        onOpenHistory: { viewModel.openSheet(.history) },
                        onOpenAccount: { viewModel.openSheet(.account) },
                        onOpenMenu: { viewModel.openSheet(.shield) }
                    )
                }

                ZStack {
                    CinemaWebView(viewModel: viewModel)
                        .id(viewModel.webViewConfigVersion)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if viewModel.hasError {
                        ErrorStateOverlay(
                            errorDescription: viewModel.errorDescription,
                            onRetry: { viewModel.retryLoad() },
                            onOpenHome: { viewModel.navigateHome() }
                        )
                    }

                    if let notice = viewModel.statusNotice {
                        VStack {
                            Spacer()
                            HStack(spacing: 8) {
                                Image(systemName: "shield.fill")
                                    .font(.system(size: 13))
                                    .foregroundColor(CinemaTheme.shieldGold)
                                Text(notice)
                                    .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                                    .foregroundColor(CinemaTheme.textPrimary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(CinemaTheme.surfaceElevated.opacity(0.95))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                            )
                            .padding(.bottom, 14)
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    if viewModel.focusModeEnabled {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Button {
                                    viewModel.setFocusModeEnabled(false)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                                            .font(.system(size: 14, weight: .semibold))
                                        Text("Toque para mostrar controles")
                                            .font(CinemaTheme.jakartaFont(size: 11, weight: .semibold))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(CinemaTheme.surfaceElevated.opacity(0.88))
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                    )
                                }
                                .padding(16)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if !viewModel.focusModeEnabled && viewModel.isDetailPage && !viewModel.hasError {
                    DetailFavoriteBar(
                        title: viewModel.detailDisplayTitle,
                        kindLabel: viewModel.detailContentKindLabel,
                        isFavorite: viewModel.isBookmarked,
                        myListCount: viewModel.bookmarks.count,
                        onToggleFavorite: { viewModel.toggleBookmark() },
                        onOpenMyList: { viewModel.openSheet(.bookmarks) }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if !viewModel.focusModeEnabled {
                    BottomHomeBar(
                        canGoBack: viewModel.canGoBack,
                        canGoForward: viewModel.canGoForward,
                        isMyListOpen: isMyListSheetOpen,
                        myListCount: viewModel.bookmarks.count,
                        onBack: { viewModel.goBack() },
                        onHome: { viewModel.navigateHome() },
                        onMyList: { viewModel.openSheet(.bookmarks) },
                        onForward: { viewModel.goForward() }
                    )
                }
            }

            if viewModel.showInstagramPrompt {
                InstagramFollowOverlay(
                    onFollowClick: {
                        viewModel.onInstagramFollowClicked()
                    },
                    onContinueClick: {
                        viewModel.dismissInstagramPrompt()
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.focusModeEnabled)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isDetailPage)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isBookmarked)
        .animation(.easeInOut(duration: 0.2), value: viewModel.showInstagramPrompt)
        .animation(.easeInOut(duration: 0.2), value: viewModel.statusNotice)
        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .shield:
                ShieldSettingsSheet(
                    viewModel: viewModel,
                    authService: authService,
                    onDismiss: { viewModel.closeSheet() },
                    onOpenBookmarks: { viewModel.openSheet(.bookmarks) },
                    onOpenHistory: { viewModel.openSheet(.history) },
                    onOpenAccount: { viewModel.openSheet(.account) },
                    onGuestRatingBlocked: { viewModel.triggerGuestRatingPrompt() }
                )
            case .bookmarks:
                BookmarksSheet(
                    bookmarks: viewModel.bookmarks,
                    onDismiss: { viewModel.closeSheet() },
                    onSelectBookmark: { item in
                        viewModel.openURL(item.url)
                    },
                    onRemoveBookmark: { item in
                        viewModel.removeBookmark(url: item.url)
                    }
                )
            case .history:
                PlaybackHistorySheet(
                    viewModel: viewModel,
                    onDismiss: { viewModel.closeSheet() }
                )
            case .account:
                AccountSheet(
                    authService: authService,
                    onDismiss: { viewModel.closeSheet() },
                    onOpenLogin: { viewModel.openSheet(.login) },
                    onOpenSignUp: { viewModel.openSheet(.signUp) },
                    onOpenAdminDashboard: { viewModel.openSheet(.adminDashboard) },
                    onGuestRatingBlocked: { viewModel.triggerGuestRatingPrompt() },
                    onSignedOut: {
                        onboardingRoute = .welcome
                        viewModel.resetToInitialAccessAfterSignOut()
                    }
                )
            case .login:
                LoginView(
                    authService: authService,
                    onSuccess: {
                        viewModel.markInitialAccessCompleted()
                        viewModel.openSheet(.account)
                    },
                    onSwitchToSignUp: { viewModel.openSheet(.signUp) },
                    onClose: { viewModel.closeSheet() }
                )
            case .signUp:
                SignUpView(
                    authService: authService,
                    onSuccess: {
                        viewModel.markInitialAccessCompleted()
                        viewModel.openSheet(.account)
                    },
                    onSwitchToLogin: { viewModel.openSheet(.login) },
                    onClose: { viewModel.closeSheet() }
                )
            case .adminDashboard:
                AdminDashboardView(
                    authService: authService,
                    onDismiss: { viewModel.openSheet(.account) }
                )
            }
        }
    }

    private var isMyListSheetOpen: Bool {
        if case .bookmarks = viewModel.activeSheet {
            return true
        }
        return false
    }
}

private struct TopCinemaBar: View {
    let isLoading: Bool
    let progress: Double
    let moviesWatched: Int
    let seriesWatched: Int
    let totalWatchedSeconds: Int64
    let isAuthenticated: Bool
    let onOpenHistory: () -> Void
    let onOpenAccount: () -> Void
    let onOpenMenu: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 2) {
                Button(action: onOpenHistory) {
                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Text("🎬").font(.system(size: 11))
                            Text("\(moviesWatched) filmes")
                                .font(CinemaTheme.jakartaFont(size: 11, weight: .bold))
                                .foregroundColor(.white)
                        }

                        Text("•")
                            .font(.system(size: 10))
                            .foregroundColor(CinemaTheme.textSecondary)

                        HStack(spacing: 4) {
                            Text("📺").font(.system(size: 11))
                            Text("\(seriesWatched) séries")
                                .font(CinemaTheme.jakartaFont(size: 11, weight: .bold))
                                .foregroundColor(.white)
                        }

                        Text("•")
                            .font(.system(size: 10))
                            .foregroundColor(CinemaTheme.textSecondary)

                        HStack(spacing: 4) {
                            Text("⏱️").font(.system(size: 11))
                            Text(formatCompactDuration(totalWatchedSeconds))
                                .font(CinemaTheme.jakartaFont(size: 11, weight: .bold))
                                .foregroundColor(CinemaTheme.crimsonPrimary)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(CinemaTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                    )
                }
                .accessibilityLabel("Abrir histórico e estatísticas reais")

                Spacer()

                Button(action: onOpenAccount) {
                    Image(systemName: isAuthenticated ? "person.crop.circle.fill" : "person.crop.circle")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundColor(isAuthenticated ? CinemaTheme.shieldEmerald : .white)
                        .frame(width: 44, height: 48)
                }
                .accessibilityLabel("Minha Conta")

                Button(action: onOpenMenu) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 48)
                }
                .accessibilityLabel("Abrir menu de opções")
            }
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .padding(.vertical, 2)
            .background(CinemaTheme.obsidian)

            if isLoading {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(CinemaTheme.surfaceElevated)
                        Rectangle()
                            .fill(CinemaTheme.crimsonPrimary)
                            .frame(width: max(geo.size.width * 0.05, geo.size.width * min(max(progress, 0.0), 1.0)))
                    }
                }
                .frame(height: 2)
            } else {
                Rectangle()
                    .fill(CinemaTheme.dividerSubtle.opacity(0.6))
                    .frame(height: 0.5)
            }
        }
    }
}

private struct DetailFavoriteBar: View {
    let title: String
    let kindLabel: String
    let isFavorite: Bool
    let myListCount: Int
    let onToggleFavorite: () -> Void
    let onOpenMyList: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(CinemaTheme.dividerSubtle)
                .frame(height: 0.5)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kindLabel.uppercased())
                        .font(CinemaTheme.jakartaFont(size: 9, weight: .bold))
                        .tracking(0.8)
                        .foregroundColor(CinemaTheme.crimsonSoft)

                    Text(title)
                        .font(CinemaTheme.outfitFont(size: 13, weight: .semibold))
                        .foregroundColor(CinemaTheme.textPrimary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Button(action: onToggleFavorite) {
                    HStack(spacing: 6) {
                        Image(systemName: isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(isFavorite ? .white : CinemaTheme.crimsonSoft)

                        Text(isFavorite ? "Favoritado" : "Favoritar")
                            .font(CinemaTheme.outfitFont(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .frame(height: 40)
                    .background(isFavorite ? CinemaTheme.crimsonPrimary : CinemaTheme.surfaceElevated)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(
                                isFavorite ? CinemaTheme.crimsonSoft.opacity(0.6) : CinemaTheme.crimsonPrimary.opacity(0.65),
                                lineWidth: 1
                            )
                    )
                }
                .accessibilityLabel(isFavorite ? "Remover dos favoritos" : "Adicionar aos favoritos")

                if myListCount > 0 {
                    Button(action: onOpenMyList) {
                        HStack(spacing: 4) {
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(CinemaTheme.shieldGold)
                            Text("\(myListCount)")
                                .font(CinemaTheme.jakartaFont(size: 11, weight: .bold))
                                .foregroundColor(CinemaTheme.textPrimary)
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: 48)
                        .frame(height: 40)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }
                    .accessibilityLabel("Abrir Minha Lista")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(CinemaTheme.surface.opacity(0.98))
        }
    }
}

private struct BottomHomeBar: View {
    let canGoBack: Bool
    let canGoForward: Bool
    let isMyListOpen: Bool
    let myListCount: Int
    let onBack: () -> Void
    let onHome: () -> Void
    let onMyList: () -> Void
    let onForward: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(CinemaTheme.dividerSubtle)
                .frame(height: 0.5)

            HStack(spacing: 0) {
                Button(action: onBack) {
                    VStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(canGoBack ? CinemaTheme.textPrimary : CinemaTheme.textSecondary.opacity(0.3))

                        Text("Voltar")
                            .font(CinemaTheme.jakartaFont(size: 10, weight: .medium))
                            .foregroundColor(canGoBack ? CinemaTheme.textSecondary : CinemaTheme.textSecondary.opacity(0.3))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .disabled(!canGoBack)
                .accessibilityLabel("Página anterior")

                Button(action: onHome) {
                    VStack(spacing: 2) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 21))
                            .foregroundColor(CinemaTheme.crimsonPrimary)

                        Text("Início")
                            .font(CinemaTheme.jakartaFont(size: 10, weight: .semibold))
                            .foregroundColor(CinemaTheme.crimsonPrimary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .accessibilityLabel("Início")

                Button(action: onMyList) {
                    VStack(spacing: 2) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: isMyListOpen || myListCount > 0 ? "heart.fill" : "heart")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(isMyListOpen ? CinemaTheme.crimsonPrimary : CinemaTheme.textPrimary)

                            if myListCount > 0 {
                                Text("\(min(myListCount, 99))")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(CinemaTheme.crimsonPrimary)
                                    .clipShape(Capsule())
                                    .offset(x: 10, y: -4)
                            }
                        }

                        Text("Minha Lista")
                            .font(CinemaTheme.jakartaFont(size: 10, weight: isMyListOpen ? .bold : .medium))
                            .foregroundColor(isMyListOpen ? CinemaTheme.crimsonPrimary : CinemaTheme.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .accessibilityLabel("Minha Lista, \(myListCount) itens salvos")

                Button(action: onForward) {
                    VStack(spacing: 2) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(canGoForward ? CinemaTheme.textPrimary : CinemaTheme.textSecondary.opacity(0.3))

                        Text("Avançar")
                            .font(CinemaTheme.jakartaFont(size: 10, weight: .medium))
                            .foregroundColor(canGoForward ? CinemaTheme.textSecondary : CinemaTheme.textSecondary.opacity(0.3))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .disabled(!canGoForward)
                .accessibilityLabel("Avançar página")
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 2)
            .background(CinemaTheme.surface)
        }
    }
}

private struct ErrorStateOverlay: View {
    let errorDescription: String?
    let onRetry: () -> Void
    let onOpenHome: () -> Void

    var body: some View {
        ZStack {
            CinemaTheme.obsidian.ignoresSafeArea()

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(CinemaTheme.crimsonContainer)
                        .frame(width: 56, height: 56)

                    Image(systemName: "wifi.slash")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(CinemaTheme.crimsonSoft)
                }

                Text("Não foi possível carregar a página")
                    .font(CinemaTheme.outfitFont(size: 17, weight: .semibold))
                    .foregroundColor(CinemaTheme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Verifique sua conexão com a internet ou tente recarregar o site.")
                    .font(CinemaTheme.jakartaFont(size: 13))
                    .foregroundColor(CinemaTheme.textSecondary)
                    .multilineTextAlignment(.center)

                if let errorDescription, !errorDescription.isEmpty {
                    Text(errorDescription)
                        .font(CinemaTheme.jakartaFont(size: 11))
                        .foregroundColor(CinemaTheme.textSecondary.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }

                Button(action: onRetry) {
                    Text("Tentar novamente")
                        .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(CinemaTheme.crimsonPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(.top, 4)

                Button(action: onOpenHome) {
                    Text("Ir para o início")
                        .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                        .foregroundColor(CinemaTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(CinemaTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                }
            }
            .padding(24)
            .frame(maxWidth: 420)
            .background(CinemaTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
            )
            .padding(24)
        }
    }
}

private struct InstagramFollowOverlay: View {
    let onFollowClick: () -> Void
    let onContinueClick: () -> Void

    @State private var showPixDetails = false
    @State private var pixCopied = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.92)
                .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)

                        VStack(spacing: 14) {
                            Image("InstagramLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 82, height: 82)
                                .clipShape(Circle())
                                .accessibilityLabel("Instagram oficial DENFLIX")

                            Text("INSTAGRAM OFICIAL")
                                .font(CinemaTheme.jakartaFont(size: 10, weight: .semibold))
                                .tracking(1.2)
                                .foregroundColor(CinemaTheme.crimsonSoft)

                            Text("Siga @denilson_13sp no Instagram")
                                .font(CinemaTheme.outfitFont(size: 20, weight: .bold))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)

                            Text("Acompanhe novidades, atualizações e lançamentos do DENFLIX em primeira mão.")
                                .font(CinemaTheme.jakartaFont(size: 13))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .multilineTextAlignment(.center)

                            Button(action: onFollowClick) {
                                Text("Seguir no Instagram")
                                    .font(CinemaTheme.outfitFont(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(CinemaTheme.instagramHorizontalGradient)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .padding(.top, 6)

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showPixDetails.toggle()
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "heart.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(CinemaTheme.shieldEmerald)

                                    Text("Fazer Doação (Pix)")
                                        .font(CinemaTheme.outfitFont(size: 14, weight: .bold))
                                        .foregroundColor(.white)

                                    Image(systemName: showPixDetails ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(CinemaTheme.shieldEmerald.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(CinemaTheme.shieldEmerald.opacity(0.45), lineWidth: 1)
                                )
                            }
                            .accessibilityLabel("Fazer doação via Pix para manter o aplicativo online")

                            if showPixDetails {
                                VStack(spacing: 10) {
                                    Text("As doações ajudam a manter o DENFLIX online.")
                                        .font(CinemaTheme.jakartaFont(size: 12, weight: .medium))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                        .multilineTextAlignment(.center)

                                    VStack(spacing: 4) {
                                        Text("CHAVE PIX (ALEATÓRIA)")
                                            .font(CinemaTheme.jakartaFont(size: 10, weight: .bold))
                                            .tracking(0.8)
                                            .foregroundColor(CinemaTheme.shieldEmerald)

                                        Text(AdBlockEngine.pixDonationKey)
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundColor(.white)
                                            .multilineTextAlignment(.center)
                                            .textSelection(.enabled)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity)
                                    .background(CinemaTheme.obsidian)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                    )

                                    Button {
                                        UIPasteboard.general.string = AdBlockEngine.pixDonationKey
                                        let generator = UINotificationFeedbackGenerator()
                                        generator.notificationOccurred(.success)
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            pixCopied = true
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                pixCopied = false
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: pixCopied ? "checkmark.circle.fill" : "doc.on.doc.fill")
                                                .font(.system(size: 14, weight: .semibold))
                                            Text(pixCopied ? "Chave Pix copiada!" : "Copiar chave Pix")
                                                .font(CinemaTheme.outfitFont(size: 13, weight: .bold))
                                        }
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 48)
                                        .background(pixCopied ? CinemaTheme.shieldEmerald : CinemaTheme.crimsonPrimary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                    .accessibilityLabel("Copiar chave Pix")
                                }
                                .padding(14)
                                .background(CinemaTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(CinemaTheme.shieldEmerald.opacity(0.3), lineWidth: 1)
                                )
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }

                            Button(action: onContinueClick) {
                                Text("Entrar no DENFLIX")
                                    .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                                    .foregroundColor(CinemaTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                    )
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 28)
                        .frame(maxWidth: 420)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                        .padding(24)

                        Spacer(minLength: 0)
                    }
                    .frame(width: geo.size.width)
                    .frame(minHeight: geo.size.height)
                }
            }
        }
    }
}
