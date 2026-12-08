import React, { useEffect, useState } from 'react';
import { PlayCircle, UserCheck, UserPlus } from 'lucide-react';

interface InitialAccessViewProps {
  onSignInTap: () => void;
  onCreateAccountTap: () => void;
  onContinueWithoutLoginTap: () => void;
}

export const InitialAccessView: React.FC<InitialAccessViewProps> = ({
  onSignInTap,
  onCreateAccountTap,
  onContinueWithoutLoginTap,
}) => {
  const [appeared, setAppeared] = useState(false);

  useEffect(() => {
    const id = window.requestAnimationFrame(() => setAppeared(true));
    return () => window.cancelAnimationFrame(id);
  }, []);

  return (
    <div className="auth-fullscreen">
      <div className="initial-access-glow" />
      <div className="initial-access-scroll">
        <div
          className="initial-access-content"
          style={{
            opacity: appeared ? 1 : 0,
            transform: appeared ? 'scale(1) translateY(0)' : 'scale(0.95) translateY(10px)',
          }}
        >
          <div className="initial-access-hero">
            <img
              src="/assets/denflix-logo.png"
              alt="Logo DENFLIX"
              className="initial-access-logo"
            />
            <h1 className="initial-access-title">DENFLIX</h1>
            <p className="initial-access-tagline">
              {'O seu cinema, onde você estiver!\nFilmes, séries e entretenimento na palma da sua mão'}
            </p>
          </div>

          <div className="initial-access-actions">
            <button
              type="button"
              className="btn-access-primary"
              onClick={onSignInTap}
            >
              <UserCheck size={18} strokeWidth={2.2} />
              <span>ENTRAR NA MINHA CONTA</span>
            </button>

            <button
              type="button"
              className="btn-access-secondary"
              onClick={onCreateAccountTap}
            >
              <UserPlus size={18} strokeWidth={2.2} />
              <span>CRIAR UMA CONTA</span>
            </button>

            <button
              type="button"
              className="btn-access-guest"
              onClick={onContinueWithoutLoginTap}
            >
              <PlayCircle size={18} strokeWidth={2} />
              <span>CONTINUAR SEM LOGIN</span>
            </button>
          </div>

          <p className="initial-access-footnote">
            Navegue e assista livremente como visitante, ou entre com sua conta gratuita para avaliar o DENFLIX.
          </p>
        </div>
      </div>
    </div>
  );
};
