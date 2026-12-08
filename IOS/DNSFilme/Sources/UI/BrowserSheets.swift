import SwiftUI

struct ShieldSettingsSheet: View {
    @ObservedObject var viewModel: BrowserViewModel
    let onDismiss: () -> Void
    let onOpenBookmarks: () -> Void
    let onOpenHistory: () -> Void

    var body: some View {
        ZStack {
            CinemaTheme.surface
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [CinemaTheme.crimsonPrimary, CinemaTheme.crimsonContainer],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 44, height: 44)

                            Image(systemName: "shield.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Menu & Controles")
                                .font(CinemaTheme.outfitFont(size: 17, weight: .semibold))
                                .foregroundColor(CinemaTheme.textPrimary)

                            Text(viewModel.pageTitle)
                                .font(CinemaTheme.jakartaFont(size: 12))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Button(action: onDismiss) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .frame(width: 34, height: 34)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(Circle())
                        }
                    }

                    // Quick Navigation Actions
                    HStack(spacing: 8) {
                        QuickActionTile(
                            systemImage: "arrow.left",
                            label: "Voltar",
                            enabled: viewModel.canGoBack,
                            accentColor: .white
                        ) {
                            viewModel.goBack()
                            onDismiss()
                        }

                        QuickActionTile(
                            systemImage: "arrow.right",
                            label: "Avançar",
                            enabled: viewModel.canGoForward,
                            accentColor: .white
                        ) {
                            viewModel.goForward()
                            onDismiss()
                        }

                        QuickActionTile(
                            systemImage: viewModel.isLoading ? "xmark" : "arrow.clockwise",
                            label: viewModel.isLoading ? "Parar" : "Recarregar",
                            enabled: true,
                            accentColor: .white
                        ) {
                            viewModel.reloadOrStop()
                            onDismiss()
                        }

                        QuickActionTile(
                            systemImage: viewModel.isBookmarked ? "bookmark.fill" : "bookmark",
                            label: viewModel.isBookmarked ? "Favoritado" : "Favoritar",
                            enabled: true,
                            accentColor: viewModel.isBookmarked ? CinemaTheme.shieldGold : .white
                        ) {
                            viewModel.toggleBookmark()
                        }
                    }

                    // Instagram @denilson_13sp Card
                    Button {
                        onDismiss()
                        viewModel.openInstagramProfile()
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(CinemaTheme.instagramGradient)
                                    .frame(width: 34, height: 34)

                                Text("IG")
                                    .font(CinemaTheme.jakartaFont(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Instagram Oficial")
                                    .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                    .foregroundColor(CinemaTheme.textPrimary)

                                Text("@denilson_13sp")
                                    .font(CinemaTheme.jakartaFont(size: 12))
                                    .foregroundColor(CinemaTheme.textSecondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }

                    // Saved Bookmarks Row
                    Button(action: onOpenBookmarks) {
                        HStack(spacing: 12) {
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 18))
                                .foregroundColor(CinemaTheme.shieldGold)
                                .frame(width: 24)

                            Text("Favoritos salvos")
                                .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                .foregroundColor(CinemaTheme.textPrimary)

                            Spacer()

                            Text("\(viewModel.bookmarks.count)")
                                .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }

                    // Real Playback History & Profiles Row
                    Button(action: onOpenHistory) {
                        HStack(spacing: 12) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 18))
                                .foregroundColor(CinemaTheme.crimsonPrimary)
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Histórico & Estatísticas Reais")
                                    .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                    .foregroundColor(CinemaTheme.textPrimary)

                                Text("\(viewModel.activeUserDisplayName) • \(viewModel.moviesWatched) filmes • \(viewModel.seriesWatched) séries • \(formatCompactDuration(viewModel.totalWatchedSeconds))")
                                    .font(CinemaTheme.jakartaFont(size: 11))
                                    .foregroundColor(CinemaTheme.textSecondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }

                    // Ad-block Stats
                    HStack(spacing: 12) {
                        StatCard(
                            value: "\(viewModel.sessionBlockedCount)",
                            label: "Nesta sessão",
                            accent: CinemaTheme.shieldGold
                        )

                        StatCard(
                            value: "\(viewModel.totalBlockedCount)",
                            label: "Total bloqueado",
                            accent: CinemaTheme.shieldEmerald
                        )
                    }

                    // Picture in Picture Action & Real Compatibility Status
                    if viewModel.isDevicePiPSupported && viewModel.pictureInPictureEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                onDismiss()
                                viewModel.requestPictureInPicture()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: viewModel.isPiPActive ? "pip.exit" : "pip.enter")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(CinemaTheme.crimsonSoft)
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(viewModel.isPiPActive ? "Picture in Picture ativo" : "Assistir em Picture in Picture")
                                            .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                            .foregroundColor(CinemaTheme.textPrimary)

                                        Text(
                                            viewModel.hasActiveVideo
                                                ? (viewModel.pipSupportedForCurrentVideo
                                                    ? "Toque para abrir o vídeo em janela flutuante do iOS"
                                                    : "Player atual com restrição para PiP")
                                                : "Inicie um vídeo no player para usar a janela flutuante"
                                        )
                                        .font(CinemaTheme.jakartaFont(size: 11))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                        .lineLimit(2)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                }
                            }

                            if let limitation = viewModel.pipLimitationMessage, !limitation.isEmpty {
                                Text(limitation)
                                    .font(CinemaTheme.jakartaFont(size: 11))
                                    .foregroundColor(CinemaTheme.shieldGold)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }

                    // Toggles Container
                    VStack(spacing: 0) {
                        SettingToggleRow(
                            systemImage: "pip",
                            title: "Picture in Picture (PiP)",
                            subtitle: viewModel.isDevicePiPSupported
                                ? "Permite continuar assistindo em janela flutuante fora do app"
                                : "Não suportado neste dispositivo iOS",
                            isOn: Binding(
                                get: { viewModel.isDevicePiPSupported && viewModel.pictureInPictureEnabled },
                                set: { viewModel.setPictureInPictureEnabled($0) }
                            ),
                            enabled: viewModel.isDevicePiPSupported
                        )

                        Divider().background(CinemaTheme.dividerSubtle)

                        SettingToggleRow(
                            systemImage: "shield.slash.fill",
                            title: "Bloqueador de anúncios e pop-ups",
                            subtitle: "Remove banners, overlays, popunders e rastreadores",
                            isOn: Binding(
                                get: { viewModel.adBlockEnabled },
                                set: { viewModel.setAdBlockEnabled($0) }
                            )
                        )

                        Divider().background(CinemaTheme.dividerSubtle)

                        SettingToggleRow(
                            systemImage: "link",
                            title: "Bloqueio rigoroso de redirecionamentos",
                            subtitle: "Impede abertura automática de abas externas de propaganda",
                            isOn: Binding(
                                get: { viewModel.strictRedirectBlock },
                                set: { viewModel.setStrictRedirectBlock($0) }
                            ),
                            enabled: viewModel.adBlockEnabled
                        )

                        Divider().background(CinemaTheme.dividerSubtle)

                        SettingToggleRow(
                            systemImage: "iphone",
                            title: "Otimização para celular",
                            subtitle: "Ajusta viewport, grades, player responsivo e remove rolagem lateral",
                            isOn: Binding(
                                get: { viewModel.mobileOptimizationEnabled },
                                set: { viewModel.setMobileOptimizationEnabled($0) }
                            )
                        )

                        Divider().background(CinemaTheme.dividerSubtle)

                        SettingToggleRow(
                            systemImage: "desktopcomputer",
                            title: "Modo computador",
                            subtitle: "Carrega a versão desktop se algum player exigir",
                            isOn: Binding(
                                get: { viewModel.desktopModeEnabled },
                                set: { viewModel.setDesktopModeEnabled($0) }
                            )
                        )

                        Divider().background(CinemaTheme.dividerSubtle)

                        SettingToggleRow(
                            systemImage: "arrow.up.left.and.arrow.down.right",
                            title: "Modo foco (ocultar barras)",
                            subtitle: "Esconde controles do navegador para tela máxima",
                            isOn: Binding(
                                get: { viewModel.focusModeEnabled },
                                set: {
                                    viewModel.setFocusModeEnabled($0)
                                    if $0 { onDismiss() }
                                }
                            )
                        )
                    }
                    .background(CinemaTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                    )

                    // Clear Cache Button
                    Button {
                        viewModel.clearCache()
                        onDismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                            Text("Limpar cache do navegador")
                                .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                        }
                        .foregroundColor(CinemaTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct QuickActionTile: View {
    let systemImage: String
    let label: String
    let enabled: Bool
    let accentColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(enabled ? accentColor : CinemaTheme.textSecondary.opacity(0.35))

                Text(label)
                    .font(CinemaTheme.jakartaFont(size: 11, weight: .semibold))
                    .foregroundColor(enabled ? CinemaTheme.textPrimary : CinemaTheme.textSecondary.opacity(0.45))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(CinemaTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
            )
        }
        .disabled(!enabled)
    }
}

