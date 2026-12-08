export interface ProxyRequest {
  url?: string;
  method?: string;
  headers: Record<string, string | string[] | undefined>;
  [Symbol.asyncIterator]?: () => AsyncIterator<unknown>;
}

export interface ProxyResponse {
  statusCode: number;
  setHeader(name: string, value: string): void;
  end(body?: string | Uint8Array): void;
}

const ALLOWED_SITE_DOMAINS = [
  'pobreflixtv.now',
  'pobreflix.now',
  'pobreflixtv.com',
  'pobreflix.biz',
  'pobreflix.tv',
  'pobreflix.vip',
  'pobreflix.cx',
  'pobreflix.org',
];

const ALLOWED_EMBED_DOMAINS = [
  'plenoflu.com',
  'embedder.net',
  'playerflixapi.com',
  'warezcdn.link',
  'warezcdn.com',
  'supervideo.cc',
  'filemoon.sx',
  'filemoon.to',
  'streamwish.to',
  'vidhide.pro',
  'mixdrop.co',
  'dood.la',
  'dood.wf',
  'voe.sx',
  'lulustream.com',
];

const AD_SCRIPT_DOMAIN_REGEX =
  /(llvpn\.com|waust\.at|fannerascared\.com|servetraff\.com|srv224\.com|doubleclick\.net|googlesyndication\.com|googleadservices\.com|exoclick\.com|popads\.net|popcash\.net|adsterra\.com|highperformanceformat\.com|topcreativeformat\.com|propellerads\.com|monetag\.com|imasdk\.googleapis\.com)/i;

const STRIPPED_RESPONSE_HEADERS = new Set([
  'x-frame-options',
  'content-security-policy',
  'content-security-policy-report-only',
  'cross-origin-embedder-policy',
  'cross-origin-opener-policy',
  'cross-origin-resource-policy',
  'content-encoding',
  'content-length',
  'transfer-encoding',
  'set-cookie',
  'connection',
]);

function normalizeHost(hostname: string): string {
  const lower = hostname.toLowerCase();
  return lower.startsWith('www.') ? lower.slice(4) : lower;
}

function matchesDomainList(hostname: string, domains: string[]): boolean {
  const norm = normalizeHost(hostname);
  return domains.some((d) => norm === d || norm.endsWith(`.${d}`));
}

function isBlockedInternalHostname(hostname: string): boolean {
  const lower = hostname.toLowerCase();
  if (
    lower === 'localhost' ||
    lower.endsWith('.localhost') ||
    lower.endsWith('.local') ||
    lower.endsWith('.internal') ||
    lower.endsWith('.arpa') ||
    lower === 'metadata.google.internal'
  ) {
    return true;
  }
  // Bloqueia endereços IPv4 literais e IPv6 literais para mitigar SSRF em redes internas
  if (/^\d{1,3}(\.\d{1,3}){3}$/.test(lower) || lower.includes(':') || lower.startsWith('[')) {
    return true;
  }
  return false;
}

export function isAllowedProxyTarget(target: URL, refererUrl?: string | null, isEmbed = false): boolean {
  if (target.protocol !== 'https:' && target.protocol !== 'http:') return false;
  if (target.username || target.password) return false;
  if (target.port && target.port !== '80' && target.port !== '443') return false;
  if (!target.hostname || isBlockedInternalHostname(target.hostname)) return false;

  if (
    matchesDomainList(target.hostname, ALLOWED_SITE_DOMAINS) ||
    matchesDomainList(target.hostname, ALLOWED_EMBED_DOMAINS)
  ) {
    return true;
  }

  // Permite sub-recursos/players referenciados por um catálogo permitido (ex.: espelho de player)
  if (isEmbed && refererUrl) {
    try {
      const refParsed = new URL(refererUrl);
      if (
        (refParsed.protocol === 'https:' || refParsed.protocol === 'http:') &&
        !isBlockedInternalHostname(refParsed.hostname) &&
        (matchesDomainList(refParsed.hostname, ALLOWED_SITE_DOMAINS) ||
          matchesDomainList(refParsed.hostname, ALLOWED_EMBED_DOMAINS))
      ) {
        return true;
      }
    } catch {
      return false;
    }
  }

  return false;
}

