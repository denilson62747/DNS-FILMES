export type ContentType = 'movie' | 'episode';

export type PlaybackObservability = 'none' | 'verifiedHTML5' | 'externalRestricted';

export interface UserProfileRecord {
  userId: string;
  displayName: string;
  createdAtMillis: number;
}

export interface ContentIdentifier {
  canonicalId: string;
  type: ContentType;
  title: string;
  seriesId: string | null;
  seriesTitle: string | null;
  seasonNumber: number | null;
  episodeNumber: number | null;
}

export interface ContentProgress {
  contentId: string;
  type: ContentType;
  title: string;
  seriesId?: string | null;
  seriesTitle?: string | null;
  seasonNumber?: number | null;
  episodeNumber?: number | null;
  watchedSeconds: number;
  lastPositionSeconds: number;
  durationSeconds: number;
  isCompleted: boolean;
  lastServer?: string | null;
  lastUpdatedAtMillis: number;
}

export interface WatchSession {
  sessionId: string;
  userId: string;
  contentId: string;
  title: string;
  type: ContentType;
  seriesId?: string | null;
  seriesTitle?: string | null;
  seasonNumber?: number | null;
  episodeNumber?: number | null;
  serverLabel?: string | null;
  startedAtMillis: number;
  endedAtMillis: number;
  playbackSeconds: number;
  pausedSeconds: number;
  bufferingSeconds: number;
  maxPositionSeconds: number;
  durationSeconds: number;
  completedInSession: boolean;
  observability: PlaybackObservability;
  limitationReason?: string | null;
}

export interface UserPlaybackState {
  userId: string;
  progressByContent: Record<string, ContentProgress>;
  sessions: WatchSession[];
}

export interface LivePlaybackStatus {
  contentId: string | null;
  title: string | null;
  isPlaying: boolean;
  isBuffering: boolean;
  serverLabel: string | null;
  currentTimeSeconds: number;
  durationSeconds: number;
  observability: PlaybackObservability;
  limitationReason: string | null;
  activeSessionPlaybackSeconds: number;
}

export const DEFAULT_USER_ID = 'principal';
export const DEFAULT_USER_NAME = 'Perfil Principal';
export const COMPLETION_THRESHOLD = 0.9;

export function createEmptyPlaybackState(userId = DEFAULT_USER_ID): UserPlaybackState {
  return {
    userId,
    progressByContent: {},
    sessions: [],
  };
}

export function createDefaultLiveStatus(): LivePlaybackStatus {
  return {
    contentId: null,
    title: null,
    isPlaying: false,
    isBuffering: false,
    serverLabel: null,
    currentTimeSeconds: 0,
    durationSeconds: 0,
    observability: 'none',
    limitationReason: null,
    activeSessionPlaybackSeconds: 0,
  };
}

export function computePlaybackMetrics(state: UserPlaybackState) {
  const entries = Object.values(state.progressByContent);
  const moviesCompletedCount = entries.filter((p) => p.type === 'movie' && p.isCompleted).length;
  const episodesCompletedCount = entries.filter((p) => p.type === 'episode' && p.isCompleted).length;
  const seriesCompletedCount = new Set(
    entries
      .filter((p) => p.type === 'episode' && p.isCompleted)
      .map((p) => p.seriesId || p.contentId)
  ).size;
  const totalWatchedSeconds = entries.reduce((sum, p) => sum + (p.watchedSeconds || 0), 0);
  const hoursWatched = Math.floor(totalWatchedSeconds / 3600);
  return {
    moviesCompletedCount,
    episodesCompletedCount,
    seriesCompletedCount,
    totalWatchedSeconds,
    hoursWatched,
  };
}

function normalizeSlug(raw: string): string {
  return raw.toLowerCase().replace(/[^a-z0-9-]+/g, '-').replace(/^-+|-+$/g, '');
}

function humanizeSlug(slug: string): string {
  return slug
    .split('-')
    .filter(Boolean)
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join(' ');
}

