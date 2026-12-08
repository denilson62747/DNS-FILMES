import SwiftUI

struct SignUpView: View {
    @ObservedObject var authService: AuthAndRatingsService
    let onSuccess: () -> Void
    let onSwitchToLogin: () -> Void
    let onClose: (() -> Void)?

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var showPassword: Bool = false

    private var hasMinLength: Bool { password.count >= 8 }
    private var hasLetterAndDigit: Bool {
        password.rangeOfCharacter(from: .letters) != nil &&
        password.rangeOfCharacter(from: .decimalDigits) != nil
    }
    private var passwordsMatch: Bool { !confirmPassword.isEmpty && password == confirmPassword }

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
                        Text("Criar Conta Gratuita")
                            .font(CinemaTheme.outfitFont(size: 26, weight: .bold))
                            .foregroundColor(.white)

                        Text("Cadastre-se no DENFLIX com seu e-mail para salvar sua avaliação.")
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
                            placeholder: "Mínimo 8 caracteres (letras e números)",
                            text: $password,
                            showPassword: $showPassword
                        )

                        AuthPasswordField(
                            title: "Confirmar senha",
                            placeholder: "Digite a senha novamente",
                            text: $confirmPassword,
                            showPassword: $showPassword
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        PasswordRuleRow(label: "Pelo menos 8 caracteres", satisfied: hasMinLength)
                        PasswordRuleRow(label: "Contém letra e número", satisfied: hasLetterAndDigit)
                        PasswordRuleRow(label: "As senhas coincidem", satisfied: passwordsMatch)
                    }
                    .padding(12)
                    .background(CinemaTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    if let error = authService.authErrorMessage, !error.isEmpty {
                        AuthFeedbackBanner(text: error, isError: true)
                    }

                    if let info = authService.authInfoMessage, !info.isEmpty {
                        AuthFeedbackBanner(text: info, isError: false)
                    }

                    Button {
                        Task {
                            let ok = await authService.signUp(
                                email: email,
                                password: password,
                                confirmPassword: confirmPassword
                            )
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
                            Text(authService.isLoadingAuth ? "Criando conta..." : "Criar Conta")
                                .font(CinemaTheme.outfitFont(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(CinemaTheme.crimsonPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(authService.isLoadingAuth)

                    Button {
                        authService.authErrorMessage = nil
                        onSwitchToLogin()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Já tem uma conta?")
                                .foregroundColor(CinemaTheme.textSecondary)
                            Text("Entrar")
                                .foregroundColor(CinemaTheme.crimsonSoft)
                                .fontWeight(.bold)
                        }
                        .font(CinemaTheme.jakartaFont(size: 13))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            authService.authErrorMessage = nil
            authService.authInfoMessage = nil
            authService.passwordResetMessage = nil
        }
    }
}

private struct PasswordRuleRow: View {
    let label: String
    let satisfied: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: satisfied ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 13))
                .foregroundColor(satisfied ? CinemaTheme.shieldEmerald : CinemaTheme.textMuted)
            Text(label)
                .font(CinemaTheme.jakartaFont(size: 12))
                .foregroundColor(satisfied ? .white : CinemaTheme.textSecondary)
        }
    }
}
