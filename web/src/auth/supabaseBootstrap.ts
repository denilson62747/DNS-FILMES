import { createClient, type SupabaseClient } from '@supabase/supabase-js';

export const DEFAULT_SUPABASE_URL = 'https://ldbgfxgkggcirnoaenmm.supabase.co';
const RUNTIME_KEY_STORAGE = 'denflix_web_supabase_publishable_key';

export interface SupabaseBootstrapState {
  client: SupabaseClient | null;
  isConfigured: boolean;
  configurationError: string | null;
  url: string;
}

function isDisallowedServiceRoleKey(key: string): boolean {
  if (key.startsWith('sb_secret_')) {
    return true;
  }
  const segments = key.split('.');
  if (segments.length !== 3) return false;

  try {
    let payload = segments[1].replace(/-/g, '+').replace(/_/g, '/');
    const remainder = payload.length % 4;
    if (remainder > 0) {
      payload += '='.repeat(4 - remainder);
    }
    const decoded = JSON.parse(atob(payload)) as { role?: string };
    return decoded.role?.toLowerCase() === 'service_role';
  } catch {
    return false;
  }
}

export function getStoredRuntimePublishableKey(): string {
  try {
    return localStorage.getItem(RUNTIME_KEY_STORAGE)?.trim() ?? '';
  } catch {
    return '';
  }
}

export function setStoredRuntimePublishableKey(key: string): { ok: boolean; error?: string } {
  const clean = key.trim();
  if (!clean) {
    try {
      localStorage.removeItem(RUNTIME_KEY_STORAGE);
    } catch {
      // ignore
    }
    return { ok: true };
  }
  if (isDisallowedServiceRoleKey(clean)) {
    return {
      ok: false,
      error: 'Chave service_role / secret detectada e bloqueada por segurança. Utilize somente a Publishable Key pública.',
    };
  }
  try {
    localStorage.setItem(RUNTIME_KEY_STORAGE, clean);
    return { ok: true };
  } catch {
    return { ok: false, error: 'Não foi possível salvar a chave no navegador.' };
  }
}

let cachedState: SupabaseBootstrapState | null = null;
let cachedSignature: string | null = null;

export function getSupabaseBootstrap(forceReload = false): SupabaseBootstrapState {
  const envUrl = (import.meta.env.VITE_SUPABASE_URL || DEFAULT_SUPABASE_URL).trim();
  const envKey = (import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || '').trim();
  const runtimeKey = getStoredRuntimePublishableKey();
  const cleanKey = envKey || runtimeKey;
  const signature = `${envUrl}::${cleanKey}`;

  if (cachedState && !forceReload && cachedSignature === signature) {
    return cachedState;
  }

  const hasPlaceholders =
    !envUrl ||
    !cleanKey ||
    envUrl.includes('REPLACE_WITH') ||
    cleanKey.includes('REPLACE_WITH');

  if (hasPlaceholders) {
    cachedSignature = signature;
    cachedState = {
      client: null,
      isConfigured: false,
      configurationError:
        'Configure VITE_SUPABASE_PUBLISHABLE_KEY no arquivo .env (ou insira sua Publishable Key pública abaixo) para ativar cadastro, login e avaliações.',
      url: envUrl || DEFAULT_SUPABASE_URL,
    };
    return cachedState;
  }

  let parsedURL: URL;
  try {
    parsedURL = new URL(envUrl);
    if (parsedURL.protocol !== 'https:' || !parsedURL.hostname) {
      throw new Error('Invalid HTTPS URL');
    }
  } catch {
    cachedSignature = signature;
    cachedState = {
      client: null,
      isConfigured: false,
      configurationError: 'SUPABASE_URL inválida. Utilize o endereço HTTPS oficial do projeto Supabase.',
      url: envUrl,
    };
    return cachedState;
  }

  if (isDisallowedServiceRoleKey(cleanKey)) {
    cachedSignature = signature;
    cachedState = {
      client: null,
      isConfigured: false,
      configurationError:
        'Chave service_role / secret detectada e bloqueada por segurança. Utilize somente a Publishable Key pública no frontend.',
      url: envUrl,
    };
    return cachedState;
  }

  // Reutiliza cliente existente caso a assinatura (URL + Key) não tenha mudado
  if (cachedState?.client && cachedSignature === signature) {
    return cachedState;
  }

  const client = createClient(parsedURL.toString().replace(/\/$/, ''), cleanKey, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  });

  cachedSignature = signature;
  cachedState = {
    client,
    isConfigured: true,
    configurationError: null,
    url: envUrl,
  };
  return cachedState;
}
