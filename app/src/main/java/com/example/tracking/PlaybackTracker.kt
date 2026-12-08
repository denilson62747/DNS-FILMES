package com.example.tracking

import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID
import kotlin.math.abs

enum class ContentType {
    MOVIE,
    EPISODE,
}

enum class PlaybackObservability {
    NONE,
    VERIFIED_HTML5,
    EXTERNAL_RESTRICTED,
}

data class UserProfileRecord(
    val userId: String,
    val displayName: String,
    val createdAtMillis: Long,
)

data class ContentIdentifier(
    val canonicalId: String,
    val type: ContentType,
    val title: String,
    val seriesId: String? = null,
    val seriesTitle: String? = null,
    val seasonNumber: Int? = null,
    val episodeNumber: Int? = null,
) {
    companion object {
        private val SERIES_SEASON_EP_REGEX = Regex(
            """/series?/([^/?#]+)/temporada-(\d+)/episodio-(\d+)""",
            RegexOption.IGNORE_CASE,
        )
        private val SERIES_SLUG_REGEX = Regex(
            """/series?/([^/?#]+)""",
            RegexOption.IGNORE_CASE,
        )
        private val EPISODE_PATH_REGEX = Regex(
            """/episodios?/([^/?#]+)""",
            RegexOption.IGNORE_CASE,
        )
        private val MOVIE_PATH_REGEX = Regex(
            """/(?:filme|assistir)/([^/?#]+)""",
            RegexOption.IGNORE_CASE,
        )
        private val TITLE_SE_REGEX = Regex(
            """(\d+)\s*[xX]\s*(\d+)""",
        )

        fun parseFromPage(url: String?, pageTitle: String?): ContentIdentifier? {
            if (url.isNullOrBlank()) return null
            val cleanUrl = url.substringBefore('#').substringBefore('?').trimEnd('/')
            val sanitizedTitle = sanitizeTitle(pageTitle)

            // 1. Canonical series/temporada/episodio URL (e.g. /serie/a-imperatriz/temporada-1/episodio-1)
            SERIES_SEASON_EP_REGEX.find(cleanUrl)?.let { match ->
                val seriesSlug = normalizeSlug(match.groupValues[1])
                val season = match.groupValues[2].toIntOrNull() ?: return@let
                val episode = match.groupValues[3].toIntOrNull() ?: return@let
                if (seriesSlug.isNotBlank()) {
                    val seriesName = humanizeSlug(seriesSlug)
                    val displayTitle = sanitizedTitle.ifBlank { "$seriesName ${season}x$episode" }
                    return ContentIdentifier(
                        canonicalId = "series:$seriesSlug:s$season:e$episode",
                        type = ContentType.EPISODE,
                        title = displayTitle,
                        seriesId = "series:$seriesSlug",
                        seriesTitle = seriesName,
                        seasonNumber = season,
                        episodeNumber = episode,
                    )
                }
            }

            // 2. Episode slug URL (e.g. /episodio/nome-1x2)
            EPISODE_PATH_REGEX.find(cleanUrl)?.let { match ->
                val epSlug = normalizeSlug(match.groupValues[1])
                if (epSlug.isNotBlank()) {
                    val seFromSlug = TITLE_SE_REGEX.find(epSlug) ?: sanitizedTitle.let { TITLE_SE_REGEX.find(it) }
                    val season = seFromSlug?.groupValues?.get(1)?.toIntOrNull() ?: 1
                    val episode = seFromSlug?.groupValues?.get(2)?.toIntOrNull() ?: 1
                    val seriesSlug = epSlug.replace(Regex("""-?\d+x\d+.*$"""), "").ifBlank { epSlug }
                    val seriesName = humanizeSlug(seriesSlug)
                    return ContentIdentifier(
                        canonicalId = "series:$seriesSlug:s$season:e$episode",
                        type = ContentType.EPISODE,
                        title = sanitizedTitle.ifBlank { "$seriesName ${season}x$episode" },
                        seriesId = "series:$seriesSlug",
                        seriesTitle = seriesName,
                        seasonNumber = season,
                        episodeNumber = episode,
                    )
                }
            }

            // 3. Movie URL (/filme/... or /assistir/...)
            MOVIE_PATH_REGEX.find(cleanUrl)?.let { match ->
                val movieSlug = normalizeSlug(match.groupValues[1])
                if (movieSlug.isNotBlank() && !isCatalogPath(cleanUrl)) {
                    return ContentIdentifier(
                        canonicalId = "movie:$movieSlug",
                        type = ContentType.MOVIE,
                        title = sanitizedTitle.ifBlank { humanizeSlug(movieSlug) },
                    )
                }
            }

            // 4. Series root URL only if playing an embedded episode directly with NxM in title
            SERIES_SLUG_REGEX.find(cleanUrl)?.let { match ->
                val seriesSlug = normalizeSlug(match.groupValues[1])
                val se = sanitizedTitle.let { TITLE_SE_REGEX.find(it) }
                if (seriesSlug.isNotBlank() && se != null) {
                    val season = se.groupValues[1].toIntOrNull() ?: 1
                    val episode = se.groupValues[2].toIntOrNull() ?: 1
                    val seriesName = humanizeSlug(seriesSlug)
                    return ContentIdentifier(
                        canonicalId = "series:$seriesSlug:s$season:e$episode",
                        type = ContentType.EPISODE,
                        title = sanitizedTitle.ifBlank { "$seriesName ${season}x$episode" },
                        seriesId = "series:$seriesSlug",
                        seriesTitle = seriesName,
                        seasonNumber = season,
                        episodeNumber = episode,
                    )
                }
            }

            return null
        }

        private fun isCatalogPath(cleanUrl: String): Boolean {
            val lower = cleanUrl.lowercase()
            return lower.endsWith("/filmes") ||
                lower.endsWith("/filmes-online") ||
                lower.endsWith("/series") ||
                lower.endsWith("/series-online") ||
                lower.contains("/genero/") ||
                lower.contains("/lancamentos")
        }

        private fun normalizeSlug(raw: String): String {
            return raw.lowercase()
                .replace(Regex("""[^a-z0-9-]+"""), "-")
                .trim('-')
        }

        private fun humanizeSlug(slug: String): String {
            return slug.split('-')
                .filter { it.isNotBlank() }
                .joinToString(" ") { part ->
                    part.replaceFirstChar { ch -> ch.uppercaseChar() }
                }
        }

        private fun sanitizeTitle(raw: String?): String {
            if (raw.isNullOrBlank()) return ""
            return raw.trim()
                .replace(Regex("""(pobreflix(\s*tv)?(\.(now|com|tv|biz))?|denflix|dns\s*filme)""", RegexOption.IGNORE_CASE), "")
                .replace(Regex("""\s*[-|–]\s*$"""), "")
                .replace(Regex("""^assistir\s+""", RegexOption.IGNORE_CASE), "")
                .replace(Regex("""\s+online(\s+gr[aá]tis)?(\s+em\s+hd)?$""", RegexOption.IGNORE_CASE), "")
                .replace(Regex("""\s*[-|–]\s*$"""), "")
                .trim()
        }
    }
}

