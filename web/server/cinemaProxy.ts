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
  /(betano|bet365|1xbet|blaze\.com|pixbet|estrelabet|brazino|adsterra|exoclick|popads|propellerads|doubleclick|googlesyndication|highperformanceformat|topcreativeformat)/i;

/**
 * Cinema Proxy Handler:
 * Proxies external streaming and catalog pages to allow embedding inside the DENFLIX web app.
 * Strips frame-busting & X-Frame-Options headers, neutralizes intrusive pop-ups,
 * rewrites links & internal AJAX player calls (e.g. DooPlay canal switching), and injects
 * the DENFLIX responsive dark cinema styling and postMessage communication bridge.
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
  const pip = params.get('pip') !== '0';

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

  // Read request payload for POST/PUT if present (e.g. AJAX requests)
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

  // If asset or non-HTML resource, pass directly through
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

  let html = await response.text();

  // 1. Strip anti-embedding / frame-busting scripts and meta CSP/X-Frame-Options
  html = html.replace(
    /<meta[^>]+http-equiv\s*=\s*["']?(?:content-security-policy|x-frame-options)["']?[^>]*>/gi,
    ''
  );
  html = html.replace(
    /\b(window\.)?top\.location(\.href)?\s*=/g,
    '/* blocked framebuster */ window.__dummy_loc ='
  );
  html = html.replace(
    /\b(window\.)?parent\.location(\.href)?\s*=/g,
    '/* blocked framebuster */ window.__dummy_loc ='
  );

  // 2. Build Injected Stylesheet (AdBlock + Cinema Dark Theme + Responsive Players & Channels)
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
        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif !important;
      }
      *, *::before, *::after {
        box-sizing: border-box !important;
      }
      /* Channel & Player Selector Tabs (DooPlay, etc.) */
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
        color: #CCCCCC !important;
        border: 1px solid #2A2A2A !important;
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
        color: #FFFFFF !important;
        border-color: #E50914 !important;
        box-shadow: 0 2px 10px rgba(229, 9, 20, 0.4) !important;
      }
      /* Responsive video player containers */
      .player, .video-player, .embed-responsive, [class*="player-box"], [id*="player"],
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
    `
    : '';

  // 3. Build Injected JavaScript Bridge
  const bridgeScript = `
    <script>
      (function() {
        window.__DENFLIX_PROXIED__ = true;

        // Notifica informações da página ao DENFLIX
        function sendPageInfo() {
          var t = document.title || '';
          if (t && window.parent && window.parent !== window) {
            window.parent.postMessage({ type: 'denflix:pageInfo', title: t }, '*');
          }
        }
        if (document.readyState === 'loading') {
          document.addEventListener('DOMContentLoaded', sendPageInfo);
        } else {
          sendPageInfo();
        }

        // Neutraliza pop-ups e pop-unders automáticos
        try {
          window.open = function() {
            if (window.parent && window.parent !== window) {
              window.parent.postMessage({ type: 'denflix:blockedPopup' }, '*');
            }
            return null;
          };
        } catch (e) {}

        // Intercepta cliques em links do catálogo para navegação integrada
        document.addEventListener('click', function(e) {
          var target = e.target;
          while (target && target.tagName !== 'A') {
            target = target.parentElement;
          }
          if (!target || !target.href) return;

          var href = target.getAttribute('href');
          if (!href || href.startsWith('#') || href.startsWith('javascript:')) return;

          try {
            var resolved = new URL(href, document.baseURI || window.location.href);
            var currentHost = new URL(document.baseURI || window.location.href).hostname;

            var lowerUrl = resolved.href.toLowerCase();
            if (/(betano|bet365|1xbet|blaze\\.com|pixbet|estrelabet|brazino|adsterra|exoclick|popads)/i.test(lowerUrl)) {
              e.preventDefault();
              e.stopPropagation();
              if (window.parent && window.parent !== window) {
                window.parent.postMessage({ type: 'denflix:blockedPopup' }, '*');
              }
              return;
            }

            var isInternal = resolved.hostname === currentHost ||
              resolved.hostname.endsWith('.' + currentHost) ||
              currentHost.endsWith('.' + resolved.hostname);

            if (isInternal) {
              e.preventDefault();
              e.stopPropagation();
              if (window.parent && window.parent !== window) {
                window.parent.postMessage({
                  type: 'denflix:navigate',
                  url: resolved.href,
                  title: target.textContent || target.title || document.title
                }, '*');
              } else {
                window.location.href = '/api/browse?url=' + encodeURIComponent(resolved.href);
              }
            }
          } catch (err) {}
        }, true);

        // Intercepta fetch e XMLHttpRequest para requisições de canais e players (ex: admin-ajax.php do DooPlay)
        try {
          var origFetch = window.fetch;
          window.fetch = function(input, init) {
            if (typeof input === 'string') {
              try {
                var resolved = new URL(input, document.baseURI);
                var baseHost = new URL(document.baseURI).hostname;
                if (resolved.hostname === baseHost || resolved.hostname.includes('pobreflix')) {
                  var proxied = '/api/browse?url=' + encodeURIComponent(resolved.href);
                  return origFetch.call(this, proxied, init);
                }
              } catch (e) {}
            }
            return origFetch.apply(this, arguments);
          };

          var origXhrOpen = XMLHttpRequest.prototype.open;
          XMLHttpRequest.prototype.open = function(method, url, async, user, password) {
            try {
              var resolved = new URL(url, document.baseURI);
              var baseHost = new URL(document.baseURI).hostname;
              if (resolved.hostname === baseHost || resolved.hostname.includes('pobreflix')) {
                arguments[1] = '/api/browse?url=' + encodeURIComponent(resolved.href);
              }
            } catch (e) {}
            return origXhrOpen.apply(this, arguments);
          };
        } catch (e) {}

        // Garante que iframes de players tenham permissões de reprodução em tela cheia e PiP
        function setupPlayerIframes() {
          var iframes = document.querySelectorAll('iframe');
          for (var i = 0; i < iframes.length; i++) {
            var ifr = iframes[i];
            if (!ifr.getAttribute('allow')) {
              ifr.setAttribute('allow', 'autoplay; fullscreen; picture-in-picture; encrypted-media');
            }
            if (!ifr.hasAttribute('allowfullscreen')) {
              ifr.setAttribute('allowfullscreen', 'true');
            }
          }
        }
        setInterval(setupPlayerIframes, 1500);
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
    ${bridgeScript}
  `;

  // Inject into <head> or at beginning of HTML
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
