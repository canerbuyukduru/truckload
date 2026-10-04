// backend/scripts/watch_db.ts
import dotenv from 'dotenv';
import { createClient } from '@supabase/supabase-js';

dotenv.config();

const url = process.env.SUPABASE_URL!;
const key = process.env.SUPABASE_SERVICE_KEY!;

const supabase = createClient(url, key);

async function check() {
  const { data, count, error } = await supabase
    .from('loads')
    .select('*', { count: 'exact' })
    .order('created_at', { ascending: false });

  if (error) {
    console.error('Hata:', error.message);
    return;
  }

  console.log(`\n📊 [SUPABASE CANLI DURUM] Toplam Yük Sayısı: ${count ?? 0}`);
  if (data && data.length > 0) {
    console.log('='.repeat(70));
    data.forEach((load: any, i: number) => {
      console.log(
        `#${i + 1} [${load.origin_city}${load.origin_district ? `/${load.origin_district}` : ''} ➔ ${load.destination_city}${load.destination_district ? `/${load.destination_district}` : ''}]`,
      );
      console.log(
        `   Araç: ${load.vehicle_type ?? '-'} | Kasa: ${load.body_type ?? '-'} | Ton: ${load.tonnage ?? '-'} | Yük: ${load.load_type ?? '-'}`,
      );
      console.log(
        `   Tel: ${load.contact_phones?.join(', ') ?? load.contact_phone ?? '-'} | Gönderen: ${load.wa_sender_name ?? load.wa_sender ?? '-'}`,
      );
    });
    console.log('='.repeat(70));
  }
}

check();
