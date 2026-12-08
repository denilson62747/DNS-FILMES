import Foundation

enum ContentType: String, Codable, Equatable {
    case movie
    case episode
}

enum PlaybackObservability: String, Codable, Equatable {
    case none
    case verifiedHTML5
    case externalRestricted
}

struct UserProfileRecord: Codable, Identifiable, Equatable {
    var id: String { userId }
    let userId: String
    let displayName: String
    let createdAtMillis: Int64
}

struct ContentIdentifier: Equatable {
    let canonicalId: String
    let type: ContentType
    let title: String
    let seriesId: String?
    let seriesTitle: String?
    let seasonNumber: Int?
    let episodeNumber: Int?

    static func parseFromPage(url: String?, pageTitle: String?) -> ContentIdentifier? {
        guard let url, !url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        let cleanUrl = url
            .components(separatedBy: "#").first?
            .components(separatedBy: "?").first?
            .trimmingCharacters(in: CharacterSet(charactersIn: "/")) ?? url
        let sanitizedTitle = sanitizeTitle(pageTitle)

        // 1. Canonical /serie(s)/<slug>/temporada-N/episodio-M
        if let match = firstMatch(
            pattern: #"/series?/([^/?#]+)/temporada-(\d+)/episodio-(\d+)"#,
            in: cleanUrl
        ), match.count >= 4 {
            let seriesSlug = normalizeSlug(match[1])
            if !seriesSlug.isEmpty,
               let season = Int(match[2]),
               let episode = Int(match[3]) {
                let seriesName = humanizeSlug(seriesSlug)
                let displayTitle = sanitizedTitle.isEmpty ? "\(seriesName) \(season)x\(episode)" : sanitizedTitle
                return ContentIdentifier(
                    canonicalId: "series:\(seriesSlug):s\(season):e\(episode)",
                    type: .episode,
                    title: displayTitle,
                    seriesId: "series:\(seriesSlug)",
                    seriesTitle: seriesName,
                    seasonNumber: season,
                    episodeNumber: episode
                )
            }
        }

        // 2. /episodio(s)/<slug>
        if let match = firstMatch(
            pattern: #"/episodios?/([^/?#]+)"#,
            in: cleanUrl
        ), match.count >= 2 {
            let epSlug = normalizeSlug(match[1])
            if !epSlug.isEmpty {
                let seMatch = firstMatch(pattern: #"(\d+)\s*[xX]\s*(\d+)"#, in: epSlug)
                    ?? firstMatch(pattern: #"(\d+)\s*[xX]\s*(\d+)"#, in: sanitizedTitle)
                let season = (seMatch?.count ?? 0) >= 3 ? (Int(seMatch![1]) ?? 1) : 1
                let episode = (seMatch?.count ?? 0) >= 3 ? (Int(seMatch![2]) ?? 1) : 1
                let stripped = regexReplace(pattern: #"-?\d+x\d+.*$"#, in: epSlug, with: "")
                let seriesSlug = stripped.isEmpty ? epSlug : stripped
                let seriesName = humanizeSlug(seriesSlug)
                let displayTitle = sanitizedTitle.isEmpty ? "\(seriesName) \(season)x\(episode)" : sanitizedTitle
                return ContentIdentifier(
                    canonicalId: "series:\(seriesSlug):s\(season):e\(episode)",
                    type: .episode,
                    title: displayTitle,
                    seriesId: "series:\(seriesSlug)",
                    seriesTitle: seriesName,
                    seasonNumber: season,
                    episodeNumber: episode
                )
            }
        }

        // 3. Movie URL (/filme/<slug> or /assistir/<slug>)
        if let match = firstMatch(
            pattern: #"/(?:filme|assistir)/([^/?#]+)"#,
            in: cleanUrl
        ), match.count >= 2 {
            let movieSlug = normalizeSlug(match[1])
            if !movieSlug.isEmpty && !isCatalogPath(cleanUrl) {
                return ContentIdentifier(
                    canonicalId: "movie:\(movieSlug)",
                    type: .movie,
                    title: sanitizedTitle.isEmpty ? humanizeSlug(movieSlug) : sanitizedTitle,
                    seriesId: nil,
                    seriesTitle: nil,
                    seasonNumber: nil,
                    episodeNumber: nil
                )
            }
        }

        // 4. Series root URL with NxM in page title
        if let match = firstMatch(
            pattern: #"/series?/([^/?#]+)"#,
            in: cleanUrl
        ), match.count >= 2 {
            let seriesSlug = normalizeSlug(match[1])
            if !seriesSlug.isEmpty,
               let seMatch = firstMatch(pattern: #"(\d+)\s*[xX]\s*(\d+)"#, in: sanitizedTitle),
               seMatch.count >= 3 {
                let season = Int(seMatch[1]) ?? 1
                let episode = Int(seMatch[2]) ?? 1
                let seriesName = humanizeSlug(seriesSlug)
                return ContentIdentifier(
                    canonicalId: "series:\(seriesSlug):s\(season):e\(episode)",
                    type: .episode,
                    title: sanitizedTitle.isEmpty ? "\(seriesName) \(season)x\(episode)" : sanitizedTitle,
                    seriesId: "series:\(seriesSlug)",
                    seriesTitle: seriesName,
                    seasonNumber: season,
                    episodeNumber: episode
                )
            }
        }

        return nil
    }

    private static func isCatalogPath(_ cleanUrl: String) -> Bool {
        let lower = cleanUrl.lowercased()
        return lower.hasSuffix("/filmes") ||
            lower.hasSuffix("/filmes-online") ||
            lower.hasSuffix("/series") ||
            lower.hasSuffix("/series-online") ||
            lower.contains("/genero/") ||
            lower.contains("/lancamentos")
    }

    private static func normalizeSlug(_ raw: String) -> String {
        let replaced = regexReplace(pattern: #"[^a-z0-9-]+"#, in: raw.lowercased(), with: "-")
        return replaced.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    private static func humanizeSlug(_ slug: String) -> String {
        slug.split(separator: "-")
            .filter { !$0.isEmpty }
            .map { part in
                part.prefix(1).uppercased() + part.dropFirst()
            }
            .joined(separator: " ")
    }

    private static func sanitizeTitle(_ raw: String?) -> String {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ""
        }
        var res = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        res = regexReplace(pattern: #"(pobreflix(\s*tv)?(\.(now|com|tv|biz))?|denflix|dns\s*filme)"#, in: res, with: "")
        res = regexReplace(pattern: #"\s*[-|–]\s*$"#, in: res, with: "")
        res = regexReplace(pattern: #"^assistir\s+"#, in: res, with: "")
        res = regexReplace(pattern: #"\s+online(\s+gr[aá]tis)?(\s+em\s+hd)?$"#, in: res, with: "")
        res = regexReplace(pattern: #"\s*[-|–]\s*$"#, in: res, with: "")
        return res.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstMatch(pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else {
            return nil
        }
        var groups: [String] = []
        for idx in 0..<match.numberOfRanges {
            let r = match.range(at: idx)
            if r.location != NSNotFound, let swiftRange = Range(r, in: text) {
                groups.append(String(text[swiftRange]))
            } else {
                groups.append("")
            }
        }
        return groups
    }

    private static func regexReplace(pattern: String, in text: String, with replacement: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return text
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: replacement)
    }
}

struct ContentProgress: Codable, Identifiable, Equatable {
    var id: String { contentId }
    let contentId: String
    let type: ContentType
    var title: String
    var seriesId: String?
    var seriesTitle: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var watchedSeconds: Int64
    var lastPositionSeconds: Double
    var durationSeconds: Double
    var isCompleted: Bool
    var lastServer: String?
    var lastUpdatedAtMillis: Int64

    var completionRatio: Double {
        guard durationSeconds > 0 else { return 0.0 }
        return min(max(Double(watchedSeconds) / durationSeconds, 0.0), 1.0)
    }
}

struct WatchSession: Codable, Identifiable, Equatable {
    var id: String { sessionId }
    let sessionId: String
    let userId: String
    let contentId: String
    let title: String
    let type: ContentType
    let seriesId: String?
    let seriesTitle: String?
    let seasonNumber: Int?
    let episodeNumber: Int?
    var serverLabel: String?
    let startedAtMillis: Int64
    var endedAtMillis: Int64
    var playbackSeconds: Int64
    var pausedSeconds: Int64
    var bufferingSeconds: Int64
    var maxPositionSeconds: Double
    var durationSeconds: Double
    var completedInSession: Bool
    var observability: PlaybackObservability
    var limitationReason: String?
}

struct UserPlaybackState: Codable, Equatable {
    static let defaultUserId = "principal"
    static let defaultUserName = "Perfil Principal"
    static let completionThreshold = 0.90

    let userId: String
    var progressByContent: [String: ContentProgress]
    var sessions: [WatchSession]

    init(
        userId: String = UserPlaybackState.defaultUserId,
        progressByContent: [String: ContentProgress] = [:],
        sessions: [WatchSession] = []
    ) {
        self.userId = userId
        self.progressByContent = progressByContent
        self.sessions = sessions
    }

    var moviesCompletedCount: Int {
        progressByContent.values.filter { $0.type == .movie && $0.isCompleted }.count
    }

    var episodesCompletedCount: Int {
        progressByContent.values.filter { $0.type == .episode && $0.isCompleted }.count
    }

    var seriesCompletedCount: Int {
        let completedSeriesIds = progressByContent.values
            .filter { $0.type == .episode && $0.isCompleted }
            .map { $0.seriesId ?? $0.contentId }
        return Set(completedSeriesIds).count
    }

    var totalWatchedSeconds: Int64 {
        progressByContent.values.reduce(0) { $0 + $1.watchedSeconds }
    }

    var hoursWatched: Int {
        Int(totalWatchedSeconds / 3600)
    }
}

struct LivePlaybackStatus: Equatable {
    var contentId: String? = nil
    var title: String? = nil
    var isPlaying: Bool = false
    var isBuffering: Bool = false
    var serverLabel: String? = nil
    var currentTimeSeconds: Double = 0.0
    var durationSeconds: Double = 0.0
    var observability: PlaybackObservability = .none
    var limitationReason: String? = nil
    var activeSessionPlaybackSeconds: Int64 = 0
}

final class RealPlaybackTracker {
    private static let maxSingleTickSeconds: Int64 = 30
    private static let maxStoredSessions = 100

    private(set) var state: UserPlaybackState
    private(set) var liveStatus = LivePlaybackStatus()

    private let clockMillis: () -> Int64
    private let onStatePersisted: (UserPlaybackState) -> Void

    private var currentContent: ContentIdentifier?
    private var currentServerLabel: String?
    private var activeSessionId: String?

    private var isActivelyPlaying: Bool = false
    private var isBufferingState: Bool = false
    private var lastPlaybackTickMs: Int64 = 0
    private var lastPauseOrBufferTickMs: Int64 = 0
    private var lastVideoCurrentTime: Double = -1.0
    private var staleVideoPositionSinceMs: Int64 = 0
    private var fractionalPlaybackRemainderMs: Int64 = 0
    private var lastPersistClockMs: Int64 = 0

    init(
        initialState: UserPlaybackState = UserPlaybackState(),
        clockMillis: @escaping () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) },
        onStatePersisted: @escaping (UserPlaybackState) -> Void = { _ in }
    ) {
        self.state = initialState
        self.clockMillis = clockMillis
        self.onStatePersisted = onStatePersisted
    }

    func loadUserState(_ newState: UserPlaybackState) {
        flushActivePlayback(persistNow: true)
        resetActiveRuntime()
        state = newState
        liveStatus = LivePlaybackStatus()
    }

    func clearHistory() {
        resetActiveRuntime()
        state = UserPlaybackState(userId: state.userId)
        liveStatus = LivePlaybackStatus()
        onStatePersisted(state)
    }

    func onPageOpened(url: String?, title: String?) {
        let parsed = ContentIdentifier.parseFromPage(url: url, pageTitle: title)
        if let parsed, parsed.canonicalId == currentContent?.canonicalId {
            if !parsed.title.isEmpty && parsed.title != currentContent?.title {
                currentContent = parsed
                liveStatus.title = parsed.title
            }
            return
        }
        flushActivePlayback(persistNow: true)
        resetActiveRuntime()
        currentContent = parsed
        liveStatus = LivePlaybackStatus(
            contentId: parsed?.canonicalId,
            title: parsed?.title,
            observability: .none
        )
    }

    func onServerChanged(_ serverLabel: String?) {
        guard let trimmed = serverLabel?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return
        }
        if trimmed == currentServerLabel { return }
        let now = clockMillis()
        if isActivelyPlaying {
            accumulateActiveWallTime(now: now)
            isActivelyPlaying = false
        }
        currentServerLabel = trimmed
        lastVideoCurrentTime = -1.0
        staleVideoPositionSinceMs = 0

        if let cid = currentContent?.canonicalId {
            if var existing = state.progressByContent[cid] {
                existing.lastServer = trimmed
                existing.lastUpdatedAtMillis = now
                state.progressByContent[cid] = existing
            }
            if let sid = activeSessionId,
               let idx = state.sessions.firstIndex(where: { $0.sessionId == sid }) {
                var sess = state.sessions[idx]
                sess.serverLabel = mergeServerLabel(existing: sess.serverLabel, next: trimmed)
                sess.endedAtMillis = now
                state.sessions[idx] = sess
            }
            if state.progressByContent[cid] != nil || activeSessionId != nil {
                onStatePersisted(state)
            }
        }
        liveStatus.serverLabel = trimmed
        liveStatus.isPlaying = false
        liveStatus.isBuffering = false
    }

    func onExternalPlayerDetected(externalHost: String?, reason: String) {
        let now = clockMillis()
        if isActivelyPlaying {
            accumulateActiveWallTime(now: now)
            isActivelyPlaying = false
        }
        lastPauseOrBufferTickMs = 0
        liveStatus.isPlaying = false
        liveStatus.isBuffering = false
        liveStatus.observability = .externalRestricted
        liveStatus.limitationReason = reason.isEmpty
            ? "Player externo (\(externalHost ?? "domínio cruzado")) sem acesso autorizado a eventos HTML5; progresso real não contabilizado."
            : reason
    }

    func onHtml5PlaybackSample(
        isPlaying: Bool,
        isBuffering: Bool,
        isAd: Bool,
        currentTimeSeconds: Double,
        durationSeconds: Double,
        pageUrl: String? = nil,
        pageTitle: String? = nil,
        serverLabel: String? = nil
    ) {
        let now = clockMillis()

        if currentContent == nil, let pageUrl, !pageUrl.isEmpty {
            currentContent = ContentIdentifier.parseFromPage(url: pageUrl, pageTitle: pageTitle)
        }
        if let serverLabel, !serverLabel.isEmpty, serverLabel != currentServerLabel {
            onServerChanged(serverLabel)
        }

        let validDuration = (durationSeconds.isFinite && durationSeconds > 0) ? durationSeconds : 0.0
        let validPosition = (currentTimeSeconds.isFinite && currentTimeSeconds >= 0) ? currentTimeSeconds : 0.0

        // 1. Never count ads
        if isAd {
            stopActiveCounting(now: now, paused: false, buffering: false)
            liveStatus.isPlaying = false
            liveStatus.isBuffering = false
            liveStatus.limitationReason = "Anúncio ignorado da contabilização."
            return
        }

        // 2. Never count paused or buffering
        if !isPlaying || isBuffering {
            recordPauseOrBufferDelta(now: now, isBuffering: isBuffering)
            isActivelyPlaying = false
            isBufferingState = isBuffering
            lastPlaybackTickMs = 0
            staleVideoPositionSinceMs = 0
            if validPosition > 0 {
                lastVideoCurrentTime = validPosition
            }
            liveStatus.contentId = currentContent?.canonicalId
            liveStatus.title = currentContent?.title
            liveStatus.isPlaying = false
            liveStatus.isBuffering = isBuffering
            liveStatus.currentTimeSeconds = validPosition
            liveStatus.durationSeconds = validDuration
            if currentContent != nil {
                liveStatus.observability = .verifiedHTML5
            }
            liveStatus.limitationReason = validDuration <= 0 ? "Duração real indisponível; conclusão não presumida." : nil
            persistIfSessionActive()
            return
        }

        guard let content = currentContent else {
            stopActiveCounting(now: now, paused: false, buffering: false)
            return
        }

        // 3. Require genuine currentTime progression (2s frozen-position stall guard)
        let hasAdvanced = lastVideoCurrentTime < 0.0 || abs(validPosition - lastVideoCurrentTime) >= 0.05
        if !hasAdvanced {
            if staleVideoPositionSinceMs == 0 {
                staleVideoPositionSinceMs = now
            }
            if now - staleVideoPositionSinceMs >= 2000 {
                isActivelyPlaying = false
                lastPlaybackTickMs = 0
                recordPauseOrBufferDelta(now: now, isBuffering: true)
                isBufferingState = true
                liveStatus.isPlaying = false
                liveStatus.isBuffering = true
                liveStatus.currentTimeSeconds = validPosition
                liveStatus.durationSeconds = validDuration
                liveStatus.observability = .verifiedHTML5
                return
            }
            liveStatus.contentId = content.canonicalId
            liveStatus.title = content.title
            liveStatus.isPlaying = false
            liveStatus.isBuffering = isBufferingState
            liveStatus.currentTimeSeconds = validPosition
            liveStatus.durationSeconds = validDuration
            liveStatus.observability = .verifiedHTML5
            return
        } else {
            staleVideoPositionSinceMs = 0
        }

        ensureActiveSession(content: content, durationSeconds: validDuration, now: now)

        if isActivelyPlaying && lastPlaybackTickMs > 0 {
            accumulateActiveWallTime(now: now, positionSeconds: validPosition, durationSeconds: validDuration)
        } else {
            isActivelyPlaying = true
            isBufferingState = false
            lastPlaybackTickMs = now
            lastPauseOrBufferTickMs = 0
            updateMetadataOnly(content: content, positionSeconds: validPosition, durationSeconds: validDuration, now: now)
        }

        lastVideoCurrentTime = validPosition

        let activeSessionSec = state.sessions.first(where: { $0.sessionId == activeSessionId })?.playbackSeconds ?? 0
        liveStatus = LivePlaybackStatus(
            contentId: content.canonicalId,
            title: content.title,
            isPlaying: true,
            isBuffering: false,
            serverLabel: currentServerLabel,
            currentTimeSeconds: validPosition,
            durationSeconds: validDuration,
            observability: .verifiedHTML5,
            limitationReason: validDuration <= 0 ? "Duração real indisponível; conclusão não presumida." : nil,
            activeSessionPlaybackSeconds: activeSessionSec
        )

        if now - lastPersistClockMs >= 5000 {
            lastPersistClockMs = now
            onStatePersisted(state)
        }
    }

    func onPlaybackEnded(currentTimeSeconds: Double, durationSeconds: Double) {
        let now = clockMillis()
        let validDuration = (durationSeconds.isFinite && durationSeconds > 0) ? durationSeconds : 0.0
        let validPosition = (currentTimeSeconds.isFinite && currentTimeSeconds >= 0) ? currentTimeSeconds : 0.0
        if isActivelyPlaying && lastPlaybackTickMs > 0 {
            accumulateActiveWallTime(now: now, positionSeconds: validPosition, durationSeconds: validDuration)
        }
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0
        lastPauseOrBufferTickMs = 0
        liveStatus.isPlaying = false
        liveStatus.isBuffering = false
        onStatePersisted(state)
    }

    func flushActivePlayback(persistNow: Bool = true) {
        let now = clockMillis()
        if isActivelyPlaying && lastPlaybackTickMs > 0 {
            accumulateActiveWallTime(now: now)
        }
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0
        lastPauseOrBufferTickMs = 0
        liveStatus.isPlaying = false
        liveStatus.isBuffering = false
        if persistNow {
            onStatePersisted(state)
        }
    }

    private func stopActiveCounting(now: Int64, paused: Bool, buffering: Bool) {
        if isActivelyPlaying && lastPlaybackTickMs > 0 {
            accumulateActiveWallTime(now: now)
        }
        isActivelyPlaying = false
        isBufferingState = buffering
        lastPlaybackTickMs = 0
        if !paused && !buffering {
            lastPauseOrBufferTickMs = 0
        }
    }

    private func recordPauseOrBufferDelta(now: Int64, isBuffering: Bool) {
        if isActivelyPlaying && lastPlaybackTickMs > 0 {
            accumulateActiveWallTime(now: now)
        }
        guard let sid = activeSessionId else { return }
        if lastPauseOrBufferTickMs <= 0 {
            lastPauseOrBufferTickMs = now
            return
        }
        let deltaSec = min(max((now - lastPauseOrBufferTickMs) / 1000, 0), Self.maxSingleTickSeconds)
        guard deltaSec > 0 else { return }
        lastPauseOrBufferTickMs = now

        if let idx = state.sessions.firstIndex(where: { $0.sessionId == sid }) {
            var sess = state.sessions[idx]
            if isBuffering {
                sess.bufferingSeconds += deltaSec
            } else {
                sess.pausedSeconds += deltaSec
            }
            sess.endedAtMillis = now
            state.sessions[idx] = sess
        }
    }

    private func ensureActiveSession(content: ContentIdentifier, durationSeconds: Double, now: Int64) {
        if let existingSid = activeSessionId,
           state.sessions.contains(where: { $0.sessionId == existingSid && $0.contentId == content.canonicalId }) {
            return
        }
        let newSid = UUID().uuidString
        activeSessionId = newSid
        let session = WatchSession(
            sessionId: newSid,
            userId: state.userId,
            contentId: content.canonicalId,
            title: content.title,
            type: content.type,
            seriesId: content.seriesId,
            seriesTitle: content.seriesTitle,
            seasonNumber: content.seasonNumber,
            episodeNumber: content.episodeNumber,
            serverLabel: currentServerLabel,
            startedAtMillis: now,
            endedAtMillis: now,
            playbackSeconds: 0,
            pausedSeconds: 0,
            bufferingSeconds: 0,
            maxPositionSeconds: 0,
            durationSeconds: durationSeconds,
            completedInSession: false,
            observability: .verifiedHTML5,
            limitationReason: nil
        )
        state.sessions = Array(([session] + state.sessions).prefix(Self.maxStoredSessions))
    }

    private func accumulateActiveWallTime(
        now: Int64,
        positionSeconds: Double? = nil,
        durationSeconds: Double? = nil
    ) {
        guard let content = currentContent, let sid = activeSessionId else { return }
        let rawDeltaMs = max(now - lastPlaybackTickMs, 0)
        let clampedDeltaMs = min(rawDeltaMs, Self.maxSingleTickSeconds * 1000)
        lastPlaybackTickMs = now

        let totalMs = fractionalPlaybackRemainderMs + clampedDeltaMs
        let addedSeconds = totalMs / 1000
        fractionalPlaybackRemainderMs = totalMs % 1000

        let prev = state.progressByContent[content.canonicalId]
        let newWatched = (prev?.watchedSeconds ?? 0) + addedSeconds
        let effectiveDuration = max(durationSeconds ?? 0.0, prev?.durationSeconds ?? 0.0)
        let effectivePos = max(positionSeconds ?? 0.0, prev?.lastPositionSeconds ?? 0.0)
        let reachedCompletion = (prev?.isCompleted == true) ||
            (effectiveDuration > 0.0 && Double(newWatched) >= effectiveDuration * UserPlaybackState.completionThreshold)

        state.progressByContent[content.canonicalId] = ContentProgress(
            contentId: content.canonicalId,
            type: content.type,
            title: content.title.isEmpty ? (prev?.title ?? content.canonicalId) : content.title,
            seriesId: content.seriesId ?? prev?.seriesId,
            seriesTitle: content.seriesTitle ?? prev?.seriesTitle,
            seasonNumber: content.seasonNumber ?? prev?.seasonNumber,
            episodeNumber: content.episodeNumber ?? prev?.episodeNumber,
            watchedSeconds: newWatched,
            lastPositionSeconds: effectivePos,
            durationSeconds: effectiveDuration,
            isCompleted: reachedCompletion,
            lastServer: currentServerLabel ?? prev?.lastServer,
            lastUpdatedAtMillis: now
        )

        if let idx = state.sessions.firstIndex(where: { $0.sessionId == sid }) {
            var sess = state.sessions[idx]
            sess.endedAtMillis = now
            sess.playbackSeconds += addedSeconds
            sess.maxPositionSeconds = max(sess.maxPositionSeconds, positionSeconds ?? 0.0)
            sess.durationSeconds = max(sess.durationSeconds, effectiveDuration)
            sess.serverLabel = mergeServerLabel(existing: sess.serverLabel, next: currentServerLabel)
            sess.completedInSession = sess.completedInSession || reachedCompletion
            sess.observability = .verifiedHTML5
            state.sessions[idx] = sess
        }
    }

    private func updateMetadataOnly(
        content: ContentIdentifier,
        positionSeconds: Double,
        durationSeconds: Double,
        now: Int64
    ) {
        guard let sid = activeSessionId else { return }
        let prev = state.progressByContent[content.canonicalId]
        let effectiveDuration = max(durationSeconds, prev?.durationSeconds ?? 0.0)
        let effectiveWatched = prev?.watchedSeconds ?? 0
        let reachedCompletion = (prev?.isCompleted == true) ||
            (effectiveDuration > 0.0 && Double(effectiveWatched) >= effectiveDuration * UserPlaybackState.completionThreshold)

        state.progressByContent[content.canonicalId] = ContentProgress(
            contentId: content.canonicalId,
            type: content.type,
            title: content.title.isEmpty ? (prev?.title ?? content.canonicalId) : content.title,
            seriesId: content.seriesId ?? prev?.seriesId,
            seriesTitle: content.seriesTitle ?? prev?.seriesTitle,
            seasonNumber: content.seasonNumber ?? prev?.seasonNumber,
            episodeNumber: content.episodeNumber ?? prev?.episodeNumber,
            watchedSeconds: effectiveWatched,
            lastPositionSeconds: positionSeconds,
            durationSeconds: effectiveDuration,
            isCompleted: reachedCompletion,
            lastServer: currentServerLabel ?? prev?.lastServer,
            lastUpdatedAtMillis: now
        )

        if let idx = state.sessions.firstIndex(where: { $0.sessionId == sid }) {
            var sess = state.sessions[idx]
            sess.endedAtMillis = now
            sess.maxPositionSeconds = max(sess.maxPositionSeconds, positionSeconds)
            sess.durationSeconds = max(sess.durationSeconds, effectiveDuration)
            state.sessions[idx] = sess
        }
    }

    private func mergeServerLabel(existing: String?, next: String?) -> String? {
        guard let next, !next.isEmpty else { return existing }
        guard let existing, !existing.isEmpty else { return next }
        if existing.components(separatedBy: " → ").last == next {
            return existing
        }
        return "\(existing) → \(next)"
    }

    private func persistIfSessionActive() {
        if activeSessionId != nil {
            onStatePersisted(state)
        }
    }

    private func resetActiveRuntime() {
        currentContent = nil
        currentServerLabel = nil
        activeSessionId = nil
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0
        lastPauseOrBufferTickMs = 0
        lastVideoCurrentTime = -1.0
        staleVideoPositionSinceMs = 0
        fractionalPlaybackRemainderMs = 0
        lastPersistClockMs = 0
    }
}

func formatCompactDuration(_ totalSeconds: Int64) -> String {
    guard totalSeconds > 0 else { return "0h" }
    let hours = totalSeconds / 3600
    let minutes = (totalSeconds % 3600) / 60
    if hours > 0 && minutes > 0 {
        return "\(hours)h \(minutes)m"
    } else if hours > 0 {
        return "\(hours)h"
    } else if minutes > 0 {
        return "\(minutes)m"
    } else {
        return "\(totalSeconds)s"
    }
}

func formatClockSeconds(_ seconds: Double) -> String {
    let total = max(Int64(seconds), 0)
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 {
        return String(format: "%d:%02d:%02d", h, m, s)
    } else {
        return String(format: "%02d:%02d", m, s)
    }
}
