import Foundation

enum PageInjectionScripts {

    static let videoAdBlockerScript: String = #"""
        (function() {
            if (window.__dnsVideoAdShieldActive) return;
            window.__dnsVideoAdShieldActive = true;

            // 1. Neutralize window.open safely across strict-mode scripts without throwing TypeError
            try {
                var noopOpen = function() { return null; };
                window.open = noopOpen;
                Object.defineProperty(window, 'open', {
                    get: function() { return noopOpen; },
                    set: function() {},
                    configurable: true
                });
            } catch (e) {}

            var adDomainPattern = /(imasdk\.googleapis\.com|servetraff\.com|doubleclick\.net|googlesyndication\.com|googleadservices\.com|adservice\.google\.com|exoclick\.com|exosrv\.com|realsrv\.com|tsyndicate\.com|magsrv\.com|pemsrv\.com|popads\.net|popcash\.net|adsterra\.com|highperformanceformat\.com|topcreativeformat\.com|profitabledisplaynetwork\.com|effectivegatecpm\.com|propellerads\.com|propellerclick\.com|monetag\.com|acscdn\.com|alwingulla\.com|onclickalgo\.com|clickadu\.com|juicyads\.com|trafficjunky\.net|trafficstars\.com|hilltopads\.net|vidroll\.io|connatix\.com|lkqd\.net|vidoomy\.com|aniview\.com|primis\.tech|springserve\.com|spotxchange\.com|vast\.yandex\.ru|vast\.ad-delivery\.net|adx\.streamwish\.to|videoadex\.com|adtelligent\.com|servebom\.com|theadx\.com|srv224\.com|pixelmesh|chillbet)/i;
            var hlsOrSubtitlePattern = /\.(m3u8|ts|m4s|mpd|vtt|srt)($|\?)/i;
            var adEndpointPattern = /(\/vast(\/|\?|$|\.(xml|json))|\/vmap(\/|\?|$|\.(xml|json))|\/vpaid(\/|\?|$|\.(xml|js))|[?&](vast|vmap|vpaid|preroll|midroll|ad_tag|adtag|videoads)=|\/preroll|\/midroll|\/videoads\/|\/popunder|\/popup[-_]?ad|\/adserver|\/adunit|pagead)/i;
            var trustedPlayerPattern = /(plenoflu|embedder|warezcdn|supervideo|filemoon|streamwish|vidhide|dood|mixdrop|uqload|voe|lulustream|mp4upload|youtube|vimeo|playerflixapi)/i;

            function isAdUrl(url) {
                if (!url || typeof url !== 'string') return false;
                var lower = url.toLowerCase().trim();
                if (lower.indexOf('data:') === 0 || lower.indexOf('blob:') === 0 || lower.indexOf('about:') === 0) {
                    return false;
                }
                // Always block known ad networks even if serving .mp4 pre-roll files
                if (adDomainPattern.test(lower)) return true;
                // Never block HLS/DASH streaming chunks or subtitles on non-ad CDNs
                if (hlsOrSubtitlePattern.test(lower)) return false;
                // Block explicit VAST/VMAP/VPAID/preroll endpoints (including /preroll/ad.mp4)
                return adEndpointPattern.test(lower);
            }

            var emptyVastXml = '<?xml version="1.0" encoding="UTF-8"?><VAST version="3.0"/>';

            // 3. Intercept window.fetch for VAST/VMAP/JSON ad requests across all frames
            if (typeof window.fetch === 'function') {
                var origFetch = window.fetch;
                window.fetch = function(resource, init) {
                    var url = (typeof resource === 'string') ? resource : (resource && resource.url ? resource.url : '');
                    if (isAdUrl(url)) {
                        var isJson = url.toLowerCase().indexOf('.json') !== -1;
                        return Promise.resolve(new Response(isJson ? '{}' : emptyVastXml, {
                            status: 200,
                            statusText: 'OK',
                            headers: { 'Content-Type': isJson ? 'application/json' : 'application/xml' }
                        }));
                    }
                    return origFetch.apply(this, arguments);
                };
            }

            // 4. Intercept XMLHttpRequest for VAST/VMAP/JSON ad requests across all frames
            if (typeof window.XMLHttpRequest === 'function') {
                var OrigXHR = window.XMLHttpRequest;
                var origOpen = OrigXHR.prototype.open;
                var origSend = OrigXHR.prototype.send;

                OrigXHR.prototype.open = function(method, url) {
                    this.__dnsUrl = (typeof url === 'string') ? url : '';
                    this.__dnsIsAd = isAdUrl(this.__dnsUrl);
                    return origOpen.apply(this, arguments);
                };

                OrigXHR.prototype.send = function(body) {
                    if (this.__dnsIsAd) {
                        var xhr = this;
                        var isJson = (this.__dnsUrl || '').toLowerCase().indexOf('.json') !== -1;
                        var payload = isJson ? '{}' : emptyVastXml;
                        setTimeout(function() {
                            try {
                                Object.defineProperty(xhr, 'readyState', { value: 4, writable: false });
                                Object.defineProperty(xhr, 'status', { value: 200, writable: false });
                                Object.defineProperty(xhr, 'statusText', { value: 200 === 200 ? 'OK' : '', writable: false });
                                Object.defineProperty(xhr, 'responseText', { value: payload, writable: false });
                                Object.defineProperty(xhr, 'response', { value: payload, writable: false });
                                if (typeof xhr.onreadystatechange === 'function') {
                                    xhr.onreadystatechange(new Event('readystatechange'));
                                }
                                if (typeof xhr.onload === 'function') {
                                    xhr.onload(new Event('load'));
                                }
                                xhr.dispatchEvent(new Event('readystatechange'));
                                xhr.dispatchEvent(new Event('load'));
                                xhr.dispatchEvent(new Event('loadend'));
                            } catch (e) {}
                        }, 0);
                        return;
                    }
                    return origSend.apply(this, arguments);
                };
            }

            // 5. Intercept navigator.sendBeacon for ad trackers
            if (navigator && typeof navigator.sendBeacon === 'function') {
                var origBeacon = navigator.sendBeacon.bind(navigator);
                navigator.sendBeacon = function(url, data) {
                    if (isAdUrl(url)) return true;
                    return origBeacon(url, data);
                };
            }

            // 6. Intercept dynamic <script> & <iframe> ad tags inserted inside player iframes
            function neutralizeAdElement(el) {
                if (!el || el.nodeType !== 1) return false;
                var tag = el.tagName;
                if (tag === 'SCRIPT') {
                    var sSrc = el.__dnsBlockedAdSrc || el.getAttribute('src') || el.src || '';
                    if (sSrc && isAdUrl(sSrc)) {
                        try {
                            el.type = 'javascript/blocked';
                            el.removeAttribute('src');
                            setTimeout(function() {
                                if (typeof el.onerror === 'function') {
                                    el.onerror(new Event('error'));
                                }
                                el.dispatchEvent(new Event('error'));
                            }, 0);
                        } catch (e) {}
                        return true;
                    }
                } else if (tag === 'IFRAME') {
                    var fSrc = el.getAttribute('src') || el.getAttribute('data-src') || '';
                    if (isAdUrl(fSrc) && !trustedPlayerPattern.test(fSrc)) {
                        try {
                            el.setAttribute('src', 'about:blank');
                            el.style.setProperty('display', 'none', 'important');
                            el.style.setProperty('pointer-events', 'none', 'important');
                        } catch (e) {}
                        return true;
                    }
                }
                return false;
            }

            try {
                var origScriptDesc = Object.getOwnPropertyDescriptor(HTMLScriptElement.prototype, 'src');
                if (origScriptDesc && origScriptDesc.set) {
                    Object.defineProperty(HTMLScriptElement.prototype, 'src', {
                        get: function() { return origScriptDesc.get.call(this); },
                        set: function(val) {
                            if (isAdUrl(val)) {
                                this.__dnsBlockedAdSrc = String(val);
                                this.type = 'javascript/blocked';
                                return;
                            }
                            return origScriptDesc.set.call(this, val);
                        },
                        configurable: true
                    });
                }
                var origSetAttr = Element.prototype.setAttribute;
                Element.prototype.setAttribute = function(name, value) {
                    if (typeof name === 'string' && name.toLowerCase() === 'src') {
                        if (this.tagName === 'SCRIPT' && isAdUrl(String(value))) {
                            this.__dnsBlockedAdSrc = String(value);
                            this.type = 'javascript/blocked';
                            return;
                        }
                        if (this.tagName === 'IFRAME' && isAdUrl(String(value)) && !trustedPlayerPattern.test(String(value))) {
                            return origSetAttr.call(this, 'src', 'about:blank');
                        }
                    }
                    return origSetAttr.call(this, name, value);
                };
                var origAppend = Node.prototype.appendChild;
                Node.prototype.appendChild = function(child) {
                    if (neutralizeAdElement(child) && child.tagName === 'IFRAME') {
                        return child;
                    }
                    return origAppend.call(this, child);
                };
                var origInsertBefore = Node.prototype.insertBefore;
                Node.prototype.insertBefore = function(newNode, refNode) {
                    if (neutralizeAdElement(newNode) && newNode.tagName === 'IFRAME') {
                        return newNode;
                    }
                    return origInsertBefore.call(this, newNode, refNode);
                };
            } catch (e) {}

            // 7. Strip VAST/advertising config hooks in FluidPlayer & JWPlayer if present (keeping sources intact)
            try {
                var _fluidPlayerImpl = undefined;
                Object.defineProperty(window, 'fluidPlayer', {
                    configurable: true,
                    get: function() { return _fluidPlayerImpl; },
                    set: function(fn) {
                        if (typeof fn !== 'function') {
                            _fluidPlayerImpl = fn;
                            return;
                        }
                        _fluidPlayerImpl = function(target, opts) {
                            try {
                                if (opts && typeof opts === 'object' && opts.vastOptions) {
                                    opts.vastOptions = { adList: [], skipButtonCaption: '', adCTAText: false };
                                }
                            } catch (e) {}
                            return fn.call(this, target, opts);
                        };
                    }
                });
            } catch (e) {}

            try {
                var _jwPlayerImpl = undefined;
                Object.defineProperty(window, 'jwplayer', {
                    configurable: true,
                    get: function() { return _jwPlayerImpl; },
                    set: function(fn) {
                        if (typeof fn !== 'function' || typeof Proxy !== 'function') {
                            _jwPlayerImpl = fn;
                            return;
                        }
                        _jwPlayerImpl = new Proxy(fn, {
                            apply: function(target, thisArg, args) {
                                var instance = Reflect.apply(target, thisArg, args);
                                if (instance && typeof instance.setup === 'function' && !instance.__dnsWrappedSetup) {
                                    var origSetup = instance.setup.bind(instance);
                                    instance.__dnsWrappedSetup = true;
                                    instance.setup = function(cfg) {
                                        try {
                                            if (cfg && typeof cfg === 'object') {
                                                if (cfg.advertising) delete cfg.advertising;
                                                if (cfg.vast) delete cfg.vast;
                                            }
                                        } catch (e) {}
                                        return origSetup(cfg);
                                    };
                                }
                                return instance;
                            }
                        });
                    }
                });
            } catch (e) {}

            // 8. Selective pre-roll <video> ad guard: skips ONLY confirmed ad videos (never touches HLS/movie streams)
            function checkAndSkipAdVideo(video) {
                if (!video || video.tagName !== 'VIDEO') return;
                try {
                    var src = (video.currentSrc || video.getAttribute('src') || video.src || '').toLowerCase();
                    var inExplicitAdBox = !!(video.closest && video.closest('.ima-ad-container, .vjs-ad-playing, .jw-flag-ads, .fluid_ad_playing, [id*="vast-ad"], [class*="vast-ad"]'));
                    var isConfirmedAdStream = src && isAdUrl(src);
                    if (!isConfirmedAdStream && !inExplicitAdBox) return;
                    // Extra safety: never touch non-ad .m3u8 streams
                    if (hlsOrSubtitlePattern.test(src) && !adDomainPattern.test(src) && !inExplicitAdBox) return;

                    video.muted = true;
                    if (isFinite(video.duration) && video.duration > 0 && video.duration < 180) {
                        video.currentTime = video.duration;
                    }
                    video.pause();
                    video.dispatchEvent(new Event('ended'));
                } catch (e) {}
            }

            document.addEventListener('play', function(ev) { checkAndSkipAdVideo(ev.target); }, true);
            document.addEventListener('loadedmetadata', function(ev) { checkAndSkipAdVideo(ev.target); }, true);
            document.addEventListener('loadstart', function(ev) { checkAndSkipAdVideo(ev.target); }, true);

            // 9. Block explicit ad-link clicks inside player iframes without ever interfering with Play buttons
            document.addEventListener('click', function(ev) {
                try {
                    var t = ev.target;
                    while (t && t !== document) {
                        if (t.tagName === 'BUTTON' || t.tagName === 'VIDEO') return;
                        if (t.tagName === 'A') {
                            var href = (t.getAttribute('href') || '').toLowerCase();
                            if (href && isAdUrl(href) && !trustedPlayerPattern.test(href) && !t.querySelector('video')) {
                                ev.preventDefault();
                                ev.stopPropagation();
                                return false;
                            }
                        }
                        t = t.parentNode;
                    }
                } catch (e) {}
            }, true);
        })();
    """#

    static let adRemovalScript: String = #"""
        (function() {
            // Never execute inside player subframes
            if (window.self !== window.top) return;

            try {
                var noop = function() { return null; };
                window.open = noop;
            } catch (e) {}

            var styleId = '__pobreflix_ad_shield_css';
            function injectStyle() {
                if (document.getElementById(styleId)) return true;
                var target = document.head || document.documentElement;
                if (!target) return false;
                var style = document.createElement('style');
                style.id = styleId;
                style.textContent = `
                    ins.adsbygoogle, .adsbygoogle, [id^="google_ads"], [id^="div-gpt-ad"],
                    [class*="ad-banner"], [class*="ad_banner"], [id*="ad-banner"], [id*="ad_banner"],
                    [class*="banner-ad"], [class*="banner_ad"], [class*="adsbox"],
                    [class*="ad-container"], [class*="ad_container"], [id*="ad-container"],
                    [class*="popunder"], [id*="popunder"], [class*="popup-ad"], [id*="popup-ad"],
                    [class*="floating-ad"], [class*="sticky-ad"], [class*="chillbet"],
                    [class*="betano"], [class*="bet365"], [class*="1xbet"], [class*="blaze"],
                    [class*="pixbet"], [class*="estrelabet"], [class*="brazino"],
                    [class*="advertisement"], [id*="advertisement"],
                    [data-ad-slot], [data-google-query-id],
                    iframe[src*="doubleclick"], iframe[src*="googlesyndication"], iframe[src*="adsterra"],
                    iframe[src*="popads"], iframe[src*="exoclick"], iframe[src*="propeller"],
                    iframe[src*="highperformanceformat"], iframe[src*="topcreativeformat"],
                    iframe[src*="srv224"], iframe[src*="pixelmesh"],
                    a[href*="betano"], a[href*="bet365"], a[href*="1xbet"], a[href*="blaze"],
                    a[href*="pixbet"], a[href*="estrelabet"], a[href*="brazino"], a[href*="chillbet"],
                    a[href*="srv224"], a[href*="pixelmesh"] {
                        display: none !important;
                        visibility: hidden !important;
                        height: 0 !important;
                        width: 0 !important;
                        opacity: 0 !important;
                        pointer-events: none !important;
                    }
                `;
                target.appendChild(style);
                return true;
            }

            if (!injectStyle()) {
                if (document.readyState === 'loading') {
                    document.addEventListener('DOMContentLoaded', injectStyle);
                }
            }

            var adPattern = /(servetraff\.com|srv224\.com|pixelmesh|chillbet|highperformanceformat|topcreativeformat|monetag|adsterra|exoclick|propeller|popads|popcash|betano|bet365|1xbet|blaze|pixbet|estrelabet|brazino)/i;
            var trustedPlayerPattern = /(plenoflu|embedder|warezcdn|supervideo|filemoon|streamwish|vidhide|dood|mixdrop|uqload|voe|lulustream|mp4upload|youtube|vimeo|playerflixapi)/i;

            function cleanSuspiciousNodes() {
                try {
                    injectStyle();
                    var iframes = document.querySelectorAll('iframe');
                    for (var k = 0; k < iframes.length; k++) {
                        var ifr = iframes[k];
                        var isrc = (ifr.getAttribute('src') || ifr.getAttribute('data-src') || '').toLowerCase();
                        if (isrc && adPattern.test(isrc) && !trustedPlayerPattern.test(isrc)) {
                            ifr.style.setProperty('display', 'none', 'important');
                            ifr.style.setProperty('pointer-events', 'none', 'important');
                            if (ifr.parentNode) {
                                ifr.parentNode.removeChild(ifr);
                            }
                        }
                    }

                    var candidates = document.querySelectorAll('div, section, aside, a');
                    for (var i = 0; i < candidates.length; i++) {
                        var el = candidates[i];
                        if (!el || el.tagName === 'VIDEO') continue;
                        if (el.querySelector && el.querySelector('video')) continue;

                        // Never touch any element inside the player or player options
                        if (el.closest && (el.closest('[class*="player"]') || el.closest('[id*="player"]') ||
                            el.closest('.playex') || el.closest('.playbox') || el.closest('#playcontainer') ||
                            el.closest('.source-box') || el.closest('.pframe') || el.closest('.jwplayer') ||
                            el.closest('.video-js') || el.closest('.clappr') || el.closest('#playeroptions') ||
                            el.closest('.dooplay_player_option'))) {
                            continue;
                        }

                        var cls = (el.className && typeof el.className === 'string') ? el.className.toLowerCase() : '';
                        var id = (el.id && typeof el.id === 'string') ? el.id.toLowerCase() : '';

                        if (/(^|[-_ ])(ad-banner|popunder|popup-ad|sponsor|propaganda|anuncio|anuncios|chillbet)([-_ ]|$)/.test(cls) ||
                            /(^|[-_ ])(ad-banner|popunder|popup-ad|sponsor|propaganda|anuncio|anuncios|chillbet)([-_ ]|$)/.test(id)) {
                            el.style.setProperty('display', 'none', 'important');
                            continue;
                        }
                    }

                    var links = document.querySelectorAll('a[target="_blank"]');
                    for (var j = 0; j < links.length; j++) {
                        var a = links[j];
                        var href = (a.getAttribute('href') || '').toLowerCase();
                        if (href && !href.includes('pobreflix') && !href.startsWith('#') && !href.startsWith('/')) {
                            if (adPattern.test(href) || /(betano|bet365|1xbet|blaze|pixbet|chillbet|srv\d+\.com)/.test(href)) {
                                a.style.setProperty('display', 'none', 'important');
                            }
                        }
                    }
                } catch (e) {}
            }

            if (!window.__dnsClickTrapAttached) {
                window.__dnsClickTrapAttached = true;
                document.addEventListener('click', function(ev) {
                    var target = ev.target;
                    while (target && target !== document) {
                        if (target.tagName === 'A') {
                            var href = (target.getAttribute('href') || '').toLowerCase();
                            if (href && adPattern.test(href) && !trustedPlayerPattern.test(href)) {
                                ev.preventDefault();
                                ev.stopPropagation();
                                return false;
                            }
                        }
                        target = target.parentNode;
                    }
                }, true);
            }

            cleanSuspiciousNodes();

            function initObserver() {
                var root = document.documentElement || document.body;
                if (!root) {
                    if (document.readyState === 'loading') {
                        document.addEventListener('DOMContentLoaded', initObserver);
                    }
                    return;
                }
                if (typeof MutationObserver !== 'undefined' && !window.__dnsAdRemovalObserverActive) {
                    window.__dnsAdRemovalObserverActive = true;
                    var observer = new MutationObserver(function() {
                        cleanSuspiciousNodes();
                    });
                    observer.observe(root, { childList: true, subtree: true });
                }
            }

            initObserver();
        })();
    """#

    static let mobileOptimizationScript: String = #"""
        (function() {
            if (window.__pobreflixMobileOptActive) return;
            window.__pobreflixMobileOptActive = true;

            var head = document.head || document.getElementsByTagName('head')[0] || document.documentElement;
            var viewport = document.querySelector('meta[name="viewport"]');
            if (!viewport) {
                viewport = document.createElement('meta');
                viewport.name = 'viewport';
                head.appendChild(viewport);
            }
            viewport.content = 'width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes';

            var styleId = '__pobreflix_mobile_opt_css';
            if (!document.getElementById(styleId)) {
                var style = document.createElement('style');
                style.id = styleId;
                style.textContent = `
                    html, body {
                        background-color: #080808 !important;
                        color: #ffffff !important;
                        max-width: 100vw !important;
                        overflow-x: hidden !important;
                        -webkit-text-size-adjust: 100% !important;
                        -webkit-tap-highlight-color: transparent !important;
                        scroll-behavior: smooth !important;
                        box-sizing: border-box !important;
                        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif !important;
                    }
                    *, *::before, *::after {
                        box-sizing: border-box !important;
                    }
                    img, video, canvas, svg {
                        max-width: 100% !important;
                        height: auto;
                    }
                    .container, .wrapper, .content, main, #main, #content, .page, .site-content {
                        max-width: 100% !important;
                        padding-left: 10px !important;
                        padding-right: 10px !important;
                        background-color: #080808 !important;
                    }
                    header, nav, .header, .navbar, footer, .footer {
                        background-color: #0c0c0c !important;
                        border-bottom: 1px solid #1a1a1a !important;
                    }
                    /* Section Headers with Netflix Red Indicator */
                    .items h2, .starring h2, .widget_related h2, #archive-content h2, .content-k h2, header h2 {
                        font-size: 16px !important;
                        font-weight: 700 !important;
                        color: #ffffff !important;
                        letter-spacing: -0.2px !important;
                        margin: 20px 4px 8px !important;
                        display: flex !important;
                        align-items: center !important;
                        gap: 8px !important;
                    }
                    .items h2::before, .starring h2::before, .widget_related h2::before, #archive-content h2::before, header h2::before {
                        content: "" !important;
                        display: inline-block !important;
                        width: 3.5px !important;
                        height: 16px !important;
                        background-color: #E50914 !important;
                        border-radius: 2px !important;
                    }
                    /* Netflix Horizontal Carousels on Home */
                    .home .items, .items.featured, .slider-movies, .content .items:not(.grid-view) {
                        display: flex !important;
                        flex-wrap: nowrap !important;
                        overflow-x: auto !important;
                        scroll-snap-type: x mandatory !important;
                        gap: 12px !important;
                        padding: 6px 4px 16px !important;
                        scrollbar-width: none !important;
                        -webkit-overflow-scrolling: touch !important;
                    }
                    .home .items::-webkit-scrollbar, .items.featured::-webkit-scrollbar, .slider-movies::-webkit-scrollbar {
                        display: none !important;
                    }
                    /* Netflix Dark Item Cards */
                    .home article.item, .items.featured article.item {
                        flex: 0 0 120px !important;
                        max-width: 125px !important;
                        scroll-snap-align: start !important;
                        background-color: #141414 !important;
                        border-radius: 10px !important;
                        overflow: hidden !important;
                        border: 1px solid #1f1f1f !important;
                        transition: transform 0.2s cubic-bezier(0.2, 0, 0, 1), box-shadow 0.2s !important;
                    }
                    article.item:active {
                        transform: scale(0.96) !important;
                    }
                    article.item .poster img {
                        border-radius: 9px 9px 0 0 !important;
                        width: 100% !important;
                        aspect-ratio: 2 / 3 !important;
                        object-fit: cover !important;
                    }
                    article.item .data h3, article.item .data h3 a {
                        font-size: 12px !important;
                        font-weight: 600 !important;
                        color: #ffffff !important;
                        padding: 6px 8px 2px !important;
                        white-space: nowrap !important;
                        overflow: hidden !important;
                        text-overflow: ellipsis !important;
                        display: block !important;
                    }
                    article.item .data span {
                        font-size: 10px !important;
                        color: #808080 !important;
                        padding: 0 8px 6px !important;
                        display: block !important;
                    }
                    /* Catalog & Archive 3-Column Poster Grid */
                    body.archive .items, body.blog .items, .search-results .items {
                        display: grid !important;
                        grid-template-columns: repeat(3, 1fr) !important;
                        gap: 10px !important;
                        padding: 8px 2px !important;
                    }
                    body.archive article.item, .search-results article.item {
                        flex: none !important;
                        max-width: 100% !important;
                        width: 100% !important;
                        background-color: #141414 !important;
                        border-radius: 10px !important;
                        border: 1px solid #1f1f1f !important;
                        overflow: hidden !important;
                    }
                    /* Cinematic Hero Billboard on Home */
                    #slider, .slider, .featured, .items_hero {
                        position: relative !important;
                        border-radius: 14px !important;
                        overflow: hidden !important;
                        margin: 8px 0 16px !important;
                        box-shadow: 0 8px 24px rgba(0, 0, 0, 0.8) !important;
                        border: 1px solid #1f1f1f !important;
                    }
                    /* Server and Audio Selector Pills */
                    #playeroptions, .dooplay_player_option {
                        display: flex !important;
                        flex-wrap: nowrap !important;
                        overflow-x: auto !important;
                        gap: 8px !important;
                        padding: 8px 0 !important;
                        scrollbar-width: none !important;
                    }
                    #playeroptions::-webkit-scrollbar, .dooplay_player_option::-webkit-scrollbar {
                        display: none !important;
                    }
                    #playeroptions li, .dooplay_player_option li {
                        background: #181818 !important;
                        color: #cccccc !important;
                        border: 1px solid #2a2a2a !important;
                        border-radius: 20px !important;
                        padding: 8px 14px !important;
                        font-size: 12px !important;
                        font-weight: 600 !important;
                        white-space: nowrap !important;
                        cursor: pointer !important;
                        transition: all 0.2s !important;
                    }
                    #playeroptions li.active, .dooplay_player_option li.active {
                        background: #E50914 !important;
                        color: #ffffff !important;
                        border-color: #E50914 !important;
                        box-shadow: 0 2px 10px rgba(229, 9, 20, 0.4) !important;
                    }
                    /* Responsive video player containers */
                    .player, .video-player, .embed-responsive, [class*="player-box"], [id*="player"] {
                        max-width: 100% !important;
                        background-color: #000000 !important;
                    }
                    .playex, .playbox, #playcontainer, .source-box, .pframe {
                        max-width: 100% !important;
                        background-color: #000000 !important;
                    }
                    .playex iframe, .playbox iframe, #playcontainer iframe, .source-box iframe, .pframe iframe,
                    iframe[src*="embed"], iframe[src*="player"], iframe[src*="video"], iframe[src*="warez"],
                    iframe[src*="supervideo"], iframe[src*="stream"], iframe[src*="filemoon"] {
                        max-width: 100% !important;
                        width: 100% !important;
                        aspect-ratio: 16 / 9;
                        min-height: 220px;
                        border: none !important;
                        border-radius: 8px !important;
                        pointer-events: auto !important;
                    }
                    button, a.btn, .btn, .episode, [class*="ep-"], [class*="server"], .dooplay_player_option {
                        min-height: 40px;
                        border-radius: 8px;
                    }
                    input[type="text"], input[type="search"], select {
                        font-size: 15px !important;
                        max-width: 100% !important;
                        background-color: #141414 !important;
                        color: #ffffff !important;
                        border: 1px solid #2a2a2a !important;
                        border-radius: 8px !important;
                        padding: 8px 12px !important;
                    }
                    ::-webkit-scrollbar {
                        width: 4px;
                        height: 4px;
                    }
                    ::-webkit-scrollbar-thumb {
                        background: #E50914;
                        border-radius: 4px;
                    }
                `;
                head.appendChild(style);
            }

            function enhanceHeroBanner() {
                try {
                    var slider = document.querySelector('#slider, .slider, .featured, .items_hero');
                    if (slider && !slider.dataset.dnsHeroEnhanced) {
                        slider.dataset.dnsHeroEnhanced = '1';
                        var firstItem = slider.querySelector('article.item, .slide, .item');
                        if (firstItem) {
                            var btnContainer = document.createElement('div');
                            btnContainer.className = '__dns_hero_actions';
                            btnContainer.style.cssText = 'display:flex;gap:10px;margin-top:10px;padding:4px 8px 12px;';
                            var watchLink = firstItem.querySelector('a');
                            var href = watchLink ? watchLink.getAttribute('href') : '#';
                            btnContainer.innerHTML = '<a href="' + href + '" style="background:#FFFFFF;color:#000000;font-weight:700;font-size:13px;padding:7px 16px;border-radius:6px;text-decoration:none;display:inline-flex;align-items:center;gap:6px;">▶ Assistir</a>' +
                                '<a href="' + href + '" style="background:rgba(109,109,110,0.7);color:#FFFFFF;font-weight:600;font-size:13px;padding:7px 14px;border-radius:6px;text-decoration:none;display:inline-flex;align-items:center;gap:6px;">ℹ Mais informações</a>';
                            var targetParent = firstItem.querySelector('.data, .desc') || firstItem;
                            targetParent.appendChild(btnContainer);
                        }
                    }
                } catch (e) {}
            }

            function optimizeEmbeds() {
                try {
                    var iframes = document.querySelectorAll('iframe');
                    for (var i = 0; i < iframes.length; i++) {
                        var f = iframes[i];
                        var src = (f.getAttribute('src') || '').toLowerCase();
                        var isInsideContainer = f.closest && (f.closest('.playex') || f.closest('#playcontainer') || f.closest('.source-box') || f.closest('.pframe') || f.closest('.playbox'));
                        var isPlayer = src.includes('embed') || src.includes('player') || src.includes('video') ||
                            src.includes('warez') || src.includes('supervideo') || src.includes('stream') ||
                            src.includes('filemoon') || isInsideContainer;
                        if (isPlayer) {
                            f.style.setProperty('width', '100%', 'important');
                            if (!f.style.aspectRatio) {
                                f.style.aspectRatio = '16 / 9';
                            }
                            f.style.setProperty('min-height', '220px', 'important');
                            f.style.setProperty('pointer-events', 'auto', 'important');
                            f.setAttribute('allow', 'autoplay; fullscreen; encrypted-media; picture-in-picture');
                            f.setAttribute('allowfullscreen', 'true');
                            f.setAttribute('webkitallowfullscreen', 'true');
                            f.setAttribute('mozallowfullscreen', 'true');
                        }
                    }
                } catch (e) {}
            }

            enhanceHeroBanner();
            optimizeEmbeds();
            window.addEventListener('resize', optimizeEmbeds);
            if (typeof MutationObserver !== 'undefined') {
                var heroObserver = new MutationObserver(function() {
                    enhanceHeroBanner();
                    optimizeEmbeds();
                });
                heroObserver.observe(document.documentElement || document.body, { childList: true, subtree: true });
            }
        })();
    """#

    static let brandingScript: String = #"""
        (function() {
            if (window.self !== window.top) return;
            var INSTA_URL = 'https://www.instagram.com/denilson_13sp/';
            var TAGLINE_NEW = 'O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão';

            function createInstagramIcon() {
                var wrap = document.createElement('span');
                wrap.dataset.dnsInstaIcon = '1';
                wrap.style.display = 'inline-flex';
                wrap.style.alignItems = 'center';
                wrap.style.justifyContent = 'center';
                wrap.style.verticalAlign = 'middle';
                wrap.style.marginRight = '6px';
                wrap.innerHTML = '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="url(#dnsInstaGrad)" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><defs><linearGradient id="dnsInstaGrad" x1="0%" y1="100%" x2="100%" y2="0%"><stop offset="0%" stop-color="#F58529"/><stop offset="50%" stop-color="#DD2A7B"/><stop offset="100%" stop-color="#8134AF"/></linearGradient></defs><rect x="2" y="2" width="20" height="20" rx="5" ry="5"/><path d="M16 11.37A4 4 0 1 1 12.63 8 4 4 0 0 1 16 11.37z"/><line x1="17.5" y1="6.5" x2="17.51" y2="6.5"/></svg>';
                return wrap;
            }

            function replaceBrandText(str) {
                if (!str) return str;
                return str
                    .replace(/pobreflix(\s*tv)?(\.(now|com|tv|biz))?/gi, 'DENFLIX')
                    .replace(/pobre\s*play/gi, 'DENFLIX')
                    .replace(/dns\s*filme/gi, 'DENFLIX')
                    .replace(/assistir\s+filmes\s+online\s+e\s+s[ée]ries\s+gr[aá]tis(\s+em)?\s+hd/gi, TAGLINE_NEW)
                    .replace(/(https?:\/\/)?(www\.)?(discord\.gg|discord\.com\/invite)\/[^\s<]+/gi, '@denilson_13sp')
                    .replace(/entre\s+no\s+nosso\s+discord/gi, 'Siga no Instagram @denilson_13sp')
                    .replace(/entre\s+no\s+nosso\s+@denilson_13sp/gi, 'Siga no Instagram @denilson_13sp')
                    .replace(/\bdiscord\b/gi, '@denilson_13sp');
            }

            var brandPattern = /pobreflix|pobre\s*play|dns\s*filme|assistir\s+filmes\s+online\s+e\s+s[ée]ries\s+gr[aá]tis|discord|entre\s+no\s+nosso\s+@denilson_13sp/i;

            function swapIconElement(iconEl) {
                if (!iconEl || (iconEl.dataset && iconEl.dataset.dnsInstaIcon)) return;
                if (iconEl.closest && iconEl.closest('[data-dns-insta-icon]')) return;
                var replacement = createInstagramIcon();
                if (iconEl.parentNode) {
                    iconEl.parentNode.replaceChild(replacement, iconEl);
                }
            }

            function ensureClickableInsta(el) {
                if (!el) return;
                var anchor = el.tagName === 'A' ? el : (el.closest ? el.closest('a') : null);
                if (anchor) {
                    anchor.setAttribute('href', INSTA_URL);
                    anchor.removeAttribute('target');
                    anchor.setAttribute('title', '@denilson_13sp');
                    return;
                }
                if (!el.dataset || !el.dataset.dnsInstaClick) {
                    if (el.dataset) el.dataset.dnsInstaClick = '1';
                    el.style.cursor = 'pointer';
                    el.addEventListener('click', function(ev) {
                        ev.preventDefault();
                        ev.stopPropagation();
                        window.location.href = INSTA_URL;
                    });
                }
            }

            function applyBranding(root) {
                try {
                    if (document.title && brandPattern.test(document.title)) {
                        document.title = replaceBrandText(document.title);
                    }

                    var targetRoot = root || document.body;
                    if (!targetRoot) return;
                    var scope = targetRoot.querySelectorAll ? targetRoot : document;

                    var walker = document.createTreeWalker(targetRoot, NodeFilter.SHOW_TEXT, null, false);
                    var node;
                    var instaContainers = [];
                    while ((node = walker.nextNode())) {
                        var parent = node.parentNode;
                        if (!parent) continue;
                        var tag = parent.nodeName;
                        if (tag === 'SCRIPT' || tag === 'STYLE' || tag === 'NOSCRIPT' || tag === 'TEXTAREA' || tag === 'INPUT') {
                            continue;
                        }
                        var val = node.nodeValue;
                        if (val && brandPattern.test(val)) {
                            var updated = replaceBrandText(val);
                            if (updated !== val) {
                                node.nodeValue = updated;
                            }
                        }
                        if (node.nodeValue && /@denilson_13sp|discord/i.test(node.nodeValue)) {
                            instaContainers.push(parent);
                        }
                    }

                    var discordIcons = scope.querySelectorAll(
                        'i[class*="discord" i], span[class*="discord" i], svg[class*="discord" i], img[src*="discord" i], img[alt*="discord" i], [aria-label*="discord" i] svg'
                    );
                    for (var d = 0; d < discordIcons.length; d++) {
                        swapIconElement(discordIcons[d]);
                    }

                    var discordLinks = scope.querySelectorAll('a[href*="discord" i]');
                    for (var i = 0; i < discordLinks.length; i++) {
                        var link = discordLinks[i];
                        link.setAttribute('href', INSTA_URL);
                        link.removeAttribute('target');
                        link.setAttribute('title', '@denilson_13sp');
                        var innerIcons = link.querySelectorAll('svg, i, img');
                        for (var x = 0; x < innerIcons.length; x++) {
                            swapIconElement(innerIcons[x]);
                        }
                    }

                    for (var c = 0; c < instaContainers.length; c++) {
                        var container = instaContainers[c];
                        var box = (container.closest && container.closest('a, button, p, div, span, li')) || container;
                        if (box && box !== document.body && box !== document.documentElement) {
                            var boxText = (box.textContent || '').trim();
                            if (boxText.length > 0 && boxText.length < 140) {
                                var icons = box.querySelectorAll('svg, i, img');
                                for (var y = 0; y < icons.length; y++) {
                                    swapIconElement(icons[y]);
                                }
                                ensureClickableInsta(box);
                            }
                        }
                    }

                    var infoExactSet = {
                        'informações': true,
                        'informacoes': true,
                        'termos de uso': true,
                        'privacidade': true,
                        'contato': true,
                        'sobre': true,
                        'sitemap': true
                    };
                    var textCandidates = scope.querySelectorAll('p, span, div, h1, h2, h3, h4, h5, h6, li, a, strong, b');
                    for (var t = 0; t < textCandidates.length; t++) {
                        var el = textCandidates[t];
                        if (!el || el === document.body || el === document.documentElement) continue;
                        var rawText = (el.textContent || '').replace(/\s+/g, ' ').trim();
                        if (!rawText) continue;
                        var lowerText = rawText.toLowerCase();

                        if (rawText.length < 180 &&
                            /assistir\s+filmes\s+online\s+gr[aá]tis/i.test(rawText) &&
                            /s[ée]ries\s+completas|animes\s+em\s+hd/i.test(rawText) &&
                            !el.querySelector('a[href*="instagram"], [data-dns-insta-icon], img')) {
                            el.style.setProperty('display', 'none', 'important');
                            continue;
                        }

                        if (infoExactSet[lowerText]) {
                            el.style.setProperty('display', 'none', 'important');
                            var parentBlock = el.parentElement;
                            if (parentBlock && parentBlock !== document.body &&
                                (parentBlock.tagName === 'LI' || parentBlock.tagName === 'UL' || parentBlock.tagName === 'DIV')) {
                                var pText = (parentBlock.textContent || '').toLowerCase();
                                if (parentBlock.tagName === 'LI' ||
                                    (pText.includes('termos de uso') && pText.includes('sitemap') && !pText.includes('@denilson_13sp'))) {
                                    parentBlock.style.setProperty('display', 'none', 'important');
                                }
                            }
                        }
                    }

                    var imgs = scope.querySelectorAll('img');
                    for (var j = 0; j < imgs.length; j++) {
                        var img = imgs[j];
                        if (img.dataset && img.dataset.dnsBranded) continue;
                        var alt = (img.getAttribute('alt') || '');
                        var src = (img.getAttribute('src') || '');
                        var combined = alt + ' ' + src;
                        if (/pobreflix|pobre\s*play|pobreplay|dns\s*filme/i.test(combined) &&
                            (/logo|brand|header|nav|site/i.test(combined) || img.closest('header, nav, .logo, .brand, .navbar'))) {
                            var badge = document.createElement('span');
                            badge.textContent = 'DENFLIX';
                            badge.style.color = '#E50914';
                            badge.style.fontWeight = '800';
                            badge.style.fontSize = '20px';
                            badge.style.letterSpacing = '0.6px';
                            badge.style.fontFamily = 'sans-serif';
                            badge.style.display = 'inline-block';
                            img.dataset.dnsBranded = '1';
                            if (img.parentNode) {
                                img.parentNode.replaceChild(badge, img);
                            }
                        } else if (alt && brandPattern.test(alt)) {
                            img.setAttribute('alt', replaceBrandText(alt));
                        }
                    }
                } catch (e) {}
            }

            applyBranding(document.body);

            if (!window.__dnsBrandingObserver && typeof MutationObserver !== 'undefined') {
                window.__dnsBrandingObserver = true;
                var observer = new MutationObserver(function(mutations) {
                    if (document.title && brandPattern.test(document.title)) {
                        document.title = replaceBrandText(document.title);
                    }
                    for (var k = 0; k < mutations.length; k++) {
                        var added = mutations[k].addedNodes;
                        for (var m = 0; m < added.length; m++) {
                            var n = added[m];
                            if (n.nodeType === 1) {
                                if (n.dataset && n.dataset.dnsInstaIcon) continue;
                                applyBranding(n);
                            } else if (n.nodeType === 3 && n.nodeValue && brandPattern.test(n.nodeValue)) {
                                n.nodeValue = replaceBrandText(n.nodeValue);
                            }
                        }
                    }
                });
                observer.observe(document.documentElement || document.body, {
                    childList: true,
                    subtree: true
                });
            }
        })();
    """#

    static func pipSupportScript(enabled: Bool) -> String {
        let enabledLiteral = enabled ? "true" : "false"
        return #"""
        (function() {
            var PIP_ENABLED = __DNS_PIP_ENABLED__;

            function postBridge(payload) {
                try {
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.dnsMediaBridge) {
                        window.webkit.messageHandlers.dnsMediaBridge.postMessage(payload);
                    }
                } catch (e) {}
            }

            var adVideoPattern = /(imasdk\.googleapis\.com|servetraff\.com|doubleclick\.net|googlesyndication\.com|exoclick|popads|adsterra|propeller|\/vast|\/vmap|\/preroll|\/midroll)/i;

            function isAdVideoElement(video) {
                if (!video) return false;
                try {
                    var src = (video.currentSrc || video.getAttribute('src') || video.src || '').toLowerCase();
                    if (src && adVideoPattern.test(src)) return true;
                    if (video.closest && video.closest('.ima-ad-container, .vjs-ad-playing, .jw-flag-ads, .fluid_ad_playing, [id*="vast-ad"], [class*="vast-ad"]')) {
                        return true;
                    }
                } catch (e) {}
                return false;
            }

            function isVideoPiPCompatible(video) {
                if (!video) return { ok: false, reason: 'Nenhum vídeo HTML5 ativo foi encontrado nesta página.' };
                if (!PIP_ENABLED) return { ok: false, reason: 'Picture in Picture está desativado nas configurações do aplicativo.' };
                if (video.mediaKeys) return { ok: false, reason: 'Este player protege o vídeo contra Picture in Picture (DRM).' };
                if (typeof video.webkitSupportsPresentationMode === 'function') {
                    if (!video.webkitSupportsPresentationMode('picture-in-picture')) {
                        return { ok: false, reason: 'Este player ou formato de vídeo não permite Picture in Picture no iOS.' };
                    }
                    return { ok: true, reason: '' };
                }
                if (document.pictureInPictureEnabled && !video.disablePictureInPicture) {
                    return { ok: true, reason: '' };
                }
                return { ok: false, reason: 'Este player HTML5 não oferece suporte ao Picture in Picture nativo.' };
            }

            function findBestVideo() {
                var videos = document.querySelectorAll('video');
                if (!videos || videos.length === 0) return null;
                var best = null;
                for (var i = 0; i < videos.length; i++) {
                    var v = videos[i];
                    if (isAdVideoElement(v)) continue;
                    if (!v.paused && !v.ended && v.readyState >= 2) {
                        return v;
                    }
                    if (!best || (v.currentSrc && !best.currentSrc) || v.readyState > best.readyState) {
                        best = v;
                    }
                }
                return best;
            }

            function configureVideoElement(video) {
                if (!video) return;
                try {
                    video.playsInline = true;
                    video.setAttribute('playsinline', '');
                    video.setAttribute('webkit-playsinline', '');
                    video.removeAttribute('x-webkit-airplay');
                    video.setAttribute('x-webkit-airplay', 'allow');

                    if (PIP_ENABLED) {
                        video.disablePictureInPicture = false;
                        video.removeAttribute('disablepictureinpicture');
                    } else {
                        video.disablePictureInPicture = true;
                        video.setAttribute('disablepictureinpicture', '');
                        if (typeof video.webkitSetPresentationMode === 'function' &&
                            video.webkitPresentationMode === 'picture-in-picture') {
                            video.webkitSetPresentationMode('inline');
                        } else if (document.pictureInPictureElement === video && document.exitPictureInPicture) {
                            document.exitPictureInPicture().catch(function() {});
                        }
                    }

                    if (video.dataset && video.dataset.dnsPipBound === '1') return;
                    if (video.dataset) video.dataset.dnsPipBound = '1';

                    var savedTime = 0;
                    var wasPlayingBeforeTransition = false;
                    var lastMode = video.webkitPresentationMode || 'inline';
                    var isBufferingFlag = false;
                    var lastTrackSentMs = 0;

                    var emitPlaybackSample = function(force) {
                        var nowMs = Date.now();
                        if (!force && nowMs - lastTrackSentMs < 900) return;
                        lastTrackSentMs = nowMs;

                        var isAd = isAdVideoElement(video);
                        var hasMediaKeys = Boolean(video.mediaKeys);
                        var isPlaying = !isAd && !hasMediaKeys && !video.paused && !video.ended && !video.seeking && video.readyState >= 3 && !isBufferingFlag;
                        var isBuffering = !isAd && !video.paused && !video.ended && (isBufferingFlag || video.seeking || video.readyState < 3);
                        var pos = Number.isFinite(video.currentTime) ? Number(video.currentTime) : 0;
                        var dur = (Number.isFinite(video.duration) && video.duration > 0) ? Number(video.duration) : 0;

                        postBridge({
                            type: 'playbackSample',
                            isPlaying: Boolean(isPlaying),
                            isBuffering: Boolean(isBuffering),
                            isAd: Boolean(isAd),
                            hasDRM: Boolean(hasMediaKeys),
                            currentTime: pos,
                            duration: dur,
                            isMainFrame: (window.self === window.top),
                            frameHost: String(window.location.hostname || '')
                        });
                    };

                    var reportMediaState = function() {
                        var compat = isVideoPiPCompatible(video);
                        postBridge({
                            type: 'mediaState',
                            hasVideo: true,
                            isPlaying: !video.paused && !video.ended,
                            pipSupported: compat.ok,
                            limitationReason: compat.reason,
                            mode: video.webkitPresentationMode || (document.pictureInPictureElement === video ? 'picture-in-picture' : 'inline'),
                            currentTime: Number(video.currentTime || 0)
                        });
                    };

                    video.addEventListener('timeupdate', function() {
                        if (video.currentTime > 0.5) {
                            savedTime = video.currentTime;
                        }
                        if (!video.paused && !video.ended && video.readyState >= 3) {
                            isBufferingFlag = false;
                        }
                        emitPlaybackSample(false);
                    });

                    video.addEventListener('play', function() {
                        wasPlayingBeforeTransition = true;
                        reportMediaState();
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('playing', function() {
                        isBufferingFlag = false;
                        reportMediaState();
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('pause', function() {
                        isBufferingFlag = false;
                        reportMediaState();
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('waiting', function() {
                        isBufferingFlag = true;
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('stalled', function() {
                        isBufferingFlag = true;
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('seeking', function() {
                        isBufferingFlag = true;
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('seeked', function() {
                        isBufferingFlag = false;
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('canplay', function() {
                        isBufferingFlag = false;
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('ended', function() {
                        isBufferingFlag = false;
                        reportMediaState();
                        var pos = Number.isFinite(video.currentTime) ? Number(video.currentTime) : 0;
                        var dur = (Number.isFinite(video.duration) && video.duration > 0) ? Number(video.duration) : 0;
                        postBridge({
                            type: 'playbackEnded',
                            currentTime: pos,
                            duration: dur
                        });
                    });

                    video.addEventListener('loadedmetadata', function() {
                        configureVideoElement(video);
                        reportMediaState();
                        emitPlaybackSample(true);
                    });

                    video.addEventListener('webkitpresentationmodechanged', function() {
                        var mode = video.webkitPresentationMode || 'inline';
                        var timeToPreserve = savedTime > 0.5 ? savedTime : Number(video.currentTime || 0);

                        if (timeToPreserve > 1.0 && Math.abs((video.currentTime || 0) - timeToPreserve) > 2.5) {
                            try { video.currentTime = timeToPreserve; } catch (e) {}
                        }

                        if (lastMode === 'picture-in-picture' && mode === 'inline' && wasPlayingBeforeTransition && video.paused) {
                            savedTime = Math.max(savedTime, video.currentTime || 0);
                        }
                        lastMode = mode;

                        postBridge({
                            type: 'pipState',
                            mode: mode,
                            isPiP: mode === 'picture-in-picture',
                            isFullscreen: mode === 'fullscreen',
                            currentTime: Number(video.currentTime || timeToPreserve || 0),
                            isPlaying: !video.paused && !video.ended
                        });
                    });

                    video.addEventListener('enterpictureinpicture', function() {
                        postBridge({
                            type: 'pipState',
                            mode: 'picture-in-picture',
                            isPiP: true,
                            isFullscreen: false,
                            currentTime: Number(video.currentTime || 0),
                            isPlaying: !video.paused && !video.ended
                        });
                    });

                    video.addEventListener('leavepictureinpicture', function() {
                        postBridge({
                            type: 'pipState',
                            mode: video.webkitPresentationMode || 'inline',
                            isPiP: false,
                            isFullscreen: video.webkitPresentationMode === 'fullscreen',
                            currentTime: Number(video.currentTime || 0),
                            isPlaying: !video.paused && !video.ended
                        });
                    });

                    video.__dnsEmitPlaybackSample = emitPlaybackSample;
                    reportMediaState();
                } catch (e) {}
            }

            function configureIframesAndVideos(root) {
                var scope = (root && root.querySelectorAll) ? root : document;
                var videos = scope.querySelectorAll('video');
                for (var i = 0; i < videos.length; i++) {
                    configureVideoElement(videos[i]);
                }

                var iframes = scope.querySelectorAll('iframe');
                for (var j = 0; j < iframes.length; j++) {
                    var iframe = iframes[j];
                    var allowAttr = (iframe.getAttribute('allow') || '');
                    if (PIP_ENABLED && allowAttr.toLowerCase().indexOf('picture-in-picture') === -1) {
                        iframe.setAttribute('allow', (allowAttr ? allowAttr + '; ' : '') + 'picture-in-picture; fullscreen; autoplay');
                    }
                    iframe.setAttribute('allowfullscreen', '');
                }

                // On top frame, notify if an external player iframe exists so ViewModel knows if HTML5 subframes ever respond
                if (window.self === window.top && videos.length === 0) {
                    var playerFrame = document.querySelector(
                        '#player-iframe, .playex iframe, .playbox iframe, #playcontainer iframe, .pframe iframe, iframe[src*="plenoflu"], iframe[src*="embed"], iframe[src*="player"], iframe[src*="warez"]'
                    );
                    if (playerFrame) {
                        var fSrc = playerFrame.getAttribute('src') || '';
                        if (fSrc && fSrc !== 'about:blank' && window.__dnsLastExternalProbe !== fSrc) {
                            window.__dnsLastExternalProbe = fSrc;
                            var host = '';
                            try { host = new URL(fSrc, window.location.href).hostname; } catch (e) { host = fSrc; }
                            postBridge({ type: 'externalPlayerProbe', host: host });
                        }
                    }
                }
            }

            if (window.self === window.top && !window.__dnsServerTrackAttached) {
                window.__dnsServerTrackAttached = true;
                document.addEventListener('click', function(ev) {
                    try {
                        var target = ev.target;
                        var btn = target && target.closest
                            ? target.closest('.btn-canal, #playeroptions li, .dooplay_player_option li, [data-server], [class*="canal"]')
                            : null;
                        if (btn) {
                            var label = (btn.innerText || btn.textContent || '').replace(/\s+/g, ' ').trim();
                            if (label && label.length <= 40) {
                                postBridge({ type: 'serverSelected', serverLabel: label });
                            }
                        }
                    } catch (e) {}
                }, true);

                try {
                    var activeSrv = document.querySelector('.btn-canal.active, #playeroptions li.active, .dooplay_player_option li.active');
                    if (activeSrv) {
                        var initLbl = (activeSrv.innerText || activeSrv.textContent || '').replace(/\s+/g, ' ').trim();
                        if (initLbl && initLbl.length <= 40) {
                            postBridge({ type: 'serverSelected', serverLabel: initLbl });
                        }
                    }
                } catch (e) {}
            }

            if (!window.__dnsHeartbeatInterval) {
                window.__dnsHeartbeatInterval = setInterval(function() {
                    var best = findBestVideo();
                    if (best && !best.paused && !best.ended && typeof best.__dnsEmitPlaybackSample === 'function') {
                        best.__dnsEmitPlaybackSample(false);
                    }
                }, 1000);

                var flushCurrentVideo = function() {
                    var best = findBestVideo();
                    if (best && typeof best.__dnsEmitPlaybackSample === 'function') {
                        best.__dnsEmitPlaybackSample(true);
                    }
                    postBridge({ type: 'playbackFlush' });
                };

                document.addEventListener('visibilitychange', function() {
                    if (document.hidden) flushCurrentVideo();
                });
                window.addEventListener('pagehide', flushCurrentVideo);
                window.addEventListener('beforeunload', flushCurrentVideo);
            }

            function triggerPiPInCurrentFrame() {
                var video = findBestVideo();
                if (!video) {
                    return { handled: false, reason: 'Nenhum vídeo HTML5 ativo nesta página. Inicie a reprodução do filme primeiro.' };
                }
                configureVideoElement(video);
                var compat = isVideoPiPCompatible(video);
                if (!compat.ok) {
                    postBridge({ type: 'pipError', reason: compat.reason });
                    return { handled: false, reason: compat.reason };
                }

                try {
                    if (typeof video.webkitSetPresentationMode === 'function' &&
                        video.webkitSupportsPresentationMode('picture-in-picture')) {
                        video.webkitSetPresentationMode('picture-in-picture');
                        return { handled: true, mode: video.webkitPresentationMode || 'picture-in-picture' };
                    }
                    if (typeof video.requestPictureInPicture === 'function') {
                        video.requestPictureInPicture().catch(function(err) {
                            var msg = (err && err.name === 'NotAllowedError')
                                ? 'Use o botão de PiP ou tela cheia diretamente no player de vídeo.'
                                : 'Este player não permitiu iniciar Picture in Picture.';
                            postBridge({ type: 'pipError', reason: msg });
                        });
                        return { handled: true, mode: 'picture-in-picture' };
                    }
                } catch (err) {
                    var message = 'Este player bloqueia ativação externa de Picture in Picture. Abra o vídeo em tela cheia no player para usar o PiP.';
                    postBridge({ type: 'pipError', reason: message });
                    return { handled: false, reason: message };
                }
                var fallbackMsg = 'Este player não suporta Picture in Picture no iOS.';
                postBridge({ type: 'pipError', reason: fallbackMsg });
                return { handled: false, reason: fallbackMsg };
            }

            function restoreToFullscreenInCurrentFrame() {
                var video = findBestVideo();
                if (!video) return false;
                try {
                    if (typeof video.webkitSetPresentationMode === 'function') {
                        if (video.webkitPresentationMode === 'picture-in-picture' &&
                            video.webkitSupportsPresentationMode('fullscreen')) {
                            video.webkitSetPresentationMode('fullscreen');
                            return true;
                        }
                    }
                } catch (e) {}
                return false;
            }

            window.__dnsTriggerPiP = triggerPiPInCurrentFrame;
            window.__dnsRestorePiPFullscreen = restoreToFullscreenInCurrentFrame;

            if (!window.__dnsPipMessageListener) {
                window.__dnsPipMessageListener = true;
                window.addEventListener('message', function(ev) {
                    if (!ev || !ev.data) return;
                    if (ev.data.__dnsCommand === 'requestPiP') {
                        triggerPiPInCurrentFrame();
                    } else if (ev.data.__dnsCommand === 'restorePiPFullscreen') {
                        restoreToFullscreenInCurrentFrame();
                    }
                });
            }

            configureIframesAndVideos(document);

            if (!window.__dnsPipObserver && typeof MutationObserver !== 'undefined') {
                window.__dnsPipObserver = true;
                var obs = new MutationObserver(function(mutations) {
                    for (var i = 0; i < mutations.length; i++) {
                        var added = mutations[i].addedNodes;
                        for (var j = 0; j < added.length; j++) {
                            var node = added[j];
                            if (node.nodeType === 1) {
                                if (node.tagName === 'VIDEO') {
                                    configureVideoElement(node);
                                } else {
                                    configureIframesAndVideos(node);
                                }
                            }
                        }
                    }
                });
                obs.observe(document.documentElement || document.body, {
                    childList: true,
                    subtree: true
                });
            }
        })();
        """#.replacingOccurrences(of: "__DNS_PIP_ENABLED__", with: enabledLiteral)
    }

    static let triggerPictureInPictureScript: String = #"""
        (function() {
            var res = (typeof window.__dnsTriggerPiP === 'function')
                ? window.__dnsTriggerPiP()
                : { handled: false, reason: 'Nenhum vídeo HTML5 ativo nesta página.' };
            if (!res.handled) {
                var iframes = document.querySelectorAll('iframe');
                for (var i = 0; i < iframes.length; i++) {
                    try {
                        iframes[i].contentWindow.postMessage({ __dnsCommand: 'requestPiP' }, '*');
                    } catch (e) {}
                }
            }
            return JSON.stringify(res);
        })();
    """#

    static let restoreFromPictureInPictureScript: String = #"""
        (function() {
            var restored = (typeof window.__dnsRestorePiPFullscreen === 'function')
                ? window.__dnsRestorePiPFullscreen()
                : false;
            if (!restored) {
                var iframes = document.querySelectorAll('iframe');
                for (var i = 0; i < iframes.length; i++) {
                    try {
                        iframes[i].contentWindow.postMessage({ __dnsCommand: 'restorePiPFullscreen' }, '*');
                    } catch (e) {}
                }
            }
            return restored;
        })();
    """#
}