function escapeHtmlAttr(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function serializeSafeJsonForScript(obj: unknown): string {
  return JSON.stringify(obj)
    .replace(/</g, '\\u003c')
    .replace(/>/g, '\\u003e')
    .replace(/&/g, '\\u0026');
}

function resolveToOriginUrl(rawPath: string, origin: string, baseUrl: string): string {
  const trimmed = rawPath.trim();
  if (
    !trimmed ||
    trimmed.startsWith('#') ||
    trimmed.startsWith('data:') ||
    trimmed.startsWith('blob:') ||
    trimmed.startsWith('javascript:') ||
    trimmed.startsWith('mailto:')
  ) {
    return rawPath;
  }
  if (trimmed.startsWith('//')) {
    return `https:${trimmed}`;
  }
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  if (trimmed.startsWith('/')) {
    return `${origin}${trimmed}`;
  }
  try {
    return new URL(trimmed, baseUrl).toString();
  } catch {
    return rawPath;
  }
}

function buildInjectedBridgeScript(opts: {
  originalUrl: string;
  origin: string;
  adblock: boolean;
  redirect: boolean;
  mobile: boolean;
  pip: boolean;
  embed: boolean;
}): string {
  const metaJson = serializeSafeJsonForScript(opts);
  return `<script data-denflix-injected="1">
(function() {
  var META = ${metaJson};
  var ORIGINAL_URL = META.originalUrl;
  var ORIGINAL_ORIGIN = META.origin;
  var PROXY_PATH = '/api/browse';
  var ALLOWED_SITE_DOMAINS = ['pobreflixtv.now','pobreflix.now','pobreflixtv.com','pobreflix.biz','pobreflix.tv','pobreflix.vip','pobreflix.cx','pobreflix.org'];
  var PROXIED_EMBED_DOMAINS = ['plenoflu.com','embedder.net','playerflixapi.com','warezcdn.link','warezcdn.com'];

  function postParent(payload) {
    try {
      if (window.parent && window.parent !== window) {
        window.parent.postMessage(payload, '*');
      }
    } catch (e) {}
  }

  function normHost(h) {
    var l = (h || '').toLowerCase();
    return l.indexOf('www.') === 0 ? l.slice(4) : l;
  }

  function hostInList(hostname, list) {
    var n = normHost(hostname);
    for (var i = 0; i < list.length; i++) {
      if (n === list[i] || n.endsWith('.' + list[i])) return true;
    }
    return false;
  }

  function buildProxyUrl(targetUrl, isEmbed) {
    return PROXY_PATH +
      '?url=' + encodeURIComponent(targetUrl) +
      '&adblock=' + (META.adblock ? '1' : '0') +
      '&redirect=' + (META.redirect ? '1' : '0') +
      '&mobile=' + (META.mobile ? '1' : '0') +
      '&pip=' + (META.pip ? '1' : '0') +
      '&embed=' + (isEmbed ? '1' : '0') +
      '&ref=' + encodeURIComponent(ORIGINAL_URL);
  }

  function buildRawProxyUrl(targetUrl) {
    return PROXY_PATH +
      '?url=' + encodeURIComponent(targetUrl) +
      '&mode=raw&embed=' + (META.embed ? '1' : '0') +
      '&ref=' + encodeURIComponent(ORIGINAL_URL);
  }

  // 1. Intercepta fetch & XHR da própria origem (ex.: AJAX de players como plenoflu.com/api)
  try {
    function rewriteSameOriginAjaxUrl(rawUrl) {
      if (!rawUrl || typeof rawUrl !== 'string') return null;
      var trimmed = rawUrl.trim();
      if (!trimmed || trimmed.indexOf(PROXY_PATH) === 0 || trimmed.indexOf('data:') === 0 || trimmed.indexOf('blob:') === 0) {
        return null;
      }
      try {
        var resolved;
        if (trimmed.indexOf('http://') === 0 || trimmed.indexOf('https://') === 0 || trimmed.indexOf('//') === 0) {
          resolved = new URL(trimmed.indexOf('//') === 0 ? 'https:' + trimmed : trimmed);
        } else {
          resolved = new URL(trimmed, ORIGINAL_URL);
        }
        if (resolved.origin === ORIGINAL_ORIGIN || hostInList(resolved.hostname, PROXIED_EMBED_DOMAINS)) {
          return buildRawProxyUrl(resolved.toString());
        }
      } catch (e) {}
      return null;
    }

    if (typeof window.fetch === 'function') {
      var _origFetch = window.fetch;
      window.fetch = function(resource, init) {
        var urlStr = typeof resource === 'string' ? resource : (resource && resource.url ? resource.url : '');
        var rewritten = rewriteSameOriginAjaxUrl(urlStr);
        if (rewritten) {
          if (typeof resource === 'string') {
            return _origFetch.call(this, rewritten, init);
          }
          return _origFetch.call(this, new Request(rewritten, resource), init);
        }
        return _origFetch.apply(this, arguments);
      };
    }

    if (typeof window.XMLHttpRequest === 'function') {
      var _origXHROpen = window.XMLHttpRequest.prototype.open;
      window.XMLHttpRequest.prototype.open = function(method, url) {
        var urlStr = typeof url === 'string' ? url : '';
        var rewritten = rewriteSameOriginAjaxUrl(urlStr);
        if (rewritten) {
          var args = Array.prototype.slice.call(arguments);
          args[1] = rewritten;
          return _origXHROpen.apply(this, args);
        }
        return _origXHROpen.apply(this, arguments);
      };
    }
  } catch (e) {}

  // 2. Bloqueador de Anúncios & Redirects (espelha PageInjectionScripts.swift)
  var adDomainPattern = /(imasdk\\.googleapis\\.com|servetraff\\.com|doubleclick\\.net|googlesyndication\\.com|googleadservices\\.com|exoclick\\.com|exosrv\\.com|realsrv\\.com|popads\\.net|popcash\\.net|adsterra\\.com|highperformanceformat\\.com|topcreativeformat\\.com|propellerads\\.com|monetag\\.com|clickadu\\.com|hilltopads\\.net|srv224\\.com|pixelmesh|chillbet|fannerascared\\.com|llvpn\\.com|waust\\.at)/i;
  var adEndpointPattern = /(\\/vast(\\/|\\?|$|\\.(xml|json))|\\/vmap(\\/|\\?|$|\\.(xml|json))|[?&](vast|vmap|vpaid|preroll|midroll|ad_tag|adtag|videoads)=|\\/preroll|\\/popunder|\\/popup[-_]?ad|\\/adserver|pagead)/i;
  var hlsOrSubtitlePattern = /\\.(m3u8|ts|m4s|mpd|vtt|srt)($|\\?)/i;
  var trustedPlayerPattern = /(plenoflu|embedder|warezcdn|supervideo|filemoon|streamwish|vidhide|dood|mixdrop|uqload|voe|lulustream|mp4upload|youtube|vimeo|playerflixapi)/i;

  function isAdUrl(url) {
    if (!url || typeof url !== 'string') return false;
    var lower = url.toLowerCase().trim();
    if (lower.indexOf('data:') === 0 || lower.indexOf('blob:') === 0 || lower.indexOf('about:') === 0) return false;
    if (adDomainPattern.test(lower)) return true;
    if (hlsOrSubtitlePattern.test(lower)) return false;
    return adEndpointPattern.test(lower);
  }

  if (META.adblock) {
    try {
      var noopOpen = function() {
        postParent({ type: 'denflix:blockedPopup' });
        return null;
      };
      window.open = noopOpen;
      Object.defineProperty(window, 'open', {
        get: function() { return noopOpen; },
        set: function() {},
        configurable: true
      });
    } catch (e) {}

    if (typeof window.fetch === 'function') {
      var _f2 = window.fetch;
      window.fetch = function(resource, init) {
        var u = typeof resource === 'string' ? resource : (resource && resource.url ? resource.url : '');
        if (isAdUrl(u)) {
          postParent({ type: 'denflix:blockedPopup' });
          return Promise.resolve(new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } }));
        }
        return _f2.apply(this, arguments);
      };
    }

    if (navigator && typeof navigator.sendBeacon === 'function') {
      var _origBeacon = navigator.sendBeacon.bind(navigator);
      navigator.sendBeacon = function(url, data) {
        if (isAdUrl(url)) return true;
        return _origBeacon(url, data);
      };
    }
  }

  // 3. Intercepta iframes de player internos (#player-iframe) para abrir embeds restritos via proxy same-origin
  function shouldProxyPlayerIframe(rawSrc) {
    if (!rawSrc || typeof rawSrc !== 'string') return null;
    var clean = rawSrc.trim();
    if (!clean || clean === 'about:blank' || clean.indexOf(PROXY_PATH) === 0 || clean.indexOf('data:') === 0 || clean.indexOf('blob:') === 0) {
      return null;
    }
    try {
      var resolved = new URL(clean, ORIGINAL_URL);
      if (META.adblock && isAdUrl(resolved.toString()) && !trustedPlayerPattern.test(resolved.toString())) {
        postParent({ type: 'denflix:blockedPopup' });
        return 'about:blank';
      }
      if (hostInList(resolved.hostname, PROXIED_EMBED_DOMAINS) || hostInList(resolved.hostname, ALLOWED_SITE_DOMAINS)) {
        return buildProxyUrl(resolved.toString(), true);
      }
    } catch (e) {}
    return null;
  }

  try {
    var origIframeSrc = Object.getOwnPropertyDescriptor(HTMLIFrameElement.prototype, 'src');
    if (origIframeSrc && origIframeSrc.set) {
      Object.defineProperty(HTMLIFrameElement.prototype, 'src', {
        get: function() { return origIframeSrc.get.call(this); },
        set: function(val) {
          var next = shouldProxyPlayerIframe(String(val));
          return origIframeSrc.set.call(this, next !== null ? next : val);
        },
        configurable: true
      });
    }
    var origSetAttr = Element.prototype.setAttribute;
    Element.prototype.setAttribute = function(name, value) {
      if (typeof name === 'string' && name.toLowerCase() === 'src' && this.tagName === 'IFRAME') {
        var next = shouldProxyPlayerIframe(String(value));
        if (next !== null) {
          return origSetAttr.call(this, name, next);
        }
      }
      return origSetAttr.call(this, name, value);
    };
  } catch (e) {}

  // 4. CSS de Otimização Mobile + Remoção de Anúncios
  function injectHeadStyles() {
    var target = document.head || document.documentElement;
    if (!target) return;
    if (META.adblock && !document.getElementById('__pobreflix_ad_shield_css')) {
      var adCss = document.createElement('style');
      adCss.id = '__pobreflix_ad_shield_css';
      adCss.textContent = 'ins.adsbygoogle,.adsbygoogle,[id^="google_ads"],[id^="div-gpt-ad"],.doo-adu,.doo-adu-row,#ad-topo-player,[class*="ad-banner"],[class*="popunder"],[class*="popup-ad"],[class*="chillbet"],iframe[src*="doubleclick"],iframe[src*="srv224"],iframe[src*="adsterra"],a[href*="betano"],a[href*="bet365"],a[href*="1xbet"],a[href*="blaze"],a[href*="chillbet"]{display:none!important;visibility:hidden!important;height:0!important;width:0!important;opacity:0!important;pointer-events:none!important;}';
      target.appendChild(adCss);
    }
    if (META.mobile && !META.embed && !document.getElementById('__pobreflix_mobile_opt_css')) {
      var mobCss = document.createElement('style');
      mobCss.id = '__pobreflix_mobile_opt_css';
      mobCss.textContent = [
        'html,body{background-color:#080808!important;color:#ffffff!important;max-width:100vw!important;overflow-x:hidden!important;-webkit-tap-highlight-color:transparent!important;box-sizing:border-box!important;padding-bottom:96px!important;}',
        '*,*::before,*::after{box-sizing:border-box!important;}',
        'header,nav,.header,.navbar,footer,.footer{background-color:#0c0c0c!important;border-color:#1a1a1a!important;}',
        '.card{background:#141414!important;border:1px solid #1f1f1f!important;box-shadow:0 6px 18px rgba(0,0,0,0.65)!important;}',
        '.card:hover{box-shadow:0 0 18px rgba(229,9,20,0.45)!important;}',
        '.btn-audio.ativo,.btn-canal.ativo,.temporada-btn.active{background:#E50914!important;border-color:#E50914!important;color:#ffffff!important;}',
        '.playex iframe,.playbox iframe,#playcontainer iframe,#player-iframe,.source-box iframe,.pframe iframe{max-width:100%!important;width:100%!important;aspect-ratio:16/9!important;min-height:220px!important;border:none!important;border-radius:10px!important;}',
        'main,#main,#content,.content,.container,.site-content,.home-content,.posts{padding-bottom:96px!important;}',
        '::-webkit-scrollbar{width:4px;height:4px;}::-webkit-scrollbar-thumb{background:#E50914;border-radius:4px;}'
      ].join('');
      target.appendChild(mobCss);
    }
  }
  injectHeadStyles();

  // 5. Navegação entre páginas e busca dentro do shell DENFLIX
  if (!META.embed) {
    document.addEventListener('click', function(ev) {
      var t = ev.target;
      var anchor = t && t.closest ? t.closest('a') : null;
      if (!anchor) return;
      var rawHref = anchor.getAttribute('href') || '';
      if (!rawHref || rawHref === '#' || rawHref.indexOf('#') === 0 || rawHref.indexOf('javascript:') === 0) return;

      var resolvedStr;
      try {
        resolvedStr = new URL(rawHref, ORIGINAL_URL).toString();
      } catch (e) { return; }

      if (META.adblock && isAdUrl(resolvedStr)) {
        ev.preventDefault();
        ev.stopPropagation();
        postParent({ type: 'denflix:blockedPopup' });
        return;
      }

      if (resolvedStr.indexOf('instagram.com') !== -1) {
        ev.preventDefault();
        ev.stopPropagation();
        postParent({ type: 'denflix:openExternal', url: resolvedStr });
        return;
      }

      var resolvedUrl;
      try { resolvedUrl = new URL(resolvedStr); } catch (e) { return; }

      if (hostInList(resolvedUrl.hostname, ALLOWED_SITE_DOMAINS)) {
        var isPlayerLink = resolvedUrl.pathname.indexOf('/assistir/') !== -1 || resolvedUrl.pathname.indexOf('/episodio') !== -1 || resolvedUrl.searchParams.has('player') || resolvedUrl.searchParams.has('episodio');
        if (isPlayerLink) {
          // Permite navegação natural interna do player/episódio dentro do iframe proxied
          return;
        }
        ev.preventDefault();
        ev.stopPropagation();
        var cleanTitle = (anchor.getAttribute('title') || anchor.textContent || '').replace(/\s+/g, ' ').trim();
        if (window.parent && window.parent !== window) {
          postParent({ type: 'denflix:navigate', url: resolvedStr, title: cleanTitle });
        } else {
          window.location.href = buildProxyUrl(resolvedStr, false);
        }
      } else if (META.redirect && anchor.getAttribute('target') === '_blank') {
        ev.preventDefault();
        ev.stopPropagation();
        postParent({ type: 'denflix:blockedPopup' });
      }
    }, true);

    document.addEventListener('submit', function(ev) {
      var form = ev.target;
      if (!form || form.tagName !== 'FORM') return;
      var method = (form.getAttribute('method') || 'get').toLowerCase();
      if (method !== 'get') return;
      var rawAction = form.getAttribute('action') || ORIGINAL_URL;
      var resolvedAction;
      try {
        resolvedAction = new URL(rawAction, ORIGINAL_URL);
      } catch (e) { return; }
      if (!hostInList(resolvedAction.hostname, ALLOWED_SITE_DOMAINS)) return;

      ev.preventDefault();
      var fd = new FormData(form);
      fd.forEach(function(val, key) {
        if (typeof val === 'string') {
          resolvedAction.searchParams.set(key, val);
        }
      });
      var finalSearch = resolvedAction.toString();
      if (window.parent && window.parent !== window) {
        postParent({ type: 'denflix:navigate', url: finalSearch, title: 'Busca - DENFLIX' });
      } else {
        window.location.href = buildProxyUrl(finalSearch, false);
      }
    }, true);
  }

  // 6. Branding DENFLIX (Pobreflix -> DENFLIX, Discord -> @denilson_13sp)
  var INSTA_URL = 'https://www.instagram.com/denilson_13sp/';
  var TAGLINE_NEW = 'O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão';
  var brandPattern = /pobreflix|pobre\\s*play|dns\\s*filme|assistir\\s+filmes\\s+online\\s+e\\s+s[ée]ries\\s+gr[aá]tis|discord/i;

  function replaceBrandText(str) {
    if (!str) return str;
    return str
      .replace(/pobreflix(\\s*tv)?(\\.(now|com|tv|biz))?/gi, 'DENFLIX')
      .replace(/pobre\\s*play/gi, 'DENFLIX')
      .replace(/dns\\s*filme/gi, 'DENFLIX')
      .replace(/assistir\\s+filmes\\s+online\\s+e\\s+s[ée]ries\\s+gr[aá]tis(\\s+em)?\\s+hd/gi, TAGLINE_NEW)
      .replace(/(https?:\\/\\/)?(www\\.)?(discord\\.gg|discord\\.com\\/invite)\\/[^\\s<]+/gi, '@denilson_13sp')
      .replace(/entre\\s+no\\s+nosso\\s+discord/gi, 'Siga no Instagram @denilson_13sp')
      .replace(/\\bdiscord\\b/gi, '@denilson_13sp');
  }

  function applyDenflixBranding() {
    if (META.embed) return;
    try {
      injectHeadStyles();
      if (document.title && brandPattern.test(document.title)) {
        document.title = replaceBrandText(document.title);
      }
      if (!document.body) return;
      var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, null, false);
      var node;
      while ((node = walker.nextNode())) {
        var p = node.parentNode;
        if (!p || p.nodeName === 'SCRIPT' || p.nodeName === 'STYLE') continue;
        if (node.nodeValue && brandPattern.test(node.nodeValue)) {
          var nextText = replaceBrandText(node.nodeValue);
          if (nextText !== node.nodeValue) node.nodeValue = nextText;
        }
      }
      var imgs = document.querySelectorAll('img');
      for (var i = 0; i < imgs.length; i++) {
        var img = imgs[i];
        if (img.dataset && img.dataset.dnsBranded) continue;
        var alt = img.getAttribute('alt') || '';
        var src = img.getAttribute('src') || '';
        var combined = alt + ' ' + src;
        if (/pobreflix|pobre\\s*play|pobreplay|dns\\s*filme/i.test(combined) &&
            (/logo|brand|header|nav|site/i.test(combined) || (img.closest && img.closest('header, nav, .logo, .brand')))) {
          var badge = document.createElement('span');
          badge.textContent = 'DENFLIX';
          badge.style.cssText = 'color:#E50914;font-weight:800;font-size:20px;letter-spacing:0.8px;font-family:Outfit,sans-serif;display:inline-block;';
          img.dataset.dnsBranded = '1';
          if (img.parentNode) img.parentNode.replaceChild(badge, img);
        }
      }
      var discordLinks = document.querySelectorAll('a[href*="discord" i]');
      for (var d = 0; d < discordLinks.length; d++) {
        discordLinks[d].setAttribute('href', INSTA_URL);
        discordLinks[d].setAttribute('title', '@denilson_13sp');
      }
    } catch (e) {}
  }

  // 7. Sincroniza título e estado de reprodução real com a casca DENFLIX
  function notifyPageReady() {
    applyDenflixBranding();
    postParent({
      type: 'denflix:pageInfo',
      url: ORIGINAL_URL,
      title: document.title || 'DENFLIX'
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', notifyPageReady);
  } else {
    notifyPageReady();
  }
  window.addEventListener('load', notifyPageReady);

  if (!META.embed && typeof MutationObserver !== 'undefined') {
    var obs = new MutationObserver(function() {
      applyDenflixBranding();
    });
    obs.observe(document.documentElement || document.body, { childList: true, subtree: true });
  }
})();
</script>`;
}

function rewriteHtmlForDenflixFrame(
  html: string,
  targetUrl: URL,
  opts: {
    adblock: boolean;
    redirect: boolean;
    mobile: boolean;
    pip: boolean;
    embed: boolean;
  }
): string {
  const origin = targetUrl.origin;
  const originalUrl = targetUrl.toString();

  let out = html;

  // Remove meta CSP & broken manifest references
  out = out.replace(/<meta[^>]*http-equiv=["']content-security-policy["'][^>]*>/gi, '');
  out = out.replace(/<link[^>]*rel=["']manifest["'][^>]*>/gi, '');

  // Remove known ad scripts upfront when adblock is enabled
  if (opts.adblock) {
    out = out.replace(
      /<script\b[^>]*\bsrc=["']([^"']+)["'][^>]*>\s*<\/script>/gi,
      (full, srcVal: string) => (AD_SCRIPT_DOMAIN_REGEX.test(srcVal) ? '' : full)
    );
    out = out.replace(
      /<script\b[^>]*>([\s\S]*?)<\/script>/gi,
      (full, body: string) =>
        /(llvpn\.com|_wauwqe|waust\.at|fannerascared|srv224|servetraff|doo-adu)/i.test(body) ? '' : full
    );
  }

  // Rewrite relative asset/src URLs on media, stylesheet, script, and data-bg attributes
  out = out.replace(
    /(<(?:link|img|source|script|video|audio|meta)\b[^>]*?\b(?:href|src|poster|data-bg|data-src)=["'])([^"']+)(["'])/gi,
    (_m, prefix: string, val: string, quote: string) =>
      `${prefix}${resolveToOriginUrl(val, origin, originalUrl)}${quote}`
  );

  // Also rewrite data-bg on divs/sections (ex.: .filme-hero-bg data-bg="/assets/...")
  out = out.replace(
    /(\b(?:data-bg|data-src)=["'])(\/[^"']+)(["'])/gi,
    (_m, prefix: string, val: string, quote: string) => `${prefix}${origin}${val}${quote}`
  );

  const metaTag = `<meta name="denflix-proxy-origin" content="${escapeHtmlAttr(originalUrl)}" />`;
  const bridgeScript = buildInjectedBridgeScript({
    originalUrl,
    origin,
    adblock: opts.adblock,
    redirect: opts.redirect,
    mobile: opts.mobile,
    pip: opts.pip,
    embed: opts.embed,
  });

  if (/<head\b[^>]*>/i.test(out)) {
    out = out.replace(/<head\b[^>]*>/i, (match) => `${match}\n${metaTag}\n${bridgeScript}`);
  } else {
    out = `${metaTag}\n${bridgeScript}\n${out}`;
  }

  return out;
}

async function readRequestBody(req: ProxyRequest): Promise<Uint8Array | undefined> {
  const method = (req.method || 'GET').toUpperCase();
  if (method === 'GET' || method === 'HEAD') return undefined;
  if (!req[Symbol.asyncIterator]) return undefined;

  const chunks: Uint8Array[] = [];
  let totalLength = 0;
  const maxBodyBytes = 1024 * 1024; // 1MB cap

  for await (const rawChunk of req as AsyncIterable<unknown>) {
    let bytes: Uint8Array;
    if (rawChunk instanceof Uint8Array) {
      bytes = rawChunk;
    } else if (typeof rawChunk === 'string') {
      bytes = new TextEncoder().encode(rawChunk);
    } else {
      continue;
    }
    totalLength += bytes.byteLength;
    if (totalLength > maxBodyBytes) {
      throw new Error('Request body too large');
    }
    chunks.push(bytes);
  }

  if (chunks.length === 0) return undefined;
  const merged = new Uint8Array(totalLength);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return merged;
}

export async function handleCinemaProxyRequest(req: ProxyRequest, res: ProxyResponse): Promise<void> {
  const requestUrl = new URL(req.url || '/api/browse', 'http://localhost');
  const rawTarget = requestUrl.searchParams.get('url') || '';
  const mode = requestUrl.searchParams.get('mode') || 'html';
  const refParam = requestUrl.searchParams.get('ref');
  const isEmbed = requestUrl.searchParams.get('embed') === '1';

  const adblock = requestUrl.searchParams.get('adblock') !== '0';
  const redirect = requestUrl.searchParams.get('redirect') !== '0';
  const mobile = requestUrl.searchParams.get('mobile') !== '0';
  const pip = requestUrl.searchParams.get('pip') !== '0';

  if (!rawTarget) {
    res.statusCode = 400;
    res.setHeader('Content-Type', 'application/json; charset=utf-8');
    res.end(JSON.stringify({ ok: false, error: 'Parâmetro url ausente.' }));
    return;
  }

  let parsedTarget: URL;
  try {
    parsedTarget = new URL(rawTarget);
  } catch {
    res.statusCode = 400;
    res.setHeader('Content-Type', 'application/json; charset=utf-8');
    res.end(JSON.stringify({ ok: false, error: 'URL inválida.' }));
    return;
  }

  if (!isAllowedProxyTarget(parsedTarget, refParam, isEmbed || mode === 'raw')) {
    res.statusCode = 403;
    res.setHeader('Content-Type', 'application/json; charset=utf-8');
    res.end(JSON.stringify({ ok: false, error: 'Domínio não permitido pelo proxy DENFLIX.' }));
    return;
  }

  try {
    const method = (req.method || 'GET').toUpperCase();
    const bodyBytes = await readRequestBody(req);

    const upstreamHeaders = new Headers();
    upstreamHeaders.set(
      'User-Agent',
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1'
    );
    upstreamHeaders.set('Accept-Language', 'pt-BR,pt;q=0.9,en-US;q=0.8,en;q=0.7');
    upstreamHeaders.set(
      'Accept',
      mode === 'raw'
        ? '*/*'
        : 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8'
    );

    if (refParam) {
      upstreamHeaders.set('Referer', refParam);
    } else if (isEmbed) {
      upstreamHeaders.set('Referer', 'https://www.pobreflixtv.now/');
    } else {
      upstreamHeaders.set('Referer', `${parsedTarget.origin}/`);
    }

    const reqContentType = req.headers['content-type'];
    if (bodyBytes && typeof reqContentType === 'string' && reqContentType) {
      upstreamHeaders.set('Content-Type', reqContentType);
    }

    const upstreamRes = await fetch(parsedTarget.toString(), {
      method,
      headers: upstreamHeaders,
      body: bodyBytes ? new Blob([bodyBytes as Uint8Array<ArrayBuffer>]) : undefined,
      redirect: 'follow',
      signal: AbortSignal.timeout(15000),
    });

    const finalUrl = new URL(upstreamRes.url || parsedTarget.toString());
    if (!isAllowedProxyTarget(finalUrl, refParam, isEmbed || mode === 'raw')) {
      res.statusCode = 403;
      res.setHeader('Content-Type', 'application/json; charset=utf-8');
      res.end(JSON.stringify({ ok: false, error: 'Redirecionamento bloqueado pelo proxy.' }));
      return;
    }

    const contentType = upstreamRes.headers.get('content-type') || 'text/html; charset=utf-8';
    res.statusCode = upstreamRes.status;

    upstreamRes.headers.forEach((value: string, key: string) => {
      if (!STRIPPED_RESPONSE_HEADERS.has(key.toLowerCase())) {
        res.setHeader(key, value);
      }
    });
    res.setHeader('Cache-Control', 'no-store');

    if (mode !== 'raw' && contentType.toLowerCase().includes('text/html')) {
      const rawHtml = await upstreamRes.text();
      const rewrittenHtml = rewriteHtmlForDenflixFrame(rawHtml, finalUrl, {
        adblock,
        redirect,
        mobile,
        pip,
        embed: isEmbed,
      });
      res.setHeader('Content-Type', 'text/html; charset=utf-8');
      res.end(rewrittenHtml);
      return;
    }

    const buffer = new Uint8Array(await upstreamRes.arrayBuffer());
    res.setHeader('Content-Type', contentType);
    res.end(buffer);
  } catch (error) {
    res.statusCode = 502;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    const msg = error instanceof Error ? error.message : 'Falha ao conectar com o servidor de origem.';
    res.end(`<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="denflix-proxy-error" content="1"><style>body{margin:0;background:#080808;color:#fff;font-family:sans-serif;display:flex;align-items:center;justify-content:center;min-height:100vh;padding:24px;text-align:center;}a{display:inline-block;margin-top:14px;padding:12px 20px;background:#E50914;color:#fff;text-decoration:none;border-radius:12px;font-weight:700;}</style></head><body><div><h2>Não foi possível carregar via proxy</h2><p style="color:#B3B3B3;font-size:13px;">${escapeHtmlAttr(msg)}</p><a href="${escapeHtmlAttr(parsedTarget.toString())}" target="_blank" rel="noopener noreferrer">Abrir site original</a></div></body></html>`);
  }
}
