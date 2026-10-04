// Supabase client + loads tablosuna insert.

import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { LoadInsert } from './types.js';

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
  // Dedup yok — wa_message_id (msgId#index) unique constraint gerçek double-delivery'yi engeller.
  // Rota-bazlı dedup kaldırıldı: aynı firma aynı güzergaha farklı yük (küspe, mısır, palet) ilanı
  // atabiliyor; her biri meşru ayrı ilan. Zaman penceresi hepsini atıyordu.
  const { data, error } = await supabase()
    .from('loads')
    .insert(row)
    .select('id')
    .single();

  if (error) {
    // Unique constraint (gerçek duplicate: aynı msgId#index) → sessiz geç
    if (error.code === '23505') return null;
    throw error;
  }
  return data?.id ?? null;
}
