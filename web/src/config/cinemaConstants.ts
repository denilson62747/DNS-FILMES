export const DENFLIX_CONSTANTS = {
  homeURL: 'https://www.pobreflixtv.now/',
  instagramURL: 'https://www.instagram.com/denilson_13sp/',
  instagramHandle: '@denilson_13sp',
  pixDonationKey: '6cd2f0df-fce3-4cc8-800d-a7d3856757cd',
  defaultTitle: 'DENFLIX',
} as const;

export const PRIMARY_SITE_DOMAINS = [
  'pobreflixtv.now',
  'pobreflix.now',
  'pobreflixtv.com',
  'pobreflix.biz',
  'pobreflix.tv',
  'pobreflix.vip',
  'pobreflix.cx',
  'pobreflix.org',
];

export function normalizeHost(host: string): string {
  const lower = host.toLowerCase();
  return lower.startsWith('www.') ? lower.slice(4) : lower;
}

export function isSiteDomain(host: string | null | undefined): boolean {
  if (!host) return false;
  const normalized = normalizeHost(host);
  return PRIMARY_SITE_DOMAINS.some(
    (domain) => normalized === domain || normalized.endsWith(`.${domain}`)
  );
}

export function isKnownSameOriginBlockedURL(urlString: string): boolean {
  try {
    const parsed = new URL(urlString);
    return isSiteDomain(parsed.hostname);
  } catch {
    return false;
  }
}

const PROXIED_EMBED_DOMAINS = [
  'plenoflu.com',
  'embedder.net',
  'playerflixapi.com',
  'warezcdn.link',
  'warezcdn.com',
];

export function shouldRouteViaCinemaProxy(urlString: string): boolean {
  try {
    const parsed = new URL(urlString);
    if (isSiteDomain(parsed.hostname)) return true;
    const norm = normalizeHost(parsed.hostname);
    return PROXIED_EMBED_DOMAINS.some((d) => norm === d || norm.endsWith(`.${d}`));
  } catch {
    return false;
  }
}

export function buildProxyBrowseURL(
  targetUrl: string,
  options: {
    adBlockEnabled: boolean;
    strictRedirectBlock: boolean;
    mobileOptimizationEnabled: boolean;
    pictureInPictureEnabled: boolean;
  }
): string {
  const params = new URLSearchParams({
    url: targetUrl,
    adblock: options.adBlockEnabled ? '1' : '0',
    redirect: options.strictRedirectBlock ? '1' : '0',
    mobile: options.mobileOptimizationEnabled ? '1' : '0',
    pip: options.pictureInPictureEnabled ? '1' : '0',
  });
  return `/api/browse?${params.toString()}`;
}

export function normalizedBookmarkKey(urlString: string): string {
  const trimmed = urlString.trim();
  try {
    const parsed = new URL(trimmed);
    parsed.hash = '';
    let pathname = parsed.pathname;
    while (pathname.length > 1 && pathname.endsWith('/')) {
      pathname = pathname.slice(0, -1);
    }
    if (pathname === '/') pathname = '';
    return `${parsed.protocol.toLowerCase()}//${parsed.host.toLowerCase()}${pathname}${parsed.search}`;
  } catch {
    return trimmed.replace(/\/+$/, '').toLowerCase();
  }
}

const NON_DETAIL_PREFIXES = new Set([
  'genero', 'generos', 'genre', 'categoria', 'categorias', 'category',
  'ano', 'anos', 'year', 'busca', 'pesquisa', 'search',
  'tag', 'tags', 'ator', 'atores', 'actor', 'elenco', 'cast',
  'diretor', 'director', 'pais', 'country',
  'lancamentos', 'populares', 'em-alta', 'em-breve', 'top-imdb', 'destaques',
  'contato', 'sobre', 'termos', 'termos-de-uso', 'privacidade',
  'politica-de-privacidade', 'dmca', 'sitemap', 'login', 'cadastro', 'conta',
  'wp-admin', 'wp-content', 'wp-json', 'feed',
]);

