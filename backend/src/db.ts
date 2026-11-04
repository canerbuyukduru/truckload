import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { LoadInsert } from './types.js';
import path from 'node:path';
import { mkdir, appendFile } from 'node:fs/promises';

let client: SupabaseClient | null = null;

export function initSupabase(url: string, serviceKey: string): SupabaseClient {
  client = createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return client;
}

export function supabase(): SupabaseClient {
  if (!client) throw new Error('Supabase başlatılmadı — initSupabase() çağır');
  return client;
}

export async function insertLoad(row: LoadInsert): Promise<string | null> {
  // 1. Yerel dosya yedeği — Supabase kapalı/uykuda olsa bile ilan asla kaybolmaz
  try {
    const dir = path.resolve('./logs');
    await mkdir(dir, { recursive: true });
    await appendFile(
      path.join(dir, 'captured_loads.jsonl'),
      JSON.stringify({ ts: new Date().toISOString(), ...row }) + '\n',
      'utf8',
    );
  } catch (err) {
    console.warn('[LOCAL_BACKUP] Yerel log yazılamadı:', err);
  }

  // 2. Supabase insert
  try {
    const { data, error } = await supabase()
      .from('loads')
      .insert(row)
      .select('id')
      .single();

    if (error) {
      // Unique constraint (gerçek duplicate: aynı msgId#index) → sessiz geç
      if (error.code === '23505') return null;
      console.warn(`[SUPABASE_WARN] Veritabanı hatası: ${error.message} (kod: ${error.code})`);
      return `local_${Date.now()}`;
    }
    return data?.id ?? null;
  } catch (e: any) {
    console.warn(`[SUPABASE_OFFLINE] Supabase'e bağlanılamadı (${e.message}). İlan yerel 'logs/captured_loads.jsonl' dosyasına yazıldı.`);
    return `local_${Date.now()}`;
  }
}

export async function cleanExpiredLoads(): Promise<number> {
  try {
    const nowIso = new Date().toISOString();
    const { data, error } = await supabase()
      .from('loads')
      .update({ is_active: false })
      .lt('expires_at', nowIso)
      .eq('is_active', true)
      .select('id');

    if (error) {
      console.warn('[CLEANUP_WARN] Süresi dolmuş ilanlar güncellenemedi:', error.message);
      return 0;
    }
    const count = data?.length ?? 0;
    if (count > 0) {
      console.log(`[CLEANUP] Süresi dolan ${count} adet eski ilan otomatik arşivlendi.`);
    }
    return count;
  } catch (err: any) {
    console.warn('[CLEANUP_ERR]', err.message);
    return 0;
  }
}
