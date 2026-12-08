import Combine
import Foundation
import Supabase

@MainActor
final class AuthAndRatingsService: ObservableObject {

    @Published private(set) var isSupabaseConfigured: Bool = SupabaseBootstrap.isConfigured
    @Published private(set) var configurationMessage: String? = SupabaseBootstrap.configurationError
    @Published private(set) var isCheckingInitialSession: Bool = true

    @Published private(set) var currentUserId: String? = nil
    @Published private(set) var currentUserEmail: String? = nil
    @Published private(set) var isAuthenticated: Bool = false
    @Published private(set) var isAdminAuthorized: Bool = false

    @Published private(set) var myRating: UserRatingRecord? = nil
    @Published private(set) var adminStats: AdminDashboardStats = AdminDashboardStats()

    @Published var isLoadingAuth: Bool = false
    @Published var isSavingRating: Bool = false
    @Published var isLoadingAdmin: Bool = false

    @Published var authErrorMessage: String? = nil
    @Published var authInfoMessage: String? = nil
    @Published var passwordResetMessage: String? = nil
    @Published var adminErrorMessage: String? = nil
    @Published var ratingFeedbackMessage: String? = nil

    private var authChangesTask: Task<Void, Never>? = nil
    private var activeUserUUID: UUID? = nil

    init() {
        SupabaseBootstrap.configureIfAvailable()
        self.isSupabaseConfigured = SupabaseBootstrap.isConfigured
        self.configurationMessage = SupabaseBootstrap.configurationError

        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else {
            isCheckingInitialSession = false
            return
        }

        authChangesTask = Task { [weak self] in
            for await (event, session) in client.auth.authStateChanges {
                guard !Task.isCancelled else { break }
                await self?.handleAuthEvent(event: event, session: session)
            }
        }
    }

    deinit {
        authChangesTask?.cancel()
    }

    // MARK: - Session & Deep Link Lifecycle

    func handleIncomingURL(_ url: URL) async {
        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else { return }
        client.auth.handle(url)
    }

    private func handleAuthEvent(event: AuthChangeEvent, session: Session?) async {
        switch event {
        case .initialSession, .signedIn, .tokenRefreshed, .userUpdated:
            if let session, !session.isExpired {
                await applyAuthenticatedSession(session)
            } else if event == .initialSession, let session, session.isExpired, let client = SupabaseBootstrap.client {
                if let refreshed = try? await client.auth.refreshSession() {
                    await applyAuthenticatedSession(refreshed)
                } else {
                    clearAuthenticatedState()
                }
            } else {
                clearAuthenticatedState()
            }
            isCheckingInitialSession = false

        case .signedOut:
            clearAuthenticatedState()
            isCheckingInitialSession = false

        case .passwordRecovery:
            if let session {
                await applyAuthenticatedSession(session)
            }
            passwordResetMessage = "Link de recuperação validado. Sua sessão foi autenticada."
            isCheckingInitialSession = false

        default:
            isCheckingInitialSession = false
        }
    }

    private func applyAuthenticatedSession(_ session: Session) async {
        let userId = session.user.id
        let userChanged = activeUserUUID != userId
        activeUserUUID = userId
        currentUserId = userId.uuidString.lowercased()
        currentUserEmail = session.user.email
        isAuthenticated = true

        if userChanged || myRating == nil {
            await fetchMyRating(userId: userId)
        }
        await refreshAdminAuthorization()
    }

    private func clearAuthenticatedState() {
        activeUserUUID = nil
        currentUserId = nil
        currentUserEmail = nil
        isAuthenticated = false
        isAdminAuthorized = false
        myRating = nil
        adminStats = AdminDashboardStats()
    }

    // MARK: - Sign Up, Sign In, Password Reset, Sign Out

    func signUp(email rawEmail: String, password: String, confirmPassword: String) async -> Bool {
        authErrorMessage = nil
        authInfoMessage = nil
        passwordResetMessage = nil

        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else {
            authErrorMessage = configurationMessage ?? "Supabase não configurado."
            return false
        }

        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard AuthInputValidator.isValidEmail(email) else {
            authErrorMessage = "Informe um endereço de e-mail válido."
            return false
        }
        if let passwordProblem = AuthInputValidator.validatePassword(password) {
            authErrorMessage = passwordProblem
            return false
        }
        guard password == confirmPassword else {
            authErrorMessage = "As senhas não coincidem."
            return false
        }

        isLoadingAuth = true
        defer { isLoadingAuth = false }

        do {
            let response = try await client.auth.signUp(
                email: email,
                password: password
            )
            if let session = response.session {
                await applyAuthenticatedSession(session)
                return true
            } else {
                authInfoMessage = "Conta criada para \(email)! Verifique sua caixa de entrada e confirme seu e-mail antes de entrar."
                return false
            }
        } catch {
            authErrorMessage = mapSupabaseAuthError(error)
            return false
        }
    }

