import Foundation

struct BookmarkItem: Codable, Identifiable, Equatable {
    var id: String { AdBlockEngine.normalizedBookmarkKey(url) }
    let title: String
    let url: String
    let addedAtMillis: Int64
    let contentKind: String?

    init(title: String, url: String, addedAtMillis: Int64, contentKind: String? = nil) {
        self.title = title
        self.url = url
        self.addedAtMillis = addedAtMillis
        self.contentKind = contentKind
    }

    var resolvedKind: String {
        contentKind ?? AdBlockEngine.inferredContentKind(for: url)
    }
}

struct UserPreferences: Equatable {
    var adBlockEnabled: Bool = true
    var strictRedirectBlock: Bool = true
    var mobileOptimizationEnabled: Bool = true
    var desktopModeEnabled: Bool = false
    var pictureInPictureEnabled: Bool = true
    var totalBlockedCount: Int = 0
    var bookmarks: [BookmarkItem] = []
    var searchHistory: [String] = []
    var profiles: [UserProfileRecord] = [UserPreferencesRepository.defaultProfile()]
    var activeUserId: String = UserPlaybackState.defaultUserId
}

final class UserPreferencesRepository {

    private enum Keys {
        static let adBlockEnabled = "dns_ad_block_enabled"
        static let strictRedirectBlock = "dns_strict_redirect_block"
        static let mobileOptimizationEnabled = "dns_mobile_optimization_enabled"
        static let desktopModeEnabled = "dns_desktop_mode_enabled"
        static let pictureInPictureEnabled = "dns_pip_enabled"
        static let totalBlockedCount = "dns_total_blocked_count"
        static let bookmarksJSON = "dns_bookmarks_json"
        static let searchHistory = "dns_search_history"
        static let userProfilesJSON = "dns_user_profiles_json"
        static let activeUserId = "dns_active_user_id"
        static let hasCompletedInitialAccess = "dns_has_completed_initial_access"

        static func playbackStateKey(for userId: String) -> String {
            let safe = userId.lowercased()
                .replacingOccurrences(of: "[^a-z0-9_-]", with: "_", options: .regularExpression)
            return "dns_playback_state_\(safe.isEmpty ? UserPlaybackState.defaultUserId : safe)"
        }
    }

    static func defaultProfile() -> UserProfileRecord {
        UserProfileRecord(
            userId: UserPlaybackState.defaultUserId,
            displayName: UserPlaybackState.defaultUserName,
            createdAtMillis: 0
        )
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadPreferences() -> UserPreferences {
        let adBlock = defaults.object(forKey: Keys.adBlockEnabled) as? Bool ?? true
        let strictRedirect = defaults.object(forKey: Keys.strictRedirectBlock) as? Bool ?? true
        let mobileOpt = defaults.object(forKey: Keys.mobileOptimizationEnabled) as? Bool ?? true
        let desktopMode = defaults.object(forKey: Keys.desktopModeEnabled) as? Bool ?? false
        let pipEnabled = defaults.object(forKey: Keys.pictureInPictureEnabled) as? Bool ?? true
        let totalBlocked = defaults.integer(forKey: Keys.totalBlockedCount)
        let bookmarks = decodeBookmarks()
        let searchHistory = defaults.stringArray(forKey: Keys.searchHistory) ?? []
        let profiles = loadProfiles()
        let storedActive = defaults.string(forKey: Keys.activeUserId)
        let activeId = profiles.first(where: { $0.userId == storedActive })?.userId ?? profiles[0].userId

        return UserPreferences(
            adBlockEnabled: adBlock,
            strictRedirectBlock: strictRedirect,
            mobileOptimizationEnabled: mobileOpt,
            desktopModeEnabled: desktopMode,
            pictureInPictureEnabled: pipEnabled,
            totalBlockedCount: totalBlocked,
            bookmarks: bookmarks,
            searchHistory: searchHistory,
            profiles: profiles,
            activeUserId: activeId
        )
    }

    func loadProfiles() -> [UserProfileRecord] {
        guard let data = defaults.data(forKey: Keys.userProfilesJSON),
              let decoded = try? JSONDecoder().decode([UserProfileRecord].self, from: data),
              !decoded.isEmpty else {
            return [Self.defaultProfile()]
        }
        return decoded
    }

    func switchUserProfile(userId: String) -> String {
        let profiles = loadProfiles()
        if profiles.contains(where: { $0.userId == userId }) {
            defaults.set(userId, forKey: Keys.activeUserId)
            return userId
        }
        return profiles[0].userId
    }

    func createUserProfile(displayName: String) -> (created: UserProfileRecord, all: [UserProfileRecord]) {
        let cleanName = String(displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
        let finalName = cleanName.isEmpty ? "Novo Perfil" : cleanName
        let created = UserProfileRecord(
            userId: "user_\(String(UUID().uuidString.prefix(8)).lowercased())",
            displayName: finalName,
            createdAtMillis: Int64(Date().timeIntervalSince1970 * 1000)
        )
        var current = loadProfiles()
        current.append(created)
        let limited = Array(current.prefix(8))
        if let data = try? JSONEncoder().encode(limited) {
            defaults.set(data, forKey: Keys.userProfilesJSON)
        }
        defaults.set(created.userId, forKey: Keys.activeUserId)
        return (created, limited)
    }

    func loadPlaybackState(userId: String) -> UserPlaybackState {
        let key = Keys.playbackStateKey(for: userId)
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(UserPlaybackState.self, from: data) else {
            return UserPlaybackState(userId: userId)
        }
        return decoded
    }

    func savePlaybackState(_ state: UserPlaybackState) {
        let key = Keys.playbackStateKey(for: state.userId)
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: key)
        }
    }

