import Foundation

enum NavigationDecision: Equatable {
    case allow
    case block(reason: String)
}

enum AdBlockEngine {

    static let homeURLString = "https://www.pobreflixtv.now/"
    static let instagramURLString = "https://www.instagram.com/denilson_13sp/"
    static let instagramNativeURLString = "instagram://user?username=denilson_13sp"
    static let pixDonationKey = "6cd2f0df-fce3-4cc8-800d-a7d3856757cd"

    static let primarySiteDomains: Set<String> = [
        "pobreflixtv.now",
        "pobreflix.now",
        "pobreflixtv.com",
        "pobreflix.biz",
        "pobreflix.tv",
        "pobreflix.vip",
        "pobreflix.cx",
        "pobreflix.org",
    ]

    static let trustedMediaHosts: Set<String> = [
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
        "plenoflu.com",
        "embedder.net",
        "embed.warezcdn.com",
        "wolfstream.tv",
        "dropload.io",
        "streamvid.net",
        "fembed.com",
        "femax20.com",
        "sendvid.com",
        "streamlare.com",
        "hxfile.co",
        "upstream.to",
        "streamhub.ink",
        "streamhub.to",
        "streamcrypt.net",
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
    ]

    static let blockedDomains: [String] = [
        // Major ad networks & trackers
        "imasdk.googleapis.com",
        "securepubads.g.doubleclick.net",
        "pubads.g.doubleclick.net",
        "an.yandex.ru",
        "vast.yandex.ru",
        "adx.streamwish.to",
        "vast.ad-delivery.net",
        "servetraff.com",
        "api.vidplus.io",
        "engine.videoadex.com",
        "vidcrunch.com",
        "springserve.com",
        "spotxchange.com",
        "adform.net",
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
        // Additional VAST / VPAID / mobile pre-roll video ad servers
        "vidroll.io",
        "connatix.com",
        "lkqd.net",
        "vidoomy.com",
        "aniview.com",
        "primis.tech",
        "bidgear.com",
        "pubfuture.com",
        "anyclip.com",
        "adkernel.com",
        "admixer.net",
        "152media.com",
        "vlitag.com",
        "trafficfactory.biz",
        "adnium.com",
        "adxpansion.com",
        "twinred.com",
        "adxxx.com",
        "adtelligent.com",
        "servebom.com",
        "adsrvr.org",
        "acint.net",
        "theadx.com",
        // Additional redirect & ad banner servers from user report
        "srv224.com",
        "pixelmeshweb.com",
        "chillbet.com",
        "chillbet.bet",
        "chillbet.net",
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
    ]

    private static let blockedDomainsSet: Set<String> = Set(blockedDomains)

    // HLS / DASH playlists, chunks, subtitles, and web fonts (never block on legitimate CDNs)
    private static let hlsAndSubtitleExtensions: Set<String> = [
        ".m3u8", ".mpd", ".ts", ".m4s", ".vtt", ".srt", ".woff2", ".woff"
    ]

    private static let directVideoExtensions: Set<String> = [
        ".mp4", ".webm", ".mkv"
    ]

    private static let adPathRegex = try? NSRegularExpression(
        pattern: "(/ads?/|/adserver|/adunit|/popunder|/popup[-_]?ad|/banners?/|/sponsor|/prebid|pagead|/vast(/|\\?|$|\\.(xml|json))|/vmap(/|\\?|$|\\.(xml|json))|/vpaid(/|\\?|$|\\.(xml|js))|[?&](vast|vmap|vpaid|preroll|midroll|ad_tag|adtag|videoads)=|/preroll|/midroll|/videoads/|imasdk|googlesyndication|doubleclick|popads|popcash|adsterra|propeller|exoclick|exosrv|tsyndicate|magsrv|pemsrv|realsrv|clickadu|monetag|servetraff|histats\\.com|whos\\.amung\\.us|srv224\\.com|pixelmesh|chillbet)",
        options: [.caseInsensitive]
    )

