import SwiftUI

struct RatingSectionCard: View {
    @ObservedObject var authService: AuthAndRatingsService
    let onGuestBlocked: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "hand.thumbsup.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(CinemaTheme.crimsonPrimary)

                Text("Avaliar o DENFLIX")
                    .font(CinemaTheme.outfitFont(size: 15, weight: .semibold))
                    .foregroundColor(CinemaTheme.textPrimary)

                Spacer()

                if authService.isSavingRating {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(CinemaTheme.crimsonPrimary)
                }
            }

            if authService.isAuthenticated {
                Text(
                    authService.myRating.map { "Sua avaliação atual: \($0.type.displayLabel) • Toque para alterar" }
                        ?? "Toque abaixo para registrar sua avaliação (1 avaliação ativa por conta)."
                )
                .font(CinemaTheme.jakartaFont(size: 12))
                .foregroundColor(CinemaTheme.textSecondary)
            } else {
                Text("Modo visitante: entre ou crie uma conta gratuita para avaliar o aplicativo.")
                    .font(CinemaTheme.jakartaFont(size: 12))
                    .foregroundColor(CinemaTheme.textSecondary)
            }

            HStack(spacing: 10) {
                ForEach(RatingChoice.allCases) { choice in
                    let isSelected = authService.isAuthenticated && authService.myRating?.type == choice
                    Button {
                        if !authService.isAuthenticated {
                            onGuestBlocked()
                        } else {
                            Task {
                                _ = await authService.submitRating(choice)
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(choice.emoji)
                                .font(.system(size: 17))
                            Text(choice.title)
                                .font(CinemaTheme.outfitFont(size: 14, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            isSelected
                                ? (choice == .like ? CinemaTheme.shieldEmerald.opacity(0.28) : CinemaTheme.crimsonPrimary.opacity(0.32))
                                : CinemaTheme.obsidian
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(
                                    isSelected
                                        ? (choice == .like ? CinemaTheme.shieldEmerald : CinemaTheme.crimsonPrimary)
                                        : CinemaTheme.dividerSubtle,
                                    lineWidth: isSelected ? 1.5 : 1
                                )
                        )
                        .scaleEffect(isSelected ? 1.01 : 1.0)
                        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
                    }
                    .disabled(authService.isSavingRating)
                }
            }

            if let feedback = authService.ratingFeedbackMessage, !feedback.isEmpty {
                Text(feedback)
                    .font(CinemaTheme.jakartaFont(size: 11, weight: .medium))
                    .foregroundColor(CinemaTheme.shieldEmerald)
            }
        }
        .padding(14)
        .background(CinemaTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
        )
    }
}
