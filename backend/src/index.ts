// YükBul backend entry point.
// WhatsApp DM → Regex filter → Gemini parse → Supabase insert.

import 'dotenv/config';
import { initSupabase, cleanExpiredLoads } from './db.js';
import { startWhatsApp } from './wa.js';

function requireEnv(key: string): string {
  const v = process.env[key];
  if (!v) {
    console.error(`[ENV] ${key} tanımlı değil — .env dosyasını kontrol et`);
    process.exit(1);
  }
  return v;
}

async function main(): Promise<void> {
  const supabaseUrl = requireEnv('SUPABASE_URL');
  const supabaseKey = requireEnv('SUPABASE_SERVICE_KEY');
  const geminiKey = requireEnv('GEMINI_API_KEY');
  // Opsiyonel ikinci key — varsa round-robin ile kullanılır, quota ikiye katlanır.
  const geminiKey2 = process.env.GEMINI_API_KEY_2;
  const geminiKeys = geminiKey2 ? [geminiKey, geminiKey2] : [geminiKey];
  const authDir = process.env.WA_AUTH_DIR ?? './auth';

  initSupabase(supabaseUrl, supabaseKey);
  console.log('[INIT] Supabase bağlandı');
  console.log(`[INIT] Gemini key sayısı: ${geminiKeys.length}`);

  // Süresi geçmiş ilanları temizle ve periyodik olarak çalıştır
  cleanExpiredLoads().catch(() => {});
  setInterval(() => {
    cleanExpiredLoads().catch(() => {});
  }, 30 * 60 * 1000);

  await startWhatsApp({ authDir, geminiKeys });
  console.log('[INIT] WhatsApp başlatıldı — QR için konsolu izle');
}

main().catch((e) => {
  console.error('[FATAL]', e);
  process.exit(1);
});