    private static let adHostKeywordRegex = try? NSRegularExpression(
        pattern: "(^|\\.)(ads?|adserv|adserver|adservice|popunder|popup|tracker|tracking|analytics|telemetry|banner|banners|affiliates?|clicktrack|retarget|syndication|srv224|servetraff|chillbet.*|pixelmesh.*|trafficjunky|trafficstars|onclick)\\.",
        options: [.caseInsensitive]
    )

    static func isSiteDomain(_ host: String?) -> Bool {
        guard let host, !host.isEmpty else { return false }
        let normalized = normalizeHost(host)
        return primarySiteDomains.contains { domain in
            normalized == domain || normalized.hasSuffix(".\(domain)")
        }
    }

    static func isTrustedMediaHost(_ host: String?) -> Bool {
        guard let host, !host.isEmpty else { return false }
        let normalized = normalizeHost(host)
        if isSiteDomain(normalized) { return true }
        return trustedMediaHosts.contains { trusted in
            normalized == trusted || normalized.hasSuffix(".\(trusted)")
        }
    }

    static func shouldBlockRequest(_ urlString: String?) -> Bool {
        guard let urlString, !urlString.isEmpty else { return false }
        let lower = urlString.lowercased()
        if lower.hasPrefix("data:") || lower.hasPrefix("blob:") || lower.hasPrefix("about:") {
            return false
        }
        guard let url = URL(string: urlString), let rawHost = url.host else { return false }
        let host = normalizeHost(rawHost)
        let path = url.path.lowercased()
        let isFirstParty = isSiteDomain(host)

        // 1. Block known ad networks and tracking hosts first (including .mp4 pre-roll video ads hosted on ad servers)
        if !isFirstParty && matchesBlockedDomain(host) {
            return true
        }
        if !isFirstParty && matchesRegex(adHostKeywordRegex, in: host) {
            return true
        }

        // 2. Block explicit ad paths (including VAST/VMAP/VPAID/preroll tags and ad .mp4 files) even on player domains
        if matchesRegex(adPathRegex, in: lower) {
            return true
        }

        // 3. Never block legitimate HLS/DASH streams, chunks, subtitles, fonts, or clean video files
        if hlsAndSubtitleExtensions.contains(where: { path.hasSuffix($0) }) ||
            directVideoExtensions.contains(where: { path.hasSuffix($0) }) {
            return false
        }

        // 4. Allow trusted media players and first-party domains for clean streaming content
        if isTrustedMediaHost(host) || isFirstParty {
            return false
        }

        return false
    }

    static func evaluateNavigation(
        targetURL: URL,
        currentPageURL: URL?,
        hasUserGesture: Bool,
        adBlockEnabled: Bool,
        strictRedirectBlock: Bool
    ) -> NavigationDecision {
        let lower = targetURL.absoluteString.lowercased()
        let scheme = targetURL.scheme?.lowercased() ?? ""

        if ["intent", "market", "itms-apps", "itms-appss", "tel", "sms", "mailto"].contains(scheme) {
            return .block(reason: "Esquema externo bloqueado")
        }

        if scheme != "http" && scheme != "https" {
            return .block(reason: "Protocolo não suportado")
        }

        if !adBlockEnabled {
            return .allow
        }

        guard let rawHost = targetURL.host else {
            return .block(reason: "Host inválido")
        }
        let targetHost = normalizeHost(rawHost)

        if matchesBlockedDomain(targetHost) ||
            matchesRegex(adHostKeywordRegex, in: targetHost) ||
            matchesRegex(adPathRegex, in: lower) {
            return .block(reason: "Domínio de anúncio bloqueado")
        }

        if !hasUserGesture && !isSiteDomain(targetHost) && !isTrustedMediaHost(targetHost) {
            return .block(reason: "Redirecionamento automático bloqueado")
        }

        if strictRedirectBlock && !isSiteDomain(targetHost) && !isTrustedMediaHost(targetHost) {
            let currentHost = currentPageURL?.host.map(normalizeHost)
            if currentHost == nil || isSiteDomain(currentHost) {
                return .block(reason: "Redirecionamento externo bloqueado")
            }
        }

        return .allow
    }

