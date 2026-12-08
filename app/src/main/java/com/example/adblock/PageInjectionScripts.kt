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

            // 2. Inject responsive mobile optimization stylesheet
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
                    /* Make large fixed-width wrappers fluid on mobile with dark streaming surfaces */
                    .container, .wrapper, .content, main, #main, #content, .page, .site-content {
                        max-width: 100% !important;
                        padding-left: 10px !important;
                        padding-right: 10px !important;
                        background-color: #000000 !important;
                    }
                    header, nav, .header, .navbar, footer, .footer {
                        background-color: #0a0a0a !important;
                    }
                    /* Responsive video player containers */
                    .player, .video-player, .embed-responsive, [class*="player-box"], [id*="player"] {
                        max-width: 100% !important;
                        background-color: #000000 !important;
                    }
                    /* Comfortable tap targets for mobile navigation & episode buttons */
                    button, a.btn, .btn, .episode, [class*="ep-"], [class*="server"] {
                        min-height: 40px;
                    }
                    input[type="text"], input[type="search"], select {
                        font-size: 16px !important;
                        max-width: 100% !important;
                        background-color: #141414 !important;
                        color: #ffffff !important;
                        border-color: #2a2a2a !important;
                    }
                    /* Clean dark scrollbar */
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

            // 3. Wrap naked wide iframes or fix fixed pixel widths on embeds
            function optimizeEmbeds() {
                try {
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
     * Replaces visible site branding in the DOM and title:
     * - Pobreflix / PobreFlix TV -> DNS FILME
     * - POBREPLAY / Pobre Play -> DNS PLAY
     * - Discord links & mentions -> @denilson_13sp (Instagram)
     */
    fun buildBrandingScript(): String = """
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
    """.trimIndent()
}
