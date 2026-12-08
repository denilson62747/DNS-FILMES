import React, { useEffect, useState } from 'react';
import {
  Bookmark,
  ChevronLeft,
  ChevronRight,
  ExternalLink,
  Film,
  Globe,
  Heart,
  Home,
  Menu,
  Minimize2,
  Shield,
  Tv,
  UserCircle,
  WifiOff,
  X,
} from 'lucide-react';
import type { AuthAndRatingsController } from '../../auth/useAuthAndRatings';
import { formatCompactDuration } from '../../tracking/playbackTracker';
import type { BrowserViewModel } from '../../viewmodel/useBrowserViewModel';
import { AccountSheet } from '../auth/AccountSheet';
import { AdminDashboardView } from '../auth/AdminDashboardView';
import { InitialAccessView } from '../auth/InitialAccessView';
import { LoginView } from '../auth/LoginView';
import { SignUpView } from '../auth/SignUpView';
import { BookmarksSheet } from '../sheets/BookmarksSheet';
import { PlaybackHistorySheet } from '../sheets/PlaybackHistorySheet';
import { ShieldSettingsSheet } from '../sheets/ShieldSettingsSheet';
import { InstagramFollowOverlay } from './InstagramFollowOverlay';

type OnboardingRoute = 'welcome' | 'login' | 'signUp';

function getHostname(url: string): string {
  try {
    return new URL(url).hostname;
  } catch {
    return url;
  }
}

interface BrowserScreenProps {
  viewModel: BrowserViewModel;
  auth: AuthAndRatingsController;
}

