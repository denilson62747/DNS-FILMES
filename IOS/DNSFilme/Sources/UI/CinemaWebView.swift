import Combine
import SwiftUI
import WebKit

private let mobileUserAgent =
    "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"

private let desktopUserAgent =
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15"

private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

struct CinemaWebView: UIViewRepresentable {

    @ObservedObject var viewModel: BrowserViewModel
    fileprivate static var cachedRuleList: WKContentRuleList?

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = viewModel.pictureInPictureEnabled
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsAirPlayForMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        if #available(iOS 15.4, *) {
            config.preferences.isElementFullscreenEnabled = true
        }

        let userContentController = WKUserContentController()
        let bridgeHandler = WeakScriptMessageHandler(delegate: context.coordinator)
        userContentController.add(bridgeHandler, name: "dnsMediaBridge")
        if viewModel.adBlockEnabled, let cached = CinemaWebView.cachedRuleList {
            userContentController.add(cached)
        }
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.customUserAgent = viewModel.desktopModeEnabled ? desktopUserAgent : mobileUserAgent

        context.coordinator.attach(to: webView)
        context.coordinator.syncScriptsAndContentBlocker(
            on: webView,
            adBlockEnabled: viewModel.adBlockEnabled,
            mobileOptEnabled: viewModel.mobileOptimizationEnabled,
            pipEnabled: viewModel.pictureInPictureEnabled,
            initialURLString: viewModel.currentURL,
            loadInitialIfNeeded: true
        )

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let desiredUA = viewModel.desktopModeEnabled ? desktopUserAgent : mobileUserAgent
        if webView.customUserAgent != desiredUA {
            webView.customUserAgent = desiredUA
        }
        context.coordinator.syncScriptsAndContentBlocker(
            on: webView,
            adBlockEnabled: viewModel.adBlockEnabled,
            mobileOptEnabled: viewModel.mobileOptimizationEnabled,
            pipEnabled: viewModel.pictureInPictureEnabled,
            initialURLString: viewModel.currentURL,
            loadInitialIfNeeded: false
        )
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.teardown()
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "dnsMediaBridge")
    }

    // MARK: - Coordinator

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {

        private let viewModel: BrowserViewModel
        private weak var webView: WKWebView?
        private weak var activeVideoFrame: WKFrameInfo?
        private var cancellables = Set<AnyCancellable>()
        private var observations = [NSKeyValueObservation]()
        private var lastAdBlockState: Bool?
        private var lastMobileOptState: Bool?
        private var lastPiPState: Bool?
        private var hasLoadedInitial = false
        private var isPreparingContentRules = false
        private var pendingLoadURL: URL?
        private var rulePrepTimeoutTask: Task<Void, Never>?
        private let contentRuleIdentifier = "dns_filme_adblock_rules_v7"

        init(viewModel: BrowserViewModel) {
            self.viewModel = viewModel
            super.init()

            viewModel.commands
                .receive(on: DispatchQueue.main)
                .sink { [weak self] command in
                    self?.handle(command)
                }
                .store(in: &cancellables)
        }

        func teardown() {
            viewModel.onFlushPlayback()
            rulePrepTimeoutTask?.cancel()
            rulePrepTimeoutTask = nil
            observations.removeAll()
        }

        func attach(to webView: WKWebView) {
            self.webView = webView

            observations = [
                webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.viewModel.onProgressChanged(view.estimatedProgress)
                        if view.estimatedProgress >= 0.35 {
                            self?.injectRuntimeScripts(on: view)
                        }
                    }
                },
                webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.viewModel.onTitleReceived(view.title)
                    }
                },
                webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.viewModel.onNavigationStateChanged(
                            canGoBack: view.canGoBack,
                            canGoForward: view.canGoForward
                        )
                    }
                },
                webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.viewModel.onNavigationStateChanged(
                            canGoBack: view.canGoBack,
                            canGoForward: view.canGoForward
                        )
                    }
                },
            ]
        }

        func syncScriptsAndContentBlocker(
            on webView: WKWebView,
            adBlockEnabled: Bool,
            mobileOptEnabled: Bool,
            pipEnabled: Bool,
            initialURLString: String,
            loadInitialIfNeeded: Bool
        ) {
            let needsUpdate = lastAdBlockState != adBlockEnabled ||
                lastMobileOptState != mobileOptEnabled ||
                lastPiPState != pipEnabled
            guard needsUpdate || loadInitialIfNeeded else { return }

            lastAdBlockState = adBlockEnabled
            lastMobileOptState = mobileOptEnabled
            lastPiPState = pipEnabled

            let controller = webView.configuration.userContentController
            controller.removeAllUserScripts()

            if adBlockEnabled {
                controller.addUserScript(
                    WKUserScript(
                        source: PageInjectionScripts.videoAdBlockerScript,
                        injectionTime: .atDocumentStart,
                        forMainFrameOnly: false
                    )
                )
                controller.addUserScript(
                    WKUserScript(
                        source: PageInjectionScripts.adRemovalScript,
                        injectionTime: .atDocumentStart,
                        forMainFrameOnly: true
                    )
                )
                controller.addUserScript(
                    WKUserScript(
                        source: PageInjectionScripts.adRemovalScript,
                        injectionTime: .atDocumentEnd,
                        forMainFrameOnly: true
                    )
                )
            }

            if mobileOptEnabled {
                controller.addUserScript(
                    WKUserScript(
                        source: PageInjectionScripts.mobileOptimizationScript,
                        injectionTime: .atDocumentEnd,
                        forMainFrameOnly: true
                    )
                )
            }

            controller.addUserScript(
                WKUserScript(
                    source: PageInjectionScripts.brandingScript,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )

            controller.addUserScript(
                WKUserScript(
                    source: PageInjectionScripts.pipSupportScript(enabled: pipEnabled),
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: false
                )
            )

            let targetURL = URL(string: initialURLString) ?? URL(string: AdBlockEngine.homeURLString)

            if !adBlockEnabled {
                controller.removeAllContentRuleLists()
                if loadInitialIfNeeded && !hasLoadedInitial {
                    hasLoadedInitial = true
                    if let targetURL {
                        webView.load(URLRequest(url: targetURL))
                    }
                }
                return
            }

            // If we already have a cached compiled rule list, apply it instantly
            if let cached = CinemaWebView.cachedRuleList {
                controller.removeAllContentRuleLists()
                controller.add(cached)
                if loadInitialIfNeeded && !hasLoadedInitial {
                    hasLoadedInitial = true
                    if let targetURL {
                        webView.load(URLRequest(url: targetURL))
                    }
                }
                return
            }

            // Look up existing compiled rule list in store before recompiling
            guard let ruleStore = WKContentRuleListStore.default() else {
                isPreparingContentRules = false
                flushInitialOrPendingLoad(on: webView, fallbackURL: targetURL, loadInitialIfNeeded: loadInitialIfNeeded)
                return
            }
            isPreparingContentRules = true
            let activeRuleId = contentRuleIdentifier
            rulePrepTimeoutTask?.cancel()
            rulePrepTimeoutTask = Task { @MainActor [weak self, weak webView] in
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, let self, self.isPreparingContentRules else { return }
                self.isPreparingContentRules = false
                self.flushInitialOrPendingLoad(on: webView, fallbackURL: targetURL, loadInitialIfNeeded: loadInitialIfNeeded)
            }
            ruleStore.lookUpContentRuleList(forIdentifier: activeRuleId) { [weak self, weak webView] existingList, _ in
                Task { @MainActor in
                    if let existingList = existingList {
                        print("[DNS FILME AdBlock] WKContentRuleList carregada do cache persistente com sucesso.")
                        self?.rulePrepTimeoutTask?.cancel()
                        CinemaWebView.cachedRuleList = existingList
                        if let controller = webView?.configuration.userContentController {
                            controller.removeAllContentRuleLists()
                            controller.add(existingList)
                        }
                        self?.isPreparingContentRules = false
                        self?.flushInitialOrPendingLoad(on: webView, fallbackURL: targetURL, loadInitialIfNeeded: loadInitialIfNeeded)
                        return
                    }

                    // Compile rule list once and cache
                    if let rulesJSON = AdBlockEngine.buildContentBlockerRulesJSON() {
                        print("[DNS FILME AdBlock] Iniciando compilação nativa de regras WKContentRuleList...")
                        ruleStore.compileContentRuleList(
                            forIdentifier: activeRuleId,
                            encodedContentRuleList: rulesJSON
                        ) { [weak self, weak webView] compiledList, compileError in
                            Task { @MainActor in
                                self?.rulePrepTimeoutTask?.cancel()
                                if let compileError = compileError {
                                    print("[DNS FILME AdBlock] ERRO ao compilar WKContentRuleList: \(compileError.localizedDescription)")
                                }
                                if let compiledList = compiledList {
                                    print("[DNS FILME AdBlock] WKContentRuleList compilada e vinculada com sucesso!")
                                    CinemaWebView.cachedRuleList = compiledList
                                    if let controller = webView?.configuration.userContentController {
                                        controller.removeAllContentRuleLists()
                                        controller.add(compiledList)
                                    }
                                }
                                self?.isPreparingContentRules = false
                                self?.flushInitialOrPendingLoad(on: webView, fallbackURL: targetURL, loadInitialIfNeeded: loadInitialIfNeeded)
                            }
                        }
                    } else {
                        self?.rulePrepTimeoutTask?.cancel()
                        self?.isPreparingContentRules = false
                        self?.flushInitialOrPendingLoad(on: webView, fallbackURL: targetURL, loadInitialIfNeeded: loadInitialIfNeeded)
                    }
                }
            }
        }

        private func flushInitialOrPendingLoad(
            on webView: WKWebView?,
            fallbackURL: URL?,
            loadInitialIfNeeded: Bool
        ) {
            guard let webView else { return }
            if let queuedURL = pendingLoadURL {
                pendingLoadURL = nil
                hasLoadedInitial = true
                webView.load(URLRequest(url: queuedURL))
                return
            }
            if loadInitialIfNeeded && !hasLoadedInitial {
                hasLoadedInitial = true
                if let fallbackURL {
                    webView.load(URLRequest(url: fallbackURL))
                }
            }
        }

        private func handle(_ command: WebViewCommand) {
            guard let webView else { return }
            switch command {
            case .loadURL(let urlString):
                if let url = URL(string: urlString) {
                    if viewModel.adBlockEnabled && isPreparingContentRules && CinemaWebView.cachedRuleList == nil {
                        pendingLoadURL = url
                    } else {
                        webView.load(URLRequest(url: url))
                    }
                }
            case .reload:
                webView.reload()
            case .stopLoading:
                webView.stopLoading()
            case .goBack:
                if webView.canGoBack {
                    webView.goBack()
                }
            case .goForward:
                if webView.canGoForward {
                    webView.goForward()
                }
            case .clearCache:
                let types = WKWebsiteDataStore.allWebsiteDataTypes()
                WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) { [weak self, weak webView] in
                    Task { @MainActor in
                        self?.viewModel.showStatusNotice("Cache e dados temporários limpos")
                        webView?.reload()
                    }
                }
            case .requestPictureInPicture:
                triggerPictureInPicture(on: webView)
            case .restoreFromPictureInPicture:
                restoreFromPictureInPicture(on: webView)
            }
        }

        private func triggerPictureInPicture(on webView: WKWebView) {
            if let frame = activeVideoFrame {
                webView.evaluateJavaScript(
                    PageInjectionScripts.triggerPictureInPictureScript,
                    in: frame,
                    in: .page
                ) { [weak self] result in
                    Task { @MainActor in
                        switch result {
                        case .success(let value):
                            self?.handleTriggerPiPResult(value)
                        case .failure:
                            self?.triggerPiPInMainFrame(on: webView)
                        }
                    }
                }
            } else {
                triggerPiPInMainFrame(on: webView)
            }
        }

        private func triggerPiPInMainFrame(on webView: WKWebView) {
            webView.evaluateJavaScript(PageInjectionScripts.triggerPictureInPictureScript) { [weak self] value, error in
                Task { @MainActor in
                    if error != nil {
                        self?.viewModel.onPiPLimitationDetected("Não foi possível acessar o player desta página para Picture in Picture.")
                        return
                    }
                    self?.handleTriggerPiPResult(value)
                }
            }
        }

        private func handleTriggerPiPResult(_ rawValue: Any?) {
            guard let jsonString = rawValue as? String,
                  let data = jsonString.data(using: .utf8),
                  let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return
            }
            let handled = dict["handled"] as? Bool ?? false
            let reason = dict["reason"] as? String
            if !handled, let reason, !reason.isEmpty {
                // Note: If active video lives in a cross-origin iframe without activeVideoFrame yet,
                // postMessage in triggerPictureInPictureScript may still reach it; surface limitation if none found.
                if !viewModel.hasActiveVideo {
                    viewModel.onPiPLimitationDetected(reason)
                }
            }
        }

        private func restoreFromPictureInPicture(on webView: WKWebView) {
            if let frame = activeVideoFrame {
                webView.evaluateJavaScript(
                    PageInjectionScripts.restoreFromPictureInPictureScript,
                    in: frame,
                    in: .page,
                    completionHandler: nil
                )
            } else {
                webView.evaluateJavaScript(PageInjectionScripts.restoreFromPictureInPictureScript, completionHandler: nil)
            }
        }

        private func injectRuntimeScripts(on webView: WKWebView) {
            if viewModel.adBlockEnabled {
                webView.evaluateJavaScript(PageInjectionScripts.videoAdBlockerScript, completionHandler: nil)
                webView.evaluateJavaScript(PageInjectionScripts.adRemovalScript, completionHandler: nil)
            }
            if viewModel.mobileOptimizationEnabled {
                webView.evaluateJavaScript(PageInjectionScripts.mobileOptimizationScript, completionHandler: nil)
            }
            webView.evaluateJavaScript(PageInjectionScripts.brandingScript, completionHandler: nil)
            webView.evaluateJavaScript(
                PageInjectionScripts.pipSupportScript(enabled: viewModel.pictureInPictureEnabled),
                completionHandler: nil
            )
        }

        // MARK: - WKScriptMessageHandler (HTML5 Media / PiP Bridge)

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "dnsMediaBridge",
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String else {
                return
            }

            switch type {
            case "mediaState":
                activeVideoFrame = message.frameInfo
                let hasVideo = body["hasVideo"] as? Bool ?? false
                let isPlaying = body["isPlaying"] as? Bool ?? false
                let pipSupported = body["pipSupported"] as? Bool ?? false
                let reason = body["limitationReason"] as? String
                let mode = body["mode"] as? String ?? "inline"
                viewModel.onMediaStateChanged(
                    hasVideo: hasVideo,
                    isPlaying: isPlaying,
                    pipSupported: pipSupported,
                    limitationReason: reason,
                    isPiP: mode == "picture-in-picture"
                )
            case "pipState":
                activeVideoFrame = message.frameInfo
                let isPiP = body["isPiP"] as? Bool ?? false
                let isPlaying = body["isPlaying"] as? Bool ?? false
                viewModel.onPiPStateChanged(isPiP: isPiP, isPlaying: isPlaying)
            case "pipError":
                if let reason = body["reason"] as? String, !reason.isEmpty {
                    viewModel.onPiPLimitationDetected(reason)
                }
            case "playbackSample":
                activeVideoFrame = message.frameInfo
                let isPlaying = body["isPlaying"] as? Bool ?? false
                let isBuffering = body["isBuffering"] as? Bool ?? false
                let isAd = body["isAd"] as? Bool ?? false
                let hasDRM = body["hasDRM"] as? Bool ?? false
                let currentTime = body["currentTime"] as? Double ?? 0.0
                let duration = body["duration"] as? Double ?? 0.0
                let frameHost = body["frameHost"] as? String
                if hasDRM {
                    viewModel.onExternalPlayerDetected(
                        host: frameHost ?? "DRM",
                        reason: "Player protegido por DRM (EME); leitura confiável do progresso indisponível."
                    )
                } else {
                    viewModel.onPlaybackSample(
                        isPlaying: isPlaying,
                        isBuffering: isBuffering,
                        isAd: isAd,
                        currentTimeSeconds: currentTime,
                        durationSeconds: duration
                    )
                }
            case "playbackEnded":
                let currentTime = body["currentTime"] as? Double ?? 0.0
                let duration = body["duration"] as? Double ?? 0.0
                viewModel.onPlaybackEnded(currentTimeSeconds: currentTime, durationSeconds: duration)
            case "serverSelected":
                if let label = body["serverLabel"] as? String, !label.isEmpty {
                    viewModel.onServerChanged(label)
                }
            case "externalPlayerProbe":
                let host = body["host"] as? String
                viewModel.onExternalPlayerProbe(host: host)
            case "playbackFlush":
                viewModel.onFlushPlayback()
            default:
                break
            }
        }

        // MARK: - WKNavigationDelegate

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let targetURL = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }

            if targetURL.absoluteString.lowercased().contains("instagram.com/denilson_13sp") {
                if let nativeURL = URL(string: AdBlockEngine.instagramNativeURLString),
                   UIApplication.shared.canOpenURL(nativeURL) {
                    UIApplication.shared.open(nativeURL)
                    decisionHandler(.cancel)
                    return
                }
            }

            let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true

            // Subframe / iframe requests (video players, embeds, media streams):
            // In Android WebView, subframes are handled via shouldInterceptRequest and never rejected
            // due to lack of user gesture (hasUserGesture). We replicate that exact behavior here:
            // only cancel if the subframe is an explicit advertisement/tracker.
            if !isMainFrame {
                if viewModel.adBlockEnabled && AdBlockEngine.shouldBlockRequest(targetURL.absoluteString) {
                    print("[DNS FILME AdBlock] Anúncio em subframe bloqueado: \(targetURL.absoluteString)")
                    viewModel.onAdBlocked(showNotice: false, noticeText: nil)
                    decisionHandler(.cancel)
                    return
                }
                decisionHandler(.allow)
                return
            }

            // Block explicit ad URLs/subdomains BEFORE allowing trusted media hosts (e.g. adx.streamwish.to)
            if viewModel.adBlockEnabled && AdBlockEngine.shouldBlockRequest(targetURL.absoluteString) {
                print("[DNS FILME AdBlock] Requisição/URL de anúncio bloqueada: \(targetURL.absoluteString)")
                viewModel.onAdBlocked(showNotice: true, noticeText: "Anúncio ou redirecionamento bloqueado")
                decisionHandler(.cancel)
                return
            }

            let targetHost = targetURL.host.map { AdBlockEngine.normalizeHost($0) }

            // Allow trusted video player hosts on main frame once ad-domain check passes
            if AdBlockEngine.isTrustedMediaHost(targetHost) {
                decisionHandler(.allow)
                return
            }

            if navigationAction.targetFrame == nil {
                if viewModel.adBlockEnabled {
                    let targetHost = targetURL.host.map { AdBlockEngine.normalizeHost($0) }
                    let isAllowed = AdBlockEngine.isSiteDomain(targetHost) || AdBlockEngine.isTrustedMediaHost(targetHost)
                    if isAllowed {
                        print("[DNS FILME AdBlock] Link target=_blank permitido e carregado na mesma janela: \(targetURL.absoluteString)")
                        webView.load(navigationAction.request)
                    } else {
                        print("[DNS FILME AdBlock] Tentativa de nova janela externa bloqueada: \(targetURL.absoluteString)")
                        viewModel.onAdBlocked(showNotice: true, noticeText: "Pop-up externo bloqueado")
                    }
                    decisionHandler(.cancel)
                    return
                }
            }

            let hasUserGesture = navigationAction.navigationType == .linkActivated ||
                navigationAction.navigationType == .formSubmitted

            let decision = AdBlockEngine.evaluateNavigation(
                targetURL: targetURL,
                currentPageURL: webView.url,
                hasUserGesture: hasUserGesture,
                adBlockEnabled: viewModel.adBlockEnabled,
                strictRedirectBlock: viewModel.strictRedirectBlock
            )

            switch decision {
            case .allow:
                decisionHandler(.allow)
            case .block(let reason):
                print("[DNS FILME AdBlock] Navegação bloqueada (\(reason)): \(targetURL.absoluteString)")
                viewModel.onAdBlocked(showNotice: true, noticeText: reason)
                decisionHandler(.cancel)
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationResponse: WKNavigationResponse,
            decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
        ) {
            if viewModel.adBlockEnabled,
               let responseURL = navigationResponse.response.url?.absoluteString,
               AdBlockEngine.shouldBlockRequest(responseURL) {
                print("[DNS FILME AdBlock] Resposta redirecionada para anúncio bloqueada: \(responseURL)")
                viewModel.onAdBlocked(showNotice: !navigationResponse.isForMainFrame ? false : true, noticeText: nil)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            activeVideoFrame = nil
            if let urlString = webView.url?.absoluteString {
                viewModel.onPageStarted(url: urlString)
            }
            injectRuntimeScripts(on: webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            injectRuntimeScripts(on: webView)
            viewModel.onPageFinished(
                url: webView.url?.absoluteString ?? AdBlockEngine.homeURLString,
                canGoBack: webView.canGoBack,
                canGoForward: webView.canGoForward
            )
            viewModel.onTitleReceived(webView.title)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            viewModel.onMainFrameError(error.localizedDescription)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            viewModel.onMainFrameError(error.localizedDescription)
        }

        // MARK: - WKUIDelegate (Popup & New-Window Blocker)

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if let targetURL = navigationAction.request.url {
                if targetURL.absoluteString.lowercased().contains("instagram.com/denilson_13sp") {
                    viewModel.openInstagramProfile()
                    return nil
                }

                if viewModel.adBlockEnabled {
                    if AdBlockEngine.shouldBlockRequest(targetURL.absoluteString) {
                        print("[DNS FILME AdBlock] Pop-up de anúncio bloqueado em createWebViewWith: \(targetURL.absoluteString)")
                        viewModel.onAdBlocked(showNotice: true, noticeText: "Pop-up de anúncio bloqueado")
                        return nil
                    }

                    let targetHost = targetURL.host.map { AdBlockEngine.normalizeHost($0) }
                    let isAllowed = AdBlockEngine.isSiteDomain(targetHost) || AdBlockEngine.isTrustedMediaHost(targetHost)
                    if isAllowed {
                        print("[DNS FILME AdBlock] Pop-up de link interno/mídia redirecionado para a mesma janela: \(targetURL.absoluteString)")
                        webView.load(navigationAction.request)
                        return nil
                    }

                    print("[DNS FILME AdBlock] Pop-up externo bloqueado em createWebViewWith: \(targetURL.absoluteString)")
                    viewModel.onAdBlocked(showNotice: true, noticeText: "Pop-up externo bloqueado")
                    return nil
                }

                if navigationAction.targetFrame == nil {
                    webView.load(navigationAction.request)
                }
            } else if viewModel.adBlockEnabled {
                viewModel.onAdBlocked(showNotice: false, noticeText: nil)
            }
            return nil
        }
    }
}
