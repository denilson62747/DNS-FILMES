import React, { useState } from 'react';
import { BarChart3, ChevronRight, KeyRound, LogOut, X } from 'lucide-react';
import { getRatingMeta } from '../../auth/authModels';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';
import { AuthFeedbackBanner } from './LoginView';
import { RatingSectionCard } from './RatingSectionCard';

interface AccountSheetProps {
  auth: AuthAndRatingsController;
  onDismiss: () => void;
  onOpenLogin: () => void;
  onOpenSignUp: () => void;
  onOpenAdminDashboard: () => void;
  onGuestRatingBlocked: () => void;
  onSignedOut: () => void;
}

export const AccountSheet: React.FC<AccountSheetProps> = ({
  auth,
  onDismiss,
  onOpenLogin,
  onOpenSignUp,
  onOpenAdminDashboard,
  onGuestRatingBlocked,
  onSignedOut,
}) => {
  const [newPassword, setNewPassword] = useState('');
  const [confirmNewPassword, setConfirmNewPassword] = useState('');

  const ratingLabel = auth.myRating ? getRatingMeta(auth.myRating.type).displayLabel : 'Ainda não avaliado';
  const ratingAccent = !auth.myRating
    ? '#B3B3B3'
    : auth.myRating.type === 'like'
      ? '#22C55E'
      : '#FF3B45';

  const handleSaveRecoveredPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    const ok = await auth.updateRecoveredPassword(newPassword, confirmNewPassword);
    if (ok) {
      setNewPassword('');
      setConfirmNewPassword('');
    }
  };

  return (
    <div className="sheet-inner">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
        <img
          src="/assets/denflix-logo.png"
          alt="DENFLIX"
          style={{
            width: 48,
            height: 48,
            borderRadius: 12,
            objectFit: 'cover',
            border: '1px solid rgba(229, 9, 20, 0.6)',
          }}
        />
        <div style={{ flex: 1 }}>
          <div className="font-outfit" style={{ fontSize: 18, fontWeight: 700, color: '#FFFFFF' }}>
            Minha Conta
          </div>
          <div
            style={{
              fontSize: 12,
              fontWeight: 500,
              color: auth.isAuthenticated ? '#22C55E' : '#FFB800',
            }}
          >
            {auth.isAuthenticated ? 'Sessão conectada' : 'Modo Visitante'}
          </div>
        </div>

        <button
          type="button"
          className="circle-close-btn"
          onClick={onDismiss}
          aria-label="Fechar Minha Conta"
        >
          <X size={15} strokeWidth={2.5} />
        </button>
      </div>

      {auth.isAuthenticated ? (
        <>
          {auth.isPasswordRecoveryMode && (
            <form
              onSubmit={handleSaveRecoveredPassword}
              className="sheet-card-lg"
              style={{
                display: 'flex',
                flexDirection: 'column',
                gap: 10,
                borderColor: 'rgba(255, 184, 0, 0.55)',
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <KeyRound size={16} color="#FFB800" />
                <span className="font-outfit" style={{ fontSize: 14, fontWeight: 700, color: '#FFFFFF' }}>
                  Definir nova senha
                </span>
              </div>
              <input
                type="password"
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                placeholder="Nova senha (mín. 8 caracteres com letra e número)"
                className="web-url-input"
              />
              <input
                type="password"
                value={confirmNewPassword}
                onChange={(e) => setConfirmNewPassword(e.target.value)}
                placeholder="Confirmar nova senha"
                className="web-url-input"
              />
              {auth.authErrorMessage && <AuthFeedbackBanner text={auth.authErrorMessage} isError />}
              <button
                type="submit"
                disabled={auth.isLoadingAuth}
                className="font-outfit"
                style={{
                  height: 44,
                  borderRadius: 12,
                  background: '#E50914',
                  color: '#FFFFFF',
                  fontSize: 13,
                  fontWeight: 700,
                }}
              >
                {auth.isLoadingAuth ? 'Salvando...' : 'Atualizar senha'}
              </button>
            </form>
          )}

          {auth.passwordResetMessage && !auth.isPasswordRecoveryMode && (
            <AuthFeedbackBanner text={auth.passwordResetMessage} isError={false} />
          )}

          <div
            className="sheet-card-lg"
            style={{ display: 'flex', flexDirection: 'column', gap: 12 }}
          >
            <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
              <span style={{ fontSize: 11, fontWeight: 600, color: '#B3B3B3' }}>
                E-mail cadastrado
              </span>
              <span className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF' }}>
                {auth.currentUserEmail || 'Conta autenticada'}
              </span>
            </div>

            <div style={{ height: 1, background: '#222222' }} />

            <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
              <span style={{ fontSize: 11, fontWeight: 600, color: '#B3B3B3' }}>
                Minha avaliação
              </span>
              <span className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: ratingAccent }}>
                {ratingLabel}
              </span>
            </div>
          </div>

          <RatingSectionCard auth={auth} onGuestBlocked={onGuestRatingBlocked} />

          {auth.isAdminAuthorized && (
            <button
              type="button"
              onClick={onOpenAdminDashboard}
              className="sheet-card-lg"
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 12,
                textAlign: 'left',
                borderColor: 'rgba(255, 184, 0, 0.55)',
                borderWidth: 1.2,
              }}
            >
              <BarChart3 size={20} color="#FFB800" style={{ flexShrink: 0 }} />
              <div style={{ flex: 1 }}>
                <div className="font-outfit" style={{ fontSize: 15, fontWeight: 700, color: '#FFFFFF' }}>
                  Painel Administrativo
                </div>
                <div style={{ fontSize: 11, color: '#B3B3B3' }}>
                  Estatísticas ao vivo e histórico de avaliações
                </div>
              </div>
              <ChevronRight size={15} color="#B3B3B3" />
            </button>
          )}

          <button
            type="button"
            onClick={async () => {
              await auth.signOut();
              onSignedOut();
            }}
            style={{
              width: '100%',
              height: 50,
              borderRadius: 14,
              background: '#181818',
              border: '1px solid rgba(229, 9, 20, 0.45)',
              color: '#FF3B45',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 8,
            }}
          >
            <LogOut size={16} />
            <span className="font-outfit" style={{ fontSize: 14, fontWeight: 700 }}>
              Sair da conta
            </span>
          </button>
        </>
      ) : (
        <>
          <div
            className="sheet-card-lg"
            style={{ display: 'flex', flexDirection: 'column', gap: 10 }}
          >
            <div className="font-outfit" style={{ fontSize: 16, fontWeight: 700, color: '#FFFFFF' }}>
              Você está no Modo Visitante
            </div>
            <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.45 }}>
              Você pode navegar e assistir a todos os filmes e séries normalmente. Crie uma conta gratuita ou entre para avaliar o DENFLIX.
            </p>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10, paddingTop: 4 }}>
              <button
                type="button"
                onClick={onOpenLogin}
                className="font-outfit"
                style={{
                  height: 46,
                  borderRadius: 12,
                  background: '#E50914',
                  color: '#FFFFFF',
                  fontSize: 14,
                  fontWeight: 700,
                }}
              >
                Entrar
              </button>
              <button
                type="button"
                onClick={onOpenSignUp}
                className="font-outfit"
                style={{
                  height: 46,
                  borderRadius: 12,
                  background: '#080808',
                  border: '1px solid #222222',
                  color: '#FFFFFF',
                  fontSize: 14,
                  fontWeight: 700,
                }}
              >
                Criar Conta
              </button>
            </div>
          </div>

          <RatingSectionCard auth={auth} onGuestBlocked={onGuestRatingBlocked} />
        </>
      )}
    </div>
  );
};
