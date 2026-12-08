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

function escapeHtml(str: string): string {
  return str
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function concatUint8Arrays(arrays: Uint8Array[]): Uint8Array {
  const totalLength = arrays.reduce((acc, curr) => acc + curr.length, 0);
  const result = new Uint8Array(totalLength);
  let offset = 0;
  for (const arr of arrays) {
    result.set(arr, offset);
    offset += arr.length;
  }
  return result;
}

const AD_DOMAINS_REGEX =
  /(betano|bet365|1xbet|blaze\.com|pixbet|estrelabet|brazino|adsterra|exoclick|popads|propellerads|doubleclick|googlesyndication|highperformanceformat|topcreativeformat|pixelmeshweb|pixelmesh|click\?pid=|offer_id=)/i;

const INSTAGRAM_URL = 'https://www.instagram.com/denilson_13sp/';
const TAGLINE_NEW =
  'O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão';

/**
 * Server-side string transformation to replace Pobreflix/PobrePlay/DNS Filme branding
 * with DENFLIX across HTML content before it reaches the client.
 */
function sanitizeServerHtml(html: string): string {
  let result = html;

  // 1. Strip anti-embedding / frame-busting scripts and meta CSP/X-Frame-Options
  result = result.replace(
    /<meta[^>]+http-equiv\s*=\s*["']?(?:content-security-policy|x-frame-options)["']?[^>]*>/gi,
    ''
  );
  result = result.replace(
    /\b(window\.)?top\.location(\.href)?\s*=/g,
    '/* blocked framebuster */ window.__dummy_loc ='
  );
  result = result.replace(
    /\b(window\.)?parent\.location(\.href)?\s*=/g,
    '/* blocked framebuster */ window.__dummy_loc ='
  );

  // 2. Replace title occurrences
  result = result.replace(/<title>([\s\S]*?)<\/title>/gi, (_match, titleContent: string) => {
    let sanitizedTitle = titleContent
      .replace(/pobreflix(\s*tv)?(\.(now|com|tv|biz))?/gi, 'DENFLIX')
      .replace(/pobre\s*play/gi, 'DENFLIX')
      .replace(/dns\s*filme/gi, 'DENFLIX')
      .replace(
        /assistir\s+filmes\s+online\s+e\s+s[ée]ries\s+gr[aá]tis(\s+em)?\s+hd/gi,
        TAGLINE_NEW
      );
    return `<title>${sanitizedTitle}</title>`;
  });

  // 3. Replace text & logo representations in header / navbar
  result = result.replace(
    /<(div|h1|h2)[^>]*class=["'][^"']*\blogo\b[^"']*["'][^>]*>([\s\S]*?)<\/\1>/gi,
    () => {
      return `<div class="logo"><a href="https://www.pobreflixtv.now/" style="display:inline-flex;align-items:center;gap:8px;text-decoration:none;"><img src="/assets/denflix-logo.png" style="width:34px;height:34px;border-radius:8px;object-fit:cover;border:1.2px solid rgba(229,9,20,0.6);" alt="DENFLIX"><span style="font-family:'Outfit',-apple-system,sans-serif;font-weight:800;font-size:22px;letter-spacing:1px;color:#E50914;">DENFLIX</span></a></div>`;
    }
  );

  // 4. Replace explicit mentions in text and attributes
  result = result
    .replace(/pobreflix(\s*tv)?(\.(now|com|tv|biz))?/gi, 'DENFLIX')
    .replace(/pobre\s*play/gi, 'DENFLIX')
    .replace(/dns\s*filme/gi, 'DENFLIX')
    .replace(
      /assistir\s+filmes\s+online\s+e\s+s[ée]ries\s+gr[aá]tis(\s+em)?\s+hd/gi,
      TAGLINE_NEW
    )
    .replace(
      /(https?:\/\/)?(www\.)?(discord\.gg|discord\.com\/invite)\/[^\s<"']+/gi,
      INSTAGRAM_URL
    )
    .replace(/entre\s+no\s+nosso\s+discord/gi, 'Siga no Instagram @denilson_13sp')
    .replace(/\bdiscord\b/gi, '@denilson_13sp');

  return result;
}

/**
 * Cinema Proxy Handler:
 * Proxies streaming & catalog pages to allow embedding inside the DENFLIX web app.
 * Strips frame-busting & X-Frame-Options headers, neutralizes intrusive pop-ups,
 * rewrites links & internal AJAX player calls (e.g. DooPlay canal switching), and injects
 * the DENFLIX responsive dark cinema styling, branding replacement, clickjack cleaner, watch time tracking, and postMessage communication bridge.
 */
export async function handleCinemaProxyRequest(
  req: ProxyRequest,
  res: ProxyResponse
): Promise<void> {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    res.statusCode = 204;
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS, HEAD');
    res.setHeader('Access-Control-Allow-Headers', '*');
    res.end();
    return;
  }

  const rawReqUrl = req.url || '';
  const queryIndex = rawReqUrl.indexOf('?');
  const queryString = queryIndex !== -1 ? rawReqUrl.slice(queryIndex + 1) : '';
  const params = new URLSearchParams(queryString);

  const targetParam = params.get('url');
  const adBlock = params.get('adblock') !== '0';
  const strictRedirect = params.get('redirect') !== '0';
  const mobile = params.get('mobile') !== '0';

  if (!targetParam) {
    res.statusCode = 400;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.end(
      `<!DOCTYPE html><html><head><meta name="denflix-proxy-error" content="missing_url"></head><body style="background:#080808;color:#FFFFFF;font-family:sans-serif;padding:32px;text-align:center;"><h3 style="color:#FF3B45;">URL não informada ao proxy DENFLIX</h3></body></html>`
    );
    return;
  }

  let targetUrl = targetParam.trim();
  if (!/^https?:\/\//i.test(targetUrl)) {
    targetUrl = `https://${targetUrl}`;
  }

  let targetParsed: URL;
  try {
    targetParsed = new URL(targetUrl);
  } catch {
    res.statusCode = 400;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.end(
      `<!DOCTYPE html><html><head><meta name="denflix-proxy-error" content="invalid_url"></head><body style="background:#080808;color:#FFFFFF;font-family:sans-serif;padding:32px;text-align:center;"><h3 style="color:#FF3B45;">URL inválida informada ao proxy DENFLIX</h3></body></html>`
    );
    return;
  }

  if (targetParsed.protocol !== 'http:' && targetParsed.protocol !== 'https:') {
    res.statusCode = 400;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.end(
      `<!DOCTYPE html><html><head><meta name="denflix-proxy-error" content="invalid_protocol"></head><body style="background:#080808;color:#FFFFFF;font-family:sans-serif;padding:32px;text-align:center;"><h3 style="color:#FF3B45;">Protocolo não suportado</h3></body></html>`
    );
    return;
  }

  // Read request payload for POST/PUT if present (e.g. AJAX requests for player servers)
  let requestBody: Uint8Array | undefined;
  if (req.method === 'POST' || req.method === 'PUT' || req.method === 'PATCH') {
    const chunks: Uint8Array[] = [];
    if (req[Symbol.asyncIterator]) {
      try {
        for await (const chunk of req as AsyncIterable<Uint8Array | string>) {
          if (typeof chunk === 'string') {
            chunks.push(new TextEncoder().encode(chunk));
          } else if (chunk instanceof Uint8Array) {
            chunks.push(chunk);
          }
        }
      } catch {
        // ignore read error
      }
    }
    if (chunks.length > 0) {
      requestBody = concatUint8Arrays(chunks);
    }
  }

  const fetchHeaders: Record<string, string> = {
    Accept:
      'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'pt-BR,pt;q=0.9,en-US;q=0.8,en;q=0.7',
    'User-Agent': mobile
      ? 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'
      : 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    Referer: `${targetParsed.protocol}//${targetParsed.host}/`,
    Origin: `${targetParsed.protocol}//${targetParsed.host}`,
  };

  const incomingContentType = req.headers['content-type'];
  if (incomingContentType) {
    fetchHeaders['Content-Type'] = Array.isArray(incomingContentType)
      ? incomingContentType[0]
      : incomingContentType;
  }

  let response: Response;
  try {
    const controller = new AbortController();
    const timeoutTimer = setTimeout(() => controller.abort(), 18000);
    response = await fetch(targetParsed.toString(), {
      method: req.method || 'GET',
      headers: fetchHeaders,
      body: requestBody,
      redirect: 'follow',
      signal: controller.signal,
    });
    clearTimeout(timeoutTimer);
  } catch (err: unknown) {
    const errMsg = err instanceof Error ? err.message : String(err);
    res.statusCode = 502;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.end(
      `<!DOCTYPE html><html><head><meta name="denflix-proxy-error" content="fetch_failed"></head><body style="background:#080808;color:#FFFFFF;font-family:sans-serif;padding:32px;text-align:center;"><div style="max-width:440px;margin:40px auto;background:#141414;border:1px solid #222;border-radius:14px;padding:24px;"><h3 style="color:#FF3B45;margin-top:0;">Falha de Conexão com o Cinema</h3><p style="color:#aaa;font-size:13px;">Não foi possível acessar ${escapeHtml(targetParsed.hostname)} (${escapeHtml(errMsg)}).</p><a href="${escapeHtml(targetUrl)}" target="_blank" rel="noopener noreferrer" style="display:inline-block;margin-top:12px;background:#E50914;color:#FFFFFF;padding:10px 18px;border-radius:8px;text-decoration:none;font-weight:bold;font-size:13px;">Abrir link direto</a></div></body></html>`
    );
    return;
  }

  const finalUrl = response.url || targetUrl;
  const contentType = response.headers.get('content-type') || '';
  const isHtml =
    contentType.toLowerCase().includes('text/html') ||
    contentType.toLowerCase().includes('application/xhtml+xml');

  // If asset or non-HTML resource, stream directly
  if (!isHtml) {
    res.statusCode = response.status;
    res.setHeader('Content-Type', contentType || 'application/octet-stream');
    res.setHeader('Access-Control-Allow-Origin', '*');
    const arrayBuffer = await response.arrayBuffer();
    res.end(new Uint8Array(arrayBuffer));
    return;
  }

  // Check strict redirect against known gambling/popunder ad networks
  if (strictRedirect) {
    try {
      const finalHost = new URL(finalUrl).hostname.toLowerCase();
      if (AD_DOMAINS_REGEX.test(finalHost)) {
        res.statusCode = 200;
        res.setHeader('Content-Type', 'text/html; charset=utf-8');
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.end(
          `<!DOCTYPE html><html><head><meta name="denflix-proxy-blocked" content="redirect"></head><body style="background:#080808;color:#FFFFFF;font-family:sans-serif;padding:32px;text-align:center;"><div style="max-width:440px;margin:40px auto;background:#141414;border:1px solid #333;border-radius:14px;padding:24px;"><h3 style="color:#FFB800;margin-top:0;">Pop-up ou Redirecionamento Neutralizado</h3><p style="color:#bbb;font-size:13px;">O Escudo DENFLIX bloqueou um redirecionamento publicitário automático (${escapeHtml(finalHost)}).</p><button onclick="window.history.back()" style="background:#E50914;color:#FFFFFF;border:none;padding:10px 20px;border-radius:8px;font-weight:bold;cursor:pointer;">Voltar</button></div></body></html>`
        );
        return;
      }
    } catch {
      // ignore
    }
  }

  let rawHtml = await response.text();
  let html = sanitizeServerHtml(rawHtml);

  // Build Ad Removal CSS
  const adBlockCss = adBlock
    ? `
      ins.adsbygoogle, .adsbygoogle, [id^="google_ads"], [id^="div-gpt-ad"],
      [class*="ad-banner"], [class*="ad_banner"], [id*="ad-banner"], [id*="ad_banner"],
      [class*="banner-ad"], [class*="banner_ad"], [class*="adsbox"],
      [class*="ad-container"], [class*="ad_container"], [id*="ad-container"],
      [class*="popunder"], [id*="popunder"], [class*="popup-ad"], [id*="popup-ad"],
      [class*="floating-ad"], [class*="sticky-ad"], [data-ad-slot], [data-google-query-id],
      iframe[src*="doubleclick"], iframe[src*="googlesyndication"], iframe[src*="adsterra"],
      iframe[src*="popads"], iframe[src*="exoclick"], iframe[src*="propeller"],
      iframe[src*="highperformanceformat"], iframe[src*="topcreativeformat"],
      a[href*="betano"], a[href*="bet365"], a[href*="1xbet"], a[href*="blaze.com"],
      a[href*="pixbet"], a[href*="estrelabet"], a[href*="brazino"] {
        display: none !important;
        visibility: hidden !important;
        height: 0 !important;
        width: 0 !important;
        opacity: 0 !important;
        pointer-events: none !important;
      }
    `
    : '';

  const mobileOptCss = mobile
    ? `
      html, body {
        background-color: #080808 !important;
        color: #FFFFFF !important;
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
      header, nav, .header, .navbar {
        background-color: #0c0c0c !important;
        border-bottom: 1px solid #1a1a1a !important;
      }
      .items h2, .starring h2, .widget_related h2, #archive-content h2, .content-k h2, header h2, .top-imdb-list h3 {
        font-size: 16px !important;
        font-weight: 700 !important;
        color: #FFFFFF !important;
        letter-spacing: -0.2px !important;
        margin: 20px 4px 8px !important;
        display: flex !important;
        align-items: center !important;
        gap: 8px !important;
      }
      .items h2::before, .starring h2::before, .widget_related h2::before, #archive-content h2::before, header h2::before, .top-imdb-list h3::before {
        content: "" !important;
        display: inline-block !important;
        width: 3.5px !important;
        height: 16px !important;
        background-color: #E50914 !important;
        border-radius: 2px !important;
      }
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
      .home article.item, .items.featured article.item {
        flex: 0 0 120px !important;
        max-width: 125px !important;
        scroll-snap-align: start !important;
        background-color: #141414 !important;
        border-radius: 10px !important;
        overflow: hidden !important;
        border: 1px solid #1f1f1f !important;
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
        color: #FFFFFF !important;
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
      #slider, .slider, .featured, .items_hero {
        position: relative !important;
        border-radius: 14px !important;
        overflow: hidden !important;
        margin: 8px 0 16px !important;
        box-shadow: 0 8px 24px rgba(0, 0, 0, 0.8) !important;
        border: 1px solid #1f1f1f !important;
        background: #101010 !important;
      }
      #playeroptions, .dooplay_player_option {
        display: flex !important;
        flex-wrap: nowrap !important;
        overflow-x: auto !important;
        gap: 8px !important;
        padding: 10px 0 !important;
        scrollbar-width: none !important;
      }
      #playeroptions li, .dooplay_player_option li {
        background: #181818 !important;
        color: #CCCCCC !important;
        border: 1px solid #2A2A2A !important;
        border-radius: 20px !important;
        padding: 8px 14px !important;
        font-size: 12px !important;
        font-weight: 600 !important;
        white-space: nowrap !important;
        cursor: pointer !important;
        display: inline-flex !important;
        align-items: center !important;
        gap: 6px !important;
        pointer-events: auto !important;
      }
      #playeroptions li.active, .dooplay_player_option li.active {
        background: #E50914 !important;
        color: #FFFFFF !important;
        border-color: #E50914 !important;
      }
      .player, .video-player, .embed-responsive, [class*="player-box"], [id*="player"],
      .playex, .playbox, #playcontainer, .source-box, .pframe {
        max-width: 100% !important;
        background-color: #000000 !important;
        position: relative !important;
        border-radius: 10px !important;
        overflow: hidden !important;
        pointer-events: auto !important;
      }
      .playex iframe, .playbox iframe, #playcontainer iframe, .source-box iframe, .pframe iframe,
      iframe[src*="embed"], iframe[src*="player"], iframe[src*="video"], iframe[src*="warez"],
      iframe[src*="supervideo"], iframe[src*="stream"], iframe[src*="filemoon"], iframe[src*="plenoflu"] {
        max-width: 100% !important;
        width: 100% !important;
        aspect-ratio: 16 / 9;
        min-height: 220px;
        border: none !important;
        border-radius: 8px !important;
        pointer-events: auto !important;
        display: block !important;
      }
    `
    : '';

  // Comprehensive client script handling ad blocking, clickjack removal, playback tracking, server changes, and branding
  const injectionScript = `
    <script>
      (function() {
        if (window.__DENFLIX_PROXIED_ACTIVE__) return;
        window.__DENFLIX_PROXIED_ACTIVE__ = true;

        var isEmbedPlayer = /(embedder|warezcdn|plenoflu|playerflix|filemoon|supervideo)/i.test(window.location.href);

        // 1. Neutralize popups and popunders
        try {
          window.open = function() {
            if (window.parent && window.parent !== window) {
              window.parent.postMessage({ type: 'denflix:blockedPopup' }, '*');
            }
            return null;
          };
        } catch (e) {}

        // Intercept ad links and redirects
        document.addEventListener('click', function(e) {
          var target = e.target.closest('a');
          if (target && target.href) {
            var href = target.href.toLowerCase();
            if (/pixelmeshweb|pixelmesh|click\?pid=|offer_id=|adsterra|exoclick|popads|propeller|betano|bet365|1xbet|blaze|pixbet/.test(href)) {
              e.preventDefault();
              e.stopPropagation();
              if (window.parent && window.parent !== window) {
                window.parent.postMessage({ type: 'denflix:blockedPopup' }, '*');
              }
              return false;
            }
          }
        }, true);

        // 2. Remove clickjack transparent overlays & popunder ad elements
        function cleanSuspiciousNodes() {
          try {
            var candidates = document.querySelectorAll('div, section, aside, a, iframe');
            for (var i = 0; i < candidates.length; i++) {
              var el = candidates[i];
              if (!el || el.tagName === 'VIDEO') continue;
              if (el.querySelector && el.querySelector('video')) continue;
              var cls = (el.className && typeof el.className === 'string') ? el.className.toLowerCase() : '';
              var id = (el.id && typeof el.id === 'string') ? el.id.toLowerCase() : '';
              var looksLikePlayer = cls.includes('player') || cls.includes('video') || id.includes('player') || id.includes('video');
              if (!looksLikePlayer) {
                if (/(^|[-_\\s])(ads?|banner|popunder|popup-ad|sponsor|propaganda|anuncio)([-_\\s]|$)/.test(cls) ||
                    /(^|[-_\\s])(ads?|banner|popunder|popup-ad|sponsor|propaganda|anuncio)([-_\\s]|$)/.test(id)) {
                  el.style.setProperty('display', 'none', 'important');
                  continue;
                }
              }
            }
          } catch (e) {}
        }
        setInterval(cleanSuspiciousNodes, 1200);

        // 3. Real HTML5 Video Playback & Watch Time Tracking
        var adSrcPattern = /(imasdk\\.googleapis\\.com|servetraff\\.com|doubleclick\\.net|googlesyndication\\.com|exoclick|popads|adsterra|propeller|\\/vast|\\/vmap|\\/preroll|\\/midroll)/i;
        var bufferingFlag = false;
        var lastSampleSentAt = 0;

        function isAdVideo(video) {
          if (!video) return false;
          try {
            var src = (video.currentSrc || video.getAttribute('src') || video.src || '').toLowerCase();
            if (src && adSrcPattern.test(src)) return true;
            if (video.closest && video.closest('.ima-ad-container, .vjs-ad-playing, .jw-flag-ads, .fluid_ad_playing')) return true;
          } catch (e) {}
          return false;
        }

        function findActiveVideo(doc) {
          var targetDoc = doc || document;
          var videos = targetDoc.querySelectorAll('video');
          for (var i = 0; i < videos.length; i++) {
            var v = videos[i];
            if (!isAdVideo(v) && !v.paused && !v.ended && v.readyState >= 2) return v;
          }
          for (var j = 0; j < videos.length; j++) {
            if (!isAdVideo(videos[j])) return videos[j];
          }
          return null;
        }

        function emitSample(video, force) {
          if (!video || !window.parent) return;
          var now = Date.now();
          if (!force && now - lastSampleSentAt < 900) return;
          lastSampleSentAt = now;

          var isAd = isAdVideo(video);
          var isPlaying = !isAd && !video.paused && !video.ended && !video.seeking && video.readyState >= 3 && !bufferingFlag;
          var isBuffering = !isAd && !video.paused && !video.ended && (bufferingFlag || video.seeking || video.readyState < 3);
          var pos = Number.isFinite(video.currentTime) ? video.currentTime : 0;
          var dur = (Number.isFinite(video.duration) && video.duration > 0) ? video.duration : 0;

          try {
            window.parent.postMessage({
              type: 'denflix:playbackSample',
              isPlaying: Boolean(isPlaying),
              isBuffering: Boolean(isBuffering),
              isAd: Boolean(isAd),
              currentTimeSeconds: Number(pos),
              durationSeconds: Number(dur),
              pageUrl: window.location.href || '',
              pageTitle: document.title || ''
            }, '*');
          } catch (e) {}
        }

        function bindVideo(video) {
          if (!video || (video.dataset && video.dataset.dnsTrackBound === '1')) return;
          if (video.dataset) video.dataset.dnsTrackBound = '1';

          ['playing', 'play', 'pause', 'canplay'].forEach(function(ev) {
            video.addEventListener(ev, function() {
              bufferingFlag = false;
              emitSample(video, true);
            });
          });
          ['waiting', 'stalled', 'seeking'].forEach(function(ev) {
            video.addEventListener(ev, function() {
              bufferingFlag = true;
              emitSample(video, true);
            });
          });
          video.addEventListener('timeupdate', function() {
            if (!video.paused && !video.ended && video.readyState >= 3) bufferingFlag = false;
            emitSample(video, false);
          });
          video.addEventListener('ended', function() {
            bufferingFlag = false;
            try {
              var pos = Number.isFinite(video.currentTime) ? video.currentTime : 0;
              var dur = (Number.isFinite(video.duration) && video.duration > 0) ? video.duration : 0;
              window.parent.postMessage({
                type: 'denflix:playbackEnded',
                currentTimeSeconds: Number(pos),
                durationSeconds: Number(dur)
              }, '*');
            } catch (e) {}
          });
        }

        function inspectPlayers() {
          try {
            var videos = document.querySelectorAll('video');
            for (var i = 0; i < videos.length; i++) {
              bindVideo(videos[i]);
            }

            // Check iframes for embedded players
            var iframes = document.querySelectorAll('#player-iframe, .playex iframe, .playbox iframe, #playcontainer iframe, .pframe iframe, iframe[src*="plenoflu"], iframe[src*="embed"], iframe[src*="player"], iframe[src*="warez"]');
            for (var j = 0; j < iframes.length; j++) {
              try {
                var innerDoc = iframes[j].contentDocument || (iframes[j].contentWindow && iframes[j].contentWindow.document);
                if (innerDoc) {
                  var innerVideos = innerDoc.querySelectorAll('video');
                  for (var k = 0; k < innerVideos.length; k++) {
                    bindVideo(innerVideos[k]);
                  }
                }
              } catch (secErr) {}
            }
          } catch (e) {}
        }

        // Server / channel selection clicks (Canal 1, Canal 2, etc.)
        document.addEventListener('click', function(ev) {
          try {
            var target = ev.target;
            var btn = target && target.closest ? target.closest('.btn-canal, #playeroptions li, .dooplay_player_option li, [data-server], [class*="canal"]') : null;
            if (btn && window.parent) {
              var label = (btn.innerText || btn.textContent || '').replace(/\\s+/g, ' ').trim();
              if (label && label.length <= 40) {
                window.parent.postMessage({ type: 'denflix:serverChanged', serverLabel: label }, '*');
              }
            }
          } catch (e) {}
        }, true);

        setInterval(function() {
          var active = findActiveVideo(document);
          if (active && !active.paused && !active.ended) {
            emitSample(active, false);
          }
        }, 1000);

        function flushNow() {
          var active = findActiveVideo(document);
          if (active) emitSample(active, true);
          try {
            window.parent.postMessage({ type: 'denflix:flushPlayback' }, '*');
          } catch (e) {}
        }
        window.addEventListener('pagehide', flushNow);
        window.addEventListener('beforeunload', flushNow);

        inspectPlayers();
        if (typeof MutationObserver !== 'undefined') {
          var obs = new MutationObserver(function() {
            inspectPlayers();
            cleanSuspiciousNodes();
          });
          obs.observe(document.documentElement || document.body, { childList: true, subtree: true, attributes: true, attributeFilter: ['src'] });
        }
      })();
    </script>
  `;

  const injectedHead = `
    <meta name="denflix-proxy-origin" content="${escapeHtml(finalUrl)}">
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes, viewport-fit=cover">
    <base href="${escapeHtml(finalUrl)}">
    <style id="denflix-proxy-styles">
      ${adBlockCss}
      ${mobileOptCss}
    </style>
    ${injectionScript}
  `;

  const headIndex = html.indexOf('<head>');
  const headUpperIndex = html.indexOf('<HEAD>');
  const targetHeadIndex = headIndex !== -1 ? headIndex : headUpperIndex;

  if (targetHeadIndex !== -1) {
    const insertPos = targetHeadIndex + 6;
    html = html.slice(0, insertPos) + injectedHead + html.slice(insertPos);
  } else {
    html = `<!DOCTYPE html><html><head>${injectedHead}</head>${html}`;
  }

  res.statusCode = response.status >= 200 && response.status < 400 ? response.status : 200;
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS, HEAD');
  res.setHeader('Access-Control-Allow-Headers', '*');
  res.setHeader('Cache-Control', 'no-cache, no-store, must-revalidate');
  res.end(html);
}

export default handleCinemaProxyRequest;