    func signIn(email rawEmail: String, password: String) async -> Bool {
        authErrorMessage = nil
        authInfoMessage = nil
        passwordResetMessage = nil

        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else {
            authErrorMessage = configurationMessage ?? "Supabase não configurado."
            return false
        }

        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard AuthInputValidator.isValidEmail(email) else {
            authErrorMessage = "Informe um endereço de e-mail válido."
            return false
        }
        guard !password.isEmpty else {
            authErrorMessage = "Informe sua senha."
            return false
        }

        isLoadingAuth = true
        defer { isLoadingAuth = false }

        do {
            let session = try await client.auth.signIn(
                email: email,
                password: password
            )
            await applyAuthenticatedSession(session)
            return true
        } catch {
            authErrorMessage = mapSupabaseAuthError(error)
            return false
        }
    }

    func sendPasswordReset(email rawEmail: String) async -> Bool {
        authErrorMessage = nil
        authInfoMessage = nil
        passwordResetMessage = nil

        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else {
            authErrorMessage = configurationMessage ?? "Supabase não configurado."
            return false
        }

        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard AuthInputValidator.isValidEmail(email) else {
            authErrorMessage = "Digite um e-mail válido para recuperar a senha."
            return false
        }

        isLoadingAuth = true
        defer { isLoadingAuth = false }

        do {
            try await client.auth.resetPasswordForEmail(
                email,
                redirectTo: URL(string: "denflix://reset-password")
            )
            passwordResetMessage = "Enviamos um link de recuperação de senha para \(email)."
            return true
        } catch {
            authErrorMessage = mapSupabaseAuthError(error)
            return false
        }
    }

    func signOut() async {
        authErrorMessage = nil
        authInfoMessage = nil
        passwordResetMessage = nil
        ratingFeedbackMessage = nil
        adminErrorMessage = nil

        if isSupabaseConfigured, let client = SupabaseBootstrap.client {
            try? await client.auth.signOut(scope: .local)
        }
        clearAuthenticatedState()
    }

    // MARK: - User Ratings (PostgreSQL user_ratings with RLS + UNIQUE(user_id))

    func fetchMyRating(userId: UUID? = nil) async {
        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else { return }
        guard let targetUserId = userId ?? activeUserUUID else {
            myRating = nil
            return
        }

        do {
            let rows: [UserRatingRow] = try await client
                .from("user_ratings")
                .select()
                .eq("user_id", value: targetUserId.uuidString.lowercased())
                .limit(1)
                .execute()
                .value

            if let row = rows.first, let choice = RatingChoice(rawValue: row.rating) {
                myRating = UserRatingRecord(
                    id: row.id.uuidString.lowercased(),
                    userId: row.userId.uuidString.lowercased(),
                    userEmail: currentUserEmail ?? "",
                    type: choice,
                    createdAt: row.createdAt,
                    updatedAt: row.updatedAt
                )
            } else {
                myRating = nil
            }
        } catch {
            // Do not crash UI if network is temporarily unavailable while fetching user's rating
        }
    }

    func submitRating(_ choice: RatingChoice) async -> Bool {
        ratingFeedbackMessage = nil

        guard isSupabaseConfigured, let client = SupabaseBootstrap.client else {
            ratingFeedbackMessage = configurationMessage ?? "Supabase não configurado."
            return false
        }
        guard isAuthenticated, let uid = activeUserUUID else {
            return false
        }

        let hadExistingRating = (myRating != nil)
        isSavingRating = true
        defer { isSavingRating = false }

        do {
            let payload = UserRatingUpsertPayload(userId: uid, rating: choice.rawValue)
            let rows: [UserRatingRow] = try await client
                .from("user_ratings")
                .upsert(payload, onConflict: "user_id")
                .select()
                .execute()
                .value

            if let saved = rows.first, let savedChoice = RatingChoice(rawValue: saved.rating) {
                myRating = UserRatingRecord(
                    id: saved.id.uuidString.lowercased(),
                    userId: saved.userId.uuidString.lowercased(),
                    userEmail: currentUserEmail ?? "",
                    type: savedChoice,
                    createdAt: saved.createdAt,
                    updatedAt: saved.updatedAt
                )
            }

            ratingFeedbackMessage = hadExistingRating
                ? "Avaliação atualizada: \(choice.displayLabel)"
                : "Avaliação registrada: \(choice.displayLabel)"

            if isAdminAuthorized {
                await fetchAdminDashboardData()
            }
            return true
        } catch {
            ratingFeedbackMessage = "Não foi possível salvar sua avaliação: \(mapPostgrestError(error))"
            return false
        }
    }

