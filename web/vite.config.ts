import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'node:path';

export default defineConfig(({ mode }) => {
  // Carrega também variáveis públicas do diretório raiz caso configuradas lá (nunca service_role)
  const rootEnv = loadEnv(mode, path.resolve(__dirname, '..'), ['VITE_', 'SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY', 'SUPABASE_ANON_KEY']);
  const webEnv = loadEnv(mode, __dirname, ['VITE_', 'SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY', 'SUPABASE_ANON_KEY']);
  const merged = { ...rootEnv, ...webEnv };

  const publicUrl = merged.VITE_SUPABASE_URL || merged.SUPABASE_URL || 'https://ldbgfxgkggcirnoaenmm.supabase.co';
  const publicKey = merged.VITE_SUPABASE_PUBLISHABLE_KEY || merged.VITE_SUPABASE_ANON_KEY || merged.SUPABASE_PUBLISHABLE_KEY || merged.SUPABASE_ANON_KEY || '';

  return {
    plugins: [react()],
    define: {
      'import.meta.env.VITE_SUPABASE_URL': JSON.stringify(publicUrl),
      'import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY': JSON.stringify(publicKey)
    },
    server: {
      host: '0.0.0.0',
      port: 5173
    }
  };
});
