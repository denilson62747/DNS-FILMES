import SwiftUI

struct InitialAccessView: View {
    let onSignInTap: () -> Void
    let onCreateAccountTap: () -> Void
    let onContinueWithoutLoginTap: () -> Void

    @State private var appeared: Bool = false

    var body: some View {
        ZStack {
            CinemaTheme.obsidian
                .ignoresSafeArea()

            RadialGradient(
                colors: [CinemaTheme.crimsonPrimary.opacity(0.22), Color.clear],
                center: .top,
                startRadius: 20,
                endRadius: 360
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 26) {
                    Spacer(minLength: 28)

                    VStack(spacing: 16) {
                        Image("DenflixLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 112, height: 112)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 26, style: .continuous)
                                    .stroke(CinemaTheme.crimsonPrimary.opacity(0.65), lineWidth: 1.5)
                            )
                            .shadow(color: CinemaTheme.crimsonPrimary.opacity(0.35), radius: 22, y: 8)

                        Text("DENFLIX")
                            .font(CinemaTheme.outfitFont(size: 32, weight: .bold))
                            .tracking(2.0)
                            .foregroundColor(.white)

                        Text("O seu cinema, onde você estiver!\nFilmes, séries e entretenimento na palma da sua mão")
                            .font(CinemaTheme.jakartaFont(size: 14, weight: .medium))
                            .foregroundColor(CinemaTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                            .padding(.horizontal, 12)
                    }
                    .scaleEffect(appeared ? 1.0 : 0.94)
                    .opacity(appeared ? 1.0 : 0.0)

                    VStack(spacing: 12) {
                        Button(action: onSignInTap) {
                            HStack(spacing: 10) {
                                Image(systemName: "person.fill.checkmark")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("ENTRAR NA MINHA CONTA")
                                    .font(CinemaTheme.outfitFont(size: 15, weight: .bold))
                                    .tracking(0.5)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(CinemaTheme.crimsonPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: CinemaTheme.crimsonPrimary.opacity(0.38), radius: 12, y: 4)
                        }

                        Button(action: onCreateAccountTap) {
                            HStack(spacing: 10) {
                                Image(systemName: "person.badge.plus")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("CRIAR UMA CONTA")
                                    .font(CinemaTheme.outfitFont(size: 15, weight: .bold))
                                    .tracking(0.5)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(CinemaTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(CinemaTheme.crimsonPrimary.opacity(0.5), lineWidth: 1.2)
                            )
                        }

                        Button(action: onContinueWithoutLoginTap) {
                            HStack(spacing: 8) {
                                Image(systemName: "play.circle")
                                    .font(.system(size: 16, weight: .medium))
                                Text("CONTINUAR SEM LOGIN")
                                    .font(CinemaTheme.jakartaFont(size: 14, weight: .semibold))
                                    .tracking(0.4)
                            }
                            .foregroundColor(CinemaTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(CinemaTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                            )
                        }
                    }
                    .padding(.top, 8)
                    .opacity(appeared ? 1.0 : 0.0)
                    .offset(y: appeared ? 0 : 12)

                    Text("Navegue e assista livremente como visitante, ou entre com sua conta gratuita para avaliar o DENFLIX.")
                        .font(CinemaTheme.jakartaFont(size: 12))
                        .foregroundColor(CinemaTheme.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                appeared = true
            }
        }
    }
}
