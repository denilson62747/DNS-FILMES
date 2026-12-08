import Combine
import Foundation
import UIKit

enum ActiveSheet: Identifiable {
    case shield
    case bookmarks
    case history
    case account
    case login
    case signUp
    case adminDashboard

    var id: Int {
        switch self {
        case .shield: return 1
        case .bookmarks: return 2
        case .history: return 3
        case .account: return 4
        case .login: return 5
        case .signUp: return 6
        case .adminDashboard: return 7
        }
    }
}

enum WebViewCommand {
    case loadURL(String)
    case reload
    case stopLoading
    case goBack
    case goForward
    case clearCache
    case requestPictureInPicture
    case restoreFromPictureInPicture
}

@MainActor
final class BrowserViewModel: ObservableObject {

    @Published var currentURL: String = AdBlockEngine.homeURLString
    @Published var pageTitle: String = "DENFLIX"
    @Published var isLoading: Bool = true
    @Published var progress: Double = 0.0
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var hasError: Bool = false
    @Published var errorDescription: String? = nil
    @Published var sessionBlockedCount: Int = 0
    @Published var totalBlockedCount: Int = 0

    @Published var adBlockEnabled: Bool = true
    @Published var strictRedirectBlock: Bool = true
    @Published var mobileOptimizationEnabled: Bool = true
    @Published var desktopModeEnabled: Bool = false
    @Published var focusModeEnabled: Bool = false
    @Published var pictureInPictureEnabled: Bool = true
    @Published var webViewConfigVersion: Int = 0

    @Published var isDevicePiPSupported: Bool = MediaAudioSessionManager.shared.isSystemPictureInPictureSupported
    @Published var hasActiveVideo: Bool = false
    @Published var isVideoPlaying: Bool = false
    @Published var isPiPActive: Bool = false
    @Published var pipSupportedForCurrentVideo: Bool = false
    @Published var pipLimitationMessage: String? = nil

    @Published var bookmarks: [BookmarkItem] = []
    @Published var profiles: [UserProfileRecord] = []
    @Published var activeUserId: String = UserPlaybackState.defaultUserId
    @Published var playbackState: UserPlaybackState = UserPlaybackState()
    @Published var livePlayback: LivePlaybackStatus = LivePlaybackStatus()
    @Published var moviesWatched: Int = 0
    @Published var seriesWatched: Int = 0
    @Published var totalWatchedSeconds: Int64 = 0

    @Published var activeSheet: ActiveSheet? = nil
    @Published var statusNotice: String? = nil
    @Published var showInstagramPrompt: Bool = false
    @Published var hasCompletedInitialAccess: Bool = false
    @Published var showGuestRatingAlert: Bool = false

    let commands = PassthroughSubject<WebViewCommand, Never>()

    private let repository: UserPreferencesRepository
    private lazy var playbackTracker: RealPlaybackTracker = {
        RealPlaybackTracker(
            initialState: UserPlaybackState(userId: activeUserId),
            onStatePersisted: { [weak self] persisted in
                self?.repository.savePlaybackState(persisted)
            }
        )
    }()

    private var wasBackgrounded: Bool = false
    private var suppressNextForegroundPrompt: Bool = false
    private var wasPiPActiveOnBackground: Bool = false
    private var noticeDismissTask: Task<Void, Never>? = nil

    var isBookmarked: Bool {
        let key = AdBlockEngine.normalizedBookmarkKey(currentURL)
        return bookmarks.contains { AdBlockEngine.normalizedBookmarkKey($0.url) == key }
    }

    var isDetailPage: Bool {
        AdBlockEngine.isDetailPageURL(currentURL)
    }

    var detailDisplayTitle: String {
        AdBlockEngine.cleanBookmarkTitle(pageTitle, urlString: currentURL)
    }

    var detailContentKindLabel: String {
        switch AdBlockEngine.inferredContentKind(for: currentURL) {
        case "series": return "Série"
        case "movie": return "Filme"
        default: return "Título"
        }
    }

    var activeUserDisplayName: String {
        profiles.first(where: { $0.userId == activeUserId })?.displayName ?? UserPlaybackState.defaultUserName
    }

