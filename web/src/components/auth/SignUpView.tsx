import React, { useEffect, useState } from 'react';
import { CheckCircle2, Circle, Eye, EyeOff, Lock, Mail, X } from 'lucide-react';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';
import { AuthFeedbackBanner, ConfigWarningBanner } from './LoginView';

interface SignUpViewProps {
  auth: AuthAndRatingsController;
  onSuccess: () => void;
  onSwitchToLogin: () => void;
  onClose?: () => void;
  inSheet?: boolean;
}

const PasswordRuleRow: React.FC<{ label: string; satisfied: boolean }> = ({ label, satisfied }) => (
  <div className="password-rule-row">
    {satisfied ? (
      <CheckCircle2 size={14} color="#22C55E" />
    ) : (
      <Circle size={14} color="#808080" />
    )}
    <span style={{ color: satisfied ? '#FFFFFF' : '#B3B3B3' }}>{label}</span>
  </div>
);

export const SignUpView: React.FC<SignUpViewProps> = ({
  auth,
  onSuccess,
  onSwitchToLogin,
  onClose,
  inSheet = false,
}) => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  useEffect(() => {
    auth.clearAuthMessages();
  }, [auth.clearAuthMessages]);

  const hasMinLength = password.length >= 8;
  const hasLetterAndDigit = /[A-Za-zÀ-ÿ]/.test(password) && /\d/.test(password);
  const passwordsMatch = confirmPassword.length > 0 && password === confirmPassword;

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const ok = await auth.signUp(email, password, confirmPassword);
    if (ok) onSuccess();
  };

  const content = (
    <form className="auth-form-wrapper" onSubmit={handleSubmit}>
      {onClose && (
        <div style={{ display: 'flex', justifyContent: 'flex-start' }}>
          <button
            type="button"
            className="circle-close-btn circle-close-btn-lg"
            onClick={onClose}
            aria-label="Fechar"
          >
            <X size={16} strokeWidth={2.5} />
          </button>
        </div>
      )}

      <div>
        <h2 className="auth-heading">Criar Conta Gratuita</h2>
        <p className="auth-subheading">
          Cadastre-se no DENFLIX com seu e-mail para salvar sua avaliação.
        </p>
      </div>

      {!auth.isSupabaseConfigured && auth.configurationMessage && (
        <ConfigWarningBanner message={auth.configurationMessage} auth={auth} />
      )}

      <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
        <div className="auth-field-group">
          <label className="auth-field-label" htmlFor="signup-email">E-mail</label>
          <div className="auth-input-box">
            <Mail size={16} color="#808080" style={{ flexShrink: 0 }} />
            <input
              id="signup-email"
              type="email"
              autoComplete="email"
              placeholder="seuemail@exemplo.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="auth-input"
            />
          </div>
        </div>

        <div className="auth-field-group">
          <label className="auth-field-label" htmlFor="signup-password">Senha</label>
          <div className="auth-input-box">
            <Lock size={16} color="#808080" style={{ flexShrink: 0 }} />
            <input
              id="signup-password"
              type={showPassword ? 'text' : 'password'}
              autoComplete="new-password"
              placeholder="Mínimo 8 caracteres (letras e números)"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="auth-input"
            />
            <button
              type="button"
              onClick={() => setShowPassword((v) => !v)}
              aria-label={showPassword ? 'Ocultar senha' : 'Mostrar senha'}
              style={{
                width: 32,
                height: 32,
                display: 'inline-flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#B3B3B3',
              }}
            >
              {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
            </button>
          </div>
        </div>

        <div className="auth-field-group">
          <label className="auth-field-label" htmlFor="signup-confirm">Confirmar senha</label>
          <div className="auth-input-box">
            <Lock size={16} color="#808080" style={{ flexShrink: 0 }} />
            <input
              id="signup-confirm"
              type={showPassword ? 'text' : 'password'}
              autoComplete="new-password"
              placeholder="Digite a senha novamente"
              value={confirmPassword}
              onChange={(e) => setConfirmPassword(e.target.value)}
              className="auth-input"
            />
          </div>
        </div>
      </div>

      <div className="password-rules-card">
        <PasswordRuleRow label="Pelo menos 8 caracteres" satisfied={hasMinLength} />
        <PasswordRuleRow label="Contém letra e número" satisfied={hasLetterAndDigit} />
        <PasswordRuleRow label="As senhas coincidem" satisfied={passwordsMatch} />
      </div>

      {auth.authErrorMessage && (
        <AuthFeedbackBanner text={auth.authErrorMessage} isError />
      )}

      {auth.authInfoMessage && (
        <AuthFeedbackBanner text={auth.authInfoMessage} isError={false} />
      )}

      <button
        type="submit"
        className="auth-submit-btn"
        disabled={auth.isLoadingAuth}
      >
        {auth.isLoadingAuth && <span className="denflix-spinner denflix-spinner-white" />}
        <span>{auth.isLoadingAuth ? 'Criando conta...' : 'Criar Conta'}</span>
      </button>

      <button
        type="button"
        onClick={() => {
          auth.clearAuthMessages();
          onSwitchToLogin();
        }}
        style={{
          width: '100%',
          minHeight: 44,
          fontSize: 13,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          gap: 5,
        }}
      >
        <span style={{ color: '#B3B3B3' }}>Já tem uma conta?</span>
        <span style={{ color: '#FF3B45', fontWeight: 700 }}>Entrar</span>
      </button>
    </form>
  );

  if (inSheet) {
    return content;
  }

  return <div className="auth-fullscreen">{content}</div>;
};
