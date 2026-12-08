import {
  cleanBookmarkTitle,
  inferredContentKind,
  normalizedBookmarkKey,
} from '../config/cinemaConstants';
import {
  createEmptyPlaybackState,
  DEFAULT_USER_ID,
  DEFAULT_USER_NAME,
  type UserPlaybackState,
  type UserProfileRecord,
} from '../tracking/playbackTracker';

export interface BookmarkItem {
  title: string;
  url: string;
  addedAtMillis: number;
  contentKind?: 'movie' | 'series' | 'item';
}

export interface UserPreferences {
  adBlockEnabled: boolean;
  strictRedirectBlock: boolean;
  mobileOptimizationEnabled: boolean;
  desktopModeEnabled: boolean;
  pictureInPictureEnabled: boolean;
  totalBlockedCount: number;
  bookmarks: BookmarkItem[];
  searchHistory: string[];
  profiles: UserProfileRecord[];
  activeUserId: string;
}

const KEYS = {
  adBlockEnabled: 'dns_ad_block_enabled',
  strictRedirectBlock: 'dns_strict_redirect_block',
  mobileOptimizationEnabled: 'dns_mobile_optimization_enabled',
  desktopModeEnabled: 'dns_desktop_mode_enabled',
  pictureInPictureEnabled: 'dns_pip_enabled',
  totalBlockedCount: 'dns_total_blocked_count',
  bookmarksJSON: 'dns_bookmarks_json',
  searchHistory: 'dns_search_history',
  userProfilesJSON: 'dns_user_profiles_json',
  activeUserId: 'dns_active_user_id',
  hasCompletedInitialAccess: 'dns_has_completed_initial_access',
  playbackStateKey(userId: string) {
    const safe = userId.toLowerCase().replace(/[^a-z0-9_-]/g, '_');
    return `dns_playback_state_${safe || DEFAULT_USER_ID}`;
  },
};

export function defaultProfile(): UserProfileRecord {
  return {
    userId: DEFAULT_USER_ID,
    displayName: DEFAULT_USER_NAME,
    createdAtMillis: 0,
  };
}

function readBool(key: string, fallback: boolean): boolean {
  try {
    const raw = localStorage.getItem(key);
    if (raw === null) return fallback;
    return raw === 'true';
  } catch {
    return fallback;
  }
}

function writeBool(key: string, value: boolean) {
  try {
    localStorage.setItem(key, value ? 'true' : 'false');
  } catch {
    // ignore
  }
}

function readJSON<T>(key: string, fallback: T): T {
  try {
    const raw = localStorage.getItem(key);
    if (!raw) return fallback;
    return JSON.parse(raw) as T;
  } catch {
    return fallback;
  }
}

function writeJSON(key: string, value: unknown) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // ignore
  }
}

