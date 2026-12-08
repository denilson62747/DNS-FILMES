import React, { useState } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  ChevronRight,
  Clock,
  Globe,
  Heart,
  Link2,
  Maximize2,
  Monitor,
  PictureInPicture2,
  RotateCw,
  Shield,
  ShieldOff,
  Smartphone,
  Trash2,
  UserCircle,
  X,
} from 'lucide-react';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';
import type { BrowserViewModel } from '../../viewmodel/useBrowserViewModel';
import { RatingSectionCard } from '../auth/RatingSectionCard';
import { formatCompactDuration } from '../../tracking/playbackTracker';

interface ShieldSettingsSheetProps {
  viewModel: BrowserViewModel;
  auth: AuthAndRatingsController;
  onDismiss: () => void;
  onOpenBookmarks: () => void;
  onOpenHistory: () => void;
  onOpenAccount: () => void;
  onGuestRatingBlocked: () => void;
}

const QuickActionTile: React.FC<{
  icon: React.ReactNode;
  label: string;
  enabled: boolean;
  accentColor?: string;
  onClick: () => void;
}> = ({ icon, label, enabled, onClick }) => (
  <button
    type="button"
    disabled={!enabled}
    onClick={onClick}
    className="quick-action-tile"
    style={{
      opacity: enabled ? 1 : 0.4,
    }}
  >
    {icon}
    <span
      style={{
        fontSize: 11,
        fontWeight: 600,
        color: enabled ? '#FFFFFF' : 'rgba(179, 179, 179, 0.5)',
        whiteSpace: 'nowrap',
        overflow: 'hidden',
        textOverflow: 'ellipsis',
        maxWidth: '100%',
      }}
    >
      {label}
    </span>
  </button>
);

const SettingToggleRow: React.FC<{
  icon: React.ReactNode;
  title: string;
  subtitle: string;
  checked: boolean;
  enabled?: boolean;
  onChange: (checked: boolean) => void;
}> = ({ icon, title, subtitle, checked, enabled = true, onChange }) => (
  <div className="toggle-row">
    <div style={{ width: 26, display: 'flex', justifyContent: 'center', flexShrink: 0 }}>
      {icon}
    </div>
    <div style={{ flex: 1, minWidth: 0 }}>
      <div
        className="font-outfit"
        style={{
          fontSize: 14,
          fontWeight: 500,
          color: enabled ? '#FFFFFF' : '#B3B3B3',
        }}
      >
        {title}
      </div>
      <div style={{ fontSize: 11, color: '#B3B3B3', lineHeight: 1.35, marginTop: 2 }}>
        {subtitle}
      </div>
    </div>
    <label className="ios-switch">
      <input
        type="checkbox"
        checked={checked}
        disabled={!enabled}
        onChange={(e) => onChange(e.target.checked)}
      />
      <span className="ios-switch-slider" />
    </label>
  </div>
);

