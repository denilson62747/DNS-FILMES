import Foundation

struct BookmarkItem: Codable, Identifiable, Equatable {
    var id: String { url }
    let title: String
    let url: String
    let addedAtMillis: Int64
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

        return UserPreferences(
            adBlockEnabled: adBlock,
            strictRedirectBlock: strictRedirect,
            mobileOptimizationEnabled: mobileOpt,
            desktopModeEnabled: desktopMode,
            pictureInPictureEnabled: pipEnabled,
            totalBlockedCount: totalBlocked,
            bookmarks: bookmarks,
            searchHistory: searchHistory
        )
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

    func toggleBookmark(title: String, url: String) -> (added: Bool, updated: [BookmarkItem]) {
        var current = decodeBookmarks()
        if let idx = current.firstIndex(where: { $0.url == url }) {
            current.remove(at: idx)
            encodeBookmarks(current)
            return (false, current)
        } else {
            let item = BookmarkItem(
                title: title.isEmpty ? url : title,
                url: url,
                addedAtMillis: Int64(Date().timeIntervalSince1970 * 1000)
            )
            current.insert(item, at: 0)
            encodeBookmarks(current)
            return (true, current)
        }
    }

    func removeBookmark(url: String) -> [BookmarkItem] {
        let updated = decodeBookmarks().filter { $0.url != url }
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