    // MARK: - Server-Verified Admin Authorization & Dashboard RPCs

    func refreshAdminAuthorization() async {
        adminErrorMessage = nil
        guard isSupabaseConfigured, let client = SupabaseBootstrap.client, isAuthenticated else {
            isAdminAuthorized = false
            adminStats = AdminDashboardStats()
            return
        }

        do {
            let serverAdmin: Bool = try await client
                .rpc("is_current_user_admin")
                .execute()
                .value

            isAdminAuthorized = serverAdmin
            if serverAdmin {
                await fetchAdminDashboardData()
            } else {
                adminStats = AdminDashboardStats()
            }
        } catch {
            isAdminAuthorized = false
            adminStats = AdminDashboardStats()
        }
    }

    func fetchAdminDashboardData() async {
        guard isSupabaseConfigured, let client = SupabaseBootstrap.client, isAuthenticated else {
            isAdminAuthorized = false
            adminStats = AdminDashboardStats()
            return
        }

        isLoadingAdmin = true
        adminErrorMessage = nil
        defer { isLoadingAdmin = false }

        do {
            let summary: AdminSummaryResponse = try await client
                .rpc("get_admin_dashboard_summary")
                .execute()
                .value

            let historyRows: [AdminRatingHistoryRow] = try await client
                .rpc("get_admin_ratings_history", params: ["limit_count": 100])
                .execute()
                .value

            let records: [UserRatingRecord] = historyRows.compactMap { row in
                guard let choice = RatingChoice(rawValue: row.rating) else { return nil }
                return UserRatingRecord(
                    id: row.id.uuidString.lowercased(),
                    userId: row.userId.uuidString.lowercased(),
                    userEmail: row.userEmail,
                    type: choice,
                    createdAt: row.createdAt,
                    updatedAt: row.updatedAt
                )
            }

            isAdminAuthorized = true
            adminStats = AdminDashboardStats(
                totalUsersCount: summary.totalUsers,
                likesCount: summary.likesCount,
                dislikesCount: summary.dislikesCount,
                totalRatingsCount: summary.totalRatings,
                approvalPercentage: summary.approvalPercentage,
                recentRatings: records
            )
        } catch {
            let message = error.localizedDescription.lowercased()
            if message.contains("acesso negado") || message.contains("42501") || message.contains("permission") {
                isAdminAuthorized = false
                adminStats = AdminDashboardStats()
                adminErrorMessage = "Acesso negado pelo servidor: esta conta não possui permissão administrativa."
            } else {
                adminErrorMessage = "Não foi possível carregar os dados do painel: \(mapPostgrestError(error))"
            }
        }
    }

    // MARK: - Localized Error Helpers

    private func mapSupabaseAuthError(_ error: Error) -> String {
        let lower = error.localizedDescription.lowercased()
        if lower.contains("invalid login credentials") {
            return "E-mail ou senha incorretos."
        }
        if lower.contains("email not confirmed") {
            return "Confirme seu e-mail através do link enviado antes de fazer login."
        }
        if lower.contains("user already registered") || lower.contains("already been registered") {
            return "Este e-mail já está cadastrado em outra conta."
        }
        if lower.contains("password should be at least") || lower.contains("weak password") {
            return "Senha fraca. Use pelo menos 8 caracteres com letras e números."
        }
        if lower.contains("invalid email") || lower.contains("unable to validate email") {
            return "O formato do e-mail é inválido."
        }
        if lower.contains("rate limit") || lower.contains("too many requests") {
            return "Muitas tentativas. Aguarde alguns instantes e tente novamente."
        }
        if lower.contains("network") || lower.contains("offline") || lower.contains("internet") {
            return "Sem conexão com a internet. Verifique sua rede."
        }
        return "Erro de autenticação: \(error.localizedDescription)"
    }

    private func mapPostgrestError(_ error: Error) -> String {
        let lower = error.localizedDescription.lowercased()
        if lower.contains("row-level security") || lower.contains("42501") || lower.contains("permission denied") {
            return "Operação bloqueada pelas regras de segurança do servidor."
        }
        return error.localizedDescription
    }
}
