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
  return {
    moviesCompletedCount,
    episodesCompletedCount,
    seriesCompletedCount,
    totalWatchedSeconds,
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

export function parseContentIdentifier(url?: string | null, pageTitle?: string | null): ContentIdentifier | null {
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
}

export class RealPlaybackTracker {
  public state: UserPlaybackState;
  public liveStatus: LivePlaybackStatus = createDefaultLiveStatus();
  private onStatePersisted: (state: UserPlaybackState) => void;

  constructor(initialState: UserPlaybackState, onStatePersisted: (state: UserPlaybackState) => void) {
    this.state = initialState;
    this.onStatePersisted = onStatePersisted;
  }

  loadUserState(newState: UserPlaybackState) {
    this.state = newState;
    this.liveStatus = createDefaultLiveStatus();
  }

  clearHistory() {
    this.state = createEmptyPlaybackState(this.state.userId);
    this.liveStatus = createDefaultLiveStatus();
    this.onStatePersisted(this.state);
  }

  onPageOpened(url: string, title: string, isEmbeddedRestricted = false) {
    const parsed = parseContentIdentifier(url, title);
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

  onExternalPlayerDetected(host: string | null, reason?: string) {
    this.liveStatus = {
      ...this.liveStatus,
      isPlaying: false,
      isBuffering: false,
      observability: 'externalRestricted',
      limitationReason:
        reason ||
        `Player externo (${host || 'domínio cruzado'}) sem acesso autorizado a eventos HTML5; progresso real não contabilizado.`,
    };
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
