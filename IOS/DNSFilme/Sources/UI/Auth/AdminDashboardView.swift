import SwiftUI

struct AdminDashboardView: View {
    @ObservedObject var authService: AuthAndRatingsService
    let onDismiss: () -> Void

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "pt_BR")
        df.dateStyle = .short
        df.timeStyle = .short
        return df
    }()

    var body: some View {
        ZStack {
            CinemaTheme.surface
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(CinemaTheme.shieldGold)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Painel Administrativo")
                                .font(CinemaTheme.outfitFont(size: 18, weight: .bold))
                                .foregroundColor(.white)
                            Text("Autorização verificada no servidor")
                                .font(CinemaTheme.jakartaFont(size: 11))
                                .foregroundColor(CinemaTheme.shieldEmerald)
                        }

                        Spacer()

                        if authService.isAdminAuthorized {
                            Button {
                                Task {
                                    await authService.fetchAdminDashboardData()
                                }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(CinemaTheme.textSecondary)
                                    .frame(width: 34, height: 34)
                                    .background(CinemaTheme.surfaceElevated)
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel("Atualizar estatísticas")
                            .disabled(authService.isLoadingAdmin)
                        }

                        Button(action: onDismiss) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .frame(width: 34, height: 34)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(Circle())
                        }
                    }

                    if !authService.isAdminAuthorized {
                        VStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 36))
                                .foregroundColor(CinemaTheme.crimsonSoft)

                            Text("Acesso restrito")
                                .font(CinemaTheme.outfitFont(size: 17, weight: .bold))
                                .foregroundColor(.white)

                            Text(
                                authService.adminErrorMessage
                                    ?? "Somente contas autorizadas no servidor Supabase (tabela admin_users ou role admin) podem visualizar estas estatísticas."
                            )
                            .font(CinemaTheme.jakartaFont(size: 12))
                            .foregroundColor(CinemaTheme.textSecondary)
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        let stats = authService.adminStats

                        HStack(spacing: 10) {
                            AdminMetricTile(
                                value: "\(stats.totalUsersCount)",
                                label: "Contas cadastradas",
                                accent: .white
                            )
                            AdminMetricTile(
                                value: "\(stats.totalRatingsCount)",
                                label: "Avaliações",
                                accent: CinemaTheme.shieldGold
                            )
                        }

                        HStack(spacing: 10) {
                            AdminMetricTile(
                                value: "\(stats.likesCount)",
                                label: "👍 Gostaram",
                                accent: CinemaTheme.shieldEmerald
                            )
                            AdminMetricTile(
                                value: "\(stats.dislikesCount)",
                                label: "👎 Não gostaram",
                                accent: CinemaTheme.crimsonSoft
                            )
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Percentual de aprovação")
                                    .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                                    .foregroundColor(CinemaTheme.textSecondary)
                                Spacer()
                                Text(String(format: "%.1f%%", stats.approvalPercentage))
                                    .font(CinemaTheme.outfitFont(size: 18, weight: .bold))
                                    .foregroundColor(CinemaTheme.shieldEmerald)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(CinemaTheme.obsidian)
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(CinemaTheme.shieldEmerald)
                                        .frame(width: geo.size.width * CGFloat(min(max(stats.approvalPercentage / 100.0, 0.0), 1.0)))
                                        .animation(.easeInOut(duration: 0.3), value: stats.approvalPercentage)
                                }
                            }
                            .frame(height: 10)
                        }
                        .padding(14)
                        .background(CinemaTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                        )

                        HStack {
                            Text("Histórico das avaliações")
                                .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.textSecondary)
                            Spacer()
                            if authService.isLoadingAdmin {
                                ProgressView()
                                    .scaleEffect(0.75)
                                    .tint(CinemaTheme.crimsonPrimary)
                            }
                        }

                        if stats.recentRatings.isEmpty {
                            Text("Nenhuma avaliação registrada ainda.")
                                .font(CinemaTheme.jakartaFont(size: 12))
                                .foregroundColor(CinemaTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(20)
                                .background(CinemaTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        } else {
                            LazyVStack(spacing: 8) {
                                ForEach(stats.recentRatings) { item in
                                    HStack(spacing: 12) {
                                        Text(item.type.emoji)
                                            .font(.system(size: 20))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.userEmail)
                                                .font(CinemaTheme.outfitFont(size: 13, weight: .semibold))
                                                .foregroundColor(.white)
                                                .lineLimit(1)

                                            Text("Atualizado em \(Self.dateFormatter.string(from: item.updatedAt))")
                                                .font(CinemaTheme.jakartaFont(size: 11))
                                                .foregroundColor(CinemaTheme.textSecondary)
                                        }

                                        Spacer()

                                        Text(item.type.title)
                                            .font(CinemaTheme.jakartaFont(size: 11, weight: .bold))
                                            .foregroundColor(item.type == .like ? CinemaTheme.shieldEmerald : CinemaTheme.crimsonSoft)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(CinemaTheme.obsidian)
                                            .clipShape(Capsule())
                                    }
                                    .padding(12)
                                    .background(CinemaTheme.surfaceElevated)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
                                    )
                                }
                            }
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
        .task {
            await authService.refreshAdminAuthorization()
        }
    }
}

private struct AdminMetricTile: View {
    let value: String
    let label: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(CinemaTheme.outfitFont(size: 24, weight: .bold))
                .foregroundColor(accent)
            Text(label)
                .font(CinemaTheme.jakartaFont(size: 11, weight: .medium))
                .foregroundColor(CinemaTheme.textSecondary)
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
}
