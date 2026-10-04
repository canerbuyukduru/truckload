# YükBul Backend

WhatsApp DM → Regex ön filtre → Gemini parse → Supabase `loads` tablosuna insert.

## Kurulum

### 1. Supabase projesi

1. [supabase.com](https://supabase.com) → yeni proje aç (ücretsiz tier).
2. **SQL Editor** → `schema.sql` içeriğini yapıştır → RUN.
3. **Project Settings → API** → şunları kopyala:
   - `Project URL` → `SUPABASE_URL`
   - `service_role` secret → `SUPABASE_SERVICE_KEY` (**istemciye ASLA koyma**)
   - `anon public` → Flutter tarafı için (sonra lazım olacak)

### 2. Gemini API Key

[aistudio.google.com/apikey](https://aistudio.google.com/apikey) üzerinden ÜCRETSİZ bir key al.
**Mobil uygulamanınkinden FARKLI** olsun — ikisi aynı quota'yı tüketmesin.

### 3. Backend

```bash
cd backend
cp .env.example .env
# .env'yi editle: SUPABASE_URL, SUPABASE_SERVICE_KEY, GEMINI_API_KEY

npm install
npm run dev
```

İlk çalıştırmada konsolda QR kodu çıkar. WhatsApp → **Ayarlar → Bağlı cihazlar → Cihaz ekle** → tara.

Bağlandığında `./auth/` klasöründe session saklanır — tekrar QR gerekmez.

## Test

Başka bir numaradan bu numaraya DM at:

```
İstanbul'dan Ankara'ya 15 ton tenteli, 18.000 TL peşin
```

Konsolda beklenen akış:

```
[WA] msg from 90xxx@s.whatsapp.net (Ad Soyad): İstanbul'dan Ankara'ya...
[FILTER] geçti → Gemini parse
[DB] eklendi id=...
```

Supabase dashboard → **Table Editor → loads** → yeni satır görünür.

Opt-out testi: "DURDUR" yaz → cevap gelir, sonraki mesajlar atlanır. "BAŞLA" ile geri açılır.

## Mimari

- `src/wa.ts` — Baileys bağlantı, DM filtresi, opt-in akışı
- `src/filter.ts` — Regex ön eleme (şehir + ton/TL/yük hint)
- `src/parse.ts` — Gemini schema-güaranteed JSON
- `src/db.ts` — Supabase client + insert
- `src/cities.ts` — 81 il + Türkçe normalize
- `src/types.ts` — Shared tipler

## Notlar

- **ToS gri alan:** Baileys resmi değil. Opt-in akışı rıza izi bırakır. Numara ban riski var — kritik bir numarayı kullanma.
- **Deployment:** Session kalıcılığı için VPS veya 7/24 çalışır bir makine lazım. Serverless (Lambda/Vercel) Baileys için uygun değil.
- Session kaybolursa `./auth/` sil + yeniden QR tara.
