import SwiftUI

struct LoginView: View {
    @ObservedObject var authService: AuthAndRatingsService
    let onSuccess: () -> Void
    let onSwitchToSignUp: () -> Void
    let onClose: (() -> Void)?

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var showResetPrompt: Bool = false
    @State private var resetEmail: String = ""

    var body: some View {
        ZStack {
            CinemaTheme.obsidian
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        if let onClose {
                            Button(action: onClose) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(CinemaTheme.textSecondary)
                                    .frame(width: 38, height: 38)
                                    .background(CinemaTheme.surfaceElevated)
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel("Fechar")
                        }
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Entrar no DENFLIX")
                            .font(CinemaTheme.outfitFont(size: 26, weight: .bold))
                            .foregroundColor(.white)

                        Text("Acesse sua conta para manter sua sessão ativa e registrar sua avaliação.")
                            .font(CinemaTheme.jakartaFont(size: 13))
                            .foregroundColor(CinemaTheme.textSecondary)
                    }

                    if !authService.isSupabaseConfigured, let cfgMsg = authService.configurationMessage {
                        ConfigWarningBanner(message: cfgMsg)
                    }

                    VStack(spacing: 14) {
                        AuthTextField(
                            title: "E-mail",
                            placeholder: "seuemail@exemplo.com",
                            text: $email,
                            systemImage: "envelope.fill",
                            keyboardType: .emailAddress
                        )

                        AuthPasswordField(
                            title: "Senha",
                            placeholder: "Sua senha",
                            text: $password,
                            showPassword: $showPassword
                        )
                    }

                    if let error = authService.authErrorMessage, !error.isEmpty {
                        AuthFeedbackBanner(text: error, isError: true)
                    }

                    if let resetMsg = authService.passwordResetMessage, !resetMsg.isEmpty {
                        AuthFeedbackBanner(text: resetMsg, isError: false)
                    }

                    Button {
                        Task {
                            let ok = await authService.signIn(email: email, password: password)
                            if ok {
                                onSuccess()
                            }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if authService.isLoadingAuth {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(authService.isLoadingAuth ? "Entrando..." : "Entrar")
                                .font(CinemaTheme.outfitFont(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(CinemaTheme.crimsonPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(authService.isLoadingAuth)

                    HStack {
                        Button {
                            resetEmail = email
                            showResetPrompt = true
                        } label: {
                            Text("Esqueci minha senha")
                                .font(CinemaTheme.jakartaFont(size: 13, weight: .semibold))
                                .foregroundColor(CinemaTheme.crimsonSoft)
                                .frame(minHeight: 44)
                        }

                        Spacer()

                        Button {
                            authService.authErrorMessage = nil
                            authService.authInfoMessage = nil
                            authService.passwordResetMessage = nil
                            onSwitchToSignUp()
                        } label: {
                            Text("Criar conta")
                                .font(CinemaTheme.jakartaFont(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .frame(minHeight: 44)
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .alert("Recuperar senha", isPresented: $showResetPrompt) {
            TextField("Seu e-mail cadastrado", text: $resetEmail)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
            Button("Enviar link") {
                Task {
                    _ = await authService.sendPasswordReset(email: resetEmail)
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Informe o e-mail da sua conta DENFLIX para receber as instruções de redefinição de senha.")
        }
        .onAppear {
            authService.authErrorMessage = nil
            authService.authInfoMessage = nil
            authService.passwordResetMessage = nil
        }
    }
}

struct AuthTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let systemImage: String
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                .foregroundColor(CinemaTheme.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 15))
                    .foregroundColor(CinemaTheme.textMuted)
                    .frame(width: 20)

                TextField(placeholder, text: $text)
                    .font(CinemaTheme.jakartaFont(size: 14))
                    .foregroundColor(.white)
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(CinemaTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
            )
        }
    }
}

struct AuthPasswordField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(CinemaTheme.jakartaFont(size: 12, weight: .semibold))
                .foregroundColor(CinemaTheme.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 15))
                    .foregroundColor(CinemaTheme.textMuted)
                    .frame(width: 20)

                Group {
                    if showPassword {
                        TextField(placeholder, text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    } else {
                        SecureField(placeholder, text: $text)
                    }
                }
                .font(CinemaTheme.jakartaFont(size: 14))
                .foregroundColor(.white)

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 15))
                        .foregroundColor(CinemaTheme.textSecondary)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel(showPassword ? "Ocultar senha" : "Mostrar senha")
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(CinemaTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CinemaTheme.dividerSubtle, lineWidth: 1)
            )
        }
    }
}

struct AuthFeedbackBanner: View {
    let text: String
    let isError: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 15))
                .foregroundColor(isError ? CinemaTheme.crimsonSoft : CinemaTheme.shieldEmerald)

            Text(text)
                .font(CinemaTheme.jakartaFont(size: 12, weight: .medium))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(isError ? CinemaTheme.crimsonContainer : CinemaTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isError ? CinemaTheme.crimsonPrimary.opacity(0.6) : CinemaTheme.shieldEmerald.opacity(0.6), lineWidth: 1)
        )
    }
}

struct ConfigWarningBanner: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "gearshape.2.fill")
                .font(.system(size: 15))
                .foregroundColor(CinemaTheme.shieldGold)

            Text(message)
                .font(CinemaTheme.jakartaFont(size: 12, weight: .medium))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(CinemaTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(CinemaTheme.shieldGold.opacity(0.6), lineWidth: 1)
        )
    }
}
