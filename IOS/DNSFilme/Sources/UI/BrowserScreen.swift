import SwiftUI

struct BrowserScreen: View {
    @ObservedObject var viewModel: BrowserViewModel

    var body: some View {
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
                        onOpenHistory: { viewModel.openSheet(.history) },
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

                if !viewModel.focusModeEnabled {
                    BottomHomeBar(
                        canGoBack: viewModel.canGoBack,
                        canGoForward: viewModel.canGoForward,
                        onBack: { viewModel.goBack() },
                        onHome: { viewModel.navigateHome() },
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
        .animation(.easeInOut(duration: 0.2), value: viewModel.showInstagramPrompt)
        .animation(.easeInOut(duration: 0.2), value: viewModel.statusNotice)
        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .shield:
                ShieldSettingsSheet(
                    viewModel: viewModel,
                    onDismiss: { viewModel.closeSheet() },
                    onOpenBookmarks: { viewModel.openSheet(.bookmarks) },
                    onOpenHistory: { viewModel.openSheet(.history) }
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
            }
        }
    }
}

private struct TopCinemaBar: View {
    let isLoading: Bool
    let progress: Double
    let moviesWatched: Int
    let seriesWatched: Int
    let totalWatchedSeconds: Int64
    let onOpenHistory: () -> Void
    let onOpenMenu: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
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

                Button(action: onOpenMenu) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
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

private struct BottomHomeBar: View {
    let canGoBack: Bool
    let canGoForward: Bool
    let onBack: () -> Void
    let onHome: () -> Void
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
                            .font(.system(size: 22))
                            .foregroundColor(CinemaTheme.crimsonPrimary)

                        Text("Início")
                            .font(CinemaTheme.jakartaFont(size: 10, weight: .semibold))
                            .foregroundColor(CinemaTheme.crimsonPrimary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .accessibilityLabel("Início")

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
            .padding(.horizontal, 16)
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

    var body: some View {
        ZStack {
            Color.black.opacity(0.92)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(CinemaTheme.instagramGradient)
                        .frame(width: 72, height: 72)

                    Text("IG")
                        .font(CinemaTheme.outfitFont(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }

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
        }
    }
}
