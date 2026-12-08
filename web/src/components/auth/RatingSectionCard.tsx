import React from 'react';
import { ThumbsUp } from 'lucide-react';
import { getRatingMeta, RATING_CHOICES } from '../../auth/authModels';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';

interface RatingSectionCardProps {
  auth: AuthAndRatingsController;
  onGuestBlocked: () => void;
}

export const RatingSectionCard: React.FC<RatingSectionCardProps> = ({ auth, onGuestBlocked }) => {
  const myRatingLabel = auth.myRating ? getRatingMeta(auth.myRating.type).displayLabel : null;

  return (
    <div
      className="sheet-card-lg"
      style={{ display: 'flex', flexDirection: 'column', gap: 12 }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
        <ThumbsUp size={16} color="#E50914" />
        <span className="font-outfit" style={{ fontSize: 15, fontWeight: 600 }}>
          Avaliar o DENFLIX
        </span>
        <div style={{ flex: 1 }} />
        {auth.isSavingRating && <span className="denflix-spinner" style={{ width: 16, height: 16 }} />}
      </div>

      <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.4 }}>
        {auth.isAuthenticated
          ? myRatingLabel
            ? `Sua avaliação atual: ${myRatingLabel} • Toque para alterar`
            : 'Toque abaixo para registrar sua avaliação (1 avaliação ativa por conta).'
          : 'Modo visitante: entre ou crie uma conta gratuita para avaliar o aplicativo.'}
      </p>

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
        {RATING_CHOICES.map((choice) => {
          const isSelected = auth.isAuthenticated && auth.myRating?.type === choice.value;
          const bg = isSelected
            ? choice.value === 'like'
              ? 'rgba(34, 197, 94, 0.28)'
              : 'rgba(229, 9, 20, 0.32)'
            : '#080808';
          const border = isSelected
            ? choice.value === 'like'
              ? '1.5px solid #22C55E'
              : '1.5px solid #E50914'
            : '1px solid #222222';

          return (
            <button
              key={choice.value}
              type="button"
              disabled={auth.isSavingRating}
              onClick={() => {
                if (!auth.isAuthenticated) {
                  onGuestBlocked();
                } else {
                  void auth.submitRating(choice.value);
                }
              }}
              style={{
                height: 48,
                borderRadius: 12,
                background: bg,
                border,
                color: '#FFFFFF',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: 8,
                transform: isSelected ? 'scale(1.01)' : 'scale(1)',
                transition: 'transform 0.18s ease, background-color 0.18s ease',
              }}
            >
              <span style={{ fontSize: 17 }}>{choice.emoji}</span>
              <span className="font-outfit" style={{ fontSize: 14, fontWeight: 700 }}>
                {choice.title}
              </span>
            </button>
          );
        })}
      </div>

      {auth.ratingFeedbackMessage && (
        <span
          style={{
            fontSize: 11,
            fontWeight: 500,
            color:
              auth.ratingFeedbackMessage.startsWith('Não foi possível') ||
              auth.ratingFeedbackMessage.startsWith('Supabase')
                ? '#FF3B45'
                : '#22C55E',
          }}
        >
          {auth.ratingFeedbackMessage}
        </span>
      )}
    </div>
  );
};