export const ShieldSettingsSheet: React.FC<ShieldSettingsSheetProps> = ({
  viewModel,
  auth,
  onDismiss,
  onOpenBookmarks,
  onOpenHistory,
  onOpenAccount,
  onGuestRatingBlocked,
}) => {
  const [urlInput, setUrlInput] = useState(viewModel.currentURL);

  const handleNavigateURL = (e: React.FormEvent) => {
    e.preventDefault();
    if (!urlInput.trim()) return;
    viewModel.loadURL(urlInput);
    onDismiss();
  };

  return (
    <div className="sheet-inner">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
        <div
          style={{
            width: 44,
            height: 44,
            borderRadius: 12,
            background: 'linear-gradient(135deg, #E50914, #2B070A)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            flexShrink: 0,
          }}
        >
          <Shield size={20} color="#FFFFFF" strokeWidth={2.2} />
        </div>

        <div style={{ flex: 1, minWidth: 0 }}>
          <div className="font-outfit" style={{ fontSize: 17, fontWeight: 600, color: '#FFFFFF' }}>
            Menu &amp; Controles
          </div>
          <div
            style={{
              fontSize: 12,
              color: '#B3B3B3',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {viewModel.pageTitle}
          </div>
        </div>

        <button
          type="button"
          className="circle-close-btn"
          onClick={onDismiss}
          aria-label="Fechar Menu e Controles"
        >
          <X size={15} strokeWidth={2.5} />
        </button>
      </div>

      {/* Quick Navigation Actions */}
      <div className="quick-actions-grid">
        <QuickActionTile
          icon={<ArrowLeft size={18} color="#FFFFFF" />}
          label="Voltar"
          enabled={viewModel.canGoBack}
          onClick={() => {
            viewModel.goBack();
            onDismiss();
          }}
        />
        <QuickActionTile
          icon={<ArrowRight size={18} color="#FFFFFF" />}
          label="Avançar"
          enabled={viewModel.canGoForward}
          onClick={() => {
            viewModel.goForward();
            onDismiss();
          }}
        />
        <QuickActionTile
          icon={viewModel.isLoading ? <X size={18} color="#FFFFFF" /> : <RotateCw size={18} color="#FFFFFF" />}
          label={viewModel.isLoading ? 'Parar' : 'Recarregar'}
          enabled
          onClick={() => {
            viewModel.reloadOrStop();
            onDismiss();
          }}
        />
        <QuickActionTile
          icon={
            <Heart
              size={18}
              color={viewModel.isBookmarked ? '#E50914' : '#FFFFFF'}
              fill={viewModel.isBookmarked ? '#E50914' : 'none'}
            />
          }
          label={viewModel.isBookmarked ? 'Favoritado' : 'Favoritar'}
          enabled
          onClick={() => viewModel.toggleBookmark()}
        />
      </div>

      {/* Direct URL Navigation inside browser */}
      <form
        onSubmit={handleNavigateURL}
        className="sheet-card"
        style={{ display: 'flex', flexDirection: 'column', gap: 8 }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 11, fontWeight: 600, color: '#B3B3B3' }}>
          <Globe size={13} color="#FF3B45" />
          <span>Navegar no Browser DENFLIX</span>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <input
            type="url"
            value={urlInput}
            onChange={(e) => setUrlInput(e.target.value)}
            placeholder="https://www.pobreflixtv.now/..."
            className="web-url-input"
          />
          <button
            type="submit"
            className="font-outfit"
            style={{
              height: 36,
              padding: '0 14px',
              borderRadius: 10,
              background: '#E50914',
              color: '#FFFFFF',
              fontSize: 12,
              fontWeight: 700,
              flexShrink: 0,
            }}
          >
            Abrir
          </button>
        </div>
      </form>

      {/* Minha Conta */}
      <button
        type="button"
        onClick={onOpenAccount}
        className="sheet-card"
        style={{ display: 'flex', alignItems: 'center', gap: 12, textAlign: 'left' }}
      >
        <div style={{ width: 28, display: 'flex', justifyContent: 'center', flexShrink: 0 }}>
          <UserCircle
            size={22}
            color={auth.isAuthenticated ? '#22C55E' : '#E50914'}
          />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF' }}>
            Minha Conta
          </div>
          <div
            style={{
              fontSize: 11,
              color: '#B3B3B3',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {auth.isAuthenticated
              ? auth.currentUserEmail || 'Sessão conectada'
              : 'Modo Visitante • Entrar ou criar conta'}
          </div>
        </div>
        {auth.isAdminAuthorized && (
          <span
            style={{
              fontSize: 10,
              fontWeight: 700,
              color: '#FFB800',
              background: '#080808',
              padding: '3px 8px',
              borderRadius: 999,
            }}
          >
            ADMIN
          </span>
        )}
        <ChevronRight size={14} color="#B3B3B3" />
      </button>

      <RatingSectionCard auth={auth} onGuestBlocked={onGuestRatingBlocked} />

      {/* Instagram Oficial */}
      <button
        type="button"
        onClick={() => {
          onDismiss();
          viewModel.openInstagramProfile();
        }}
        className="sheet-card"
        style={{ display: 'flex', alignItems: 'center', gap: 12, textAlign: 'left' }}
      >
        <img
          src="/assets/instagram-logo.png"
          alt=""
          style={{ width: 36, height: 36, borderRadius: 999, objectFit: 'cover', flexShrink: 0 }}
        />
        <div style={{ flex: 1 }}>
          <div className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF' }}>
            Instagram Oficial
          </div>
          <div style={{ fontSize: 12, color: '#B3B3B3' }}>@denilson_13sp</div>
        </div>
        <ChevronRight size={14} color="#B3B3B3" />
      </button>

      {/* Minha Lista */}
      <button
        type="button"
        onClick={onOpenBookmarks}
        className="sheet-card"
        style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '14px', textAlign: 'left' }}
      >
        <div style={{ width: 24, display: 'flex', justifyContent: 'center', flexShrink: 0 }}>
          <Heart size={18} color="#E50914" fill="#E50914" />
        </div>
        <span className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF', flex: 1 }}>
          Minha Lista
        </span>
        <span style={{ fontSize: 13, fontWeight: 600, color: '#B3B3B3' }}>
          {viewModel.bookmarks.length}
        </span>
        <ChevronRight size={14} color="#B3B3B3" />
      </button>

      {/* Histórico & Estatísticas Reais */}
      <button
        type="button"
        onClick={onOpenHistory}
        className="sheet-card"
        style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '14px', textAlign: 'left' }}
      >
        <div style={{ width: 24, display: 'flex', justifyContent: 'center', flexShrink: 0 }}>
          <Clock size={18} color="#E50914" />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div className="font-outfit" style={{ fontSize: 14, fontWeight: 600, color: '#FFFFFF' }}>
            Histórico &amp; Estatísticas Reais
          </div>
          <div
            style={{
              fontSize: 11,
              color: '#B3B3B3',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {viewModel.activeUserDisplayName} • {viewModel.moviesWatched} filmes •{' '}
            {viewModel.seriesWatched} séries • {formatCompactDuration(viewModel.totalWatchedSeconds)}
          </div>
        </div>
        <ChevronRight size={14} color="#B3B3B3" />
      </button>

      {/* Ad-block Stats */}
      <div className="stat-cards-row">
        <div className="stat-card">
          <span className="font-outfit" style={{ fontSize: 22, fontWeight: 700, color: '#FFB800' }}>
            {viewModel.sessionBlockedCount}
          </span>
          <span style={{ fontSize: 11, color: '#B3B3B3' }}>Nesta sessão</span>
        </div>
        <div className="stat-card">
          <span className="font-outfit" style={{ fontSize: 22, fontWeight: 700, color: '#22C55E' }}>
            {viewModel.totalBlockedCount}
          </span>
          <span style={{ fontSize: 11, color: '#B3B3B3' }}>Total bloqueado</span>
        </div>
      </div>

      {/* Toggles Container */}
      <div className="toggles-group">
        <SettingToggleRow
          icon={<PictureInPicture2 size={18} color={viewModel.isDevicePiPSupported && viewModel.pictureInPictureEnabled ? '#FF3B45' : '#B3B3B3'} />}
          title="Picture in Picture (PiP)"
          subtitle={
            viewModel.isDevicePiPSupported
              ? 'Suportado pelo navegador quando o player expõe vídeo HTML5 direto'
              : 'Não suportado neste navegador'
          }
          checked={viewModel.isDevicePiPSupported && viewModel.pictureInPictureEnabled}
          enabled={viewModel.isDevicePiPSupported}
          onChange={viewModel.setPictureInPictureEnabled}
        />

        <div className="toggle-divider" />

        <SettingToggleRow
          icon={<ShieldOff size={18} color={viewModel.adBlockEnabled ? '#FF3B45' : '#B3B3B3'} />}
          title="Bloqueador de anúncios e pop-ups"
          subtitle="Aplica sandbox e bloqueio de pop-ups em embeds permitidos pelo navegador"
          checked={viewModel.adBlockEnabled}
          onChange={viewModel.setAdBlockEnabled}
        />

        <div className="toggle-divider" />

        <SettingToggleRow
          icon={<Link2 size={18} color={viewModel.adBlockEnabled && viewModel.strictRedirectBlock ? '#FF3B45' : '#B3B3B3'} />}
          title="Bloqueio rigoroso de redirecionamentos"
          subtitle="Restringe abertura automática de novas janelas a partir do iframe"
          checked={viewModel.strictRedirectBlock}
          enabled={viewModel.adBlockEnabled}
          onChange={viewModel.setStrictRedirectBlock}
        />

        <div className="toggle-divider" />

        <SettingToggleRow
          icon={<Smartphone size={18} color={viewModel.mobileOptimizationEnabled ? '#FF3B45' : '#B3B3B3'} />}
          title="Otimização para celular"
          subtitle="Ajusta viewport, grades, player responsivo e remove rolagem lateral"
          checked={viewModel.mobileOptimizationEnabled}
          onChange={viewModel.setMobileOptimizationEnabled}
        />

        <div className="toggle-divider" />

        <SettingToggleRow
          icon={<Monitor size={18} color={viewModel.desktopModeEnabled ? '#FF3B45' : '#B3B3B3'} />}
          title="Modo computador"
          subtitle="Expande a área de visualização em telas largas"
          checked={viewModel.desktopModeEnabled}
          onChange={viewModel.setDesktopModeEnabled}
        />

        <div className="toggle-divider" />

        <SettingToggleRow
          icon={<Maximize2 size={18} color={viewModel.focusModeEnabled ? '#FF3B45' : '#B3B3B3'} />}
          title="Modo foco (ocultar barras)"
          subtitle="Esconde controles do navegador para tela máxima"
          checked={viewModel.focusModeEnabled}
          onChange={(val) => {
            viewModel.setFocusModeEnabled(val);
            if (val) onDismiss();
          }}
        />
      </div>

      {/* Clear Cache Button */}
      <button
        type="button"
        onClick={() => {
          viewModel.clearCache();
          onDismiss();
        }}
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
        <span>Limpar cache do navegador</span>
      </button>
    </div>
  );
};
