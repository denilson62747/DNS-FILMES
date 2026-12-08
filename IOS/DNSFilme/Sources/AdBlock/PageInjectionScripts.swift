import Foundation

enum PageInjectionScripts {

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

            var adPattern = /(srv\d+\.com|pixelmesh|chillbet|highperformanceformat|topcreativeformat|monetag|adsterra|exoclick|propeller|popads|popcash|betano|bet365|1xbet|blaze|pixbet|estrelabet|brazino)/i;
            var trustedPlayerPattern = /(embedder|warezcdn|supervideo|filemoon|streamwish|vidhide|dood|mixdrop|uqload|voe|lulustream|mp4upload|youtube|vimeo|playerflixapi)/i;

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
                        background-color: #000000 !important;
                        color: #ffffff !important;
                        max-width: 100vw !important;
                        overflow-x: hidden !important;
                        -webkit-text-size-adjust: 100% !important;
                        -webkit-tap-highlight-color: transparent !important;
                        scroll-behavior: smooth !important;
                        box-sizing: border-box !important;
                    }
                    *, *::before, *::after {
                        box-sizing: border-box !important;
                    }
                    img, video, canvas, svg {
                        max-width: 100% !important;
                        height: auto;
                    }
                    img {
                        border-radius: 8px;
                    }
                    iframe {
                        max-width: 100% !important;
                    }
                    .container, .wrapper, .content, main, #main, #content, .page, .site-content {
                        max-width: 100% !important;
                        padding-left: 10px !important;
                        padding-right: 10px !important;
                        background-color: #000000 !important;
                    }
                    header, nav, .header, .navbar, footer, .footer {
                        background-color: #0a0a0a !important;
                    }
                    .playex, .playbox, #playcontainer, .source-box, .pframe, [class*="player-box"], [id*="player"], .embed-responsive, .player, .video-player {
                        position: relative !important;
                        width: 100% !important;
                        min-height: 230px !important;
                        aspect-ratio: 16 / 9 !important;
                        background-color: #000000 !important;
                        overflow: hidden !important;
                        display: block !important;
                        visibility: visible !important;
                        opacity: 1 !important;
                    }
                    .playex iframe, .playbox iframe, #playcontainer iframe, .source-box iframe, .pframe iframe,
                    iframe[src*="embed"], iframe[src*="player"], iframe[src*="video"], iframe[src*="warez"],
                    iframe[src*="supervideo"], iframe[src*="stream"], iframe[src*="filemoon"] {
                        position: absolute !important;
                        top: 0 !important;
                        left: 0 !important;
                        width: 100% !important;
                        height: 100% !important;
                        min-height: 230px !important;
                        border: none !important;
                        display: block !important;
                        visibility: visible !important;
                        opacity: 1 !important;
                        pointer-events: auto !important;
                        z-index: 2 !important;
                    }
                    button, a.btn, .btn, .episode, [class*="ep-"], [class*="server"], .dooplay_player_option {
                        min-height: 40px;
                    }
                    input[type="text"], input[type="search"], select {
                        font-size: 16px !important;
                        max-width: 100% !important;
                        background-color: #141414 !important;
                        color: #ffffff !important;
                        border-color: #2a2a2a !important;
                    }
                    ::-webkit-scrollbar {
                        width: 4px;
                        height: 4px;
                    }
                    ::-webkit-scrollbar-thumb {
                        background: rgba(229, 9, 20, 0.7);
                        border-radius: 4px;
                    }
                `;
                head.appendChild(style);
            }

            function optimizeEmbeds() {
                try {
                    var iframes = document.querySelectorAll('iframe');
                    for (var i = 0; i < iframes.length; i++) {
                        var f = iframes[i];
                        var src = (f.getAttribute('src') || '').toLowerCase();
                        var isPlayer = src.includes('embed') || src.includes('player') || src.includes('video') ||
                            src.includes('warez') || src.includes('supervideo') || src.includes('stream') ||
                            src.includes('filemoon') || (f.closest && (f.closest('.playex') || f.closest('#playcontainer') || f.closest('.source-box') || f.closest('.pframe')));
                        if (isPlayer) {
                            f.style.setProperty('width', '100%', 'important');
                            f.style.setProperty('height', '100%', 'important');
                            f.style.setProperty('min-height', '230px', 'important');
                            f.style.setProperty('display', 'block', 'important');
                            f.style.setProperty('visibility', 'visible', 'important');
                            f.style.setProperty('opacity', '1', 'important');
                            f.style.setProperty('pointer-events', 'auto', 'important');
                            f.setAttribute('allowfullscreen', 'true');
                            f.setAttribute('webkitallowfullscreen', 'true');
                            f.setAttribute('mozallowfullscreen', 'true');
                        }
                    }
                } catch (e) {}
            }

            optimizeEmbeds();
            window.addEventListener('resize', optimizeEmbeds);
        })();
    """#

    static let brandingScript: String = #"""
        (function() {
            var INSTA_URL = 'https://www.instagram.com/denilson_13sp/';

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
                    .replace(/pobreflix(\s*tv)?(\.(now|com|tv|biz))?/gi, 'DNS FILME')
                    .replace(/pobre\s*play/gi, 'DNS PLAY')
                    .replace(/(https?:\/\/)?(www\.)?(discord\.gg|discord\.com\/invite)\/[^\s<]+/gi, '@denilson_13sp')
                    .replace(/entre\s+no\s+nosso\s+discord/gi, 'Siga no Instagram @denilson_13sp')
                    .replace(/entre\s+no\s+nosso\s+@denilson_13sp/gi, 'Siga no Instagram @denilson_13sp')
                    .replace(/\bdiscord\b/gi, '@denilson_13sp');
            }

            var brandPattern = /pobreflix|pobre\s*play|discord|entre\s+no\s+nosso\s+@denilson_13sp/i;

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
                        if (/pobreflix|pobre\s*play|pobreplay/i.test(combined) &&
                            (/logo|brand|header|nav|site/i.test(combined) || img.closest('header, nav, .logo, .brand, .navbar'))) {
                            var badge = document.createElement('span');
                            badge.textContent = /pobre\s*play|pobreplay/i.test(combined) ? 'DNS PLAY' : 'DNS FILME';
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
                    });

                    video.addEventListener('play', function() {
                        wasPlayingBeforeTransition = true;
                        reportMediaState();
                    });

                    video.addEventListener('playing', reportMediaState);

                    video.addEventListener('pause', function() {
                        reportMediaState();
                    });

                    video.addEventListener('loadedmetadata', function() {
                        configureVideoElement(video);
                        reportMediaState();
                    });

                    video.addEventListener('webkitpresentationmodechanged', function() {
                        var mode = video.webkitPresentationMode || 'inline';
                        var timeToPreserve = savedTime > 0.5 ? savedTime : Number(video.currentTime || 0);

                        // Preserve playback position if a site handler attempts to reset time on fullscreen/PiP switch
                        if (timeToPreserve > 1.0 && Math.abs((video.currentTime || 0) - timeToPreserve) > 2.5) {
                            try { video.currentTime = timeToPreserve; } catch (e) {}
                        }

                        if (lastMode === 'picture-in-picture' && mode === 'inline' && wasPlayingBeforeTransition && video.paused) {
                            // Keep continuity when returning from PiP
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
