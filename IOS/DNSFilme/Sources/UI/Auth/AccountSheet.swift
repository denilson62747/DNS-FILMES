import SwiftUI

struct AccountSheet: View {
    @ObservedObject var authService: AuthAndRatingsService
    let onDismiss: () -> Void
    let onOpenLogin: () -> Void
    let onOpenSignUp: () -> Void
    let onOpenAdminDashboard: () -> Void
    let onGuestRatingBlocked: () -> Void
    let onSignedOut: () -> Void

    var body: some View {
        ZStack {
            CinemaTheme.surface
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        Image("DenflixLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(CinemaTheme.crimsonPrimary.opacity(0.6), lineWidth: 1)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Minha Conta")
                                .font(CinemaTheme.outfitFont(size: 18, weight: .bold))
                                .foregroundColor(.white)

                            Text(authService.isAuthenticated ? "Sessão conectada" : "Modo Visitante")
                                .font(CinemaTheme.jakartaFont(size: 12, weight: .medium))
                                .foregroundColor(authService.isAuthenticated ? CinemaTheme.shieldEmerald : CinemaTheme.shieldGold)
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

                    if authService.isAuthenticated {
                        VStack(alignment: .leading, spacing: 12) {
                            AccountInfoRow(
                                label: "E-mail cadastrado",
                                value: authService.currentUserEmail ?? "Conta autenticada",
                                accent: .white
                            )

                            Divider().background(CinemaTheme.dividerSubtle)

                            AccountInfoRow(
                                label: "Minha avaliação",
                                value: authService.myRating?.type.displayLabel ?? "Ainda não avaliado",
                                accent: authService.myRating == nil
                                    ? CinemaTheme.textSecondary
                                    : (authService.myRating?.type == .like ? CinemaTheme.shieldEmerald : CinemaTheme.crimsonSoft)
                            )
                        }
                        .padding(14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )

                        RatingSectionCard(
                            authService: authService,
                            onGuestBlocked: onGuestRatingBlocked
                        )

                        if authService.isAdminAuthorized {
                            Button(action: onOpenAdminDashboard) {
                                HStack(spacing: 12) {
                                    Image(systemName: "chart.bar.xaxis")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(CinemaTheme.shieldGold)
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Painel Administrativo")
                                            .font(CinemaTheme.outfitFont(size: 15, weight: .bold))
                                            .foregroundColor(.white)
                                        Text("Estatísticas ao vivo e histórico de avaliações")
                                            .font(CinemaTheme.jakartaFont(size: 11))
                                            .foregroundColor(CinemaTheme.textSecondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(CinemaTheme.textSecondary)
                                }
                                .padding(14)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(CinemaTheme.shieldGold.opacity(0.55), lineWidth: 1.2)
                                )
                            }
                        }

                        Button {
                            Task {
                                await authService.signOut()
                                onSignedOut()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 15, weight: .semibold))
                                Text("Sair da conta")
                                    .font(CinemaTheme.outfitFont(size: 14, weight: .bold))
                            }
                            .foregroundColor(CinemaTheme.crimsonSoft)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(CinemaTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(CinemaTheme.crimsonPrimary.opacity(0.45), lineWidth: 1)
                            )
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Você está no Modo Visitante")
                                .font(CinemaTheme.outfitFont(size: 16, weight: .bold))
                                .foregroundColor(.white)

                            Text("Você pode navegar e assistir a todos os filmes e séries normalmente. Crie uma conta gratuita ou entre para avaliar o DENFLIX.")
                                .font(CinemaTheme.jakartaFont(size: 12))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 10) {
                                Button(action: onOpenLogin) {
                                    Text("Entrar")
                                        .font(CinemaTheme.outfitFont(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(CinemaTheme.crimsonPrimary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }

                                Button(action: onOpenSignUp) {
                                    Text("Criar Conta")
                                        .font(CinemaTheme.outfitFont(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(CinemaTheme.obsidian)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                        )
                                }
                            }
                            .padding(.top, 4)
                        }
                        .padding(14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )

                        RatingSectionCard(
                            authService: authService,
                            onGuestBlocked: onGuestRatingBlocked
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

private struct AccountInfoRow: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(CinemaTheme.jakartaFont(size: 11, weight: .semibold))
                .foregroundColor(CinemaTheme.textSecondary)
            Text(value)
                .font(CinemaTheme.outfitFont(size: 14, weight: .semibold))
                .foregroundColor(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
