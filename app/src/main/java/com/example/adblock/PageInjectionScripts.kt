package com.example.adblock

object PageInjectionScripts {

    /**
     * Injects cosmetic ad hiding, popunder killer, invisible clickjack overlay remover,
     * and continuous MutationObserver cleanup without hiding video players.
     */
    fun buildAdRemovalScript(): String = """
        (function() {
            if (window.__pobreflixAdShieldActive) return;
            window.__pobreflixAdShieldActive = true;

            // 1. Neutralize popups and popunders
            try {
                window.open = function() { return null; };
                Object.defineProperty(window, 'open', {
                    value: function() { return null; },
                    writable: false,
                    configurable: false
                });
            } catch (e) {}

            // 2. Cosmetic CSS to hide ad containers, banners, and floating popups
            var styleId = '__pobreflix_ad_shield_css';
            if (!document.getElementById(styleId)) {
                var style = document.createElement('style');
                style.id = styleId;
                style.textContent = `
                    ins.adsbygoogle,
                    .adsbygoogle,
                    [id^="google_ads"],
                    [id^="div-gpt-ad"],
                    [class*="ad-banner"],
                    [class*="ad_banner"],
                    [id*="ad-banner"],
                    [id*="ad_banner"],
                    [class*="banner-ad"],
                    [class*="banner_ad"],
                    [class*="adsbox"],
                    [class*="ad-container"],
                    [class*="ad_container"],
                    [id*="ad-container"],
                    [class*="popunder"],
                    [id*="popunder"],
                    [class*="popup-ad"],
                    [id*="popup-ad"],
                    [class*="floating-ad"],
                    [class*="sticky-ad"],
                    [data-ad-slot],
                    [data-google-query-id],
                    iframe[src*="doubleclick"],
                    iframe[src*="googlesyndication"],
                    iframe[src*="adsterra"],
                    iframe[src*="popads"],
                    iframe[src*="exoclick"],
                    iframe[src*="propeller"],
                    iframe[src*="highperformanceformat"],
                    iframe[src*="topcreativeformat"],
                    a[href*="betano"],
                    a[href*="bet365"],
                    a[href*="1xbet"],
                    a[href*="blaze.com"],
                    a[href*="pixbet"],
                    a[href*="estrelabet"],
                    a[href*="brazino"] {
                        display: none !important;
                        visibility: hidden !important;
                        height: 0 !important;
                        width: 0 !important;
                        opacity: 0 !important;
                        pointer-events: none !important;
                    }
                `;
                (document.head || document.documentElement).appendChild(style);
            }

            // 3. Remove invisible click-jacking overlays placed over video players / page
            function cleanSuspiciousNodes() {
                try {
                    var vw = window.innerWidth || 360;
                    var vh = window.innerHeight || 640;
                    var candidates = document.querySelectorAll('div, section, aside, a, iframe');
                    for (var i = 0; i < candidates.length; i++) {
                        var el = candidates[i];
                        if (!el || el.tagName === 'VIDEO') continue;
                        if (el.querySelector && el.querySelector('video')) continue;

                        var cls = (el.className && typeof el.className === 'string') ? el.className.toLowerCase() : '';
                        var id = (el.id && typeof el.id === 'string') ? el.id.toLowerCase() : '';

                        // Remove explicit ad containers unless they are player wrappers
                        var looksLikePlayer = cls.includes('player') || cls.includes('video') || id.includes('player') || id.includes('video');
                        if (!looksLikePlayer) {
                            if (/(^|[-_ ])(ads?|banner|popunder|popup-ad|sponsor|propaganda|anuncio|anuncios)([-_ ]|$)/.test(cls) ||
                                /(^|[-_ ])(ads?|banner|popunder|popup-ad|sponsor|propaganda|anuncio|anuncios)([-_ ]|$)/.test(id)) {
                                el.style.setProperty('display', 'none', 'important');
                                continue;
                            }
                        }

                        // Detect full-screen transparent click-hijack overlays with extreme z-index
                        var cs = window.getComputedStyle(el);
                        if (cs && (cs.position === 'fixed' || cs.position === 'absolute')) {
                            var z = parseInt(cs.zIndex, 10);
                            if (!isNaN(z) && z >= 99999) {
                                var rect = el.getBoundingClientRect();
                                var coversMost = rect.width >= vw * 0.75 && rect.height >= vh * 0.65;
                                var hasLittleText = (el.innerText || '').trim().length < 5;
                                var bgTransparent = cs.backgroundColor === 'rgba(0, 0, 0, 0)' || cs.backgroundColor === 'transparent' || parseFloat(cs.opacity) < 0.15;
                                if (coversMost && hasLittleText && bgTransparent && !el.querySelector('iframe, video, input, button')) {
                                    el.style.setProperty('display', 'none', 'important');
                                    el.style.setProperty('pointer-events', 'none', 'important');
                                }
                            }
                        }
                    }

                    // Remove target="_blank" external ad anchors
                    var links = document.querySelectorAll('a[target="_blank"]');
                    for (var j = 0; j < links.length; j++) {
                        var a = links[j];
                        var href = (a.getAttribute('href') || '').toLowerCase();
                        if (href && !href.includes('pobreflix') && !href.startsWith('#') && !href.startsWith('/')) {
                            if (/(bet|casino|tigre|tigrinho|ads|track|click|promo|aff|short|ouo)/.test(href)) {
                                a.style.setProperty('display', 'none', 'important');
                            }
                        }
                    }
                } catch (e) {}
            }

            // 4. Neutralize global document click hijackers that try to open popunders
            document.addEventListener('click', function(ev) {
                var target = ev.target;
                while (target && target !== document) {
                    if (target.tagName === 'A') {
                        var href = (target.getAttribute('href') || '').toLowerCase();
                        if (href && /(betano|bet365|1xbet|blaze|pixbet|popads|adsterra|propeller|exoclick|clickadu|monetag)/.test(href)) {
                            ev.preventDefault();
                            ev.stopPropagation();
                            return false;
                        }
                    }
                    target = target.parentNode;
                }
            }, true);

            cleanSuspiciousNodes();
            if (typeof MutationObserver !== 'undefined') {
                var observer = new MutationObserver(function() {
                    cleanSuspiciousNodes();
                });
                observer.observe(document.documentElement || document.body, {
                    childList: true,
                    subtree: true
                });
            }
        })();
    """.trimIndent()