private struct StatCard: View {
    let value: String
    let label: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(CinemaTheme.outfitFont(size: 22, weight: .bold))
                .foregroundColor(accent)

            Text(label)
                .font(CinemaTheme.jakartaFont(size: 11))
                .foregroundColor(CinemaTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(CinemaTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
        )
    }
}

private struct SettingToggleRow: View {
    let systemImage: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var enabled: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 18))
                .foregroundColor(enabled && isOn ? CinemaTheme.crimsonSoft : CinemaTheme.textSecondary)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(CinemaTheme.outfitFont(size: 14, weight: .medium))
                    .foregroundColor(enabled ? CinemaTheme.textPrimary : CinemaTheme.textSecondary)

                Text(subtitle)
                    .font(CinemaTheme.jakartaFont(size: 11))
                    .foregroundColor(CinemaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(CinemaTheme.crimsonPrimary)
                .disabled(!enabled)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

struct BookmarksSheet: View {
    let bookmarks: [BookmarkItem]
    let onDismiss: () -> Void
    let onSelectBookmark: (BookmarkItem) -> Void
    let onRemoveBookmark: (BookmarkItem) -> Void

    var body: some View {
        ZStack {
            CinemaTheme.surface
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 18))
                        .foregroundColor(CinemaTheme.shieldGold)

                    Text("Favoritos salvos")
                        .font(CinemaTheme.outfitFont(size: 18, weight: .semibold))
                        .foregroundColor(CinemaTheme.textPrimary)

                    Spacer()

                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(CinemaTheme.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(CinemaTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                }

                if bookmarks.isEmpty {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(CinemaTheme.obsidian)
                                .frame(width: 48, height: 48)

                            Image(systemName: "bookmark")
                                .font(.system(size: 18))
                                .foregroundColor(CinemaTheme.textSecondary)
                        }

                        Text("Nenhum favorito salvo ainda. Toque em Favoritar no menu para salvar filmes ou séries.")
                            .font(CinemaTheme.jakartaFont(size: 13))
                            .foregroundColor(CinemaTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(CinemaTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(bookmarks) { item in
                                HStack(spacing: 10) {
                                    Button {
                                        onSelectBookmark(item)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.title)
                                                .font(CinemaTheme.outfitFont(size: 14, weight: .medium))
                                                .foregroundColor(CinemaTheme.textPrimary)
                                                .lineLimit(1)

                                            Text(item.url)
                                                .font(CinemaTheme.jakartaFont(size: 11))
                                                .foregroundColor(CinemaTheme.textSecondary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }

                                    Button {
                                        onRemoveBookmark(item)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 16))
                                            .foregroundColor(CinemaTheme.textSecondary)
                                            .frame(width: 44, height: 44)
                                    }
                                }
                                .padding(.leading, 14)
                                .padding(.trailing, 6)
                                .padding(.vertical, 8)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                )
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .preferredColorScheme(.dark)
    }
}

struct PlaybackHistorySheet: View {
    @ObservedObject var viewModel: BrowserViewModel
    let onDismiss: () -> Void
    @State private var newProfileName: String = ""

    private var sortedProgress: [ContentProgress] {
        viewModel.playbackState.progressByContent.values.sorted {
            $0.lastUpdatedAtMillis > $1.lastUpdatedAtMillis
        }
    }

    var body: some View {
        ZStack {
            CinemaTheme.surface
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Header
                    HStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(CinemaTheme.crimsonPrimary)

                        Text("Histórico & Estatísticas Reais")
                            .font(CinemaTheme.outfitFont(size: 18, weight: .semibold))
                            .foregroundColor(CinemaTheme.textPrimary)

                        Spacer()

                        Button(action: onDismiss) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .frame(width: 34, height: 34)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(Circle())
                        }
                    }

                    // Real Counters Summary (strictly 0 when empty)
                    HStack(spacing: 8) {
                        StatCard(
                            value: "\(viewModel.moviesWatched)",
                            label: "Filmes completos",
                            accent: .white
                        )
                        StatCard(
                            value: "\(viewModel.seriesWatched)",
                            label: "Séries completas",
                            accent: .white
                        )
                        StatCard(
                            value: formatCompactDuration(viewModel.totalWatchedSeconds),
                            label: "Tempo real",
                            accent: CinemaTheme.crimsonPrimary
                        )
                    }

                    // Live Player Observability Card
                    let live = viewModel.livePlayback
                    if live.contentId != nil || live.observability != .none {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Status do player atual")
                                .font(CinemaTheme.jakartaFont(size: 11, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)

                            if let title = live.title, !title.isEmpty {
                                Text(title)
                                    .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                            }

                            Text(liveStatusLabel(live))
                                .font(CinemaTheme.jakartaFont(size: 12, weight: .medium))
                                .foregroundColor(liveStatusColor(live))

                            if let srv = live.serverLabel, !srv.isEmpty {
                                Text("Servidor: \(srv)")
                                    .font(CinemaTheme.jakartaFont(size: 11))
                                    .foregroundColor(CinemaTheme.textSecondary)
                            }

                            if let reason = live.limitationReason, !reason.isEmpty {
                                Text(reason)
                                    .font(CinemaTheme.jakartaFont(size: 11))
                                    .foregroundColor(CinemaTheme.shieldGold)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    }

                    // Per-User Profile Selector & Creation
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Perfil ativo")
                            .font(CinemaTheme.jakartaFont(size: 11, weight: .semibold))
                            .foregroundColor(CinemaTheme.textSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(viewModel.profiles) { profile in
                                    let isSelected = profile.userId == viewModel.activeUserId
                                    Button {
                                        viewModel.switchUserProfile(profile.userId)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.fill")
                                                .font(.system(size: 11))
                                            Text(profile.displayName)
                                                .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                                        }
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(isSelected ? CinemaTheme.crimsonPrimary : CinemaTheme.obsidian)
                                        .clipShape(Capsule())
                                        .overlay(
                                            Capsule().stroke(
                                                isSelected ? CinemaTheme.crimsonPrimary : CinemaTheme.dividerSubtle,
                                                lineWidth: 1
                                            )
                                        )
                                    }
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            TextField("Nome do novo perfil…", text: $newProfileName)
                                .font(CinemaTheme.jakartaFont(size: 13))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .frame(height: 44)
                                .background(CinemaTheme.obsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            Button {
                                let trimmed = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !trimmed.isEmpty else { return }
                                viewModel.createUserProfile(displayName: trimmed)
                                newProfileName = ""
                            } label: {
                                Text("Criar")
                                    .font(CinemaTheme.jakartaFont(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .frame(height: 44)
                                    .background(CinemaTheme.crimsonPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .disabled(newProfileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }

                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 13))
                                .foregroundColor(CinemaTheme.textSecondary)
                            Text("Armazenamento local neste dispositivo. Sincronização entre dispositivos exige backend e autenticação.")
                                .font(CinemaTheme.jakartaFont(size: 11))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .background(CinemaTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                    )

                    // Empty vs Real History Items
                    if sortedProgress.isEmpty && viewModel.playbackState.sessions.isEmpty {
                        VStack(spacing: 8) {
                            Text("Ainda sem histórico")
                                .font(CinemaTheme.outfitFont(size: 15, weight: .bold))
                                .foregroundColor(.white)

                            Text("Nenhum filme ou episódio com reprodução real confirmada foi registrado neste perfil.")
                                .font(CinemaTheme.jakartaFont(size: 12))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )
                    } else {
                        if !sortedProgress.isEmpty {
                            Text("Filmes e episódios")
                                .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)

                            ForEach(sortedProgress) { item in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 8) {
                                        Image(systemName: item.type == .episode ? "tv" : "film")
                                            .font(.system(size: 14))
                                            .foregroundColor(CinemaTheme.crimsonPrimary)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.title)
                                                .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                                                .foregroundColor(.white)
                                                .lineLimit(1)

                                            if item.type == .episode,
                                               let s = item.seasonNumber,
                                               let e = item.episodeNumber {
                                                Text("\(item.seriesTitle ?? "Série") • Temporada \(s) Episódio \(e)")
                                                    .font(CinemaTheme.jakartaFont(size: 11))
                                                    .foregroundColor(CinemaTheme.textSecondary)
                                                    .lineLimit(1)
                                            }
                                        }

                                        Spacer()

                                        if item.isCompleted {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(CinemaTheme.shieldEmerald)
                                        }
                                    }

                                    let pct = Int(item.completionRatio * 100)
                                    let durText = item.durationSeconds > 0
                                        ? " / \(formatCompactDuration(Int64(item.durationSeconds))) (\(pct)%)"
                                        : " (duração desconhecida)"

                                    HStack {
                                        Text("Assistido: \(formatCompactDuration(item.watchedSeconds))\(durText)")
                                            .font(CinemaTheme.jakartaFont(size: 11))
                                            .foregroundColor(item.isCompleted ? CinemaTheme.shieldEmerald : CinemaTheme.textSecondary)
                                        Spacer()
                                        if let srv = item.lastServer, !srv.isEmpty {
                                            Text(srv)
                                                .font(CinemaTheme.jakartaFont(size: 11))
                                                .foregroundColor(CinemaTheme.textSecondary)
                                        }
                                    }
                                }
                                .padding(14)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                )
                            }
                        }

                        if !viewModel.playbackState.sessions.isEmpty {
                            Text("Sessões registradas")
                                .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)

                            ForEach(viewModel.playbackState.sessions.prefix(20)) { sess in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(sess.title)
                                        .font(CinemaTheme.outfitFont(size: 13, weight: .semibold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)

                                    Text(sessionDetailText(sess))
                                        .font(CinemaTheme.jakartaFont(size: 11))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                )
                            }
                        }

                        Button {
                            viewModel.clearCurrentUserHistory()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Limpar histórico do perfil")
                            }
                            .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                            .foregroundColor(CinemaTheme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(CinemaTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func liveStatusLabel(_ live: LivePlaybackStatus) -> String {
        switch live.observability {
        case .externalRestricted:
            return "Player externo restrito (sem leitura HTML5 confirmada)"
        case .verifiedHTML5:
            if live.isPlaying {
                let durStr = live.durationSeconds > 0 ? formatClockSeconds(live.durationSeconds) : "--:--"
                return "Reproduzindo ao vivo (\(formatClockSeconds(live.currentTimeSeconds)) / \(durStr))"
            } else if live.isBuffering {
                return "Buffering (tempo não contabilizado)"
            } else {
                return "Pausado / Aguardando reprodução"
            }
        case .none:
            return "Aguardando reprodução real"
        }
    }

    private func liveStatusColor(_ live: LivePlaybackStatus) -> Color {
        switch live.observability {
        case .externalRestricted:
            return CinemaTheme.shieldGold
        case .verifiedHTML5:
            return live.isPlaying ? CinemaTheme.shieldEmerald : CinemaTheme.textSecondary
        case .none:
            return CinemaTheme.textSecondary
        }
    }

    private func sessionDetailText(_ sess: WatchSession) -> String {
        var parts = ["Reprodução: \(formatCompactDuration(sess.playbackSeconds))"]
        if sess.pausedSeconds > 0 {
            parts.append("Pausa: \(formatCompactDuration(sess.pausedSeconds))")
        }
        if sess.bufferingSeconds > 0 {
            parts.append("Buffer: \(formatCompactDuration(sess.bufferingSeconds))")
        }
        if let srv = sess.serverLabel, !srv.isEmpty {
            parts.append(srv)
        }
        return parts.joined(separator: " • ")
    }
}