    /// Compiles native WebKit WKContentRuleList JSON rules for blocking video-ad networks & cosmetic ad containers.
    /// IMPORTANT: WebKit DFACombiner suffers exponential state/memory explosion if hundreds of rules use nested quantifiers
    /// like `([a-z0-9-]+\\.)*` or `^https?://.*`. Keep WebKit rules focused on core video-ad/VAST/popunder hosts using
    /// non-nested patterns so compilation finishes in a few milliseconds without crashing on device.
    static let contentBlockerCoreDomains: [String] = [
        "imasdk.googleapis.com",
        "securepubads.g.doubleclick.net",
        "pubads.g.doubleclick.net",
        "pagead2.googlesyndication.com",
        "doubleclick.net",
        "googlesyndication.com",
        "googleadservices.com",
        "adservice.google.com",
        "vast.yandex.ru",
        "an.yandex.ru",
        "adx.streamwish.to",
        "vast.ad-delivery.net",
        "servetraff.com",
        "api.vidplus.io",
        "engine.videoadex.com",
        "vidcrunch.com",
        "springserve.com",
        "spotxchange.com",
        "vidroll.io",
        "connatix.com",
        "lkqd.net",
        "vidoomy.com",
        "aniview.com",
        "primis.tech",
        "bidgear.com",
        "pubfuture.com",
        "anyclip.com",
        "adkernel.com",
        "admixer.net",
        "152media.com",
        "vlitag.com",
        "adtelligent.com",
        "servebom.com",
        "theadx.com",
        "exoclick.com",
        "exosrv.com",
        "realsrv.com",
        "tsyndicate.com",
        "magsrv.com",
        "pemsrv.com",
        "popads.net",
        "popcash.net",
        "propellerads.com",
        "propellerclick.com",
        "monetag.com",
        "acscdn.com",
        "alwingulla.com",
        "onclickalgo.com",
        "adsterra.com",
        "highperformanceformat.com",
        "topcreativeformat.com",
        "profitabledisplaynetwork.com",
        "effectivegatecpm.com",
        "juicyads.com",
        "trafficjunky.net",
        "trafficstars.com",
        "hilltopads.net",
        "clickadu.com",
        "admaven.com",
        "ad-maven.com",
        "adcash.com",
        "galaksion.com",
        "evadav.com",
        "richads.com",
        "srv224.com",
        "pixelmeshweb.com",
        "chillbet.com"
    ]