    init(repository: UserPreferencesRepository = UserPreferencesRepository()) {
        self.repository = repository
        let prefs = repository.loadPreferences()
        self.adBlockEnabled = prefs.adBlockEnabled
        self.strictRedirectBlock = prefs.strictRedirectBlock
        self.mobileOptimizationEnabled = prefs.mobileOptimizationEnabled
        self.desktopModeEnabled = prefs.desktopModeEnabled
        self.pictureInPictureEnabled = prefs.pictureInPictureEnabled
        self.totalBlockedCount = prefs.totalBlockedCount
        self.bookmarks = prefs.bookmarks
        self.profiles = prefs.profiles
        self.activeUserId = prefs.activeUserId
        self.hasCompletedInitialAccess = repository.loadHasCompletedInitialAccess()

        let savedPlayback = repository.loadPlaybackState(userId: prefs.activeUserId)
        self.playbackTracker.loadUserState(savedPlayback)
        syncTrackerToPublished()
    }

    // MARK: - Initial Access, Guest Mode & Rating Prompt

    func enterGuestMode() {
        hasCompletedInitialAccess = true
        repository.setHasCompletedInitialAccess(true)
    }

    func markInitialAccessCompleted() {
        hasCompletedInitialAccess = true
        repository.setHasCompletedInitialAccess(true)
    }

    func resetToInitialAccessAfterSignOut() {
        activeSheet = nil
        hasCompletedInitialAccess = false
        repository.setHasCompletedInitialAccess(false)
    }