data class ContentProgress(
    val contentId: String,
    val type: ContentType,
    val title: String,
    val seriesId: String? = null,
    val seriesTitle: String? = null,
    val seasonNumber: Int? = null,
    val episodeNumber: Int? = null,
    val watchedSeconds: Long = 0L,
    val lastPositionSeconds: Double = 0.0,
    val durationSeconds: Double = 0.0,
    val isCompleted: Boolean = false,
    val lastServer: String? = null,
    val lastUpdatedAtMillis: Long = 0L,
) {
    val completionRatio: Double
        get() = if (durationSeconds > 0.0) {
            (watchedSeconds.toDouble() / durationSeconds).coerceIn(0.0, 1.0)
        } else {
            0.0
        }
}

data class WatchSession(
    val sessionId: String,
    val userId: String,
    val contentId: String,
    val title: String,
    val type: ContentType,
    val seriesId: String? = null,
    val seriesTitle: String? = null,
    val seasonNumber: Int? = null,
    val episodeNumber: Int? = null,
    val serverLabel: String? = null,
    val startedAtMillis: Long,
    val endedAtMillis: Long,
    val playbackSeconds: Long = 0L,
    val pausedSeconds: Long = 0L,
    val bufferingSeconds: Long = 0L,
    val maxPositionSeconds: Double = 0.0,
    val durationSeconds: Double = 0.0,
    val completedInSession: Boolean = false,
    val observability: PlaybackObservability = PlaybackObservability.VERIFIED_HTML5,
    val limitationReason: String? = null,
)

data class UserPlaybackState(
    val userId: String = DEFAULT_USER_ID,
    val progressByContent: Map<String, ContentProgress> = emptyMap(),
    val sessions: List<WatchSession> = emptyList(),
) {
    val moviesCompletedCount: Int
        get() = progressByContent.values.count { it.type == ContentType.MOVIE && it.isCompleted }

    val episodesCompletedCount: Int
        get() = progressByContent.values.count { it.type == ContentType.EPISODE && it.isCompleted }

    val seriesCompletedCount: Int
        get() = progressByContent.values
            .filter { it.type == ContentType.EPISODE && it.isCompleted }
            .mapNotNull { it.seriesId ?: it.contentId }
            .distinct()
            .size

    val totalWatchedSeconds: Long
        get() = progressByContent.values.sumOf { it.watchedSeconds }

    val hoursWatched: Int
        get() = (totalWatchedSeconds / 3600L).toInt()

    companion object {
        const val DEFAULT_USER_ID = "principal"
        const val DEFAULT_USER_NAME = "Perfil Principal"
        const val COMPLETION_THRESHOLD = 0.90
    }
}

