import React, { useState } from 'react';
import { CheckCircle2, ChevronDown, ChevronUp, Copy, Heart } from 'lucide-react';
import { DENFLIX_CONSTANTS } from '../../config/cinemaConstants';

interface InstagramFollowOverlayProps {
  onFollowClick: () => void;
  onContinueClick: () => void;
}

export const InstagramFollowOverlay: React.FC<InstagramFollowOverlayProps> = ({
  onFollowClick,
  onContinueClick,
}) => {
  const [showPixDetails, setShowPixDetails] = useState(false);
  const [pixCopied, setPixCopied] = useState(false);

  const handleCopyPix = async () => {
    try {
      await navigator.clipboard.writeText(DENFLIX_CONSTANTS.pixDonationKey);
    } catch {
      const textarea = document.createElement('textarea');
      textarea.value = DENFLIX_CONSTANTS.pixDonationKey;
      textarea.style.position = 'fixed';
      textarea.style.opacity = '0';
      document.body.appendChild(textarea);
      textarea.select();
      try {
        document.execCommand('copy');
      } finally {
        document.body.removeChild(textarea);
      }
    }
    setPixCopied(true);
    window.setTimeout(() => setPixCopied(false), 2500);
  };

  return (
    <div className="instagram-overlay-backdrop" role="dialog" aria-modal="true" aria-label="Instagram oficial DENFLIX">
      <div className="instagram-overlay-card">
        <img
          src="/assets/instagram-logo.png"
          alt="Instagram oficial DENFLIX"
          className="instagram-avatar-logo"
        />

        <span
          style={{
            fontSize: 10,
            fontWeight: 600,
            letterSpacing: 1.2,
            color: '#FF3B45',
          }}
        >
          INSTAGRAM OFICIAL
        </span>

        <h2
          className="font-outfit"
          style={{ margin: 0, fontSize: 20, fontWeight: 700, color: '#FFFFFF' }}
        >
          Siga @denilson_13sp no Instagram
        </h2>

        <p style={{ margin: 0, fontSize: 13, color: '#B3B3B3', lineHeight: 1.45 }}>
          Acompanhe novidades, atualizações e lançamentos do DENFLIX em primeira mão.
        </p>

        <button
          type="button"
          className="btn-instagram-follow"
          onClick={onFollowClick}
        >
          Seguir no Instagram
        </button>

        <button
          type="button"
          className="btn-pix-toggle"
          onClick={() => setShowPixDetails((v) => !v)}
          aria-label="Fazer doação via Pix para manter o aplicativo online"
        >
          <Heart size={15} color="#22C55E" fill="#22C55E" />
          <span>Fazer Doação (Pix)</span>
          {showPixDetails ? (
            <ChevronUp size={13} color="#B3B3B3" />
          ) : (
            <ChevronDown size={13} color="#B3B3B3" />
          )}
        </button>

        {showPixDetails && (
          <div className="pix-details-box">
            <span style={{ fontSize: 12, fontWeight: 500, color: '#B3B3B3' }}>
              As doações ajudam a manter o DENFLIX online.
            </span>

            <div className="pix-key-box">
              <span
                style={{
                  fontSize: 10,
                  fontWeight: 700,
                  letterSpacing: 0.8,
                  color: '#22C55E',
                }}
              >
                CHAVE PIX (ALEATÓRIA)
              </span>
              <span
                className="font-mono"
                style={{
                  fontSize: 12,
                  fontWeight: 600,
                  color: '#FFFFFF',
                  wordBreak: 'break-all',
                  userSelect: 'all',
                }}
              >
                {DENFLIX_CONSTANTS.pixDonationKey}
              </span>
            </div>

            <button
              type="button"
              className="btn-pix-copy"
              style={{
                background: pixCopied ? '#22C55E' : '#E50914',
              }}
              onClick={handleCopyPix}
            >
              {pixCopied ? <CheckCircle2 size={15} /> : <Copy size={15} />}
              <span>{pixCopied ? 'Chave Pix copiada!' : 'Copiar chave Pix'}</span>
            </button>
          </div>
        )}

        <button
          type="button"
          className="btn-enter-denflix"
          onClick={onContinueClick}
        >
          Entrar no DENFLIX
        </button>
      </div>
    </div>
  );
};