    func triggerGuestRatingPrompt() {
        let hadSheet = activeSheet != nil
        activeSheet = nil
        Task { @MainActor [weak self] in
            if hadSheet {
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            self?.showGuestRatingAlert = true
        }
    }

    // MARK: - App Lifecycle (Instagram Prompt, PiP continuity & Playback Flush)

    func dismissInstagramPrompt() {
        showInstagramPrompt = false
    }

    func onInstagramFollowClicked() {
        suppressNextForegroundPrompt = true
        showInstagramPrompt = false
        openInstagramProfile()
    }

    func openInstagramProfile() {
        if let nativeURL = URL(string: AdBlockEngine.instagramNativeURLString),
           UIApplication.shared.canOpenURL(nativeURL) {
            UIApplication.shared.open(nativeURL)
        } else {
            openURL(AdBlockEngine.instagramURLString)
        }
    }

    func onAppBackgrounded() {
        wasBackgrounded = true
        playbackTracker.flushActivePlayback(persistNow: true)
        syncTrackerToPublished()

        wasPiPActiveOnBackground = isPiPActive || (pictureInPictureEnabled && isVideoPlaying)
        if pictureInPictureEnabled && (isVideoPlaying || isPiPActive) {
            MediaAudioSessionManager.shared.configureForPlayback()
        }
    }

    func onAppForegrounded() {
        isDevicePiPSupported = MediaAudioSessionManager.shared.isSystemPictureInPictureSupported
        guard wasBackgrounded else { return }
        wasBackgrounded = false

        if isPiPActive || wasPiPActiveOnBackground {
            wasPiPActiveOnBackground = false
            if isPiPActive {
                commands.send(.restoreFromPictureInPicture)
            }
        }

        if suppressNextForegroundPrompt {
            suppressNextForegroundPrompt = false
        }
    }

    // MARK: - Real Playback Tracking

    func onPlaybackSample(
        isPlaying: Bool,
        isBuffering: Bool,
        isAd: Bool,
        currentTimeSeconds: Double,
        durationSeconds: Double
    ) {
        playbackTracker.onHtml5PlaybackSample(
            isPlaying: isPlaying,
            isBuffering: isBuffering,
            isAd: isAd,
            currentTimeSeconds: currentTimeSeconds,
            durationSeconds: durationSeconds,
            pageUrl: currentURL,
            pageTitle: pageTitle
        )
        syncTrackerToPublished()
    }

    func onPlaybackEnded(currentTimeSeconds: Double, durationSeconds: Double) {
        playbackTracker.onPlaybackEnded(currentTimeSeconds: currentTimeSeconds, durationSeconds: durationSeconds)
        syncTrackerToPublished()
    }

    func onServerChanged(_ serverLabel: String) {
        playbackTracker.onServerChanged(serverLabel)
        syncTrackerToPublished()
    }

    func onExternalPlayerDetected(host: String, reason: String) {
        playbackTracker.onExternalPlayerDetected(externalHost: host, reason: reason)
        syncTrackerToPublished()
    }

    func onExternalPlayerProbe(host: String?) {
        // Only surface external restriction if no accessible HTML5 subframe has reported real video events yet
        if livePlayback.observability == .none {
            let hostName = host?.isEmpty == false ? host! : "domínio externo"
            playbackTracker.onExternalPlayerDetected(
                externalHost: hostName,
                reason: "Aguardando eventos HTML5 do player externo (\(hostName)). Se o embed bloquear leitura ou não iniciar vídeo real, nenhum tempo será contabilizado."
            )
            syncTrackerToPublished()
        }
    }

    func onFlushPlayback() {
        playbackTracker.flushActivePlayback(persistNow: true)
        syncTrackerToPublished()
    }

    func switchUserProfile(_ userId: String) {
        playbackTracker.flushActivePlayback(persistNow: true)
        let resolved = repository.switchUserProfile(userId: userId)
        activeUserId = resolved
        let saved = repository.loadPlaybackState(userId: resolved)
        playbackTracker.loadUserState(saved)
        syncTrackerToPublished()
    }

    func createUserProfile(displayName: String) {
        playbackTracker.flushActivePlayback(persistNow: true)
        let res = repository.createUserProfile(displayName: displayName)
        profiles = res.all
        activeUserId = res.created.userId
        let saved = repository.loadPlaybackState(userId: res.created.userId)
        playbackTracker.loadUserState(saved)
        syncTrackerToPublished()
    }

    func clearCurrentUserHistory() {
        playbackTracker.clearHistory()
        repository.clearPlaybackHistory(userId: activeUserId)
        syncTrackerToPublished()
        showStatusNotice("Histórico do perfil limpo")
    }

    private func syncTrackerToPublished() {
        let st = playbackTracker.state
        playbackState = st
        livePlayback = playbackTracker.liveStatus
        moviesWatched = st.moviesCompletedCount
        seriesWatched = st.seriesCompletedCount
        totalWatchedSeconds = st.totalWatchedSeconds
    }

    // MARK: - Picture in Picture Callbacks & Actions

    func onMediaStateChanged(
        hasVideo: Bool,
        isPlaying: Bool,
        pipSupported: Bool,
        limitationReason: String?,
        isPiP: Bool
    ) {
        self.hasActiveVideo = hasVideo
        self.isVideoPlaying = isPlaying
        self.pipSupportedForCurrentVideo = pipSupported
        self.isPiPActive = isPiP
        if let limitationReason, !limitationReason.isEmpty, !pipSupported {
            self.pipLimitationMessage = limitationReason
        } else if pipSupported {
            self.pipLimitationMessage = nil
        }

        if isPlaying || isPiP {
            MediaAudioSessionManager.shared.configureForPlayback()
        }
    }

    func onPiPStateChanged(isPiP: Bool, isPlaying: Bool) {
        let wasInPiP = self.isPiPActive
        self.isPiPActive = isPiP
        self.isVideoPlaying = isPlaying
        if isPiP {
            MediaAudioSessionManager.shared.configureForPlayback()
            showStatusNotice("Picture in Picture ativo")
        } else if wasInPiP && !isPiP {
            MediaAudioSessionManager.shared.configureForPlayback()
        }
    }

    func onPiPLimitationDetected(_ message: String) {
        self.pipLimitationMessage = message
        showStatusNotice(message)
    }

    func requestPictureInPicture() {
        guard isDevicePiPSupported else {
            onPiPLimitationDetected("Picture in Picture não é suportado neste dispositivo iOS.")
            return
        }
        guard pictureInPictureEnabled else {
            onPiPLimitationDetected("Ative o Picture in Picture nas configurações primeiro.")
            return
        }
        MediaAudioSessionManager.shared.configureForPlayback()
        commands.send(.requestPictureInPicture)
    }

    // MARK: - WebView Callbacks

    func onPageStarted(url: String) {
        playbackTracker.onPageOpened(url: url, title: pageTitle)
        syncTrackerToPublished()
        currentURL = url
        isLoading = true
        hasError = false
        errorDescription = nil
        hasActiveVideo = false
        isVideoPlaying = false
        isPiPActive = false
        pipSupportedForCurrentVideo = false
        pipLimitationMessage = nil
    }

    func onPageFinished(url: String, canGoBack: Bool, canGoForward: Bool) {
        playbackTracker.onPageOpened(url: url, title: pageTitle)
        syncTrackerToPublished()
        currentURL = url
        isLoading = false
        progress = 1.0
        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
    }

    func onProgressChanged(_ progress: Double) {
        self.progress = progress
        self.isLoading = progress > 0.0 && progress < 1.0
    }

    func onTitleReceived(_ title: String?) {
        guard let raw = title?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty,
              !raw.hasPrefix("http") else {
            return
        }
        let sanitized = sanitizeTitle(raw)
        playbackTracker.onPageOpened(url: currentURL, title: sanitized)
        syncTrackerToPublished()
        pageTitle = sanitized
    }

    func onNavigationStateChanged(canGoBack: Bool, canGoForward: Bool) {
        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
    }

    func onMainFrameError(_ description: String?) {
        isLoading = false
        hasError = true
        errorDescription = description
    }

    func onAdBlocked(showNotice: Bool = false, noticeText: String? = nil) {
        sessionBlockedCount += 1
        totalBlockedCount += 1
        repository.incrementTotalBlockedCount(by: 1)
        if showNotice, let noticeText {
            showStatusNotice(noticeText)
        }
    }

    func showStatusNotice(_ message: String) {
        statusNotice = message
        noticeDismissTask?.cancel()
        noticeDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            self?.statusNotice = nil
        }
    }

