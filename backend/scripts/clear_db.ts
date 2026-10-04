// backend/scripts/clear_db.ts
import dotenv from 'dotenv';
import { createClient } from '@supabase/supabase-js';

dotenv.config();

const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_KEY;

if (!url || !key) {
  console.error('Hata: SUPABASE_URL veya SUPABASE_SERVICE_KEY bulunamadı!');
  process.exit(1);
}

const supabase = createClient(url, key);

async function clear() {
  console.log('🔍 Mevcut yükler kontrol ediliyor...');
  const { count, error: countErr } = await supabase
    .from('loads')
    .select('*', { count: 'exact', head: true });

  if (countErr) {
    console.error('Sayım hatası:', countErr.message);
  } else {
    console.log(`Şu anda veritabanında ${count ?? 0} yük var.`);
  }

  console.log('🗑️ loads tablosundaki tüm test/WhatsApp yükleri siliniyor...');
  const { error: delErr } = await supabase
    .from('loads')
    .delete()
    .neq('id', '00000000-0000-0000-0000-000000000000'); // Tüm kayıtları sil

  if (delErr) {
    console.error('Silme hatası:', delErr.message);
  } else {
    console.log('✅ Veritabanı başarıyla temizlendi! (0 yük kaldı)');
  }
}

clear();
