import React, { useMemo, useState } from 'react';
import { CheckCircle2, Clock, Film, Info, Trash2, Tv, User, X } from 'lucide-react';
import {
  formatClockSeconds,
  formatCompactDuration,
  type LivePlaybackStatus,
  type WatchSession,
} from '../../tracking/playbackTracker';
import type { BrowserViewModel } from '../../viewmodel/useBrowserViewModel';

interface PlaybackHistorySheetProps {
  viewModel: BrowserViewModel;
  onDismiss: () => void;
}

function liveStatusLabel(live: LivePlaybackStatus): string {
  switch (live.observability) {
    case 'externalRestricted':
      return 'Player externo restrito (sem leitura HTML5 confirmada)';
    case 'verifiedHTML5':
      if (live.isPlaying) {
        const durStr = live.durationSeconds > 0 ? formatClockSeconds(live.durationSeconds) : '--:--';
        return `Reproduzindo ao vivo (${formatClockSeconds(live.currentTimeSeconds)} / ${durStr})`;
      }
      if (live.isBuffering) {
        return 'Buffering (tempo não contabilizado)';
      }
      return 'Pausado / Aguardando reprodução';
    default:
      return 'Aguardando reprodução real';
  }
}

function liveStatusColor(live: LivePlaybackStatus): string {
  switch (live.observability) {
    case 'externalRestricted':
      return '#FFB800';
    case 'verifiedHTML5':
      return live.isPlaying ? '#22C55E' : '#B3B3B3';
    default:
      return '#B3B3B3';
  }
}

function sessionDetailText(sess: WatchSession): string {
  const parts = [`Reprodução: ${formatCompactDuration(sess.playbackSeconds)}`];
  if (sess.pausedSeconds > 0) parts.push(`Pausa: ${formatCompactDuration(sess.pausedSeconds)}`);
  if (sess.bufferingSeconds > 0) parts.push(`Buffer: ${formatCompactDuration(sess.bufferingSeconds)}`);
  if (sess.serverLabel) parts.push(sess.serverLabel);
  return parts.join(' • ');
}

