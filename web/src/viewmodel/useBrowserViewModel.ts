import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  buildProxyBrowseURL,
  cleanBookmarkTitle,
  DENFLIX_CONSTANTS,
  inferredContentKind,
  isDetailPageURL,
  normalizedBookmarkKey,
  sanitizePageTitle,
  shouldRouteViaCinemaProxy,
} from '../config/cinemaConstants';
import { type BookmarkItem, userPreferencesRepository } from '../data/userPreferencesRepository';
import {
  computePlaybackMetrics,
  createDefaultLiveStatus,
  RealPlaybackTracker,
} from '../tracking/playbackTracker';

export type ActiveSheet =
  | 'shield'
  | 'bookmarks'
  | 'history'
  | 'account'
  | 'login'
  | 'signUp'
  | 'adminDashboard'
  | null;

export function useBrowserViewModel() {
  const initialPrefs = useMemo(() => userPreferencesRepository.loadPreferences(), []);
  const initialPlayback = useMemo(
    () => userPreferencesRepository.loadPlaybackState(initialPrefs.activeUserId),
    [initialPrefs.activeUserId]
  );

  const [historyState, setHistoryState] = useState<{ stack: string[]; index: number }>({
    stack: [DENFLIX_CONSTANTS.homeURL],
    index: 0,
  });
  const historyStack = historyState.stack;
  const historyIndex = historyState.index;
  const currentURL = historyStack[historyIndex] ?? DENFLIX_CONSTANTS.homeURL;

  const [pageTitle, setPageTitle] = useState<string>(DENFLIX_CONSTANTS.defaultTitle);
  const [isLoading, setIsLoading] = useState<boolean>(true);
  const [progress, setProgress] = useState<number>(0.15);
  const initialOnline = typeof navigator !== 'undefined' ? navigator.onLine : true;
  const [reloadNonce, setReloadNonce] = useState<number>(0);
  const [stopped, setStopped] = useState<boolean>(false);
  const [hasError, setHasError] = useState<boolean>(!initialOnline);
  const [errorDescription, setErrorDescription] = useState<string | null>(
    initialOnline ? null : 'Você parece estar offline no momento.'
  );
  const [forceIframeMode, setForceIframeMode] = useState<boolean>(false);
  const [proxyFallbackActive, setProxyFallbackActive] = useState<boolean>(false);

  const [sessionBlockedCount, setSessionBlockedCount] = useState<number>(0);
  const [totalBlockedCount, setTotalBlockedCount] = useState<number>(initialPrefs.totalBlockedCount);

  const [adBlockEnabled, setAdBlockEnabledState] = useState<boolean>(initialPrefs.adBlockEnabled);
  const [strictRedirectBlock, setStrictRedirectBlockState] = useState<boolean>(
    initialPrefs.strictRedirectBlock
  );
  const [mobileOptimizationEnabled, setMobileOptimizationEnabledState] = useState<boolean>(
    initialPrefs.mobileOptimizationEnabled
  );
  const [desktopModeEnabled, setDesktopModeEnabledState] = useState<boolean>(
    initialPrefs.desktopModeEnabled
  );
  const [focusModeEnabled, setFocusModeEnabledState] = useState<boolean>(false);
  const [pictureInPictureEnabled, setPictureInPictureEnabledState] = useState<boolean>(
    initialPrefs.pictureInPictureEnabled
  );

  const [bookmarks, setBookmarks] = useState<BookmarkItem[]>(initialPrefs.bookmarks);
  const [profiles, setProfiles] = useState(initialPrefs.profiles);
  const [activeUserId, setActiveUserId] = useState<string>(initialPrefs.activeUserId);
  const [playbackState, setPlaybackState] = useState(initialPlayback);
  const [livePlayback, setLivePlayback] = useState(createDefaultLiveStatus());

  const [activeSheet, setActiveSheet] = useState<ActiveSheet>(null);
  const [statusNotice, setStatusNotice] = useState<string | null>(null);
  const [showInstagramPrompt, setShowInstagramPrompt] = useState<boolean>(true);
  const [hasCompletedInitialAccess, setHasCompletedInitialAccess] = useState<boolean>(() =>
    userPreferencesRepository.loadHasCompletedInitialAccess()
  );
  const [showGuestRatingAlert, setShowGuestRatingAlert] = useState<boolean>(false);
  const [detailOverlayOpen, setDetailOverlayOpen] = useState<boolean>(false);

  const isDevicePiPSupported =
    typeof document !== 'undefined' && 'pictureInPictureEnabled' in document && Boolean(document.pictureInPictureEnabled);

  const trackerRef = useRef<RealPlaybackTracker>(
    new RealPlaybackTracker(initialPlayback, (persisted) => {
      userPreferencesRepository.savePlaybackState(persisted);
    })
  );

  const noticeTimeoutRef = useRef<number | null>(null);
  const progressTimerRef = useRef<number | null>(null);

  const showStatusNotice = useCallback((message: string) => {
    setStatusNotice(message);
    if (noticeTimeoutRef.current !== null) {
      window.clearTimeout(noticeTimeoutRef.current);
    }
    noticeTimeoutRef.current = window.setTimeout(() => {
      setStatusNotice(null);
      noticeTimeoutRef.current = null;
    }, 2800);
  }, []);

  const syncTrackerToState = useCallback(() => {
    setPlaybackState({ ...trackerRef.current.state });
    setLivePlayback({ ...trackerRef.current.liveStatus });
  }, []);

  // Online/offline listeners
  useEffect(() => {
    const onOffline = () => {
      setHasError(true);
      setIsLoading(false);
      setErrorDescription('Conexão com a internet interrompida.');
    };
    const onOnline = () => {
      setHasError(false);
      setErrorDescription(null);
    };
    window.addEventListener('offline', onOffline);
    window.addEventListener('online', onOnline);
    return () => {
      window.removeEventListener('offline', onOffline);
      window.removeEventListener('online', onOnline);
    };
  }, []);

  // Simula progresso suave de carregamento da página no iframe
  useEffect(() => {
    if (!isLoading || stopped) {
      if (progressTimerRef.current !== null) {
        window.clearInterval(progressTimerRef.current);
        progressTimerRef.current = null;
      }
      return;
    }

    setProgress(0.18);
    progressTimerRef.current = window.setInterval(() => {
      setProgress((prev) => {
        if (prev >= 0.88) return prev;
        return Math.min(0.88, prev + (0.9 - prev) * 0.18);
      });
    }, 220);

    return () => {
      if (progressTimerRef.current !== null) {
        window.clearInterval(progressTimerRef.current);
        progressTimerRef.current = null;
      }
    };
  }, [isLoading, stopped, currentURL, reloadNonce]);

  const canGoBack = historyIndex > 0;
  const canGoForward = historyIndex < historyStack.length - 1;

  const isBookmarked = useMemo(() => {
    const key = normalizedBookmarkKey(currentURL);
    return bookmarks.some((item) => normalizedBookmarkKey(item.url) === key);
  }, [bookmarks, currentURL]);

  const isDetailPage = useMemo(() => isDetailPageURL(currentURL), [currentURL]);

  const detailDisplayTitle = useMemo(
    () => cleanBookmarkTitle(pageTitle, currentURL),
    [pageTitle, currentURL]
  );

  const detailContentKindLabel = useMemo(() => {
    switch (inferredContentKind(currentURL)) {
      case 'series':
        return 'Série';
      case 'movie':
        return 'Filme';
      default:
        return 'Título';
    }
  }, [currentURL]);

  const metrics = useMemo(() => computePlaybackMetrics(playbackState), [playbackState]);

  const activeUserDisplayName = useMemo(
    () => profiles.find((p) => p.userId === activeUserId)?.displayName ?? 'Perfil Principal',
    [profiles, activeUserId]
  );

  const isProxiedSite = useMemo(() => shouldRouteViaCinemaProxy(currentURL), [currentURL]);

  const iframeTargetURL = useMemo(() => {
    if (stopped) return 'about:blank';
    if (isProxiedSite && !forceIframeMode && !proxyFallbackActive) {
      return buildProxyBrowseURL(currentURL, {
        adBlockEnabled,
        strictRedirectBlock,
        mobileOptimizationEnabled,
        pictureInPictureEnabled,
      });
    }
    return currentURL;
  }, [
    adBlockEnabled,
    currentURL,
    forceIframeMode,
    isProxiedSite,
    mobileOptimizationEnabled,
    pictureInPictureEnabled,
    proxyFallbackActive,
    stopped,
    strictRedirectBlock,
  ]);

  const isKnownFrameBlocked = useMemo(
    () => proxyFallbackActive && !forceIframeMode,
    [forceIframeMode, proxyFallbackActive]
  );

  const loadURL = useCallback(
    (rawUrl: string, optionalTitle?: string) => {
      let target = rawUrl.trim();
      if (!target) return;
      if (!/^https?:\/\//i.test(target)) {
        target = `https://${target}`;
      }
      try {
        new URL(target);
      } catch {
        showStatusNotice('URL inválida');
        return;
      }

      const derivedTitle = optionalTitle
        ? sanitizePageTitle(optionalTitle)
        : isDetailPageURL(target)
          ? cleanBookmarkTitle('', target)
          : DENFLIX_CONSTANTS.defaultTitle;

      const online = typeof navigator !== 'undefined' ? navigator.onLine : true;

      setPageTitle(derivedTitle);
      setDetailOverlayOpen(false);
      setForceIframeMode(false);
      setProxyFallbackActive(false);
      setStopped(false);
      setHasError(!online);
      setErrorDescription(online ? null : 'Sem conexão com a internet.');
      setIsLoading(online);
      setActiveSheet(null);

      setHistoryState((prev) => {
        const sliced = prev.stack.slice(0, prev.index + 1);
        if (sliced[sliced.length - 1] === target) {
          return prev;
        }
        const next = [...sliced, target];
        return { stack: next, index: next.length - 1 };
      });
      if (historyState.stack[historyState.index] === target) {
        setReloadNonce((n) => n + 1);
      }

      trackerRef.current.onPageOpened(target, derivedTitle, true);
      syncTrackerToState();
    },
    [historyState.index, historyState.stack, showStatusNotice, syncTrackerToState]
  );

  const onIframeLoaded = useCallback(
    (hasValidProxyDoc = true) => {
      if (isProxiedSite && !forceIframeMode && !hasValidProxyDoc) {
        setProxyFallbackActive(true);
        setIsLoading(false);
        setProgress(1);
        return;
      }
      setProgress(1);
      setIsLoading(false);
      setStopped(false);
      trackerRef.current.onPageOpened(currentURL, pageTitle, true);
      syncTrackerToState();
    },
    [currentURL, forceIframeMode, isProxiedSite, pageTitle, syncTrackerToState]
  );

  const onIframeError = useCallback((reason?: string) => {
    setIsLoading(false);
    setHasError(true);
    setErrorDescription(
      reason || 'O site externo bloqueou a incorporação ou não respondeu dentro do navegador.'
    );
  }, []);

  const navigateHome = useCallback(() => {
    setDetailOverlayOpen(false);
    loadURL(DENFLIX_CONSTANTS.homeURL, DENFLIX_CONSTANTS.defaultTitle);
  }, [loadURL]);

  const goBack = useCallback(() => {
    if (!canGoBack) return;
    const targetIdx = historyIndex - 1;
    const targetUrl = historyStack[targetIdx];
    setDetailOverlayOpen(false);
    setForceIframeMode(false);
    setProxyFallbackActive(false);
    setHistoryState((prev) => ({ ...prev, index: targetIdx }));
    setStopped(false);
    setHasError(false);
    setIsLoading(true);
    const derived = isDetailPageURL(targetUrl) ? cleanBookmarkTitle('', targetUrl) : DENFLIX_CONSTANTS.defaultTitle;
    setPageTitle(derived);
    trackerRef.current.onPageOpened(targetUrl, derived, true);
    syncTrackerToState();
  }, [canGoBack, historyIndex, historyStack, syncTrackerToState]);

  const goForward = useCallback(() => {
    if (!canGoForward) return;
    const targetIdx = historyIndex + 1;
    const targetUrl = historyStack[targetIdx];
    setDetailOverlayOpen(false);
    setForceIframeMode(false);
    setProxyFallbackActive(false);
    setHistoryState((prev) => ({ ...prev, index: targetIdx }));
    setStopped(false);
    setHasError(false);
    setIsLoading(true);
    const derived = isDetailPageURL(targetUrl) ? cleanBookmarkTitle('', targetUrl) : DENFLIX_CONSTANTS.defaultTitle;
    setPageTitle(derived);
    trackerRef.current.onPageOpened(targetUrl, derived, true);
    syncTrackerToState();
  }, [canGoForward, historyIndex, historyStack, syncTrackerToState]);

  const reloadOrStop = useCallback(() => {
    if (isLoading) {
      setStopped(true);
      setIsLoading(false);
      setProgress(1);
    } else {
      const online = typeof navigator !== 'undefined' ? navigator.onLine : true;
      setStopped(false);
      setProxyFallbackActive(false);
      setHasError(!online);
      setIsLoading(online);
      setReloadNonce((n) => n + 1);
    }
  }, [isLoading]);

  const retryLoad = useCallback(() => {
    const online = typeof navigator !== 'undefined' ? navigator.onLine : true;
    setHasError(!online);
    setErrorDescription(online ? null : 'Sem conexão com a internet.');
    setProxyFallbackActive(false);
    setStopped(false);
    setIsLoading(online);
    setReloadNonce((n) => n + 1);
  }, []);

  const clearCache = useCallback(() => {
    setSessionBlockedCount(0);
    setProxyFallbackActive(false);
    setReloadNonce((n) => n + 1);
    setIsLoading(true);
    showStatusNotice('Cache da sessão atualizado');
  }, [showStatusNotice]);

  const toggleBookmark = useCallback(() => {
    const res = userPreferencesRepository.toggleBookmark(pageTitle, currentURL);
    setBookmarks(res.updated);
    showStatusNotice(res.added ? 'Adicionado à Minha Lista' : 'Removido da Minha Lista');
  }, [currentURL, pageTitle, showStatusNotice]);

  const toggleBookmarkForItem = useCallback(
    (title: string, url: string) => {
      const res = userPreferencesRepository.toggleBookmark(title, url);
      setBookmarks(res.updated);
      showStatusNotice(res.added ? 'Adicionado à Minha Lista' : 'Removido da Minha Lista');
    },
    [showStatusNotice]
  );

  const removeBookmark = useCallback(
    (url: string) => {
      const updated = userPreferencesRepository.removeBookmark(url);
      setBookmarks(updated);
      showStatusNotice('Removido da Minha Lista');
    },
    [showStatusNotice]
  );

  const enterGuestMode = useCallback(() => {
    setHasCompletedInitialAccess(true);
    userPreferencesRepository.setHasCompletedInitialAccess(true);
  }, []);

  const markInitialAccessCompleted = useCallback(() => {
    setHasCompletedInitialAccess(true);
    userPreferencesRepository.setHasCompletedInitialAccess(true);
  }, []);

  const resetToInitialAccessAfterSignOut = useCallback(() => {
    setActiveSheet(null);
    setHasCompletedInitialAccess(false);
    userPreferencesRepository.setHasCompletedInitialAccess(false);
  }, []);

  const triggerGuestRatingPrompt = useCallback(() => {
    const hadSheet = activeSheet !== null;
    setActiveSheet(null);
    window.setTimeout(
      () => {
        setShowGuestRatingAlert(true);
      },
      hadSheet ? 220 : 0
    );
  }, [activeSheet]);

  const dismissInstagramPrompt = useCallback(() => {
    setShowInstagramPrompt(false);
  }, []);

  const onInstagramFollowClicked = useCallback(() => {
    setShowInstagramPrompt(false);
    window.open(DENFLIX_CONSTANTS.instagramURL, '_blank', 'noopener,noreferrer');
  }, []);

  const openInstagramProfile = useCallback(() => {
    window.open(DENFLIX_CONSTANTS.instagramURL, '_blank', 'noopener,noreferrer');
  }, []);

  const switchUserProfile = useCallback(
    (userId: string) => {
      const resolved = userPreferencesRepository.switchUserProfile(userId);
      setActiveUserId(resolved);
      const saved = userPreferencesRepository.loadPlaybackState(resolved);
      trackerRef.current.loadUserState(saved);
      syncTrackerToState();
    },
    [syncTrackerToState]
  );

  const createUserProfile = useCallback(
    (displayName: string) => {
      const res = userPreferencesRepository.createUserProfile(displayName);
      setProfiles(res.all);
      setActiveUserId(res.created.userId);
      const saved = userPreferencesRepository.loadPlaybackState(res.created.userId);
      trackerRef.current.loadUserState(saved);
      syncTrackerToState();
    },
    [syncTrackerToState]
  );

  const clearCurrentUserHistory = useCallback(() => {
    trackerRef.current.clearHistory();
    userPreferencesRepository.clearPlaybackHistory(activeUserId);
    syncTrackerToState();
    showStatusNotice('Histórico do perfil limpo');
  }, [activeUserId, showStatusNotice, syncTrackerToState]);

  const setAdBlockEnabled = useCallback((enabled: boolean) => {
    setAdBlockEnabledState(enabled);
    userPreferencesRepository.setAdBlockEnabled(enabled);
  }, []);

  const setStrictRedirectBlock = useCallback((enabled: boolean) => {
    setStrictRedirectBlockState(enabled);
    userPreferencesRepository.setStrictRedirectBlock(enabled);
  }, []);

  const setMobileOptimizationEnabled = useCallback((enabled: boolean) => {
    setMobileOptimizationEnabledState(enabled);
    userPreferencesRepository.setMobileOptimizationEnabled(enabled);
  }, []);

  const setDesktopModeEnabled = useCallback((enabled: boolean) => {
    setDesktopModeEnabledState(enabled);
    userPreferencesRepository.setDesktopModeEnabled(enabled);
  }, []);

  const setPictureInPictureEnabled = useCallback(
    (enabled: boolean) => {
      setPictureInPictureEnabledState(enabled);
      userPreferencesRepository.setPictureInPictureEnabled(enabled);
      showStatusNotice(enabled ? 'Picture in Picture ativado' : 'Picture in Picture desativado');
    },
    [showStatusNotice]
  );

  const setFocusModeEnabled = useCallback((enabled: boolean) => {
    setFocusModeEnabledState(enabled);
  }, []);

  const openExternalTab = useCallback((url?: string) => {
    const target = url || currentURL;
    window.open(target, '_blank', 'noopener,noreferrer');
  }, [currentURL]);

  // Incrementar contador local de bloqueio quando script/sandbox neutraliza popup/anúncio
  const registerBlockedPopup = useCallback(() => {
    setSessionBlockedCount((c) => c + 1);
    setTotalBlockedCount((t) => {
      const next = t + 1;
      try {
        localStorage.setItem('dns_total_blocked_count', String(next));
      } catch {
        // ignore
      }
      return next;
    });
  }, []);

  // Bridge de eventos postMessage vindos do iframe proxied (navegação, título, ads bloqueados, links externos, reprodução)
  useEffect(() => {
    const onMessage = (ev: MessageEvent) => {
      if (typeof window !== 'undefined' && ev.origin !== window.location.origin) return;
      const data = ev.data as
        | {
            type?: string;
            url?: string;
            title?: string;
            isPlaying?: boolean;
            isBuffering?: boolean;
            isAd?: boolean;
            currentTimeSeconds?: number;
            durationSeconds?: number;
            pageUrl?: string;
            pageTitle?: string;
            serverLabel?: string;
            host?: string;
            reason?: string;
          }
        | null
        | undefined;
      if (!data || typeof data.type !== 'string') return;

      if (data.type === 'denflix:navigate' && typeof data.url === 'string' && data.url) {
        loadURL(data.url, data.title);
      } else if (data.type === 'denflix:pageInfo' && typeof data.title === 'string' && data.title.trim()) {
        setPageTitle(sanitizePageTitle(data.title));
      } else if (data.type === 'denflix:blockedPopup') {
        registerBlockedPopup();
      } else if (data.type === 'denflix:openExternal' && typeof data.url === 'string' && data.url) {
        openExternalTab(data.url);
      } else if (data.type === 'denflix:playbackSample') {
        trackerRef.current.onHtml5PlaybackSample(
          Boolean(data.isPlaying),
          Boolean(data.isBuffering),
          Boolean(data.isAd),
          Number(data.currentTimeSeconds || 0),
          Number(data.durationSeconds || 0),
          data.pageUrl,
          data.pageTitle,
          data.serverLabel
        );
        syncTrackerToState();
      } else if (data.type === 'denflix:playbackEnded') {
        trackerRef.current.onPlaybackEnded(
          Number(data.currentTimeSeconds || 0),
          Number(data.durationSeconds || 0)
        );
        syncTrackerToState();
      } else if (data.type === 'denflix:serverChanged' && typeof data.serverLabel === 'string') {
        trackerRef.current.onServerChanged(data.serverLabel);
        syncTrackerToState();
      } else if (data.type === 'denflix:externalPlayer') {
        trackerRef.current.onExternalPlayerDetected(data.host || null, data.reason || '');
        syncTrackerToState();
      } else if (data.type === 'denflix:flushPlayback') {
        trackerRef.current.flushActivePlayback(true);
        syncTrackerToState();
      }
    };

    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [loadURL, openExternalTab, registerBlockedPopup, syncTrackerToState]);

  return {
    currentURL,
    iframeTargetURL,
    isProxiedSite,
    pageTitle,
    setPageTitle,
    isLoading,
    progress,
    reloadNonce,
    stopped,
    canGoBack,
    canGoForward,
    hasError,
    errorDescription,
    sessionBlockedCount,
    totalBlockedCount,
    adBlockEnabled,
    strictRedirectBlock,
    mobileOptimizationEnabled,
    desktopModeEnabled,
    focusModeEnabled,
    pictureInPictureEnabled,
    isDevicePiPSupported,
    bookmarks,
    profiles,
    activeUserId,
    activeUserDisplayName,
    playbackState,
    livePlayback,
    moviesWatched: metrics.moviesCompletedCount,
    seriesWatched: metrics.seriesCompletedCount,
    totalWatchedSeconds: metrics.totalWatchedSeconds,
    isBookmarked,
    isDetailPage,
    detailDisplayTitle,
    detailContentKindLabel,
    detailOverlayOpen,
    setDetailOverlayOpen,
    forceIframeMode,
    setForceIframeMode,
    isKnownFrameBlocked,
    activeSheet,
    openSheet: setActiveSheet,
    closeSheet: () => setActiveSheet(null),
    statusNotice,
    showStatusNotice,
    showInstagramPrompt,
    hasCompletedInitialAccess,
    showGuestRatingAlert,
    setShowGuestRatingAlert,
    loadURL,
    onIframeLoaded,
    onIframeError,
    navigateHome,
    goBack,
    goForward,
    reloadOrStop,
    retryLoad,
    clearCache,
    toggleBookmark,
    toggleBookmarkForItem,
    removeBookmark,
    enterGuestMode,
    markInitialAccessCompleted,
    resetToInitialAccessAfterSignOut,
    triggerGuestRatingPrompt,
    dismissInstagramPrompt,
    onInstagramFollowClicked,
    openInstagramProfile,
    switchUserProfile,
    createUserProfile,
    clearCurrentUserHistory,
    setAdBlockEnabled,
    setStrictRedirectBlock,
    setMobileOptimizationEnabled,
    setDesktopModeEnabled,
    setPictureInPictureEnabled,
    setFocusModeEnabled,
    openExternalTab,
    registerBlockedPopup,
  };
}

export type BrowserViewModel = ReturnType<typeof useBrowserViewModel>;
