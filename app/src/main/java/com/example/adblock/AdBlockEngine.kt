package com.example.adblock

import java.net.URI
import java.util.Locale

sealed interface NavigationDecision {
    data object Allow : NavigationDecision
    data class Block(val reason: String) : NavigationDecision
}

object AdBlockEngine {

    const val HOME_URL = "https://www.pobreflixtv.now/"

    private val primarySiteDomains = setOf(
        "pobreflixtv.now",
        "pobreflix.now",
        "pobreflixtv.com",
        "pobreflix.biz",
        "pobreflix.tv",
    )

    // Known legitimate video player / embed / CDN hosts that should NOT be treated as ad popups
    private val trustedMediaHosts = setOf(
        "filemoon.sx",
        "filemoon.to",
        "filemoon.in",
        "dood.watch",
        "dood.to",
        "dood.la",
        "dood.so",
        "dood.pm",
        "doodstream.com",
        "ds2play.com",
        "streamtape.com",
        "streamtape.net",
        "mixdrop.co",
        "mixdrop.ag",
        "mixdrop.sb",
        "uqload.io",
        "uqload.co",
        "uqload.ws",
        "voe.sx",
        "supervideo.tv",
        "supervideo.cc",
        "streamwish.to",
        "streamwish.com",
        "vidhide.com",
        "vidhidepro.com",
        "lulustream.com",
        "mp4upload.com",
        "warezcdn.com",
        "warezcdn.link",
        "playerflixapi.com",
        "embedder.net",
        "embed.warezcdn.com",
        "youtube.com",
        "youtu.be",
        "vimeo.com",
        "dailymotion.com",
        "cloudflare.com",
        "cdnjs.cloudflare.com",
        "jsdelivr.net",
        "fonts.googleapis.com",
        "fonts.gstatic.com",
        "gravatar.com",
        "tmdb.org",
        "image.tmdb.org",
        "instagram.com",
    )

    // Extensive list of ad networks, popunder networks, trackers, and malicious redirectors
    private val blockedDomains = hashSetOf(
        // Major ad networks & trackers
        "doubleclick.net",
        "googlesyndication.com",
        "googleadservices.com",
        "googletagservices.com",
        "googletagmanager.com",
        "google-analytics.com",
        "adservice.google.com",
        "pagead2.googlesyndication.com",
        "adnxs.com",
        "amazon-adsystem.com",
        "criteo.com",
        "criteo.net",
        "outbrain.com",
        "taboola.com",
        "mgid.com",
        "revcontent.com",
        "pubmatic.com",
        "rubiconproject.com",
        "openx.net",
        "smartadserver.com",
        "casalemedia.com",
        "indexww.com",
        "lijit.com",
        "bidswitch.net",
        "sharethrough.com",
        "triplelift.com",
        "yieldmo.com",
        "teads.tv",
        "spotxchange.com",
        "springserve.com",
        "quantserve.com",
        "scorecardresearch.com",
        "hotjar.com",
        "clarity.ms",
        "mc.yandex.ru",
        "yandex.ru",
        "connect.facebook.net",
        "facebook.com",
        "ads.twitter.com",
        "analytics.tiktok.com",
        // Streaming / popunder / redirect ad networks
        "popads.net",
        "popcash.net",
        "propellerads.com",
        "propellerclick.com",
        "propush.me",
        "monetag.com",
        "acscdn.com",
        "alwingulla.com",
        "onclickalgo.com",
        "onclickmax.com",
        "onclkds.com",
        "adsterra.com",
        "adsterratools.com",
        "highperformanceformat.com",
        "profitabledisplaynetwork.com",
        "effectivegatecpm.com",
        "topcreativeformat.com",
        "exoclick.com",
        "exosrv.com",
        "realsrv.com",
        "syndication.exoclick.com",
        "juicyads.com",
        "trafficjunky.net",
        "trafficstars.com",
        "hilltopads.net",
        "clickadu.com",
        "admaven.com",
        "ad-maven.com",
        "adskeeper.co.uk",
        "adskeeper.com",
        "adsco.re",
        "a-ads.com",
        "coinzilla.com",
        "bitmedia.io",
        "pushame.com",
        "pushub.net",
        "pushwelcome.com",
        "notifpush.com",
        "zpush.org",
        "evadav.com",
        "galaksion.com",
        "richpush.co",
        "richads.com",
        "zeropark.com",
        "kadam.net",
        "adcash.com",
        "ufpcdn.com",
        "bnmla.com",
        "betterbanners.org",
        "ero-advertising.com",
        "plugrush.com",
        "tsyndicate.com",
        "magsrv.com",
        "pemsrv.com",
        "shukriya90.com",
        "d3iz6lralvg779.cloudfront.net",
        "detroitchicago.com",
        "newstarads.com",
        "shorte.st",
        "adf.ly",
        "linkvertise.com",
        "ouo.io",
        "ouo.press",
        "bc.vc",
        // Betting / Casino / Common Brazilian spam redirects
        "betano.com",
        "bet365.com",
        "1xbet.com",
        "blaze.com",
        "sportingbet.com",
        "estrelabet.com",
        "pixbet.com",
        "superbet.com",
        "kto.com",
        "novibet.com",
        "stake.com",
        "brazino777.com",
        "jogodotigrinho.com",
        "afiliados",
        // Mobile SDK / tracking
        "inmobi.com",
        "applovin.com",
        "unityads.unity3d.com",
        "chartboost.com",
        "vungle.com",
        "adcolony.com",
        "appsflyer.com",
        "adjust.com",
        "branch.io",
        "bugsnag.com",
        "sentry.io",
    )