    static func buildContentBlockerRulesJSON() -> String? {
        var rules: [[String: Any]] = []

        // 1. Block core video-ad, VAST, and popunder domains using flat (non-nested) WebKit DFA filters
        for domain in contentBlockerCoreDomains {
            let trimmed = domain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !trimmed.isEmpty, trimmed.contains(".") else { continue }
            let escaped = NSRegularExpression.escapedPattern(for: trimmed)
            rules.append([
                "trigger": [
                    "url-filter": "^https?://\(escaped)/"
                ],
                "action": [
                    "type": "block"
                ]
            ])
            rules.append([
                "trigger": [
                    "url-filter": "^https?://[a-z0-9-]+\\.\(escaped)/"
                ],
                "action": [
                    "type": "block"
                ]
            ])
        }

        // 2. Block explicit VAST/VMAP/VPAID/pre-roll endpoints across ALL frames (without `^https?://.*` prefix)
        let videoAdPathFilters = [
            "/vast\\.xml",
            "/vast\\.json",
            "/vmap\\.xml",
            "/vmap\\.json",
            "/vpaid\\.js",
            "/vast/",
            "/vast\\?",
            "/vmap/",
            "/vmap\\?",
            "/preroll",
            "/midroll",
            "[?&]preroll=",
            "[?&]midroll=",
            "[?&]ad_tag=",
            "[?&]adtag=",
            "[?&]vast=",
            "[?&]vmap="
        ]
        for pathFilter in videoAdPathFilters {
            rules.append([
                "trigger": [
                    "url-filter": pathFilter
                ],
                "action": [
                    "type": "block"
                ]
            ])
        }

        // 3. Block explicit ad paths unless on trusted media player domains (prefix `*` matches subdomains too)
        let explicitAdPathFilters = [
            "/ads/",
            "/adserver/",
            "/adunit/",
            "/popunder/",
            "/popup-ad/",
            "/popup_ad/",
            "/prebid/"
        ]
        let mediaWhitelist = trustedMediaHosts
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
            .map { "*\($0)" }
            .sorted()
        for pathFilter in explicitAdPathFilters {
            rules.append([
                "trigger": [
                    "url-filter": pathFilter,
                    "unless-domain": mediaWhitelist
                ],
                "action": [
                    "type": "block"
                ]
            ])
        }

        // 4. Cosmetic CSS hiding rule via WebKit Content Blocker
        let cssSelector = [
            "ins.adsbygoogle",
            ".adsbygoogle",
            "[id^=\"google_ads\"]",
            "[id^=\"div-gpt-ad\"]",
            "[class*=\"ad-banner\"]",
            "[class*=\"ad_banner\"]",
            "[id*=\"ad-banner\"]",
            "[id*=\"ad_banner\"]",
            "[class*=\"banner-ad\"]",
            "[class*=\"banner_ad\"]",
            "[class*=\"adsbox\"]",
            "[class*=\"ad-container\"]",
            "[class*=\"ad_container\"]",
            "[id*=\"ad-container\"]",
            "[class*=\"popunder\"]",
            "[id*=\"popunder\"]",
            "[class*=\"popup-ad\"]",
            "[id*=\"popup-ad\"]",
            "[class*=\"floating-ad\"]",
            "[class*=\"sticky-ad\"]",
            "[class*=\"chillbet\"]",
            "[class*=\"betano\"]",
            "[class*=\"bet365\"]",
            "[class*=\"1xbet\"]",
            "[class*=\"blaze\"]",
            "[class*=\"pixbet\"]",
            "[class*=\"estrelabet\"]",
            "[class*=\"brazino\"]",
            "[class*=\"advertisement\"]",
            "[id*=\"advertisement\"]",
            "[data-ad-slot]",
            "[data-google-query-id]",
            "iframe[src*=\"doubleclick\"]",
            "iframe[src*=\"googlesyndication\"]",
            "iframe[src*=\"adsterra\"]",
            "iframe[src*=\"popads\"]",
            "iframe[src*=\"exoclick\"]",
            "iframe[src*=\"propeller\"]",
            "iframe[src*=\"highperformanceformat\"]",
            "iframe[src*=\"topcreativeformat\"]",
            "iframe[src*=\"srv224\"]",
            "iframe[src*=\"pixelmesh\"]",
            "a[href*=\"betano\"]",
            "a[href*=\"bet365\"]",
            "a[href*=\"1xbet\"]",
            "a[href*=\"blaze\"]",
            "a[href*=\"pixbet\"]",
            "a[href*=\"estrelabet\"]",
            "a[href*=\"brazino\"]",
            "a[href*=\"chillbet\"]",
            "a[href*=\"srv224\"]",
            "a[href*=\"pixelmesh\"]"
        ].joined(separator: ", ")

        rules.append([
            "trigger": [
                "url-filter": ".*",
                "unless-domain": mediaWhitelist
            ],
            "action": [
                "type": "css-display-none",
                "selector": cssSelector
            ]
        ])

        guard let data = try? JSONSerialization.data(withJSONObject: rules, options: []),
              let json = String(data: data, encoding: .utf8) else {
            return nil
        }
        return json
    }

    static func normalizeHost(_ host: String) -> String {
        let lower = host.lowercased()
        if lower.hasPrefix("www.") {
            return String(lower.dropFirst(4))
        }
        return lower
    }

    private static func matchesBlockedDomain(_ host: String) -> Bool {
        if blockedDomainsSet.contains(host) { return true }
        var searchStart = host.startIndex
        while let dotIndex = host[searchStart...].firstIndex(of: ".") {
            let nextIndex = host.index(after: dotIndex)
            guard nextIndex < host.endIndex else { break }
            let parent = String(host[nextIndex...])
            if blockedDomainsSet.contains(parent) { return true }
            searchStart = nextIndex
        }
        return false
    }

    private static func matchesRegex(_ regex: NSRegularExpression?, in text: String) -> Bool {
        guard let regex else { return false }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }

    static func normalizedBookmarkKey(_ urlString: String) -> String {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed) else {
            return trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        }
        components.fragment = nil
        if let scheme = components.scheme?.lowercased() {
            components.scheme = scheme
        }
        if let host = components.host?.lowercased() {
            components.host = host
        }
        while components.path.count > 1 && components.path.hasSuffix("/") {
            components.path.removeLast()
        }
        if components.path == "/" {
            components.path = ""
        }
        return components.string ?? trimmed
    }

    static func isDetailPageURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString),
              let host = url.host,
              isSiteDomain(normalizeHost(host)) else {
            return false
        }

        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let queryItems = components.queryItems,
           queryItems.contains(where: { item in
               let name = item.name.lowercased()
               return (name == "s" || name == "q" || name == "search" || name == "busca") && !(item.value ?? "").isEmpty
           }) {
            return false
        }

        let segments = url.pathComponents
            .filter { $0 != "/" && !$0.isEmpty }
            .map { $0.lowercased() }

        guard !segments.isEmpty else { return false }
        if segments.contains("page") || segments.contains("pagina") {
            return false
        }

        let nonDetailPrefixes: Set<String> = [
            "genero", "generos", "genre", "categoria", "categorias", "category",
            "ano", "anos", "year", "busca", "pesquisa", "search",
            "tag", "tags", "ator", "atores", "actor", "elenco", "cast",
            "diretor", "director", "pais", "country",
            "lancamentos", "populares", "em-alta", "em-breve", "top-imdb", "destaques",
            "contato", "sobre", "termos", "termos-de-uso", "privacidade",
            "politica-de-privacidade", "dmca", "sitemap", "login", "cadastro", "conta",
            "wp-admin", "wp-content", "wp-json", "feed"
        ]
        if nonDetailPrefixes.contains(segments[0]) {
            return false
        }

        let catalogRootsOnly: Set<String> = [
            "filmes", "filmes-online", "filme",
            "series", "series-online", "serie",
            "animes", "anime", "doramas", "dorama",
            "desenhos", "novelas", "assistir", "episodio", "episodios",
            "movie", "movies", "tv", "watch"
        ]
        if segments.count == 1 && catalogRootsOnly.contains(segments[0]) {
            return false
        }

        return true
    }

    static func inferredContentKind(for urlString: String) -> String {
        let lower = urlString.lowercased()
        if lower.contains("/serie/") || lower.contains("/series/") ||
            lower.contains("/episodio") || lower.contains("/temporada") ||
            lower.contains("/anime/") || lower.contains("/dorama/") || lower.contains("/tv/") {
            return "series"
        }
        if lower.contains("/filme/") || lower.contains("/filmes/") ||
            lower.contains("/assistir/") || lower.contains("/movie/") || lower.contains("/watch/") {
            return "movie"
        }
        return isDetailPageURL(urlString) ? "movie" : "item"
    }

    static func cleanBookmarkTitle(_ rawTitle: String, urlString: String) -> String {
        var cleaned = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let patterns = [
            #"\s*[-|–—]\s*(denflix|pobreflix(?:\s*tv)?|dns\s*filme).*$"#,
            #"^assistir\s+"#,
            #"\s+(?:online\s+)?(?:gr[aá]tis\s+)?(?:em\s+)?hd(?:\s+dublado|\s+legendado)?$"#,
            #"\s+online$"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(cleaned.startIndex..<cleaned.endIndex, in: cleaned)
                cleaned = regex.stringByReplacingMatches(in: cleaned, options: [], range: range, withTemplate: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if !cleaned.isEmpty && cleaned.caseInsensitiveCompare("DENFLIX") != .orderedSame {
            return cleaned
        }

        if let url = URL(string: urlString) {
            let lastSlug = url.pathComponents
                .filter { $0 != "/" && !$0.isEmpty }
                .last ?? ""
            let humanized = lastSlug
                .replacingOccurrences(of: "-", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !humanized.isEmpty {
                return humanized.prefix(1).uppercased() + humanized.dropFirst()
            }
        }
        return rawTitle.isEmpty ? "Título salvo" : rawTitle
    }
}