function sanitizeTrackingTitle(raw?: string | null): string {
  if (!raw || !raw.trim()) return '';
  let res = raw.trim();
  res = res.replace(/(pobreflix(\s*tv)?(\.(now|com|tv|biz))?|denflix|dns\s*filme)/gi, '');
  res = res.replace(/\s*[-|–]\s*$/g, '');
  res = res.replace(/^assistir\s+/i, '');
  res = res.replace(/\s+online(\s+gr[aá]tis)?(\s+em\s+hd)?$/i, '');
  res = res.replace(/\s*[-|–]\s*$/g, '');
  return res.trim();
}

function isCatalogPath(cleanUrl: string): boolean {
  const lower = cleanUrl.toLowerCase();
  return (
    lower.endsWith('/filmes') ||
    lower.endsWith('/filmes-online') ||
    lower.endsWith('/series') ||
    lower.endsWith('/series-online') ||
    lower.includes('/genero/') ||
    lower.includes('/lancamentos')
  );
}

export const ContentIdentifier = {
  parseFromPage(url?: string | null, pageTitle?: string | null): ContentIdentifier | null {
    if (!url || !url.trim()) return null;
    const cleanUrl = url.split('#')[0].split('?')[0].replace(/\/+$/, '');
    const sanitizedTitle = sanitizeTrackingTitle(pageTitle);

    const seriesEpMatch = cleanUrl.match(/\/series?\/([^/?#]+)\/temporada-(\d+)\/episodio-(\d+)/i);
    if (seriesEpMatch) {
      const seriesSlug = normalizeSlug(seriesEpMatch[1]);
      const season = Number.parseInt(seriesEpMatch[2], 10);
      const episode = Number.parseInt(seriesEpMatch[3], 10);
      if (seriesSlug && Number.isFinite(season) && Number.isFinite(episode)) {
        const seriesName = humanizeSlug(seriesSlug);
        return {
          canonicalId: `series:${seriesSlug}:s${season}:e${episode}`,
          type: 'episode',
          title: sanitizedTitle || `${seriesName} ${season}x${episode}`,
          seriesId: `series:${seriesSlug}`,
          seriesTitle: seriesName,
          seasonNumber: season,
          episodeNumber: episode,
        };
      }
    }

    const epMatch = cleanUrl.match(/\/episodios?\/([^/?#]+)/i);
    if (epMatch) {
      const epSlug = normalizeSlug(epMatch[1]);
      if (epSlug) {
        const seMatch = epSlug.match(/(\d+)\s*[xX]\s*(\d+)/) || sanitizedTitle.match(/(\d+)\s*[xX]\s*(\d+)/);
        const season = seMatch ? Number.parseInt(seMatch[1], 10) || 1 : 1;
        const episode = seMatch ? Number.parseInt(seMatch[2], 10) || 1 : 1;
        const stripped = epSlug.replace(/-?\d+x\d+.*$/, '');
        const seriesSlug = stripped || epSlug;
        const seriesName = humanizeSlug(seriesSlug);
        return {
          canonicalId: `series:${seriesSlug}:s${season}:e${episode}`,
          type: 'episode',
          title: sanitizedTitle || `${seriesName} ${season}x${episode}`,
          seriesId: `series:${seriesSlug}`,
          seriesTitle: seriesName,
          seasonNumber: season,
          episodeNumber: episode,
        };
      }
    }

    const movieMatch = cleanUrl.match(/\/(?:filme|assistir|movie|watch)\/([^/?#]+)/i);
    if (movieMatch) {
      const movieSlug = normalizeSlug(movieMatch[1]);
      if (movieSlug && !isCatalogPath(cleanUrl)) {
        return {
          canonicalId: `movie:${movieSlug}`,
          type: 'movie',
          title: sanitizedTitle || humanizeSlug(movieSlug),
          seriesId: null,
          seriesTitle: null,
          seasonNumber: null,
          episodeNumber: null,
        };
      }
    }

    const seriesRootMatch = cleanUrl.match(/\/series?\/([^/?#]+)/i);
    if (seriesRootMatch) {
      const seriesSlug = normalizeSlug(seriesRootMatch[1]);
      const seMatch = sanitizedTitle.match(/(\d+)\s*[xX]\s*(\d+)/);
      if (seriesSlug && seMatch) {
        const season = Number.parseInt(seMatch[1], 10) || 1;
        const episode = Number.parseInt(seMatch[2], 10) || 1;
        const seriesName = humanizeSlug(seriesSlug);
        return {
          canonicalId: `series:${seriesSlug}:s${season}:e${episode}`,
          type: 'episode',
          title: sanitizedTitle || `${seriesName} ${season}x${episode}`,
          seriesId: `series:${seriesSlug}`,
          seriesTitle: seriesName,
          seasonNumber: season,
          episodeNumber: episode,
        };
      }
    }

    return null;
  },
};

export class RealPlaybackTracker {
  public state: UserPlaybackState;
  public liveStatus: LivePlaybackStatus = createDefaultLiveStatus();
  private clockMillis: () => number;
  private onStatePersisted: (state: UserPlaybackState) => void;

  private currentContent: ContentIdentifier | null = null;
  private currentServerLabel: string | null = null;
  private activeSessionId: string | null = null;

  private isActivelyPlaying: boolean = false;
  private isBufferingState: boolean = false;
  private lastPlaybackTickMs: number = 0;
  private lastPauseOrBufferTickMs: number = 0;
  private lastVideoCurrentTime: number = -1.0;
  private staleVideoPositionSinceMs: number = 0;
  private fractionalPlaybackRemainderMs: number = 0;
  private lastPersistClockMs: number = 0;

  constructor(
    initialState: UserPlaybackState = createEmptyPlaybackState(),
    onStatePersisted: (state: UserPlaybackState) => void = () => {},
    clockMillis: () => number = () => Date.now()
  ) {
    this.state = initialState;
    this.onStatePersisted = onStatePersisted;
    this.clockMillis = clockMillis;
  }

  loadUserState(newState: UserPlaybackState) {
    this.flushActivePlayback(true);
    this.resetActiveRuntime();
    this.state = newState;
  }

  clearHistory() {
    this.resetActiveRuntime();
    this.state = createEmptyPlaybackState(this.state.userId);
    this.liveStatus = createDefaultLiveStatus();
    this.onStatePersisted(this.state);
  }

  onPageOpened(url?: string | null, title?: string | null, isEmbeddedRestricted = false) {
    const parsed = ContentIdentifier.parseFromPage(url, title);
    if (parsed && parsed.canonicalId === this.currentContent?.canonicalId) {
      if (parsed.title && parsed.title !== this.currentContent?.title) {
        this.currentContent = parsed;
      }
      return;
    }
    this.flushActivePlayback(true);
    this.resetActiveRuntime();
    this.currentContent = parsed;
    this.liveStatus = {
      ...createDefaultLiveStatus(),
      contentId: parsed?.canonicalId ?? null,
      title: parsed?.title ?? null,
      observability: isEmbeddedRestricted ? 'externalRestricted' : 'none',
      limitationReason: isEmbeddedRestricted
        ? 'Navegadores web não expõem eventos HTML5 internos de iframes de terceiros por política cross-origin. O tempo não é simulado.'
        : null,
    };
  }

  onServerChanged(serverLabel?: string | null) {
    const trimmed = serverLabel?.trim();
    if (!trimmed) return;
    if (trimmed === this.currentServerLabel) return;
    const now = this.clockMillis();
    if (this.isActivelyPlaying) {
      this.accumulateActiveWallTime(now);
      this.isActivelyPlaying = false;
    }
    this.currentServerLabel = trimmed;
    this.lastVideoCurrentTime = -1.0;
    this.staleVideoPositionSinceMs = 0;

    const cid = this.currentContent?.canonicalId;
    if (cid) {
      const existing = this.state.progressByContent[cid];
      if (existing) {
        const updatedProgress = { ...existing, lastServer: trimmed, lastUpdatedAtMillis: now };
        this.state = {
          ...this.state,
          progressByContent: { ...this.state.progressByContent, [cid]: updatedProgress },
        };
      }
      const sid = this.activeSessionId;
      if (sid) {
        const updatedSessions = this.state.sessions.map((s) => {
          if (s.sessionId === sid) {
            const nextLabel = !s.serverLabel
              ? trimmed
              : s.serverLabel.split(' → ').pop() === trimmed
                ? s.serverLabel
                : `${s.serverLabel} → ${trimmed}`;
            return { ...s, serverLabel: nextLabel, endedAtMillis: now };
          }
          return s;
        });
        this.state = { ...this.state, sessions: updatedSessions };
      }
      if (existing || sid) {
        this.onStatePersisted(this.state);
      }
    }
    this.liveStatus = { ...this.liveStatus, serverLabel: trimmed, isPlaying: false, isBuffering: false };
  }

  onExternalPlayerDetected(externalHost?: string | null, reason?: string) {
    const now = this.clockMillis();
    if (this.isActivelyPlaying) {
      this.accumulateActiveWallTime(now);
      this.isActivelyPlaying = false;
    }
    this.lastPauseOrBufferTickMs = 0;
    this.liveStatus = {
      ...this.liveStatus,
      isPlaying: false,
      isBuffering: false,
      observability: 'externalRestricted',
      limitationReason:
        reason ||
        `Player externo (${externalHost || 'domínio cruzado'}) sem acesso autorizado a eventos HTML5; progresso real não contabilizado.`,
    };
  }

  onHtml5PlaybackSample(
    isPlaying: boolean,
    isBuffering: boolean,
    isAd: boolean,
    currentTimeSeconds: number,
    durationSeconds: number,
    pageUrl?: string | null,
    pageTitle?: string | null,
    serverLabel?: string | null
  ) {
    const now = this.clockMillis();
    if (!this.currentContent && pageUrl) {
      this.currentContent = ContentIdentifier.parseFromPage(pageUrl, pageTitle);
    }
    if (serverLabel && serverLabel !== this.currentServerLabel) {
      this.onServerChanged(serverLabel);
    }

    const content = this.currentContent;
    const dur = Number.isFinite(durationSeconds) && durationSeconds > 0 ? durationSeconds : 0;
    const pos = Number.isFinite(currentTimeSeconds) && currentTimeSeconds >= 0 ? currentTimeSeconds : 0;

    if (isAd) {
      this.stopActiveCounting(now, false);
      this.liveStatus = { ...this.liveStatus, isPlaying: false, isBuffering: false, limitationReason: 'Anúncio ignorado.' };
      return;
    }

    if (!isPlaying || isBuffering) {
      this.recordPauseOrBufferDelta(now, isBuffering);
      this.isActivelyPlaying = false;
      this.isBufferingState = isBuffering;
      this.lastPlaybackTickMs = 0;
      this.staleVideoPositionSinceMs = 0;
      if (pos > 0) this.lastVideoCurrentTime = pos;
      this.liveStatus = {
        ...this.liveStatus,
        contentId: content?.canonicalId ?? null,
        title: content?.title ?? null,
        isPlaying: false,
        isBuffering,
        currentTimeSeconds: pos,
        durationSeconds: dur,
        observability: content ? 'verifiedHTML5' : this.liveStatus.observability,
      };
      this.persistIfSessionActive();
      return;
    }

    if (!content) {
      this.stopActiveCounting(now, false);
      return;
    }

    const hasAdvanced = this.lastVideoCurrentTime < 0 || Math.abs(pos - this.lastVideoCurrentTime) >= 0.05;
    if (!hasAdvanced) {
      if (this.staleVideoPositionSinceMs === 0) this.staleVideoPositionSinceMs = now;
      if (now - this.staleVideoPositionSinceMs >= 2000) {
        this.isActivelyPlaying = false;
        this.lastPlaybackTickMs = 0;
        this.recordPauseOrBufferDelta(now, true);
        this.isBufferingState = true;
        this.liveStatus = { ...this.liveStatus, isPlaying: false, isBuffering: true, currentTimeSeconds: pos, durationSeconds: dur, observability: 'verifiedHTML5' };
        return;
      }
      this.liveStatus = { ...this.liveStatus, contentId: content.canonicalId, title: content.title, isPlaying: false, isBuffering: this.isBufferingState, currentTimeSeconds: pos, durationSeconds: dur, observability: 'verifiedHTML5' };
      return;
    } else {
      this.staleVideoPositionSinceMs = 0;
    }

    this.ensureActiveSession(content, dur, now);

    if (this.isActivelyPlaying && this.lastPlaybackTickMs > 0) {
      this.accumulateActiveWallTime(now, pos, dur);
    } else {
      this.isActivelyPlaying = true;
      this.isBufferingState = false;
      this.lastPlaybackTickMs = now;
      this.lastPauseOrBufferTickMs = 0;
      this.lastVideoCurrentTime = pos;
    }
  }

  onPlaybackEnded(currentTimeSeconds: number, durationSeconds: number) {
    const now = this.clockMillis();
    const content = this.currentContent;
    if (!content) return;
    this.ensureActiveSession(content, durationSeconds, now);
    if (this.isActivelyPlaying && this.lastPlaybackTickMs > 0) {
      this.accumulateActiveWallTime(now, currentTimeSeconds, durationSeconds);
    }
    const sid = this.activeSessionId;
    if (sid) {
      const session = this.state.sessions.find((s) => s.sessionId === sid);
      if (session) {
        const finalWatched = session.playbackSeconds;
        const dur = session.durationSeconds > 0 ? session.durationSeconds : durationSeconds;
        const isComp = dur > 0 && Number(finalWatched) >= dur * COMPLETION_THRESHOLD;
        const updatedSession = { ...session, endedAtMillis: now, completedInSession: isComp };
        const updatedSessions = this.state.sessions.map((s) => (s.sessionId === sid ? updatedSession : s));

        const existingProg = this.state.progressByContent[content.canonicalId] || {
          contentId: content.canonicalId,
          type: content.type,
          title: content.title,
          seriesId: content.seriesId,
          seriesTitle: content.seriesTitle,
          seasonNumber: content.seasonNumber,
          episodeNumber: content.episodeNumber,
          watchedSeconds: 0,
          lastPositionSeconds: 0,
          durationSeconds: dur,
          isCompleted: false,
          lastServer: this.currentServerLabel,
          lastUpdatedAtMillis: now,
        };

        const newWatched = Math.max(existingProg.watchedSeconds, finalWatched);
        const finalCompleted = existingProg.isCompleted || isComp || (dur > 0 && newWatched >= dur * COMPLETION_THRESHOLD);
        const updatedProg = {
          ...existingProg,
          watchedSeconds: newWatched,
          lastPositionSeconds: Math.max(existingProg.lastPositionSeconds, currentTimeSeconds),
          durationSeconds: dur > 0 ? dur : existingProg.durationSeconds,
          isCompleted: finalCompleted,
          lastServer: this.currentServerLabel || existingProg.lastServer,
          lastUpdatedAtMillis: now,
        };

        this.state = {
          ...this.state,
          sessions: updatedSessions,
          progressByContent: { ...this.state.progressByContent, [content.canonicalId]: updatedProg },
        };
        this.onStatePersisted(this.state);
      }
    }
    this.resetActiveRuntime();
  }

  flushActivePlayback(persistNow = false) {
    const now = this.clockMillis();
    if (this.isActivelyPlaying && this.lastPlaybackTickMs > 0) {
      this.accumulateActiveWallTime(now);
      this.lastPlaybackTickMs = now;
    }
    if (persistNow && this.activeSessionId) {
      this.onStatePersisted(this.state);
    }
  }

  private accumulateActiveWallTime(now: number, currentPos: number = -1.0, duration: number = 0.0) {
    if (!this.isActivelyPlaying || this.lastPlaybackTickMs <= 0) return;
    const deltaMs = now - this.lastPlaybackTickMs;
    this.lastPlaybackTickMs = now;
    if (deltaMs <= 0) return;

    const totalMs = deltaMs + this.fractionalPlaybackRemainderMs;
    const addedSeconds = Math.floor(totalMs / 1000);
    this.fractionalPlaybackRemainderMs = totalMs % 1000;
    if (addedSeconds <= 0) return;

    const sid = this.activeSessionId;
    const content = this.currentContent;
    if (!sid || !content) return;

    const session = this.state.sessions.find((s) => s.sessionId === sid);
    if (!session) return;

    const newPlaybackSec = session.playbackSeconds + addedSeconds;
    const maxPos = currentPos > 0 ? Math.max(session.maxPositionSeconds, currentPos) : session.maxPositionSeconds;
    const dur = duration > 0 ? duration : session.durationSeconds;
    const isComp = dur > 0 && newPlaybackSec >= dur * COMPLETION_THRESHOLD;

    const updatedSession = {
      ...session,
      playbackSeconds: newPlaybackSec,
      maxPositionSeconds: maxPos,
      durationSeconds: dur > 0 ? dur : session.durationSeconds,
      endedAtMillis: now,
      completedInSession: session.completedInSession || isComp,
    };

    const existingProg = this.state.progressByContent[content.canonicalId] || {
      contentId: content.canonicalId,
      type: content.type,
      title: content.title,
      seriesId: content.seriesId,
      seriesTitle: content.seriesTitle,
      seasonNumber: content.seasonNumber,
      episodeNumber: content.episodeNumber,
      watchedSeconds: 0,
      lastPositionSeconds: 0,
      durationSeconds: dur,
      isCompleted: false,
      lastServer: this.currentServerLabel,
      lastUpdatedAtMillis: now,
    };

    const newWatched = existingProg.watchedSeconds + addedSeconds;
    const finalCompleted = existingProg.isCompleted || isComp || (dur > 0 && newWatched >= dur * COMPLETION_THRESHOLD);
    const updatedProg = {
      ...existingProg,
      watchedSeconds: newWatched,
      lastPositionSeconds: currentPos > 0 ? Math.max(existingProg.lastPositionSeconds, currentPos) : existingProg.lastPositionSeconds,
      durationSeconds: dur > 0 ? dur : existingProg.durationSeconds,
      isCompleted: finalCompleted,
      lastServer: this.currentServerLabel || existingProg.lastServer,
      lastUpdatedAtMillis: now,
    };

    const updatedSessions = this.state.sessions.map((s) => (s.sessionId === sid ? updatedSession : s));
    this.state = {
      ...this.state,
      sessions: updatedSessions,
      progressByContent: { ...this.state.progressByContent, [content.canonicalId]: updatedProg },
    };

    if (currentPos > 0) {
      this.lastVideoCurrentTime = currentPos;
    }

    this.liveStatus = {
      ...this.liveStatus,
      contentId: content.canonicalId,
      title: content.title,
      isPlaying: true,
      isBuffering: false,
      currentTimeSeconds: currentPos > 0 ? currentPos : this.liveStatus.currentTimeSeconds,
      durationSeconds: dur > 0 ? dur : this.liveStatus.durationSeconds,
      activeSessionPlaybackSeconds: newPlaybackSec,
      observability: 'verifiedHTML5',
    };

    if (now - (this.lastPersistClockMs || 0) >= 3000) {
      this.lastPersistClockMs = now;
      this.onStatePersisted(this.state);
    }
  }

  private recordPauseOrBufferDelta(now: number, isBuffering: boolean) {
    if (this.isActivelyPlaying && this.lastPlaybackTickMs > 0) {
      this.accumulateActiveWallTime(now);
      this.isActivelyPlaying = false;
    }
    if (this.lastPauseOrBufferTickMs <= 0) {
      this.lastPauseOrBufferTickMs = now;
      return;
    }
    const deltaMs = now - this.lastPauseOrBufferTickMs;
    this.lastPauseOrBufferTickMs = now;
    if (deltaMs <= 0) return;
    const addedSec = Math.floor(deltaMs / 1000);
    if (addedSec <= 0) return;

    const sid = this.activeSessionId;
    if (!sid) return;
    const session = this.state.sessions.find((s) => s.sessionId === sid);
    if (!session) return;

    const updatedSession = isBuffering
      ? { ...session, bufferingSeconds: session.bufferingSeconds + addedSec, endedAtMillis: now }
      : { ...session, pausedSeconds: session.pausedSeconds + addedSec, endedAtMillis: now };

    const updatedSessions = this.state.sessions.map((s) => (s.sessionId === sid ? updatedSession : s));
    this.state = { ...this.state, sessions: updatedSessions };
  }

  private ensureActiveSession(content: ContentIdentifier, durationSeconds: number, now: number) {
    if (this.activeSessionId) return;
    const existingSession = this.state.sessions.find(
      (s) => s.contentId === content.canonicalId && now - s.endedAtMillis < 10 * 60 * 1000
    );
    if (existingSession) {
      this.activeSessionId = existingSession.sessionId;
      return;
    }
    const newSession: WatchSession = {
      sessionId: `sess_${Math.random().toString(36).slice(2, 11)}`,
      userId: this.state.userId,
      contentId: content.canonicalId,
      title: content.title,
      type: content.type,
      seriesId: content.seriesId,
      seriesTitle: content.seriesTitle,
      seasonNumber: content.seasonNumber,
      episodeNumber: content.episodeNumber,
      serverLabel: this.currentServerLabel,
      startedAtMillis: now,
      endedAtMillis: now,
      playbackSeconds: 0,
      pausedSeconds: 0,
      bufferingSeconds: 0,
      maxPositionSeconds: 0,
      durationSeconds,
      completedInSession: false,
      observability: 'verifiedHTML5',
    };
    this.state = {
      ...this.state,
      sessions: [newSession, ...this.state.sessions].slice(0, 50),
    };
    this.activeSessionId = newSession.sessionId;
  }

  private stopActiveCounting(now: number, buffering: boolean) {
    if (this.isActivelyPlaying) {
      this.accumulateActiveWallTime(now);
      this.isActivelyPlaying = false;
    }
    this.lastPlaybackTickMs = 0;
    this.lastPauseOrBufferTickMs = now;
    this.isBufferingState = buffering;
  }

  private persistIfSessionActive() {
    if (this.activeSessionId) {
      this.onStatePersisted(this.state);
    }
  }

  private resetActiveRuntime() {
    this.isActivelyPlaying = false;
    this.isBufferingState = false;
    this.lastPlaybackTickMs = 0;
    this.lastPauseOrBufferTickMs = 0;
    this.activeSessionId = null;
    this.lastVideoCurrentTime = -1.0;
    this.staleVideoPositionSinceMs = 0;
    this.fractionalPlaybackRemainderMs = 0;
  }
}

export function formatCompactDuration(totalSeconds: number): string {
  if (!totalSeconds || totalSeconds <= 0) return '0h';
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  if (hours > 0 && minutes > 0) return `${hours}h ${minutes}m`;
  if (hours > 0) return `${hours}h`;
  if (minutes > 0) return `${minutes}m`;
  return `${Math.floor(totalSeconds)}s`;
}

export function formatClockSeconds(seconds: number): string {
  const total = Math.max(Math.floor(seconds), 0);
  const h = Math.floor(total / 3600);
  const m = Math.floor((total % 3600) / 60);
  const s = total % 60;
  if (h > 0) {
    return `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  }
  return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}