    private val videoStreamExtensions = setOf(
        ".m3u8", ".mp4", ".mpd", ".ts", ".m4s", ".webm", ".mkv", ".vtt", ".srt", ".woff2", ".woff"
    )

    private val adPathRegex = Regex(
        pattern = "(?i)(/ads?/|/adserver|/adunit|/popunder|/popup[-_]?ad|/banners?/|/sponsor|/prebid|pagead|vast\\.xml|vpaid|googlesyndication|doubleclick|popads|popcash|adsterra|propeller|exoclick|clickadu|monetag|histats\\.com|whos\\.amung\\.us)",
    )

    private val adHostKeywordRegex = Regex(
        pattern = "(?i)(^|\\.)(ads?|adserv|adserver|adservice|pop|popunder|popup|tracker|tracking|analytics|telemetry|banner|banners|promo|affiliates?|clicktrack|retarget|syndication)\\.",
    )

    fun isSiteDomain(host: String?): Boolean {
        if (host.isNullOrBlank()) return false
        val normalized = host.lowercase(Locale.US).removePrefix("www.")
        return primarySiteDomains.any { domain ->
            normalized == domain || normalized.endsWith(".$domain")
        }
    }

    fun isTrustedMediaHost(host: String?): Boolean {
        if (host.isNullOrBlank()) return false
        val normalized = host.lowercase(Locale.US).removePrefix("www.")
        if (isSiteDomain(normalized)) return true
        return trustedMediaHosts.any { trusted ->
            normalized == trusted || normalized.endsWith(".$trusted")
        }
    }

    fun shouldBlockRequest(url: String?): Boolean {
        if (url.isNullOrBlank()) return false
        val lowerUrl = url.lowercase(Locale.US)
        if (lowerUrl.startsWith("data:") || lowerUrl.startsWith("blob:") || lowerUrl.startsWith("about:")) {
            return false
        }

        val uri = runCatching { URI.create(url) }.getOrNull() ?: return false
        val host = uri.host?.lowercase(Locale.US)?.removePrefix("www.") ?: return false
        val path = uri.path?.lowercase(Locale.US).orEmpty()

        // Never block actual video segments / subtitles / fonts
        if (videoStreamExtensions.any { path.endsWith(it) }) {
            return false
        }

        // Never block primary site's own first-party resources unless clearly an ad path
        val isFirstParty = isSiteDomain(host)

        if (!isFirstParty && matchesBlockedDomain(host)) {
            return true
        }

        if (!isFirstParty && adHostKeywordRegex.containsMatchIn(host)) {
            return true
        }

        if (adPathRegex.containsMatchIn(lowerUrl)) {
            return true
        }

        return false
    }

    fun evaluateNavigation(
        targetUrl: String,
        currentPageUrl: String?,
        hasUserGesture: Boolean,
        adBlockEnabled: Boolean,
        strictRedirectBlock: Boolean,
    ): NavigationDecision {
        val lower = targetUrl.lowercase(Locale.US)

        // Block dangerous or commercial app-store / intent hijacks
        if (lower.startsWith("intent:") ||
            lower.startsWith("market:") ||
            lower.startsWith("tel:") ||
            lower.startsWith("sms:") ||
            lower.startsWith("mailto:")
        ) {
            return NavigationDecision.Block("Esquema externo bloqueado")
        }

        if (!lower.startsWith("http://") && !lower.startsWith("https://")) {
            return NavigationDecision.Block("Protocolo não suportado")
        }

        if (!adBlockEnabled) {
            return NavigationDecision.Allow
        }

        val targetHost = runCatching { URI.create(targetUrl).host?.lowercase(Locale.US)?.removePrefix("www.") }
            .getOrNull() ?: return NavigationDecision.Block("Host inválido")

        if (matchesBlockedDomain(targetHost) || adHostKeywordRegex.containsMatchIn(targetHost) || adPathRegex.containsMatchIn(lower)) {
            return NavigationDecision.Block("Domínio de anúncio bloqueado")
        }

        // Block auto-redirects (without user gesture) to external hosts
        if (!hasUserGesture && !isSiteDomain(targetHost) && !isTrustedMediaHost(targetHost)) {
            return NavigationDecision.Block("Redirecionamento automático bloqueado")
        }

        // In strict mode, prevent main-frame navigation away from PobreFlix to unknown external domains
        // (while still allowing trusted video embed/player hosts if navigated directly)
        if (strictRedirectBlock && !isSiteDomain(targetHost) && !isTrustedMediaHost(targetHost)) {
            val currentHost = currentPageUrl?.let {
                runCatching { URI.create(it).host?.lowercase(Locale.US)?.removePrefix("www.") }.getOrNull()
            }
            if (currentHost == null || isSiteDomain(currentHost)) {
                return NavigationDecision.Block("Redirecionamento externo bloqueado")
            }
        }

        return NavigationDecision.Allow
    }

    private fun matchesBlockedDomain(host: String): Boolean {
        if (blockedDomains.contains(host)) return true
        var idx = host.indexOf('.')
        while (idx != -1 && idx + 1 < host.length) {
            val parent = host.substring(idx + 1)
            if (blockedDomains.contains(parent)) return true
            idx = host.indexOf('.', idx + 1)
        }
        return false
    }
}