export const BrowserScreen: React.FC<BrowserScreenProps> = ({ viewModel, auth }) => {
  const [onboardingRoute, setOnboardingRoute] = useState<OnboardingRoute>('welcome');
  const [showUrlBar, setShowUrlBar] = useState<boolean>(false);
  const [urlDraft, setUrlDraft] = useState<string>(viewModel.currentURL);

  useEffect(() => {
    setUrlDraft(viewModel.currentURL);
  }, [viewModel.currentURL]);

  useEffect(() => {
    if (auth.isAuthenticated) {
      viewModel.markInitialAccessCompleted();
    }
  }, [auth.isAuthenticated, viewModel.markInitialAccessCompleted]);

  if (auth.isCheckingInitialSession) {
    return (
      <div className="denflix-splash">
        <div className="denflix-splash-inner">
          <img src="/assets/denflix-logo.png" alt="DENFLIX" className="denflix-splash-logo" />
          <span className="denflix-spinner" aria-label="Carregando sessão" />
        </div>
      </div>
    );
  }

  if (!auth.isAuthenticated && !viewModel.hasCompletedInitialAccess) {
    if (onboardingRoute === 'login') {
      return (
        <LoginView
          auth={auth}
          onSuccess={() => {
            setOnboardingRoute('welcome');
            viewModel.markInitialAccessCompleted();
          }}
          onSwitchToSignUp={() => setOnboardingRoute('signUp')}
          onClose={() => setOnboardingRoute('welcome')}
        />
      );
    }

    if (onboardingRoute === 'signUp') {
      return (
        <SignUpView
          auth={auth}
          onSuccess={() => {
            setOnboardingRoute('welcome');
            viewModel.markInitialAccessCompleted();
          }}
          onSwitchToLogin={() => setOnboardingRoute('login')}
          onClose={() => setOnboardingRoute('welcome')}
        />
      );
    }

    return (
      <InitialAccessView
        onSignInTap={() => setOnboardingRoute('login')}
        onCreateAccountTap={() => setOnboardingRoute('signUp')}
        onContinueWithoutLoginTap={() => viewModel.enterGuestMode()}
      />
    );
  }

  const isMyListOpen = viewModel.activeSheet === 'bookmarks';

  const handleSubmitUrl = (e: React.FormEvent) => {
    e.preventDefault();
    if (!urlDraft.trim()) return;
    viewModel.loadURL(urlDraft);
    setShowUrlBar(false);
  };

  // No navegador web, sandbox sem allow-popups bloqueia popunders quando AdBlock/RedirectBlock estão ativos
  const iframeSandbox = viewModel.adBlockEnabled
    ? viewModel.strictRedirectBlock
      ? 'allow-scripts allow-same-origin allow-forms allow-presentation'
      : 'allow-scripts allow-same-origin allow-forms allow-presentation allow-popups'
    : undefined;

  return (
    <div className="browser-shell">
      {/* TopCinemaBar */}
      {!viewModel.focusModeEnabled && (
        <header className="top-cinema-bar">
          <div className="top-cinema-row">
            <button
              type="button"
              className="stats-pill-btn"
              onClick={() => viewModel.openSheet('history')}
              aria-label="Abrir histórico e estatísticas reais"
            >
              <span className="stats-pill-item" style={{ color: '#FFFFFF' }}>
                <span style={{ fontSize: 11 }}>🎬</span>
                <span>{viewModel.moviesWatched} filmes</span>
              </span>

              <span className="stats-pill-dot">•</span>

              <span className="stats-pill-item" style={{ color: '#FFFFFF' }}>
                <span style={{ fontSize: 11 }}>📺</span>
                <span>{viewModel.seriesWatched} séries</span>
              </span>

              <span className="stats-pill-dot">•</span>

              <span className="stats-pill-item" style={{ color: '#E50914' }}>
                <span style={{ fontSize: 11 }}>⏱️</span>
                <span>{formatCompactDuration(viewModel.totalWatchedSeconds)}</span>
              </span>
            </button>

            <div className="top-bar-spacer" />

            <button
              type="button"
              className="top-bar-icon-btn"
              onClick={() => viewModel.openSheet('account')}
              aria-label="Minha Conta"
            >
              <UserCircle
                size={23}
                strokeWidth={2}
                color={auth.isAuthenticated ? '#22C55E' : '#FFFFFF'}
              />
            </button>

            <button
              type="button"
              className="top-bar-icon-btn"
              onClick={() => viewModel.openSheet('shield')}
              aria-label="Abrir menu de opções"
            >
              <Menu size={24} strokeWidth={2.1} color="#FFFFFF" />
            </button>
          </div>

          {viewModel.isLoading ? (
            <div className="top-progress-track">
              <div
                className="top-progress-fill"
                style={{ width: `${Math.max(5, Math.min(100, viewModel.progress * 100))}%` }}
              />
            </div>
          ) : (
            <div className="top-hairline" />
          )}
        </header>
      )}

      {/* Central Browser Viewport */}
      <main className="browser-viewport">
        {!viewModel.focusModeEnabled && showUrlBar && (
          <form className="web-url-bar" onSubmit={handleSubmitUrl}>
            <input
              type="url"
              value={urlDraft}
              onChange={(e) => setUrlDraft(e.target.value)}
              placeholder="Digite ou cole a URL do filme ou série..."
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
              }}
            >
              Ir
            </button>
          </form>
        )}

        <div className="browser-desktop-wrapper">
          {viewModel.isKnownFrameBlocked ? (
            <div className="frame-blocked-overlay">
              <div className="frame-blocked-card">
                <img
                  src="/assets/denflix-logo.png"
                  alt="DENFLIX"
                  style={{
                    width: 64,
                    height: 64,
                    borderRadius: 16,
                    objectFit: 'cover',
                    border: '1px solid rgba(229, 9, 20, 0.55)',
                  }}
                />

                <div style={{ fontSize: 10, fontWeight: 700, letterSpacing: 1, color: '#FF3B45' }}>
                  NAVEGADOR WEB DENFLIX
                </div>

                <div className="font-outfit" style={{ fontSize: 18, fontWeight: 700, color: '#FFFFFF' }}>
                  {viewModel.isDetailPage ? viewModel.detailDisplayTitle : 'Abertura Externa Recomendada'}
                </div>

                <p style={{ margin: 0, fontSize: 12, color: '#B3B3B3', lineHeight: 1.45 }}>
                  O servidor externo ({getHostname(viewModel.currentURL)}) envia{' '}
                  <span className="font-mono" style={{ color: '#FFFFFF' }}>X-Frame-Options: SAMEORIGIN</span>{' '}
                  e bloqueia exibição dentro de iframes. Use o botão abaixo para abrir o site completo no navegador ou navegue para uma URL compatível.
                </p>

                <button
                  type="button"
                  onClick={() => viewModel.openExternalTab()}
                  className="font-outfit"
                  style={{
                    width: '100%',
                    height: 48,
                    borderRadius: 12,
                    background: '#E50914',
                    color: '#FFFFFF',
                    fontSize: 14,
                    fontWeight: 700,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: 8,
                    marginTop: 4,
                  }}
                >
                  <ExternalLink size={16} />
                  <span>Abrir em nova aba</span>
                </button>

                <form onSubmit={handleSubmitUrl} style={{ width: '100%', display: 'flex', gap: 8, marginTop: 4 }}>
                  <input
                    type="url"
                    value={urlDraft}
                    onChange={(e) => setUrlDraft(e.target.value)}
                    placeholder="Colar URL de filme, série ou player..."
                    className="web-url-input"
                    style={{ height: 42 }}
                  />
                  <button
                    type="submit"
                    className="font-outfit"
                    style={{
                      height: 42,
                      padding: '0 14px',
                      borderRadius: 10,
                      background: '#121212',
                      border: '1px solid #222222',
                      color: '#FFFFFF',
                      fontSize: 12,
                      fontWeight: 700,
                    }}
                  >
                    Ir
                  </button>
                </form>

                <button
                  type="button"
                  onClick={() => viewModel.setForceIframeMode(true)}
                  style={{
                    width: '100%',
                    height: 42,
                    borderRadius: 12,
                    background: 'transparent',
                    border: '1px solid #222222',
                    color: '#B3B3B3',
                    fontSize: 12,
                    fontWeight: 600,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: 6,
                  }}
                >
                  <Globe size={14} />
                  <span>Tentar carregar no iframe mesmo assim</span>
                </button>
              </div>
            </div>
          ) : (
            <>
              <iframe
                key={`${viewModel.iframeTargetURL}-${viewModel.reloadNonce}`}
                src={viewModel.iframeTargetURL}
                title={viewModel.pageTitle || 'DENFLIX Navegador'}
                className={`browser-iframe ${viewModel.desktopModeEnabled ? 'browser-iframe-desktop' : ''}`}
                sandbox={iframeSandbox}
                allow="autoplay; fullscreen; picture-in-picture; encrypted-media"
                allowFullScreen
                referrerPolicy="no-referrer-when-downgrade"
                onLoad={(e) => {
                  if (viewModel.isProxiedSite && !viewModel.forceIframeMode) {
                    try {
                      const doc = e.currentTarget.contentDocument;
                      const isProxyDoc = Boolean(
                        doc?.querySelector('meta[name="denflix-proxy-origin"], meta[name="denflix-proxy-error"]')
                      );
                      viewModel.onIframeLoaded(isProxyDoc);
                      return;
                    } catch {
                      viewModel.onIframeLoaded(false);
                      return;
                    }
                  }
                  viewModel.onIframeLoaded(true);
                }}
                onError={() => viewModel.onIframeError()}
              />

              {!viewModel.focusModeEnabled && !viewModel.hasError && (
                <div className="web-floating-tools">
                  <button
                    type="button"
                    className="web-floating-pill"
                    onClick={() => setShowUrlBar((v) => !v)}
                    aria-label="Abrir barra de URL"
                  >
                    <Globe size={12} color="#FF3B45" />
                    <span>URL</span>
                  </button>

                  {viewModel.isDetailPage && (
                    <button
                      type="button"
                      className="web-floating-pill"
                      onClick={() => viewModel.setDetailOverlayOpen(!viewModel.detailOverlayOpen)}
                    >
                      <Heart size={12} color="#FF3B45" />
                      <span>Detalhes</span>
                    </button>
                  )}

                  <button
                    type="button"
                    className="web-floating-pill"
                    onClick={() => viewModel.openExternalTab()}
                    aria-label="Abrir site em nova aba"
                  >
                    <ExternalLink size={12} color="#FFFFFF" />
                    <span>Nova aba</span>
                  </button>
                </div>
              )}
            </>
          )}

          {/* Tela de Detalhes dedicada (quando aberta a partir da barra contextual ou URL de detalhes) */}
          {viewModel.detailOverlayOpen && (
            <div className="detail-screen-overlay">
              <div className="detail-screen-card">
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <div
                      style={{
                        width: 36,
                        height: 36,
                        borderRadius: 10,
                        background: '#2B070A',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                      }}
                    >
                      {viewModel.detailContentKindLabel === 'Série' ? (
                        <Tv size={18} color="#FF3B45" />
                      ) : (
                        <Film size={18} color="#FF3B45" />
                      )}
                    </div>
                    <span
                      style={{
                        fontSize: 10,
                        fontWeight: 700,
                        letterSpacing: 0.8,
                        color: '#FF3B45',
                        padding: '3px 8px',
                        borderRadius: 999,
                        background: '#2B070A',
                      }}
                    >
                      {viewModel.detailContentKindLabel.toUpperCase()}
                    </span>
                  </div>

                  <button
                    type="button"
                    className="circle-close-btn"
                    onClick={() => viewModel.setDetailOverlayOpen(false)}
                    aria-label="Fechar detalhes"
                  >
                    <X size={15} strokeWidth={2.5} />
                  </button>
                </div>

                <div>
                  <h2 className="font-outfit" style={{ margin: 0, fontSize: 22, fontWeight: 700, color: '#FFFFFF' }}>
                    {viewModel.detailDisplayTitle}
                  </h2>
                  <p
                    style={{
                      margin: '6px 0 0',
                      fontSize: 12,
                      color: '#B3B3B3',
                      wordBreak: 'break-all',
                    }}
                  >
                    {viewModel.currentURL}
                  </p>
                </div>

                <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
                  <button
                    type="button"
                    onClick={() => viewModel.toggleBookmark()}
                    className={`detail-fav-pill ${
                      viewModel.isBookmarked ? 'detail-fav-pill-active' : 'detail-fav-pill-idle'
                    }`}
                    style={{ flex: 1, justifyContent: 'center', height: 48 }}
                  >
                    <Heart
                      size={16}
                      color={viewModel.isBookmarked ? '#FFFFFF' : '#FF3B45'}
                      fill={viewModel.isBookmarked ? '#FFFFFF' : 'none'}
                    />
                    <span>{viewModel.isBookmarked ? 'Favoritado' : 'Favoritar'}</span>
                  </button>

                  <button
                    type="button"
                    onClick={() => viewModel.openSheet('bookmarks')}
                    className="detail-mylist-pill"
                    style={{ height: 48, padding: '0 16px' }}
                  >
                    <Bookmark size={15} color="#FFB800" fill="#FFB800" />
                    <span>Minha Lista ({viewModel.bookmarks.length})</span>
                  </button>
                </div>

                <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                  <button
                    type="button"
                    onClick={() => viewModel.setDetailOverlayOpen(false)}
                    className="font-outfit"
                    style={{
                      width: '100%',
                      height: 48,
                      borderRadius: 12,
                      background: '#E50914',
                      color: '#FFFFFF',
                      fontSize: 14,
                      fontWeight: 700,
                    }}
                  >
                    Visualizar página no navegador embutido
                  </button>

                  <button
                    type="button"
                    onClick={() => viewModel.openExternalTab()}
                    className="font-outfit"
                    style={{
                      width: '100%',
                      height: 48,
                      borderRadius: 12,
                      background: '#121212',
                      border: '1px solid #222222',
                      color: '#FFFFFF',
                      fontSize: 13,
                      fontWeight: 600,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: 8,
                    }}
                  >
                    <ExternalLink size={15} />
                    <span>Abrir player/página em nova aba</span>
                  </button>
                </div>

                <p style={{ margin: 0, fontSize: 11, color: '#808080', lineHeight: 1.45 }}>
                  Observação: alguns players de vídeo externos restringem reprodução em iframe por segurança do site de origem. Caso não reproduza no quadro embutido, utilize o botão acima para abrir em nova aba.
                </p>
              </div>
            </div>
          )}

          {/* ErrorStateOverlay */}
          {viewModel.hasError && (
            <div className="error-state-overlay">
              <div className="error-state-card">
                <div className="error-icon-circle">
                  <WifiOff size={24} color="#FF3B45" />
                </div>

                <div className="font-outfit" style={{ fontSize: 17, fontWeight: 600, color: '#FFFFFF' }}>
                  Não foi possível carregar a página
                </div>

                <p style={{ margin: 0, fontSize: 13, color: '#B3B3B3', lineHeight: 1.4 }}>
                  Verifique sua conexão com a internet ou tente recarregar o site.
                </p>

                {viewModel.errorDescription && (
                  <p style={{ margin: 0, fontSize: 11, color: 'rgba(179,179,179,0.75)' }}>
                    {viewModel.errorDescription}
                  </p>
                )}

                <button
                  type="button"
                  onClick={viewModel.retryLoad}
                  style={{
                    width: '100%',
                    height: 48,
                    marginTop: 4,
                    borderRadius: 12,
                    background: '#E50914',
                    color: '#FFFFFF',
                    fontSize: 13,
                    fontWeight: 600,
                  }}
                >
                  Tentar novamente
                </button>

                <button
                  type="button"
                  onClick={() => viewModel.openExternalTab()}
                  style={{
                    width: '100%',
                    height: 48,
                    borderRadius: 12,
                    background: '#121212',
                    border: '1px solid #222222',
                    color: '#FFFFFF',
                    fontSize: 13,
                    fontWeight: 600,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: 8,
                  }}
                >
                  <ExternalLink size={15} />
                  <span>Abrir em nova aba</span>
                </button>

                <button
                  type="button"
                  onClick={viewModel.navigateHome}
                  style={{
                    width: '100%',
                    height: 48,
                    borderRadius: 12,
                    background: '#121212',
                    border: '1px solid #222222',
                    color: '#FFFFFF',
                    fontSize: 13,
                    fontWeight: 600,
                  }}
                >
                  Ir para o início
                </button>
              </div>
            </div>
          )}

          {/* Status Notice Pill */}
          {viewModel.statusNotice && (
            <div className="status-notice-container">
              <div className="status-notice-pill">
                <Shield size={13} color="#FFB800" fill="#FFB800" />
                <span>{viewModel.statusNotice}</span>
              </div>
            </div>
          )}

          {/* Focus Mode Exit Pill */}
          {viewModel.focusModeEnabled && (
            <button
              type="button"
              className="focus-exit-btn"
              onClick={() => viewModel.setFocusModeEnabled(false)}
            >
              <Minimize2 size={14} />
              <span>Toque para mostrar controles</span>
            </button>
          )}
        </div>
      </main>

      {/* Contextual DetailFavoriteBar (Detail page favorite action) */}
      {!viewModel.focusModeEnabled && viewModel.isDetailPage && !viewModel.hasError && (
        <div className="detail-favorite-bar">
          <div className="detail-favorite-inner">
            <button
              type="button"
              onClick={() => viewModel.setDetailOverlayOpen((v) => !v)}
              className="detail-favorite-meta"
              style={{ textAlign: 'left' }}
            >
              <span className="detail-kind-label">
                {viewModel.detailContentKindLabel.toUpperCase()}
              </span>
              <span className="detail-title-label">{viewModel.detailDisplayTitle}</span>
            </button>

            <button
              type="button"
              onClick={viewModel.toggleBookmark}
              className={`detail-fav-pill ${
                viewModel.isBookmarked ? 'detail-fav-pill-active' : 'detail-fav-pill-idle'
              }`}
              aria-label={viewModel.isBookmarked ? 'Remover dos favoritos' : 'Adicionar aos favoritos'}
            >
              <Heart
                size={14}
                color={viewModel.isBookmarked ? '#FFFFFF' : '#FF3B45'}
                fill={viewModel.isBookmarked ? '#FFFFFF' : 'none'}
              />
              <span>{viewModel.isBookmarked ? 'Favoritado' : 'Favoritar'}</span>
            </button>

            {viewModel.bookmarks.length > 0 && (
              <button
                type="button"
                onClick={() => viewModel.openSheet('bookmarks')}
                className="detail-mylist-pill"
                aria-label="Abrir Minha Lista"
              >
                <Bookmark size={12} color="#FFB800" fill="#FFB800" />
                <span>{viewModel.bookmarks.length}</span>
              </button>
            )}
          </div>
        </div>
      )}

      {/* BottomHomeBar */}
      {!viewModel.focusModeEnabled && (
        <nav className="bottom-home-bar" aria-label="Navegação principal">
          <div className="bottom-home-grid">
            <button
              type="button"
              className="bottom-nav-btn"
              disabled={!viewModel.canGoBack}
              onClick={viewModel.goBack}
              aria-label="Página anterior"
            >
              <ChevronLeft
                size={21}
                strokeWidth={2.4}
                color={viewModel.canGoBack ? '#FFFFFF' : 'rgba(179,179,179,0.3)'}
              />
              <span
                className="bottom-nav-label"
                style={{
                  color: viewModel.canGoBack ? '#B3B3B3' : 'rgba(179,179,179,0.3)',
                }}
              >
                Voltar
              </span>
            </button>

            <button
              type="button"
              className="bottom-nav-btn"
              onClick={viewModel.navigateHome}
              aria-label="Início"
            >
              <Home size={21} color="#E50914" fill="#E50914" />
              <span
                className="bottom-nav-label"
                style={{ color: '#E50914', fontWeight: 600 }}
              >
                Início
              </span>
            </button>

            <button
              type="button"
              className="bottom-nav-btn"
              onClick={() => viewModel.openSheet('bookmarks')}
              aria-label={`Minha Lista, ${viewModel.bookmarks.length} itens salvos`}
            >
              <span className="bottom-badge-wrap">
                <Heart
                  size={20}
                  strokeWidth={2.1}
                  color={isMyListOpen ? '#E50914' : '#FFFFFF'}
                  fill={isMyListOpen || viewModel.bookmarks.length > 0 ? (isMyListOpen ? '#E50914' : '#FFFFFF') : 'none'}
                />
                {viewModel.bookmarks.length > 0 && (
                  <span className="bottom-badge">{Math.min(viewModel.bookmarks.length, 99)}</span>
                )}
              </span>
              <span
                className="bottom-nav-label"
                style={{
                  color: isMyListOpen ? '#E50914' : '#B3B3B3',
                  fontWeight: isMyListOpen ? 700 : 500,
                }}
              >
                Minha Lista
              </span>
            </button>

            <button
              type="button"
              className="bottom-nav-btn"
              disabled={!viewModel.canGoForward}
              onClick={viewModel.goForward}
              aria-label="Avançar página"
            >
              <ChevronRight
                size={21}
                strokeWidth={2.4}
                color={viewModel.canGoForward ? '#FFFFFF' : 'rgba(179,179,179,0.3)'}
              />
              <span
                className="bottom-nav-label"
                style={{
                  color: viewModel.canGoForward ? '#B3B3B3' : 'rgba(179,179,179,0.3)',
                }}
              >
                Avançar
              </span>
            </button>
          </div>
        </nav>
      )}

      {/* Instagram + Pix Overlay */}
      {viewModel.showInstagramPrompt && (
        <InstagramFollowOverlay
          onFollowClick={viewModel.onInstagramFollowClicked}
          onContinueClick={viewModel.dismissInstagramPrompt}
        />
      )}

      {/* Guest Rating Alert */}
      {viewModel.showGuestRatingAlert && (
        <div
          className="alert-dialog-backdrop"
          onClick={() => viewModel.setShowGuestRatingAlert(false)}
        >
          <div className="alert-dialog-card" onClick={(e) => e.stopPropagation()}>
            <h3 className="font-outfit" style={{ margin: 0, fontSize: 17, fontWeight: 700, color: '#FFFFFF' }}>
              Avaliar o DENFLIX
            </h3>
            <p style={{ margin: 0, fontSize: 13, color: '#B3B3B3', lineHeight: 1.45 }}>
              Entre na sua conta ou crie gratuitamente uma conta para avaliar o DENFLIX.
            </p>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8, marginTop: 4 }}>
              <button
                type="button"
                className="font-outfit"
                style={{
                  height: 44,
                  borderRadius: 12,
                  background: '#E50914',
                  color: '#FFFFFF',
                  fontSize: 14,
                  fontWeight: 700,
                }}
                onClick={() => {
                  viewModel.setShowGuestRatingAlert(false);
                  viewModel.openSheet('login');
                }}
              >
                Entrar
              </button>
              <button
                type="button"
                className="font-outfit"
                style={{
                  height: 44,
                  borderRadius: 12,
                  background: '#121212',
                  border: '1px solid #222222',
                  color: '#FFFFFF',
                  fontSize: 14,
                  fontWeight: 700,
                }}
                onClick={() => {
                  viewModel.setShowGuestRatingAlert(false);
                  viewModel.openSheet('signUp');
                }}
              >
                Criar Conta
              </button>
              <button
                type="button"
                style={{
                  height: 38,
                  color: '#B3B3B3',
                  fontSize: 13,
                  fontWeight: 600,
                }}
                onClick={() => viewModel.setShowGuestRatingAlert(false)}
              >
                Agora não
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Sheet Modal Presenter */}
      {viewModel.activeSheet && (
        <div className="sheet-backdrop" onClick={viewModel.closeSheet}>
          <div
            className="sheet-surface"
            role="dialog"
            aria-modal="true"
            onClick={(e) => e.stopPropagation()}
          >
            {viewModel.activeSheet === 'shield' && (
              <ShieldSettingsSheet
                viewModel={viewModel}
                auth={auth}
                onDismiss={viewModel.closeSheet}
                onOpenBookmarks={() => viewModel.openSheet('bookmarks')}
                onOpenHistory={() => viewModel.openSheet('history')}
                onOpenAccount={() => viewModel.openSheet('account')}
                onGuestRatingBlocked={viewModel.triggerGuestRatingPrompt}
              />
            )}

            {viewModel.activeSheet === 'bookmarks' && (
              <BookmarksSheet
                bookmarks={viewModel.bookmarks}
                onDismiss={viewModel.closeSheet}
                onSelectBookmark={(item) => {
                  viewModel.loadURL(item.url, item.title);
                }}
                onRemoveBookmark={(item) => viewModel.removeBookmark(item.url)}
              />
            )}

            {viewModel.activeSheet === 'history' && (
              <PlaybackHistorySheet
                viewModel={viewModel}
                onDismiss={viewModel.closeSheet}
              />
            )}

            {viewModel.activeSheet === 'account' && (
              <AccountSheet
                auth={auth}
                onDismiss={viewModel.closeSheet}
                onOpenLogin={() => viewModel.openSheet('login')}
                onOpenSignUp={() => viewModel.openSheet('signUp')}
                onOpenAdminDashboard={() => viewModel.openSheet('adminDashboard')}
                onGuestRatingBlocked={viewModel.triggerGuestRatingPrompt}
                onSignedOut={() => {
                  setOnboardingRoute('welcome');
                  viewModel.resetToInitialAccessAfterSignOut();
                }}
              />
            )}

            {viewModel.activeSheet === 'login' && (
              <LoginView
                auth={auth}
                inSheet
                onSuccess={() => {
                  viewModel.markInitialAccessCompleted();
                  viewModel.openSheet('account');
                }}
                onSwitchToSignUp={() => viewModel.openSheet('signUp')}
                onClose={viewModel.closeSheet}
              />
            )}

            {viewModel.activeSheet === 'signUp' && (
              <SignUpView
                auth={auth}
                inSheet
                onSuccess={() => {
                  viewModel.markInitialAccessCompleted();
                  viewModel.openSheet('account');
                }}
                onSwitchToLogin={() => viewModel.openSheet('login')}
                onClose={viewModel.closeSheet}
              />
            )}

            {viewModel.activeSheet === 'adminDashboard' && (
              <AdminDashboardView
                auth={auth}
                onDismiss={() => viewModel.openSheet('account')}
              />
            )}
          </div>
        </div>
      )}
    </div>
  );
};
