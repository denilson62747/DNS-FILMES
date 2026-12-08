package com.example.ui

import android.annotation.SuppressLint
import android.graphics.Bitmap
import android.os.Message
import android.view.View
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.viewinterop.AndroidView
import com.example.adblock.AdBlockEngine
import com.example.adblock.NavigationDecision
import com.example.adblock.PageInjectionScripts
import com.example.ui.theme.CinemaObsidian
import kotlinx.coroutines.flow.SharedFlow
import java.io.ByteArrayInputStream

private const val MOBILE_USER_AGENT =
    "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36"

private const val DESKTOP_USER_AGENT =
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

@SuppressLint("SetJavaScriptEnabled")
@Composable
fun CinemaWebView(
    initialUrl: String,
    adBlockEnabled: Boolean,
    strictRedirectBlock: Boolean,
    mobileOptimizationEnabled: Boolean,
    desktopModeEnabled: Boolean,
    commands: SharedFlow<WebViewCommand>,
    popupBlockedNotice: String,
    cacheClearedNotice: String,
    onPageStarted: (String) -> Unit,
    onPageFinished: (String, Boolean, Boolean) -> Unit,
    onProgressChanged: (Int) -> Unit,
    onTitleReceived: (String?) -> Unit,
    onNavigationStateChanged: (Boolean, Boolean) -> Unit,
    onMainFrameError: (String?) -> Unit,
    onAdBlocked: (Boolean, String?) -> Unit,
    onShowNotice: (String) -> Unit,
    onEnterFullscreen: (View, WebChromeClient.CustomViewCallback) -> Unit,
    onExitFullscreen: () -> Unit,
    onPlaybackSample: (Boolean, Boolean, Boolean, Double, Double, String?, String?) -> Unit,
    onPlaybackEnded: (Double, Double) -> Unit,
    onServerChanged: (String) -> Unit,
    onExternalPlayerDetected: (String, String) -> Unit,
    onFlushPlayback: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current

    val currentAdBlock by rememberUpdatedState(adBlockEnabled)
    val currentStrictRedirect by rememberUpdatedState(strictRedirectBlock)
    val currentMobileOpt by rememberUpdatedState(mobileOptimizationEnabled)
    val currentDesktopMode by rememberUpdatedState(desktopModeEnabled)
    val currentPopupNotice by rememberUpdatedState(popupBlockedNotice)

    var webViewRef by remember { mutableStateOf<WebView?>(null) }

    val webView = remember {
        val cacheDirReady = com.example.ensureWebViewCacheDirs(context.applicationContext)
        WebView(context).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
            setBackgroundColor(CinemaObsidian.toArgb())
            isVerticalScrollBarEnabled = true
            isHorizontalScrollBarEnabled = false
            overScrollMode = View.OVER_SCROLL_NEVER

            val webViewInstance = this
            CookieManager.getInstance().apply {
                setAcceptCookie(true)
                setAcceptThirdPartyCookies(webViewInstance, true)
            }

            settings.apply {
                javaScriptEnabled = true
                domStorageEnabled = true
                useWideViewPort = true
                loadWithOverviewMode = true
                builtInZoomControls = true
                displayZoomControls = false
                setSupportZoom(true)
                mediaPlaybackRequiresUserGesture = false
                mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
                allowContentAccess = true
                cacheMode = if (cacheDirReady) WebSettings.LOAD_DEFAULT else WebSettings.LOAD_NO_CACHE
                // Prevent automatic JS popups
                javaScriptCanOpenWindowsAutomatically = false
                setSupportMultipleWindows(true)
                userAgentString = if (desktopModeEnabled) DESKTOP_USER_AGENT else MOBILE_USER_AGENT
            }

            class WatchTimeBridge {
                @android.webkit.JavascriptInterface
                fun onPlaybackSample(
                    isPlaying: Boolean,
                    isBuffering: Boolean,
                    isAd: Boolean,
                    currentTimeSeconds: Double,
                    durationSeconds: Double,
                    pageUrl: String?,
                    pageTitle: String?,
                ) {
                    webViewInstance.post {
                        onPlaybackSample(
                            isPlaying,
                            isBuffering,
                            isAd,
                            currentTimeSeconds,
                            durationSeconds,
                            pageUrl,
                            pageTitle,
                        )
                    }
                }

                @android.webkit.JavascriptInterface
                fun onPlaybackEnded(currentTimeSeconds: Double, durationSeconds: Double) {
                    webViewInstance.post {
                        onPlaybackEnded(currentTimeSeconds, durationSeconds)
                    }
                }

                @android.webkit.JavascriptInterface
                fun onServerChanged(serverLabel: String?) {
                    val label = serverLabel?.trim().orEmpty()
                    if (label.isNotEmpty()) {
                        webViewInstance.post {
                            onServerChanged(label)
                        }
                    }
                }

                @android.webkit.JavascriptInterface
                fun onExternalPlayerDetected(host: String?, reason: String?) {
                    webViewInstance.post {
                        onExternalPlayerDetected(host.orEmpty(), reason.orEmpty())
                    }
                }

                @android.webkit.JavascriptInterface
                fun onFlushRequested() {
                    webViewInstance.post {
                        onFlushPlayback()
                    }
                }
            }
            addJavascriptInterface(WatchTimeBridge(), "AndroidWatchBridge")

            webViewClient = object : WebViewClient() {

                override fun shouldInterceptRequest(
                    view: WebView?,
                    request: WebResourceRequest?,
                ): WebResourceResponse? {
                    if (!currentAdBlock || request == null) {
                        return super.shouldInterceptRequest(view, request)
                    }
                    val reqUrl = request.url?.toString()
                    if (!request.isForMainFrame && AdBlockEngine.shouldBlockRequest(reqUrl)) {
                        view?.post { onAdBlocked(false, null) }
                        return WebResourceResponse(
                            "text/plain",
                            "utf-8",
                            ByteArrayInputStream(ByteArray(0)),
                        )
                    }
                    return super.shouldInterceptRequest(view, request)
                }

                override fun shouldOverrideUrlLoading(
                    view: WebView?,
                    request: WebResourceRequest?,
                ): Boolean {
                    val req = request ?: return false
                    val targetUrl = req.url?.toString() ?: return false
                    val currentPageUrl = view?.url

                    if (targetUrl.contains("instagram.com/denilson_13sp", ignoreCase = true)) {
                        val launchedNative = runCatching {
                            val intent = android.content.Intent(
                                android.content.Intent.ACTION_VIEW,
                                android.net.Uri.parse(targetUrl),
                            ).apply {
                                setPackage("com.instagram.android")
                            }
                            context.startActivity(intent)
                            true
                        }.getOrDefault(false)
                        if (launchedNative) return true
                    }

                    return when (
                        AdBlockEngine.evaluateNavigation(
                            targetUrl = targetUrl,
                            currentPageUrl = currentPageUrl,
                            hasUserGesture = req.hasGesture(),
                            adBlockEnabled = currentAdBlock,
                            strictRedirectBlock = currentStrictRedirect,
                        )
                    ) {
                        is NavigationDecision.Allow -> false
                        is NavigationDecision.Block -> {
                            onAdBlocked(true, currentPopupNotice)
                            true
                        }
                    }
                }

                override fun onPageStarted(view: WebView?, url: String?, favicon: Bitmap?) {
                    super.onPageStarted(view, url, favicon)
                    if (!url.isNullOrBlank()) {
                        onPageStarted(url)
                    }
                    if (view != null) {
                        injectScripts(view, currentAdBlock, currentMobileOpt)
                    }
                }

                override fun onPageFinished(view: WebView?, url: String?) {
                    super.onPageFinished(view, url)
                    if (view != null) {
                        injectScripts(view, currentAdBlock, currentMobileOpt)
                        onPageFinished(
                            url ?: view.url.orEmpty(),
                            view.canGoBack(),
                            view.canGoForward(),
                        )
                    }
                }

                override fun doUpdateVisitedHistory(view: WebView?, url: String?, isReload: Boolean) {
                    super.doUpdateVisitedHistory(view, url, isReload)
                    if (view != null) {
                        onNavigationStateChanged(view.canGoBack(), view.canGoForward())
                    }
                }

                override fun onReceivedError(
                    view: WebView?,
                    request: WebResourceRequest?,
                    error: WebResourceError?,
                ) {
                    super.onReceivedError(view, request, error)
                    if (request?.isForMainFrame == true) {
                        onMainFrameError(error?.description?.toString())
                    }
                }
            }

            webChromeClient = object : WebChromeClient() {
                override fun onProgressChanged(view: WebView?, newProgress: Int) {
                    super.onProgressChanged(view, newProgress)
                    onProgressChanged(newProgress)
                    if (view != null && newProgress >= 35) {
                        injectScripts(view, currentAdBlock, currentMobileOpt)
                    }
                }

                override fun onReceivedTitle(view: WebView?, title: String?) {
                    super.onReceivedTitle(view, title)
                    onTitleReceived(title)
                }

                override fun onCreateWindow(
                    view: WebView?,
                    isDialog: Boolean,
                    isUserGesture: Boolean,
                    resultMsg: Message?,
                ): Boolean {
                    val hitResult = view?.hitTestResult
                    val extra = hitResult?.extra
                    if (isUserGesture && !extra.isNullOrBlank() &&
                        extra.contains("instagram.com/denilson_13sp", ignoreCase = true)
                    ) {
                        view.loadUrl(extra)
                        return false
                    }
                    // Kill all popup/popunder windows while allowing click inside same view if needed
                    if (currentAdBlock) {
                        onAdBlocked(true, currentPopupNotice)
                        return false
                    }
                    if (!extra.isNullOrBlank() && extra.startsWith("http")) {
                        view.loadUrl(extra)
                    }
                    return false
                }

                override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
                    if (view != null && callback != null) {
                        onEnterFullscreen(view, callback)
                    }
                }

                override fun onHideCustomView() {
                    onExitFullscreen()
                }
            }

            loadUrl(initialUrl)
        }.also { webViewRef = it }
    }

    // Keep User-Agent and zoom/overview synced with Desktop Mode toggle
    LaunchedEffect(desktopModeEnabled) {
        webView.settings.apply {
            userAgentString = if (desktopModeEnabled) DESKTOP_USER_AGENT else MOBILE_USER_AGENT
            useWideViewPort = true
            loadWithOverviewMode = desktopModeEnabled || mobileOptimizationEnabled
        }
    }

    LaunchedEffect(commands) {
        commands.collect { command ->
            when (command) {
                is WebViewCommand.LoadUrl -> webView.loadUrl(command.url)
                is WebViewCommand.Reload -> webView.reload()
                is WebViewCommand.StopLoading -> webView.stopLoading()
                is WebViewCommand.GoBack -> if (webView.canGoBack()) webView.goBack()
                is WebViewCommand.GoForward -> if (webView.canGoForward()) webView.goForward()
                is WebViewCommand.ClearCache -> {
                    webView.clearCache(true)
                    webView.clearFormData()
                    com.example.ensureWebViewCacheDirs(context.applicationContext)
                    onShowNotice(cacheClearedNotice)
                    webView.reload()
                }
            }
        }
    }

    DisposableEffect(Unit) {
        onDispose {
            onFlushPlayback()
            webViewRef?.apply {
                stopLoading()
                destroy()
            }
        }
    }

    AndroidView(
        factory = { webView },
        modifier = modifier,
    )
}

private fun injectScripts(
    webView: WebView,
    adBlockEnabled: Boolean,
    mobileOptEnabled: Boolean,
) {
    if (adBlockEnabled) {
        webView.evaluateJavascript(PageInjectionScripts.buildAdRemovalScript(), null)
    }
    if (mobileOptEnabled) {
        webView.evaluateJavascript(PageInjectionScripts.buildMobileOptimizationScript(), null)
    }
    webView.evaluateJavascript(PageInjectionScripts.buildBrandingScript(), null)
    webView.evaluateJavascript(PageInjectionScripts.buildPlaybackTrackingScript(), null)
}