data class LivePlaybackStatus(
    val contentId: String? = null,
    val title: String? = null,
    val isPlaying: Boolean = false,
    val isBuffering: Boolean = false,
    val serverLabel: String? = null,
    val currentTimeSeconds: Double = 0.0,
    val durationSeconds: Double = 0.0,
    val observability: PlaybackObservability = PlaybackObservability.NONE,
    val limitationReason: String? = null,
    val activeSessionPlaybackSeconds: Long = 0L,
)

/**
 * Pure, deterministic playback tracking engine.
 * Guarantees:
 * - Zero watch time or sessions added when a page is merely opened.
 * - Accumulates time ONLY from real wall-clock advancement while an HTML5 <video> is actively
 *   playing (not paused, not buffering, not an ad, and video currentTime is advancing).
 * - Deduplicates content across server switches (e.g. Canal 1 -> Canal 2) via canonical ContentIdentifier.
 * - Marks movies/episodes complete ONLY when real watchedSeconds >= 90% of real finite durationSeconds.
 */
class RealPlaybackTracker(
    initialState: UserPlaybackState = UserPlaybackState(),
    private val clockMillis: () -> Long = { System.currentTimeMillis() },
    private val onStatePersisted: (UserPlaybackState) -> Unit = {},
) {
    var state: UserPlaybackState = initialState
        private set

    var liveStatus: LivePlaybackStatus = LivePlaybackStatus()
        private set

    private var currentContent: ContentIdentifier? = null
    private var currentServerLabel: String? = null
    private var activeSessionId: String? = null

    private var isActivelyPlaying: Boolean = false
    private var isBufferingState: Boolean = false
    private var lastPlaybackTickMs: Long = 0L
    private var lastPauseOrBufferTickMs: Long = 0L
    private var lastVideoCurrentTime: Double = -1.0
    private var staleVideoPositionSinceMs: Long = 0L
    private var fractionalPlaybackRemainderMs: Long = 0L
    private var lastPersistClockMs: Long = 0L

    fun loadUserState(newState: UserPlaybackState) {
        flushActivePlayback(persistNow = true)
        resetActiveRuntime()
        state = newState
    }

    fun onPageOpened(url: String?, title: String?) {
        val parsed = ContentIdentifier.parseFromPage(url, title)
        if (parsed != null && parsed.canonicalId == currentContent?.canonicalId) {
            // Same movie/episode (e.g. title refined or anchor changed): keep session, update title only if better
            if (parsed.title.isNotBlank() && parsed.title != currentContent?.title) {
                currentContent = parsed
            }
            return
        }
        flushActivePlayback(persistNow = true)
        resetActiveRuntime()
        currentContent = parsed
        liveStatus = LivePlaybackStatus(
            contentId = parsed?.canonicalId,
            title = parsed?.title,
            observability = PlaybackObservability.NONE,
        )
    }

    fun onServerChanged(serverLabel: String?) {
        val trimmed = serverLabel?.trim()?.takeIf { it.isNotBlank() } ?: return
        if (trimmed == currentServerLabel) return
        val now = clockMillis()
        if (isActivelyPlaying) {
            accumulateActiveWallTime(now)
            isActivelyPlaying = false
        }
        currentServerLabel = trimmed
        lastVideoCurrentTime = -1.0
        staleVideoPositionSinceMs = 0L

        // Update existing session's server trail & content's lastServer without creating a duplicate movie/episode!
        val cid = currentContent?.canonicalId
        if (cid != null) {
            val existingProgress = state.progressByContent[cid]
            if (existingProgress != null) {
                val updatedMap = state.progressByContent.toMutableMap()
                updatedMap[cid] = existingProgress.copy(lastServer = trimmed, lastUpdatedAtMillis = now)
                state = state.copy(progressByContent = updatedMap)
            }
            val sid = activeSessionId
            if (sid != null) {
                val updatedSessions = state.sessions.map { s ->
                    if (s.sessionId == sid) {
                        val nextLabel = when {
                            s.serverLabel.isNullOrBlank() -> trimmed
                            s.serverLabel.split(" → ").lastOrNull() == trimmed -> s.serverLabel
                            else -> "${s.serverLabel} → $trimmed"
                        }
                        s.copy(serverLabel = nextLabel, endedAtMillis = now)
                    } else {
                        s
                    }
                }
                state = state.copy(sessions = updatedSessions)
            }
            if (existingProgress != null || sid != null) {
                onStatePersisted(state)
            }
        }
        liveStatus = liveStatus.copy(
            serverLabel = trimmed,
            isPlaying = false,
            isBuffering = false,
        )
    }

    fun clearHistory() {
        resetActiveRuntime()
        state = UserPlaybackState(userId = state.userId)
        liveStatus = LivePlaybackStatus()
        onStatePersisted(state)
    }

    fun onExternalPlayerDetected(externalHost: String?, reason: String) {
        val now = clockMillis()
        if (isActivelyPlaying) {
            accumulateActiveWallTime(now)
            isActivelyPlaying = false
        }
        lastPauseOrBufferTickMs = 0L
        liveStatus = liveStatus.copy(
            isPlaying = false,
            isBuffering = false,
            observability = PlaybackObservability.EXTERNAL_RESTRICTED,
            limitationReason = reason.ifBlank {
                "Player externo (${externalHost ?: "domínio cruzado"}) sem acesso autorizado a eventos HTML5; progresso real não contabilizado."
            },
        )
    }

    fun onHtml5PlaybackSample(
        isPlaying: Boolean,
        isBuffering: Boolean,
        isAd: Boolean,
        currentTimeSeconds: Double,
        durationSeconds: Double,
        pageUrl: String? = null,
        pageTitle: String? = null,
        serverLabel: String? = null,
    ) {
        val now = clockMillis()

        // Ensure canonical content is resolved if page was detected dynamically
        if (currentContent == null && !pageUrl.isNullOrBlank()) {
            currentContent = ContentIdentifier.parseFromPage(pageUrl, pageTitle)
        }
        if (!serverLabel.isNullOrBlank() && serverLabel != currentServerLabel) {
            onServerChanged(serverLabel)
        }

        val content = currentContent
        val validDuration = if (durationSeconds.isFinite() && durationSeconds > 0.0) durationSeconds else 0.0
        val validPosition = if (currentTimeSeconds.isFinite() && currentTimeSeconds >= 0.0) currentTimeSeconds else 0.0

        // 1. Never count ads as watch time
        if (isAd) {
            stopActiveCounting(now, paused = false, buffering = false)
            liveStatus = liveStatus.copy(
                isPlaying = false,
                isBuffering = false,
                limitationReason = "Anúncio ignorado da contabilização.",
            )
            return
        }

        // 2. Do not count when paused or buffering/waiting
        if (!isPlaying || isBuffering) {
            recordPauseOrBufferDelta(now, isBuffering = isBuffering)
            isActivelyPlaying = false
            isBufferingState = isBuffering
            lastPlaybackTickMs = 0L
            staleVideoPositionSinceMs = 0L
            if (validPosition > 0.0) {
                lastVideoCurrentTime = validPosition
            }
            liveStatus = liveStatus.copy(
                contentId = content?.canonicalId,
                title = content?.title,
                isPlaying = false,
                isBuffering = isBuffering,
                currentTimeSeconds = validPosition,
                durationSeconds = validDuration,
                observability = if (content != null) PlaybackObservability.VERIFIED_HTML5 else liveStatus.observability,
                limitationReason = if (validDuration <= 0.0) "Duração real indisponível; conclusão não presumida." else null,
            )
            persistIfSessionActive()
            return
        }

        // 3. Require a known canonical movie/episode identity (do not count home/catalog previews)
        if (content == null) {
            stopActiveCounting(now, paused = false, buffering = false)
            return
        }

        // 4. Verify video playback is genuinely advancing (not stuck buffering while claiming playing)
        val hasAdvancedSinceLast = lastVideoCurrentTime < 0.0 || abs(validPosition - lastVideoCurrentTime) >= 0.05
        if (!hasAdvancedSinceLast) {
            if (staleVideoPositionSinceMs == 0L) {
                staleVideoPositionSinceMs = now
            }
            // If video currentTime stayed frozen >= 2s, treat as buffering and do NOT count watch time
            if (now - staleVideoPositionSinceMs >= 2000L) {
                isActivelyPlaying = false
                lastPlaybackTickMs = 0L
                recordPauseOrBufferDelta(now, isBuffering = true)
                isBufferingState = true
                liveStatus = liveStatus.copy(
                    isPlaying = false,
                    isBuffering = true,
                    currentTimeSeconds = validPosition,
                    durationSeconds = validDuration,
                    observability = PlaybackObservability.VERIFIED_HTML5,
                )
                return
            }
            // Do not start or accumulate playback until video position actually moves
            liveStatus = liveStatus.copy(
                contentId = content.canonicalId,
                title = content.title,
                isPlaying = false,
                isBuffering = isBufferingState,
                currentTimeSeconds = validPosition,
                durationSeconds = validDuration,
                observability = PlaybackObservability.VERIFIED_HTML5,
            )
            return
        } else {
            staleVideoPositionSinceMs = 0L
        }

        // 5. Ensure an active WatchSession exists (reusing per contentId in current run so server swaps don't duplicate)
        ensureActiveSession(content, validDuration, now)

        if (isActivelyPlaying && lastPlaybackTickMs > 0L) {
            accumulateActiveWallTime(now, validPosition, validDuration)
        } else {
            // Playback just started / resumed: start real wall-clock anchor from now (adds 0s on first play event!)
            isActivelyPlaying = true
            isBufferingState = false
            lastPlaybackTickMs = now
            lastPauseOrBufferTickMs = 0L
            updateMetadataOnly(content, validPosition, validDuration, now)
        }

        lastVideoCurrentTime = validPosition

        val currentSessionPlayback = state.sessions.firstOrNull { it.sessionId == activeSessionId }?.playbackSeconds ?: 0L
        liveStatus = LivePlaybackStatus(
            contentId = content.canonicalId,
            title = content.title,
            isPlaying = true,
            isBuffering = false,
            serverLabel = currentServerLabel,
            currentTimeSeconds = validPosition,
            durationSeconds = validDuration,
            observability = PlaybackObservability.VERIFIED_HTML5,
            limitationReason = if (validDuration <= 0.0) "Duração real indisponível; conclusão não presumida." else null,
            activeSessionPlaybackSeconds = currentSessionPlayback,
        )

        if (now - lastPersistClockMs >= 5000L) {
            lastPersistClockMs = now
            onStatePersisted(state)
        }
    }

    fun onPlaybackEnded(currentTimeSeconds: Double, durationSeconds: Double) {
        val now = clockMillis()
        val validDuration = if (durationSeconds.isFinite() && durationSeconds > 0.0) durationSeconds else 0.0
        val validPosition = if (currentTimeSeconds.isFinite() && currentTimeSeconds >= 0.0) currentTimeSeconds else 0.0
        if (isActivelyPlaying && lastPlaybackTickMs > 0L) {
            accumulateActiveWallTime(now, validPosition, validDuration)
        }
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0L
        lastPauseOrBufferTickMs = 0L
        liveStatus = liveStatus.copy(isPlaying = false, isBuffering = false)
        onStatePersisted(state)
    }

    fun flushActivePlayback(persistNow: Boolean = true) {
        val now = clockMillis()
        if (isActivelyPlaying && lastPlaybackTickMs > 0L) {
            accumulateActiveWallTime(now)
        }
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0L
        lastPauseOrBufferTickMs = 0L
        liveStatus = liveStatus.copy(isPlaying = false, isBuffering = false)
        if (persistNow) {
            onStatePersisted(state)
        }
    }

    private fun stopActiveCounting(now: Long, paused: Boolean, buffering: Boolean) {
        if (isActivelyPlaying && lastPlaybackTickMs > 0L) {
            accumulateActiveWallTime(now)
        }
        isActivelyPlaying = false
        isBufferingState = buffering
        lastPlaybackTickMs = 0L
        if (!paused && !buffering) {
            lastPauseOrBufferTickMs = 0L
        }
    }

    private fun recordPauseOrBufferDelta(now: Long, isBuffering: Boolean) {
        if (isActivelyPlaying && lastPlaybackTickMs > 0L) {
            accumulateActiveWallTime(now)
        }
        val sid = activeSessionId ?: return
        if (lastPauseOrBufferTickMs <= 0L) {
            lastPauseOrBufferTickMs = now
            return
        }
        val deltaSec = ((now - lastPauseOrBufferTickMs) / 1000L).coerceIn(0L, MAX_SINGLE_TICK_SECONDS)
        if (deltaSec <= 0L) return
        lastPauseOrBufferTickMs = now

        val updatedSessions = state.sessions.map { s ->
            if (s.sessionId == sid) {
                if (isBuffering) {
                    s.copy(bufferingSeconds = s.bufferingSeconds + deltaSec, endedAtMillis = now)
                } else {
                    s.copy(pausedSeconds = s.pausedSeconds + deltaSec, endedAtMillis = now)
                }
            } else {
                s
            }
        }
        state = state.copy(sessions = updatedSessions)
    }

    private fun ensureActiveSession(content: ContentIdentifier, durationSeconds: Double, now: Long) {
        val existingSid = activeSessionId
        if (existingSid != null && state.sessions.any { it.sessionId == existingSid && it.contentId == content.canonicalId }) {
            return
        }
        val newSid = UUID.randomUUID().toString()
        activeSessionId = newSid
        val session = WatchSession(
            sessionId = newSid,
            userId = state.userId,
            contentId = content.canonicalId,
            title = content.title,
            type = content.type,
            seriesId = content.seriesId,
            seriesTitle = content.seriesTitle,
            seasonNumber = content.seasonNumber,
            episodeNumber = content.episodeNumber,
            serverLabel = currentServerLabel,
            startedAtMillis = now,
            endedAtMillis = now,
            playbackSeconds = 0L,
            durationSeconds = durationSeconds,
            observability = PlaybackObservability.VERIFIED_HTML5,
        )
        val trimmed = (listOf(session) + state.sessions).take(MAX_STORED_SESSIONS)
        state = state.copy(sessions = trimmed)
    }

    private fun accumulateActiveWallTime(
        now: Long,
        positionSeconds: Double? = null,
        durationSeconds: Double? = null,
    ) {
        val content = currentContent ?: return
        val sid = activeSessionId ?: return
        val rawDeltaMs = (now - lastPlaybackTickMs).coerceAtLeast(0L)
        // Clamp huge background sleep gaps so app suspension never invents hours
        val clampedDeltaMs = rawDeltaMs.coerceAtMost(MAX_SINGLE_TICK_SECONDS * 1000L)
        lastPlaybackTickMs = now

        val totalMs = fractionalPlaybackRemainderMs + clampedDeltaMs
        val addedSeconds = totalMs / 1000L
        fractionalPlaybackRemainderMs = totalMs % 1000L

        val prevProgress = state.progressByContent[content.canonicalId]
        val newWatched = (prevProgress?.watchedSeconds ?: 0L) + addedSeconds
        val effectiveDuration = maxOf(
            durationSeconds ?: 0.0,
            prevProgress?.durationSeconds ?: 0.0,
        )
        val effectivePos = maxOf(
            positionSeconds ?: 0.0,
            prevProgress?.lastPositionSeconds ?: 0.0,
        )
        val reachedCompletion = (prevProgress?.isCompleted == true) ||
            (effectiveDuration > 0.0 && newWatched.toDouble() >= effectiveDuration * UserPlaybackState.COMPLETION_THRESHOLD)

        val updatedProgress = ContentProgress(
            contentId = content.canonicalId,
            type = content.type,
            title = content.title.ifBlank { prevProgress?.title ?: content.canonicalId },
            seriesId = content.seriesId ?: prevProgress?.seriesId,
            seriesTitle = content.seriesTitle ?: prevProgress?.seriesTitle,
            seasonNumber = content.seasonNumber ?: prevProgress?.seasonNumber,
            episodeNumber = content.episodeNumber ?: prevProgress?.episodeNumber,
            watchedSeconds = newWatched,
            lastPositionSeconds = effectivePos,
            durationSeconds = effectiveDuration,
            isCompleted = reachedCompletion,
            lastServer = currentServerLabel ?: prevProgress?.lastServer,
            lastUpdatedAtMillis = now,
        )

        val updatedMap = state.progressByContent.toMutableMap()
        updatedMap[content.canonicalId] = updatedProgress

        val updatedSessions = state.sessions.map { s ->
            if (s.sessionId == sid) {
                val sessDuration = maxOf(s.durationSeconds, effectiveDuration)
                val sessMaxPos = maxOf(s.maxPositionSeconds, positionSeconds ?: 0.0)
                val mergedServerLabel = when {
                    currentServerLabel.isNullOrBlank() -> s.serverLabel
                    s.serverLabel.isNullOrBlank() -> currentServerLabel
                    s.serverLabel.split(" → ").lastOrNull() == currentServerLabel -> s.serverLabel
                    else -> "${s.serverLabel} → $currentServerLabel"
                }
                s.copy(
                    endedAtMillis = now,
                    playbackSeconds = s.playbackSeconds + addedSeconds,
                    maxPositionSeconds = sessMaxPos,
                    durationSeconds = sessDuration,
                    serverLabel = mergedServerLabel,
                    completedInSession = s.completedInSession || reachedCompletion,
                    observability = PlaybackObservability.VERIFIED_HTML5,
                )
            } else {
                s
            }
        }
        state = state.copy(progressByContent = updatedMap, sessions = updatedSessions)
    }

    private fun updateMetadataOnly(
        content: ContentIdentifier,
        positionSeconds: Double,
        durationSeconds: Double,
        now: Long,
    ) {
        val sid = activeSessionId ?: return
        val prevProgress = state.progressByContent[content.canonicalId]
        val effectiveDuration = maxOf(durationSeconds, prevProgress?.durationSeconds ?: 0.0)
        val effectiveWatched = prevProgress?.watchedSeconds ?: 0L
        val reachedCompletion = (prevProgress?.isCompleted == true) ||
            (effectiveDuration > 0.0 && effectiveWatched.toDouble() >= effectiveDuration * UserPlaybackState.COMPLETION_THRESHOLD)

        val updatedProgress = ContentProgress(
            contentId = content.canonicalId,
            type = content.type,
            title = content.title.ifBlank { prevProgress?.title ?: content.canonicalId },
            seriesId = content.seriesId ?: prevProgress?.seriesId,
            seriesTitle = content.seriesTitle ?: prevProgress?.seriesTitle,
            seasonNumber = content.seasonNumber ?: prevProgress?.seasonNumber,
            episodeNumber = content.episodeNumber ?: prevProgress?.episodeNumber,
            watchedSeconds = effectiveWatched,
            lastPositionSeconds = positionSeconds,
            durationSeconds = effectiveDuration,
            isCompleted = reachedCompletion,
            lastServer = currentServerLabel ?: prevProgress?.lastServer,
            lastUpdatedAtMillis = now,
        )
        val updatedMap = state.progressByContent.toMutableMap()
        updatedMap[content.canonicalId] = updatedProgress

        val updatedSessions = state.sessions.map { s ->
            if (s.sessionId == sid) {
                s.copy(
                    endedAtMillis = now,
                    maxPositionSeconds = maxOf(s.maxPositionSeconds, positionSeconds),
                    durationSeconds = maxOf(s.durationSeconds, effectiveDuration),
                )
            } else {
                s
            }
        }
        state = state.copy(progressByContent = updatedMap, sessions = updatedSessions)
    }

    private fun persistIfSessionActive() {
        if (activeSessionId != null) {
            onStatePersisted(state)
        }
    }

    private fun resetActiveRuntime() {
        currentContent = null
        currentServerLabel = null
        activeSessionId = null
        isActivelyPlaying = false
        isBufferingState = false
        lastPlaybackTickMs = 0L
        lastPauseOrBufferTickMs = 0L
        lastVideoCurrentTime = -1.0
        staleVideoPositionSinceMs = 0L
        fractionalPlaybackRemainderMs = 0L
        lastPersistClockMs = 0L
    }

    companion object {
        private const val MAX_SINGLE_TICK_SECONDS = 30L
        private const val MAX_STORED_SESSIONS = 100
    }
}