    /**
     * Optimizes any desktop-heavy or awkwardly scaled page for mobile viewports:
     * enforces viewport meta tag, eliminates horizontal overflow, makes grids & video iframes
     * responsive, and improves touch ergonomics with a clean dark cinema feel.
     */
    fun buildMobileOptimizationScript(): String = """
        (function() {
            if (window.__pobreflixMobileOptActive) return;
            window.__pobreflixMobileOptActive = true;

            // 1. Ensure proper responsive mobile viewport
            var head = document.head || document.getElementsByTagName('head')[0] || document.documentElement;
            var viewport = document.querySelector('meta[name="viewport"]');
            if (!viewport) {
                viewport = document.createElement('meta');
                viewport.name = 'viewport';
                head.appendChild(viewport);
            }
            viewport.content = 'width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes';

            // 2. Inject Netflix-inspired streaming optimization stylesheet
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
                    /* Clean dark Netflix scrollbar */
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

            // 3. Wrap naked wide iframes or fix fixed pixel widths on embeds
            function optimizeEmbeds() {
                try {
                    enhanceHeroBanner();
                    var vw = window.innerWidth || document.documentElement.clientWidth || 360;
                    var iframes = document.querySelectorAll('iframe');
                    for (var i = 0; i < iframes.length; i++) {
                        var f = iframes[i];
                        var w = parseInt(f.getAttribute('width') || '0', 10);
                        if (w > vw - 16 || f.offsetWidth > vw) {
                            f.style.width = '100%';
                            if (!f.style.aspectRatio) {
                                f.style.aspectRatio = '16 / 9';
                                f.style.height = 'auto';
                            }
                        }
                    }
                } catch (e) {}
            }

            optimizeEmbeds();
            window.addEventListener('resize', optimizeEmbeds);
        })();
    """.trimIndent()