    func clearPlaybackHistory(userId: String) {
        let key = Keys.playbackStateKey(for: userId)
        defaults.removeObject(forKey: key)
    }

    func addSearchHistory(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var current = defaults.stringArray(forKey: Keys.searchHistory) ?? []
        current.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        current.insert(trimmed, at: 0)
        let limited = Array(current.prefix(12))
        defaults.set(limited, forKey: Keys.searchHistory)
    }

    func removeSearchHistoryItem(_ query: String) {
        var current = defaults.stringArray(forKey: Keys.searchHistory) ?? []
        current.removeAll { $0.caseInsensitiveCompare(query) == .orderedSame }
        defaults.set(current, forKey: Keys.searchHistory)
    }

    func clearSearchHistory() {
        defaults.removeObject(forKey: Keys.searchHistory)
    }

    func setAdBlockEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.adBlockEnabled)
    }

    func setStrictRedirectBlock(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.strictRedirectBlock)
    }

    func setMobileOptimizationEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.mobileOptimizationEnabled)
    }

    func setDesktopModeEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.desktopModeEnabled)
    }

    func setPictureInPictureEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.pictureInPictureEnabled)
    }

    func incrementTotalBlockedCount(by delta: Int = 1) {
        let current = defaults.integer(forKey: Keys.totalBlockedCount)
        defaults.set(current + delta, forKey: Keys.totalBlockedCount)
    }

    func loadHasCompletedInitialAccess() -> Bool {
        defaults.bool(forKey: Keys.hasCompletedInitialAccess)
    }

    func setHasCompletedInitialAccess(_ completed: Bool) {
        defaults.set(completed, forKey: Keys.hasCompletedInitialAccess)
    }

    func toggleBookmark(title: String, url: String) -> (added: Bool, updated: [BookmarkItem]) {
        var current = decodeBookmarks()
        let key = AdBlockEngine.normalizedBookmarkKey(url)
        if let idx = current.firstIndex(where: { AdBlockEngine.normalizedBookmarkKey($0.url) == key }) {
            current.remove(at: idx)
            encodeBookmarks(current)
            return (false, current)
        } else {
            let cleanTitle = AdBlockEngine.cleanBookmarkTitle(title, urlString: url)
            let item = BookmarkItem(
                title: cleanTitle,
                url: url,
                addedAtMillis: Int64(Date().timeIntervalSince1970 * 1000),
                contentKind: AdBlockEngine.inferredContentKind(for: url)
            )
            current.insert(item, at: 0)
            encodeBookmarks(current)
            return (true, current)
        }
    }

    func removeBookmark(url: String) -> [BookmarkItem] {
        let key = AdBlockEngine.normalizedBookmarkKey(url)
        let updated = decodeBookmarks().filter { AdBlockEngine.normalizedBookmarkKey($0.url) != key }
        encodeBookmarks(updated)
        return updated
    }

    private func decodeBookmarks() -> [BookmarkItem] {
        guard let data = defaults.data(forKey: Keys.bookmarksJSON) else {
            return []
        }
        return (try? JSONDecoder().decode([BookmarkItem].self, from: data)) ?? []
    }

    private func encodeBookmarks(_ items: [BookmarkItem]) {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: Keys.bookmarksJSON)
        }
    }
}