export const userPreferencesRepository = {
  loadPreferences(): UserPreferences {
    const profiles = this.loadProfiles();
    let storedActive = DEFAULT_USER_ID;
    try {
      storedActive = localStorage.getItem(KEYS.activeUserId) || profiles[0].userId;
    } catch {
      storedActive = profiles[0].userId;
    }
    const activeId = profiles.find((p) => p.userId === storedActive)?.userId ?? profiles[0].userId;

    let totalBlocked = 0;
    try {
      totalBlocked = Number.parseInt(localStorage.getItem(KEYS.totalBlockedCount) || '0', 10) || 0;
    } catch {
      totalBlocked = 0;
    }

    return {
      adBlockEnabled: readBool(KEYS.adBlockEnabled, true),
      strictRedirectBlock: readBool(KEYS.strictRedirectBlock, true),
      mobileOptimizationEnabled: readBool(KEYS.mobileOptimizationEnabled, true),
      desktopModeEnabled: readBool(KEYS.desktopModeEnabled, false),
      pictureInPictureEnabled: readBool(KEYS.pictureInPictureEnabled, true),
      totalBlockedCount: totalBlocked,
      bookmarks: readJSON<BookmarkItem[]>(KEYS.bookmarksJSON, []),
      searchHistory: readJSON<string[]>(KEYS.searchHistory, []),
      profiles,
      activeUserId: activeId,
    };
  },

  loadProfiles(): UserProfileRecord[] {
    const decoded = readJSON<UserProfileRecord[]>(KEYS.userProfilesJSON, []);
    return decoded.length > 0 ? decoded : [defaultProfile()];
  },

  switchUserProfile(userId: string): string {
    const profiles = this.loadProfiles();
    if (profiles.some((p) => p.userId === userId)) {
      try {
        localStorage.setItem(KEYS.activeUserId, userId);
      } catch {
        // ignore
      }
      return userId;
    }
    return profiles[0].userId;
  },

  createUserProfile(displayName: string): { created: UserProfileRecord; all: UserProfileRecord[] } {
    const cleanName = displayName.trim().slice(0, 28) || 'Novo Perfil';
    const created: UserProfileRecord = {
      userId: `user_${Math.random().toString(36).slice(2, 10)}`,
      displayName: cleanName,
      createdAtMillis: Date.now(),
    };
    const current = this.loadProfiles();
    const limited = [...current, created].slice(0, 8);
    writeJSON(KEYS.userProfilesJSON, limited);
    try {
      localStorage.setItem(KEYS.activeUserId, created.userId);
    } catch {
      // ignore
    }
    return { created, all: limited };
  },

  loadPlaybackState(userId: string): UserPlaybackState {
    return readJSON<UserPlaybackState>(KEYS.playbackStateKey(userId), createEmptyPlaybackState(userId));
  },

  savePlaybackState(state: UserPlaybackState) {
    writeJSON(KEYS.playbackStateKey(state.userId), state);
  },

  clearPlaybackHistory(userId: string) {
    try {
      localStorage.removeItem(KEYS.playbackStateKey(userId));
    } catch {
      // ignore
    }
  },

  setAdBlockEnabled(enabled: boolean) {
    writeBool(KEYS.adBlockEnabled, enabled);
  },

  setStrictRedirectBlock(enabled: boolean) {
    writeBool(KEYS.strictRedirectBlock, enabled);
  },

  setMobileOptimizationEnabled(enabled: boolean) {
    writeBool(KEYS.mobileOptimizationEnabled, enabled);
  },

  setDesktopModeEnabled(enabled: boolean) {
    writeBool(KEYS.desktopModeEnabled, enabled);
  },

  setPictureInPictureEnabled(enabled: boolean) {
    writeBool(KEYS.pictureInPictureEnabled, enabled);
  },

  loadHasCompletedInitialAccess(): boolean {
    return readBool(KEYS.hasCompletedInitialAccess, false);
  },

  setHasCompletedInitialAccess(completed: boolean) {
    writeBool(KEYS.hasCompletedInitialAccess, completed);
  },

  toggleBookmark(title: string, url: string): { added: boolean; updated: BookmarkItem[] } {
    const current = readJSON<BookmarkItem[]>(KEYS.bookmarksJSON, []);
    const key = normalizedBookmarkKey(url);
    const existingIdx = current.findIndex((item) => normalizedBookmarkKey(item.url) === key);
    if (existingIdx >= 0) {
      const updated = current.filter((_, idx) => idx !== existingIdx);
      writeJSON(KEYS.bookmarksJSON, updated);
      return { added: false, updated };
    }
    const item: BookmarkItem = {
      title: cleanBookmarkTitle(title, url),
      url,
      addedAtMillis: Date.now(),
      contentKind: inferredContentKind(url),
    };
    const updated = [item, ...current];
    writeJSON(KEYS.bookmarksJSON, updated);
    return { added: true, updated };
  },

  removeBookmark(url: string): BookmarkItem[] {
    const key = normalizedBookmarkKey(url);
    const updated = readJSON<BookmarkItem[]>(KEYS.bookmarksJSON, []).filter(
      (item) => normalizedBookmarkKey(item.url) !== key
    );
    writeJSON(KEYS.bookmarksJSON, updated);
    return updated;
  },
};