    /**
     * Real HTML5 video playback observer:
     * - Emits samples strictly from real <video> DOM events (playing, pause, waiting, stalled, timeupdate, ended).
     * - Filters out ad <video> elements.
     * - Tracks Canal 1 / Canal 2 server selection clicks without fabricating new content.
     * - Honestly reports cross-origin <iframe> players where Same-Origin Policy blocks access.
     */
    fun buildPlaybackTrackingScript(): String = """
        (function() {
            if (window.__dnsRealPlaybackTrackerActive) return;
            window.__dnsRealPlaybackTrackerActive = true;

            var bridge = window.AndroidWatchBridge;
            if (!bridge) return;

            var adSrcPattern = /(imasdk\.googleapis\.com|servetraff\.com|doubleclick\.net|googlesyndication\.com|exoclick|popads|adsterra|propeller|\/vast|\/vmap|\/preroll|\/midroll)/i;
            var bufferingFlag = false;
            var lastSampleSentAt = 0;

            function isAdVideo(video) {
                if (!video) return false;
                try {
                    var src = (video.currentSrc || video.getAttribute('src') || video.src || '').toLowerCase();
                    if (src && adSrcPattern.test(src)) return true;
                    if (video.closest && video.closest('.ima-ad-container, .vjs-ad-playing, .jw-flag-ads, .fluid_ad_playing, [id*="vast-ad"], [class*="vast-ad"]')) {
                        return true;
                    }
                } catch (e) {}
                return false;
            }

            function findActiveVideo(doc) {
                var targetDoc = doc || document;
                var videos = targetDoc.querySelectorAll('video');
                for (var i = 0; i < videos.length; i++) {
                    var v = videos[i];
                    if (!isAdVideo(v) && !v.paused && !v.ended && v.readyState >= 2) {
                        return v;
                    }
                }
                for (var j = 0; j < videos.length; j++) {
                    if (!isAdVideo(videos[j])) return videos[j];
                }
                return null;
            }

            function emitSample(video, force) {
                if (!video || !bridge || typeof bridge.onPlaybackSample !== 'function') return;
                var now = Date.now();
                if (!force && now - lastSampleSentAt < 900) return;
                lastSampleSentAt = now;

                var isAd = isAdVideo(video);
                var isPlaying = !isAd && !video.paused && !video.ended && !video.seeking && video.readyState >= 3 && !bufferingFlag;
                var isBuffering = !isAd && !video.paused && !video.ended && (bufferingFlag || video.seeking || video.readyState < 3);
                var pos = Number.isFinite(video.currentTime) ? video.currentTime : 0;
                var dur = (Number.isFinite(video.duration) && video.duration > 0) ? video.duration : 0;

                try {
                    bridge.onPlaybackSample(
                        Boolean(isPlaying),
                        Boolean(isBuffering),
                        Boolean(isAd),
                        Number(pos),
                        Number(dur),
                        window.location.href || '',
                        document.title || ''
                    );
                } catch (e) {}
            }

            function bindVideo(video) {
                if (!video || (video.dataset && video.dataset.dnsTrackBound === '1')) return;
                if (video.dataset) video.dataset.dnsTrackBound = '1';

                video.addEventListener('playing', function() {
                    bufferingFlag = false;
                    emitSample(video, true);
                });
                video.addEventListener('play', function() {
                    emitSample(video, true);
                });
                video.addEventListener('pause', function() {
                    bufferingFlag = false;
                    emitSample(video, true);
                });
                video.addEventListener('waiting', function() {
                    bufferingFlag = true;
                    emitSample(video, true);
                });
                video.addEventListener('stalled', function() {
                    bufferingFlag = true;
                    emitSample(video, true);
                });
                video.addEventListener('seeking', function() {
                    bufferingFlag = true;
                    emitSample(video, true);
                });
                video.addEventListener('seeked', function() {
                    bufferingFlag = false;
                    emitSample(video, true);
                });
                video.addEventListener('canplay', function() {
                    bufferingFlag = false;
                    emitSample(video, true);
                });
                video.addEventListener('timeupdate', function() {
                    if (!video.paused && !video.ended && video.readyState >= 3) {
                        bufferingFlag = false;
                    }
                    emitSample(video, false);
                });
                video.addEventListener('ended', function() {
                    bufferingFlag = false;
                    if (typeof bridge.onPlaybackEnded === 'function') {
                        var pos = Number.isFinite(video.currentTime) ? video.currentTime : 0;
                        var dur = (Number.isFinite(video.duration) && video.duration > 0) ? video.duration : 0;
                        bridge.onPlaybackEnded(Number(pos), Number(dur));
                    }
                });
            }

            function inspectPlayers() {
                try {
                    var videos = document.querySelectorAll('video');
                    var hasAccessibleVideo = false;
                    for (var i = 0; i < videos.length; i++) {
                        if (!isAdVideo(videos[i])) {
                            hasAccessibleVideo = true;
                        }
                        bindVideo(videos[i]);
                    }

                    // Check player iframes
                    var iframes = document.querySelectorAll(
                        '#player-iframe, .playex iframe, .playbox iframe, #playcontainer iframe, .pframe iframe, iframe[src*="plenoflu"], iframe[src*="embed"], iframe[src*="player"], iframe[src*="warez"]'
                    );
                    for (var j = 0; j < iframes.length; j++) {
                        var ifr = iframes[j];
                        var src = ifr.getAttribute('src') || '';
                        if (!src || src === 'about:blank') continue;
                        var sameOriginAccess = false;
                        try {
                            var innerDoc = ifr.contentDocument || (ifr.contentWindow && ifr.contentWindow.document);
                            if (innerDoc) {
                                sameOriginAccess = true;
                                var innerVideos = innerDoc.querySelectorAll('video');
                                for (var k = 0; k < innerVideos.length; k++) {
                                    hasAccessibleVideo = true;
                                    bindVideo(innerVideos[k]);
                                }
                            }
                        } catch (secErr) {
                            sameOriginAccess = false;
                        }

                        if (!sameOriginAccess && !hasAccessibleVideo && typeof bridge.onExternalPlayerDetected === 'function') {
                            var host = '';
                            try {
                                host = new URL(src, window.location.href).hostname;
                            } catch (uErr) {
                                host = src;
                            }
                            if (window.__dnsLastExternalPlayerReported !== src) {
                                window.__dnsLastExternalPlayerReported = src;
                                bridge.onExternalPlayerDetected(
                                    host,
                                    'Player incorporado em iframe de domínio externo (' + host + ') sem acesso autorizado aos eventos HTML5 no Android WebView (Same-Origin Policy). Nenhum tempo simulado foi registrado.'
                                );
                            }
                        }
                    }
                } catch (e) {}
            }

            // Detect active server switch clicks (Canal 1, Canal 2, etc.)
            document.addEventListener('click', function(ev) {
                try {
                    var target = ev.target;
                    var btn = target && target.closest
                        ? target.closest('.btn-canal, #playeroptions li, .dooplay_player_option li, [data-server], [class*="canal"]')
                        : null;
                    if (btn && typeof bridge.onServerChanged === 'function') {
                        var label = (btn.innerText || btn.textContent || '').replace(/\s+/g, ' ').trim();
                        if (label && label.length <= 40) {
                            bridge.onServerChanged(label);
                        }
                    }
                } catch (e) {}
            }, true);

            // Detect initially active server badge if present
            try {
                var activeServer = document.querySelector('.btn-canal.active, #playeroptions li.active, .dooplay_player_option li.active');
                if (activeServer && typeof bridge.onServerChanged === 'function') {
                    var initLabel = (activeServer.innerText || activeServer.textContent || '').replace(/\s+/g, ' ').trim();
                    if (initLabel && initLabel.length <= 40) {
                        bridge.onServerChanged(initLabel);
                    }
                }
            } catch (e) {}

            // Real periodic heartbeat ONLY while an accessible non-ad HTML5 video is playing
            setInterval(function() {
                var active = findActiveVideo(document);
                if (active && !active.paused && !active.ended) {
                    emitSample(active, false);
                }
            }, 1000);

            function flushNow() {
                var active = findActiveVideo(document);
                if (active) {
                    emitSample(active, true);
                }
                if (typeof bridge.onFlushRequested === 'function') {
                    bridge.onFlushRequested();
                }
            }

            document.addEventListener('visibilitychange', function() {
                if (document.hidden) {
                    flushNow();
                }
            });
            window.addEventListener('pagehide', flushNow);
            window.addEventListener('beforeunload', flushNow);

            inspectPlayers();
            if (typeof MutationObserver !== 'undefined') {
                var obs = new MutationObserver(function() {
                    inspectPlayers();
                });
                obs.observe(document.documentElement || document.body, {
                    childList: true,
                    subtree: true,
                    attributes: true,
                    attributeFilter: ['src']
                });
            }
        })();
    """.trimIndent()

