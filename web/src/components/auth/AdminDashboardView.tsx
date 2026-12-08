import React, { useEffect } from 'react';
import { Lock, RotateCw, ShieldCheck, X } from 'lucide-react';
import { getRatingMeta } from '../../auth/authModels';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';

interface AdminDashboardViewProps {
  auth: AuthAndRatingsController;
  onDismiss: () => void;
}

const dateFormatter = new Intl.DateTimeFormat('pt-BR', {
  dateStyle: 'short',
  timeStyle: 'short',
});

const AdminMetricTile: React.FC<{ value: string; label: string; accent: string }> = ({
  value,
  label,
  accent,
}) => (
  <div className="sheet-card-lg" style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
    <span className="font-outfit" style={{ fontSize: 24, fontWeight: 700, color: accent }}>
      {value}
    </span>
    <span style={{ fontSize: 11, fontWeight: 500, color: '#B3B3B3' }}>{label}</span>
  </div>
);

export const AdminDashboardView: React.FC<AdminDashboardViewProps> = ({ auth, onDismiss }) => {
  useEffect(() => {
    void auth.refreshAdminAuthorization();
  }, [auth.refreshAdminAuthorization]);

  const stats = auth.adminStats;
  const clampedPct = Math.min(Math.max(stats.approvalPercentage, 0), 100);

  return (
    <div className="sheet-inner">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <ShieldCheck size={22} color="#FFB800" style={{ flexShrink: 0 }} />
        <div style={{ flex: 1 }}>
          <div className="font-outfit" style={{ fontSize: 18, fontWeight: 700, color: '#FFFFFF' }}>
            Painel Administrativo
          </div>
          <div style={{ fontSize: 11, color: '#22C55E' }}>
            Autorização verificada no servidor
          </div>
        </div>

        {auth.isAdminAuthorized && (
          <button
            type="button"
            className="circle-close-btn"
            onClick={() => void auth.fetchAdminDashboardData()}
            disabled={auth.isLoadingAdmin}
            aria-label="Atualizar estatísticas"
          >
            <RotateCw size={14} className={auth.isLoadingAdmin ? 'denflix-spin-icon' : ''} />
          </button>
        )}

        <button
          type="button"
          className="circle-close-btn"
          onClick={onDismiss}
          aria-label="Fechar Painel Administrativo"
        >
          <X size={15} strokeWidth={2.5} />
        </button>
      </div>

      {!auth.isAdminAuthorized ? (
        <div
          className="sheet-card-lg"
          style={{
            padding: 24,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            gap: 12,
            textAlign: 'center',
          }}
        >
          <Lock size={36} color="#FF3B45" />
          <div className="font-outfit" style={{ fontSize: 17, fontWeight: 700, color: '#FFFFFF' }}>
            Acesso restrito
          </div>
          <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.45 }}>
            {auth.adminErrorMessage ||
              'Somente contas autorizadas no servidor Supabase (tabela admin_users ou role admin) podem visualizar estas estatísticas.'}
          </p>
        </div>
      ) : (
        <>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <AdminMetricTile
              value={`${stats.totalUsersCount}`}
              label="Contas cadastradas"
              accent="#FFFFFF"
            />
            <AdminMetricTile
              value={`${stats.totalRatingsCount}`}
              label="Avaliações"
              accent="#FFB800"
            />
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <AdminMetricTile
              value={`${stats.likesCount}`}
              label="👍 Gostaram"
              accent="#22C55E"
            />
            <AdminMetricTile
              value={`${stats.dislikesCount}`}
              label="👎 Não gostaram"
              accent="#FF3B45"
            />
          </div>

          {/* Approval Percentage Bar */}
          <div
            className="sheet-card-lg"
            style={{ display: 'flex', flexDirection: 'column', gap: 8 }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <span style={{ fontSize: 12, fontWeight: 600, color: '#B3B3B3' }}>
                Percentual de aprovação
              </span>
              <span className="font-outfit" style={{ fontSize: 18, fontWeight: 700, color: '#22C55E' }}>
                {stats.approvalPercentage.toFixed(1)}%
              </span>
            </div>

            <div
              style={{
                width: '100%',
                height: 10,
                borderRadius: 6,
                background: '#080808',
                overflow: 'hidden',
              }}
            >
              <div
                style={{
                  width: `${clampedPct}%`,
                  height: '100%',
                  borderRadius: 6,
                  background: '#22C55E',
                  transition: 'width 0.3s ease-in-out',
                }}
              />
            </div>
          </div>

          {/* History Header */}
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <span style={{ fontSize: 13, fontWeight: 600, color: '#B3B3B3' }}>
              Histórico das avaliações
            </span>
            {auth.isLoadingAdmin && <span className="denflix-spinner" style={{ width: 16, height: 16 }} />}
          </div>

          {stats.recentRatings.length === 0 ? (
            <div
              className="sheet-card-lg"
              style={{ padding: 20, textAlign: 'center', fontSize: 12, color: '#B3B3B3' }}
            >
              Nenhuma avaliação registrada ainda.
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              {stats.recentRatings.map((item) => {
                const meta = getRatingMeta(item.type);
                return (
                  <div
                    key={item.id}
                    className="sheet-card"
                    style={{ display: 'flex', alignItems: 'center', gap: 12 }}
                  >
                    <span style={{ fontSize: 20 }}>{meta.emoji}</span>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div
                        className="font-outfit"
                        style={{
                          fontSize: 13,
                          fontWeight: 600,
                          color: '#FFFFFF',
                          whiteSpace: 'nowrap',
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                        }}
                      >
                        {item.userEmail}
                      </div>
                      <div style={{ fontSize: 11, color: '#B3B3B3' }}>
                        Atualizado em {dateFormatter.format(item.updatedAt)}
                      </div>
                    </div>
                    <span
                      style={{
                        fontSize: 11,
                        fontWeight: 700,
                        color: item.type === 'like' ? '#22C55E' : '#FF3B45',
                        padding: '5px 10px',
                        borderRadius: 999,
                        background: '#080808',
                        whiteSpace: 'nowrap',
                      }}
                    >
                      {meta.title}
                    </span>
                  </div>
                );
              })}
            </div>
          )}
        </>
      )}
    </div>
  );
};