    // MARK: - User Actions

    func openSheet(_ sheet: ActiveSheet) {
        activeSheet = sheet
    }

    func closeSheet() {
        activeSheet = nil
    }

    func navigateHome() {
        commands.send(.loadURL(AdBlockEngine.homeURLString))
    }

    func openURL(_ url: String) {
        closeSheet()
        commands.send(.loadURL(url))
    }

    func reloadOrStop() {
        if isLoading {
            commands.send(.stopLoading)
            isLoading = false
        } else {
            commands.send(.reload)
        }
    }

    func retryLoad() {
        hasError = false
        errorDescription = nil
        isLoading = true
        commands.send(.reload)
    }

    func goBack() {
        commands.send(.goBack)
    }

    func goForward() {
        commands.send(.goForward)
    }

    func clearCache() {
        commands.send(.clearCache)
    }

    func toggleBookmark() {
        let result = repository.toggleBookmark(title: pageTitle, url: currentURL)
        bookmarks = result.updated
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        showStatusNotice(result.added ? "Adicionado à Minha Lista" : "Removido da Minha Lista")
    }

    func removeBookmark(url: String) {
        bookmarks = repository.removeBookmark(url: url)
        showStatusNotice("Removido da Minha Lista")
    }

    func setAdBlockEnabled(_ enabled: Bool) {
        adBlockEnabled = enabled
        repository.setAdBlockEnabled(enabled)
        commands.send(.reload)
    }

    func setStrictRedirectBlock(_ enabled: Bool) {
        strictRedirectBlock = enabled
        repository.setStrictRedirectBlock(enabled)
    }

    func setMobileOptimizationEnabled(_ enabled: Bool) {
        mobileOptimizationEnabled = enabled
        repository.setMobileOptimizationEnabled(enabled)
        commands.send(.reload)
    }

    func setDesktopModeEnabled(_ enabled: Bool) {
        desktopModeEnabled = enabled
        repository.setDesktopModeEnabled(enabled)
        commands.send(.reload)
    }

    func setPictureInPictureEnabled(_ enabled: Bool) {
        pictureInPictureEnabled = enabled
        repository.setPictureInPictureEnabled(enabled)
        webViewConfigVersion += 1
        showStatusNotice(enabled ? "Picture in Picture ativado" : "Picture in Picture desativado")
    }

    func setFocusModeEnabled(_ enabled: Bool) {
        focusModeEnabled = enabled
    }

    private func sanitizeTitle(_ raw: String) -> String {
        var result = raw
        if let regex1 = try? NSRegularExpression(pattern: "pobreflix(\\s*tv)?(\\.(now|com|tv|biz))?", options: .caseInsensitive) {
            result = regex1.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "DENFLIX")
        }
        if let regex2 = try? NSRegularExpression(pattern: "pobre\\s*play|dns\\s*filme", options: .caseInsensitive) {
            result = regex2.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "DENFLIX")
        }
        if let regexTagline = try? NSRegularExpression(pattern: "assistir\\s+filmes\\s+online\\s+e\\s+s[ée]ries\\s+gr[aá]tis(\\s+em)?\\s+hd", options: .caseInsensitive) {
            result = regexTagline.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão")
        }
        if let regex3 = try? NSRegularExpression(pattern: "\\bdiscord\\b", options: .caseInsensitive) {
            result = regex3.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "@denilson_13sp")
        }
        return result
    }
}