object PlaybackJsonCodec {
    fun encodeProfiles(profiles: List<UserProfileRecord>): String {
        val arr = JSONArray()
        profiles.forEach { p ->
            arr.put(
                JSONObject()
                    .put("userId", p.userId)
                    .put("displayName", p.displayName)
                    .put("createdAtMillis", p.createdAtMillis),
            )
        }
        return arr.toString()
    }

    fun decodeProfiles(raw: String?): List<UserProfileRecord> {
        if (raw.isNullOrBlank()) return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            buildList {
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val id = obj.optString("userId")
                    if (id.isNotBlank()) {
                        add(
                            UserProfileRecord(
                                userId = id,
                                displayName = obj.optString("displayName", id),
                                createdAtMillis = obj.optLong("createdAtMillis", 0L),
                            ),
                        )
                    }
                }
            }
        }.getOrDefault(emptyList())
    }

    fun encodePlaybackState(state: UserPlaybackState): String {
        val root = JSONObject().put("userId", state.userId)

        val progArr = JSONArray()
        state.progressByContent.values.forEach { item ->
            progArr.put(
                JSONObject()
                    .put("contentId", item.contentId)
                    .put("type", item.type.name)
                    .put("title", item.title)
                    .put("seriesId", item.seriesId ?: JSONObject.NULL)
                    .put("seriesTitle", item.seriesTitle ?: JSONObject.NULL)
                    .put("seasonNumber", item.seasonNumber ?: JSONObject.NULL)
                    .put("episodeNumber", item.episodeNumber ?: JSONObject.NULL)
                    .put("watchedSeconds", item.watchedSeconds)
                    .put("lastPositionSeconds", item.lastPositionSeconds)
                    .put("durationSeconds", item.durationSeconds)
                    .put("isCompleted", item.isCompleted)
                    .put("lastServer", item.lastServer ?: JSONObject.NULL)
                    .put("lastUpdatedAtMillis", item.lastUpdatedAtMillis),
            )
        }
        root.put("progress", progArr)

        val sessArr = JSONArray()
        state.sessions.forEach { s ->
            sessArr.put(
                JSONObject()
                    .put("sessionId", s.sessionId)
                    .put("userId", s.userId)
                    .put("contentId", s.contentId)
                    .put("title", s.title)
                    .put("type", s.type.name)
                    .put("seriesId", s.seriesId ?: JSONObject.NULL)
                    .put("seriesTitle", s.seriesTitle ?: JSONObject.NULL)
                    .put("seasonNumber", s.seasonNumber ?: JSONObject.NULL)
                    .put("episodeNumber", s.episodeNumber ?: JSONObject.NULL)
                    .put("serverLabel", s.serverLabel ?: JSONObject.NULL)
                    .put("startedAtMillis", s.startedAtMillis)
                    .put("endedAtMillis", s.endedAtMillis)
                    .put("playbackSeconds", s.playbackSeconds)
                    .put("pausedSeconds", s.pausedSeconds)
                    .put("bufferingSeconds", s.bufferingSeconds)
                    .put("maxPositionSeconds", s.maxPositionSeconds)
                    .put("durationSeconds", s.durationSeconds)
                    .put("completedInSession", s.completedInSession)
                    .put("observability", s.observability.name)
                    .put("limitationReason", s.limitationReason ?: JSONObject.NULL),
            )
        }
        root.put("sessions", sessArr)
        return root.toString()
    }

    fun decodePlaybackState(raw: String?, fallbackUserId: String): UserPlaybackState {
        if (raw.isNullOrBlank()) return UserPlaybackState(userId = fallbackUserId)
        return runCatching {
            val root = JSONObject(raw)
            val userId = root.optString("userId", fallbackUserId).ifBlank { fallbackUserId }
            val progMap = linkedMapOf<String, ContentProgress>()
            val progArr = root.optJSONArray("progress") ?: JSONArray()
            for (i in 0 until progArr.length()) {
                val obj = progArr.optJSONObject(i) ?: continue
                val cid = obj.optString("contentId")
                if (cid.isBlank()) continue
                val type = runCatching { ContentType.valueOf(obj.optString("type")) }.getOrDefault(ContentType.MOVIE)
                progMap[cid] = ContentProgress(
                    contentId = cid,
                    type = type,
                    title = obj.optString("title", cid),
                    seriesId = obj.optString("seriesId").takeIf { it.isNotBlank() && !obj.isNull("seriesId") },
                    seriesTitle = obj.optString("seriesTitle").takeIf { it.isNotBlank() && !obj.isNull("seriesTitle") },
                    seasonNumber = if (obj.isNull("seasonNumber")) null else obj.optInt("seasonNumber"),
                    episodeNumber = if (obj.isNull("episodeNumber")) null else obj.optInt("episodeNumber"),
                    watchedSeconds = obj.optLong("watchedSeconds", 0L),
                    lastPositionSeconds = obj.optDouble("lastPositionSeconds", 0.0),
                    durationSeconds = obj.optDouble("durationSeconds", 0.0),
                    isCompleted = obj.optBoolean("isCompleted", false),
                    lastServer = obj.optString("lastServer").takeIf { it.isNotBlank() && !obj.isNull("lastServer") },
                    lastUpdatedAtMillis = obj.optLong("lastUpdatedAtMillis", 0L),
                )
            }

            val sessArr = root.optJSONArray("sessions") ?: JSONArray()
            val sessions = buildList {
                for (i in 0 until sessArr.length()) {
                    val obj = sessArr.optJSONObject(i) ?: continue
                    val sid = obj.optString("sessionId")
                    val cid = obj.optString("contentId")
                    if (sid.isBlank() || cid.isBlank()) continue
                    val type = runCatching { ContentType.valueOf(obj.optString("type")) }.getOrDefault(ContentType.MOVIE)
                    val obs = runCatching { PlaybackObservability.valueOf(obj.optString("observability")) }
                        .getOrDefault(PlaybackObservability.VERIFIED_HTML5)
                    add(
                        WatchSession(
                            sessionId = sid,
                            userId = obj.optString("userId", userId),
                            contentId = cid,
                            title = obj.optString("title", cid),
                            type = type,
                            seriesId = obj.optString("seriesId").takeIf { it.isNotBlank() && !obj.isNull("seriesId") },
                            seriesTitle = obj.optString("seriesTitle").takeIf { it.isNotBlank() && !obj.isNull("seriesTitle") },
                            seasonNumber = if (obj.isNull("seasonNumber")) null else obj.optInt("seasonNumber"),
                            episodeNumber = if (obj.isNull("episodeNumber")) null else obj.optInt("episodeNumber"),
                            serverLabel = obj.optString("serverLabel").takeIf { it.isNotBlank() && !obj.isNull("serverLabel") },
                            startedAtMillis = obj.optLong("startedAtMillis", 0L),
                            endedAtMillis = obj.optLong("endedAtMillis", 0L),
                            playbackSeconds = obj.optLong("playbackSeconds", 0L),
                            pausedSeconds = obj.optLong("pausedSeconds", 0L),
                            bufferingSeconds = obj.optLong("bufferingSeconds", 0L),
                            maxPositionSeconds = obj.optDouble("maxPositionSeconds", 0.0),
                            durationSeconds = obj.optDouble("durationSeconds", 0.0),
                            completedInSession = obj.optBoolean("completedInSession", false),
                            observability = obs,
                            limitationReason = obj.optString("limitationReason").takeIf { it.isNotBlank() && !obj.isNull("limitationReason") },
                        ),
                    )
                }
            }
            UserPlaybackState(
                userId = userId,
                progressByContent = progMap,
                sessions = sessions,
            )
        }.getOrDefault(UserPlaybackState(userId = fallbackUserId))
    }
}