export const PlaybackHistorySheet: React.FC<PlaybackHistorySheetProps> = ({
  viewModel,
  onDismiss,
}) => {
  const [newProfileName, setNewProfileName] = useState('');

  const sortedProgress = useMemo(() => {
    return Object.values(viewModel.playbackState.progressByContent).sort(
      (a, b) => b.lastUpdatedAtMillis - a.lastUpdatedAtMillis
    );
  }, [viewModel.playbackState.progressByContent]);

  const live = viewModel.livePlayback;

  const handleCreateProfile = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = newProfileName.trim();
    if (!trimmed) return;
    viewModel.createUserProfile(trimmed);
    setNewProfileName('');
  };

  return (
    <div className="sheet-inner">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <Clock size={19} color="#E50914" />
        <h2 className="font-outfit" style={{ margin: 0, fontSize: 18, fontWeight: 600, color: '#FFFFFF', flex: 1 }}>
          Histórico &amp; Estatísticas Reais
        </h2>
        <button
          type="button"
          className="circle-close-btn"
          onClick={onDismiss}
          aria-label="Fechar Histórico"
        >
          <X size={15} strokeWidth={2.5} />
        </button>
      </div>

      {/* Real Counters Summary */}
      <div className="stat-cards-row-3">
        <div className="stat-card">
          <span className="font-outfit" style={{ fontSize: 20, fontWeight: 700, color: '#FFFFFF' }}>
            {viewModel.moviesWatched}
          </span>
          <span style={{ fontSize: 11, color: '#B3B3B3' }}>Filmes completos</span>
        </div>
        <div className="stat-card">
          <span className="font-outfit" style={{ fontSize: 20, fontWeight: 700, color: '#FFFFFF' }}>
            {viewModel.seriesWatched}
          </span>
          <span style={{ fontSize: 11, color: '#B3B3B3' }}>Séries completas</span>
        </div>
        <div className="stat-card">
          <span className="font-outfit" style={{ fontSize: 20, fontWeight: 700, color: '#E50914' }}>
            {formatCompactDuration(viewModel.totalWatchedSeconds)}
          </span>
          <span style={{ fontSize: 11, color: '#B3B3B3' }}>Tempo real</span>
        </div>
      </div>

      {/* Live Player Observability Card */}
      {(live.contentId || live.observability !== 'none') && (
        <div
          className="sheet-card"
          style={{ display: 'flex', flexDirection: 'column', gap: 6 }}
        >
          <span style={{ fontSize: 11, fontWeight: 600, color: '#B3B3B3' }}>
            Status do player atual
          </span>
          {live.title && (
            <span className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF' }}>
              {live.title}
            </span>
          )}
          <span style={{ fontSize: 12, fontWeight: 500, color: liveStatusColor(live) }}>
            {liveStatusLabel(live)}
          </span>
          {live.serverLabel && (
            <span style={{ fontSize: 11, color: '#B3B3B3' }}>
              Servidor: {live.serverLabel}
            </span>
          )}
          {live.limitationReason && (
            <span style={{ fontSize: 11, color: '#FFB800', lineHeight: 1.4 }}>
              {live.limitationReason}
            </span>
          )}
        </div>
      )}

      {/* Per-User Profile Selector & Creation */}
      <div
        className="sheet-card"
        style={{ display: 'flex', flexDirection: 'column', gap: 10 }}
      >
        <span style={{ fontSize: 11, fontWeight: 600, color: '#B3B3B3' }}>
          Perfil ativo
        </span>

        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', paddingBottom: 2 }}>
          {viewModel.profiles.map((profile) => {
            const isSelected = profile.userId === viewModel.activeUserId;
            return (
              <button
                key={profile.userId}
                type="button"
                onClick={() => viewModel.switchUserProfile(profile.userId)}
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 6,
                  padding: '7px 12px',
                  borderRadius: 999,
                  background: isSelected ? '#E50914' : '#080808',
                  border: `1px solid ${isSelected ? '#E50914' : '#222222'}`,
                  color: '#FFFFFF',
                  fontSize: 12,
                  fontWeight: 600,
                  whiteSpace: 'nowrap',
                }}
              >
                <User size={12} />
                <span>{profile.displayName}</span>
              </button>
            );
          })}
        </div>

        <form onSubmit={handleCreateProfile} style={{ display: 'flex', gap: 8 }}>
          <input
            type="text"
            value={newProfileName}
            onChange={(e) => setNewProfileName(e.target.value)}
            placeholder="Nome do novo perfil…"
            className="web-url-input"
            style={{ height: 44 }}
          />
          <button
            type="submit"
            disabled={!newProfileName.trim()}
            style={{
              height: 44,
              padding: '0 16px',
              borderRadius: 10,
              background: '#E50914',
              color: '#FFFFFF',
              fontSize: 12,
              fontWeight: 700,
              opacity: newProfileName.trim() ? 1 : 0.5,
            }}
          >
            Criar
          </button>
        </form>

        <div style={{ display: 'flex', alignItems: 'flex-start', gap: 8 }}>
          <Info size={14} color="#B3B3B3" style={{ flexShrink: 0, marginTop: 1 }} />
          <span style={{ fontSize: 11, color: '#B3B3B3', lineHeight: 1.4 }}>
            Armazenamento local neste navegador. Sincronização entre dispositivos exige backend e autenticação.
          </span>
        </div>
      </div>

      {/* Empty vs Real History Items */}
      {sortedProgress.length === 0 && viewModel.playbackState.sessions.length === 0 ? (
        <div
          className="sheet-card-lg"
          style={{
            padding: 24,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            gap: 8,
            textAlign: 'center',
          }}
        >
          <div className="font-outfit" style={{ fontSize: 15, fontWeight: 700, color: '#FFFFFF' }}>
            Ainda sem histórico
          </div>
          <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.45 }}>
            Nenhum filme ou episódio com reprodução real confirmada foi registrado neste perfil.
          </p>
        </div>
      ) : (
        <>
          {sortedProgress.length > 0 && (
            <>
              <span style={{ fontSize: 12, fontWeight: 600, color: '#B3B3B3' }}>
                Filmes e episódios
              </span>
              {sortedProgress.map((item) => {
                const pct = item.durationSeconds > 0
                  ? Math.min(Math.max(Math.round((item.watchedSeconds / item.durationSeconds) * 100), 0), 100)
                  : 0;
                const durText =
                  item.durationSeconds > 0
                    ? ` / ${formatCompactDuration(item.durationSeconds)} (${pct}%)`
                    : ' (duração desconhecida)';
                return (
                  <div
                    key={item.contentId}
                    className="sheet-card"
                    style={{ display: 'flex', flexDirection: 'column', gap: 6 }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      {item.type === 'episode' ? (
                        <Tv size={15} color="#E50914" />
                      ) : (
                        <Film size={15} color="#E50914" />
                      )}
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div
                          className="font-outfit"
                          style={{
                            fontSize: 14,
                            fontWeight: 600,
                            color: '#FFFFFF',
                            whiteSpace: 'nowrap',
                            overflow: 'hidden',
                            textOverflow: 'ellipsis',
                          }}
                        >
                          {item.title}
                        </div>
                        {item.type === 'episode' && item.seasonNumber && item.episodeNumber && (
                          <div style={{ fontSize: 11, color: '#B3B3B3' }}>
                            {item.seriesTitle || 'Série'} • Temporada {item.seasonNumber} Episódio {item.episodeNumber}
                          </div>
                        )}
                      </div>
                      {item.isCompleted && <CheckCircle2 size={16} color="#22C55E" />}
                    </div>

                    <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11 }}>
                      <span style={{ color: item.isCompleted ? '#22C55E' : '#B3B3B3' }}>
                        Assistido: {formatCompactDuration(item.watchedSeconds)}
                        {durText}
                      </span>
                      {item.lastServer && <span style={{ color: '#B3B3B3' }}>{item.lastServer}</span>}
                    </div>
                  </div>
                );
              })}
            </>
          )}

          {viewModel.playbackState.sessions.length > 0 && (
            <>
              <span style={{ fontSize: 12, fontWeight: 600, color: '#B3B3B3' }}>
                Sessões registradas
              </span>
              {viewModel.playbackState.sessions.slice(0, 20).map((sess) => (
                <div
                  key={sess.sessionId}
                  className="sheet-card"
                  style={{ display: 'flex', flexDirection: 'column', gap: 4 }}
                >
                  <div className="font-outfit" style={{ fontSize: 13, fontWeight: 600, color: '#FFFFFF' }}>
                    {sess.title}
                  </div>
                  <div style={{ fontSize: 11, color: '#B3B3B3' }}>{sessionDetailText(sess)}</div>
                </div>
              ))}
            </>
          )}

          <button
            type="button"
            onClick={() => viewModel.clearCurrentUserHistory()}
            className="sheet-card"
            style={{
              height: 48,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 8,
              fontSize: 13,
              fontWeight: 600,
              color: '#FFFFFF',
              borderRadius: 12,
            }}
          >
            <Trash2 size={15} />
            <span>Limpar histórico do perfil</span>
          </button>
        </>
      )}
    </div>
  );
};
