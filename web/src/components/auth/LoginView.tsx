import React, { useEffect, useState } from 'react';
import { AlertTriangle, CheckCircle2, Eye, EyeOff, Lock, Mail, Settings2, X } from 'lucide-react';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';

interface LoginViewProps {
  auth: AuthAndRatingsController;
  onSuccess: () => void;
  onSwitchToSignUp: () => void;
  onClose?: () => void;
  inSheet?: boolean;
}

export const ConfigWarningBanner: React.FC<{
  message: string;
  auth: AuthAndRatingsController;
}> = ({ message, auth }) => {
  const [editing, setEditing] = useState(false);
  const [keyInput, setKeyInput] = useState('');
  const [keyError, setKeyError] = useState<string | null>(null);

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    const err = auth.configurePublishableKey(keyInput);
    if (err) {
      setKeyError(err);
    } else {
      setKeyError(null);
      setEditing(false);
    }
  };

  return (
    <div className="auth-banner auth-banner-warning">
      <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10, width: '100%' }}>
        <Settings2 size={16} color="#FFB800" style={{ flexShrink: 0, marginTop: 2 }} />
        <div style={{ flex: 1 }}>
          <div>{message}</div>
          {!editing && (
            <button
              type="button"
              onClick={() => setEditing(true)}
              style={{
                marginTop: 8,
                color: '#FFB800',
                fontSize: 12,
                fontWeight: 700,
                textDecoration: 'underline',
              }}
            >
              Inserir Publishable Key pública
            </button>
          )}
        </div>
      </div>

      {editing && (
        <form onSubmit={handleSave} style={{ width: '100%', display: 'flex', flexDirection: 'column', gap: 8 }}>
          <input
            type="text"
            value={keyInput}
            onChange={(e) => setKeyInput(e.target.value)}
            placeholder="sb_publishable_... ou anon key pública"
            className="web-url-input"
          />
          {keyError && (
            <span style={{ color: '#FF3B45', fontSize: 11 }}>{keyError}</span>
          )}
          <div style={{ display: 'flex', gap: 8 }}>
            <button
              type="submit"
              className="web-chip-btn web-chip-btn-primary"
              style={{ height: 32, padding: '0 14px' }}
            >
              Salvar chave
            </button>
            <button
              type="button"
              className="web-chip-btn"
              style={{ height: 32, padding: '0 14px' }}
              onClick={() => setEditing(false)}
            >
              Cancelar
            </button>
          </div>
        </form>
      )}
    </div>
  );
};

export const AuthFeedbackBanner: React.FC<{ text: string; isError: boolean }> = ({ text, isError }) => (
  <div className={`auth-banner ${isError ? 'auth-banner-error' : 'auth-banner-success'}`}>
    {isError ? (
      <AlertTriangle size={16} color="#FF3B45" style={{ flexShrink: 0, marginTop: 1 }} />
    ) : (
      <CheckCircle2 size={16} color="#22C55E" style={{ flexShrink: 0, marginTop: 1 }} />
    )}
    <span>{text}</span>
  </div>
);

export const LoginView: React.FC<LoginViewProps> = ({
  auth,
  onSuccess,
  onSwitchToSignUp,
  onClose,
  inSheet = false,
}) => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [showResetPrompt, setShowResetPrompt] = useState(false);
  const [resetEmail, setResetEmail] = useState('');

  useEffect(() => {
    auth.clearAuthMessages();
  }, [auth.clearAuthMessages]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const ok = await auth.signIn(email, password);
    if (ok) onSuccess();
  };

  const handleSendReset = async (e: React.FormEvent) => {
    e.preventDefault();
    await auth.sendPasswordReset(resetEmail);
    setShowResetPrompt(false);
  };

  const content = (
    <>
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
          <h2 className="auth-heading">Entrar no DENFLIX</h2>
          <p className="auth-subheading">
            Acesse sua conta para manter sua sessão ativa e registrar sua avaliação.
          </p>
        </div>

        {!auth.isSupabaseConfigured && auth.configurationMessage && (
          <ConfigWarningBanner message={auth.configurationMessage} auth={auth} />
        )}

        <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div className="auth-field-group">
            <label className="auth-field-label" htmlFor="login-email">E-mail</label>
            <div className="auth-input-box">
              <Mail size={16} color="#808080" style={{ flexShrink: 0 }} />
              <input
                id="login-email"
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
            <label className="auth-field-label" htmlFor="login-password">Senha</label>
            <div className="auth-input-box">
              <Lock size={16} color="#808080" style={{ flexShrink: 0 }} />
              <input
                id="login-password"
                type={showPassword ? 'text' : 'password'}
                autoComplete="current-password"
                placeholder="Sua senha"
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
        </div>

        {auth.authErrorMessage && (
          <AuthFeedbackBanner text={auth.authErrorMessage} isError />
        )}

        {auth.passwordResetMessage && (
          <AuthFeedbackBanner text={auth.passwordResetMessage} isError={false} />
        )}

        <button
          type="submit"
          className="auth-submit-btn"
          disabled={auth.isLoadingAuth}
        >
          {auth.isLoadingAuth && <span className="denflix-spinner denflix-spinner-white" />}
          <span>{auth.isLoadingAuth ? 'Entrando...' : 'Entrar'}</span>
        </button>

        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <button
            type="button"
            onClick={() => {
              setResetEmail(email);
              setShowResetPrompt(true);
            }}
            style={{
              minHeight: 44,
              fontSize: 13,
              fontWeight: 600,
              color: '#FF3B45',
            }}
          >
            Esqueci minha senha
          </button>

          <button
            type="button"
            onClick={() => {
              auth.clearAuthMessages();
              onSwitchToSignUp();
            }}
            style={{
              minHeight: 44,
              fontSize: 13,
              fontWeight: 700,
              color: '#FFFFFF',
            }}
          >
            Criar conta
          </button>
        </div>
      </form>

      {showResetPrompt && (
        <div className="alert-dialog-backdrop" onClick={() => setShowResetPrompt(false)}>
          <form
            className="alert-dialog-card"
            onClick={(e) => e.stopPropagation()}
            onSubmit={handleSendReset}
          >
            <h3 className="font-outfit" style={{ margin: 0, fontSize: 17, fontWeight: 700 }}>
              Recuperar senha
            </h3>
            <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.45 }}>
              Informe o e-mail da sua conta DENFLIX para receber as instruções de redefinição de senha.
            </p>
            <input
              type="email"
              placeholder="Seu e-mail cadastrado"
              value={resetEmail}
              onChange={(e) => setResetEmail(e.target.value)}
              className="web-url-input"
              autoFocus
            />
            <div style={{ display: 'flex', gap: 8, marginTop: 4 }}>
              <button
                type="button"
                className="web-chip-btn"
                style={{ flex: 1, height: 42, justifyContent: 'center', borderRadius: 12 }}
                onClick={() => setShowResetPrompt(false)}
              >
                Cancelar
              </button>
              <button
                type="submit"
                className="web-chip-btn web-chip-btn-primary"
                style={{ flex: 1, height: 42, justifyContent: 'center', borderRadius: 12 }}
              >
                Enviar link
              </button>
            </div>
          </form>
        </div>
      )}
    </>
  );

  if (inSheet) {
    return content;
  }

  return <div className="auth-fullscreen">{content}</div>;
};