    /**
     * Replaces visible site branding in the DOM and title:
     * - Pobreflix / PobreFlix TV / DNS FILME -> DENFLIX
     * - "Assistir Filmes Online e Séries Grátis HD" -> "O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão"
     * - Discord links & mentions -> @denilson_13sp (Instagram)
     */
    fun buildBrandingScript(): String = """
        (function() {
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

                    // 1. Replace text nodes safely without touching scripts, styles, inputs, or URLs in attributes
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

                    // 2. Replace explicit Discord icons (FontAwesome, SVG, IMG) anywhere in scope
                    var discordIcons = scope.querySelectorAll(
                        'i[class*="discord" i], span[class*="discord" i], svg[class*="discord" i], img[src*="discord" i], img[alt*="discord" i], [aria-label*="discord" i] svg'
                    );
                    for (var d = 0; d < discordIcons.length; d++) {
                        swapIconElement(discordIcons[d]);
                    }

                    // 3. Replace Discord links and any adjacent SVG/I/IMG inside the same button/banner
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

                    // 4. For any container holding "@denilson_13sp", replace sibling/child SVG/I/IMG Discord icons & make clickable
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

                    // 5. Hide unwanted site description & "Informações" footer links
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

                        // Remove "Assistir filmes online grátis, séries completas e animes em HD..."
                        if (rawText.length < 180 &&
                            /assistir\s+filmes\s+online\s+gr[aá]tis/i.test(rawText) &&
                            /s[ée]ries\s+completas|animes\s+em\s+hd/i.test(rawText) &&
                            !el.querySelector('a[href*="instagram"], [data-dns-insta-icon], img')) {
                            el.style.setProperty('display', 'none', 'important');
                            continue;
                        }

                        // Remove "Informações", "Termos de uso", "Privacidade", "Contato", "Sobre", "Sitemap"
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

                    // 6. Replace image logos that explicitly reference Pobreflix or PobrePlay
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
    """.trimIndent()
}