const CATALOG_ROOTS_ONLY = new Set([
  'filmes', 'filmes-online', 'filme',
  'series', 'series-online', 'serie',
  'animes', 'anime', 'doramas', 'dorama',
  'desenhos', 'novelas', 'assistir', 'episodio', 'episodios',
  'movie', 'movies', 'tv', 'watch',
]);

export function isDetailPageURL(urlString: string): boolean {
  try {
    const url = new URL(urlString);
    if (!isSiteDomain(url.hostname)) return false;

    for (const [key, val] of url.searchParams.entries()) {
      const lowerKey = key.toLowerCase();
      if ((lowerKey === 's' || lowerKey === 'q' || lowerKey === 'search' || lowerKey === 'busca') && val.trim().length > 0) {
        return false;
      }
    }

    const segments = url.pathname
      .split('/')
      .filter((s) => s.length > 0)
      .map((s) => s.toLowerCase());

    if (segments.length === 0) return false;
    if (segments.includes('page') || segments.includes('pagina')) return false;
    if (NON_DETAIL_PREFIXES.has(segments[0])) return false;
    if (segments.length === 1 && CATALOG_ROOTS_ONLY.has(segments[0])) return false;

    return true;
  } catch {
    return false;
  }
}

export function inferredContentKind(urlString: string): 'movie' | 'series' | 'item' {
  const lower = urlString.toLowerCase();
  if (
    lower.includes('/serie/') ||
    lower.includes('/series/') ||
    lower.includes('/episodio') ||
    lower.includes('/temporada') ||
    lower.includes('/anime/') ||
    lower.includes('/dorama/') ||
    lower.includes('/tv/')
  ) {
    return 'series';
  }
  if (
    lower.includes('/filme/') ||
    lower.includes('/filmes/') ||
    lower.includes('/assistir/') ||
    lower.includes('/movie/') ||
    lower.includes('/watch/')
  ) {
    return 'movie';
  }
  return isDetailPageURL(urlString) ? 'movie' : 'item';
}

export function cleanBookmarkTitle(rawTitle: string, urlString: string): string {
  let cleaned = rawTitle.trim();
  const patterns = [
    /\s*[-|–—]\s*(denflix|pobreflix(?:\s*tv)?|dns\s*filme).*$/i,
    /^assistir\s+/i,
    /\s+(?:online\s+)?(?:gr[aá]tis\s+)?(?:em\s+)?hd(?:\s+dublado|\s+legendado)?$/i,
    /\s+online$/i,
  ];
  for (const regex of patterns) {
    cleaned = cleaned.replace(regex, '').trim();
  }

  if (cleaned.length > 0 && cleaned.toLowerCase() !== 'denflix') {
    return cleaned;
  }

  try {
    const url = new URL(urlString);
    const segments = url.pathname.split('/').filter(Boolean);
    const lastSlug = segments[segments.length - 1] ?? '';
    const humanized = lastSlug.replace(/-/g, ' ').trim();
    if (humanized.length > 0) {
      return humanized.charAt(0).toUpperCase() + humanized.slice(1);
    }
  } catch {
    // ignore
  }

  return rawTitle.trim() || 'Título salvo';
}

export function sanitizePageTitle(raw: string): string {
  let result = raw;
  result = result.replace(/pobreflix(\s*tv)?(\.(now|com|tv|biz))?/gi, 'DENFLIX');
  result = result.replace(/pobre\s*play|dns\s*filme/gi, 'DENFLIX');
  result = result.replace(
    /assistir\s+filmes\s+online\s+e\s+s[ée]ries\s+gr[aá]tis(\s+em)?\s+hd/gi,
    'O seu cinema, onde você estiver! Filmes, séries e entretenimento na palma da sua mão'
  );
  result = result.replace(/\bdiscord\b/gi, '@denilson_13sp');
  return result;
}
