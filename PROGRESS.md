# YükBul — İlerleme Notu

**Son güncelleme:** 2026-10-03

## Uygulama Durumu

Flutter mobil uygulama — Türkiye yük–taşıyıcı eşleştirme platformu. Ana özellikler tamam:

- Rol seçimi (yük veren / taşıyıcı) ilk açılışta
- E-posta veya telefon + SHA-256 tuzlu şifre ile giriş/kayıt
- 81 il coğrafi verisi + komşu il bilgisi
- Mock + Supabase yük servisi (feature flag)
- Sesli + yazılı chatbot (Gemini + rule-based fallback)
- Çoklu numara → bottom sheet picker
- Yakın şehir yük araması (search_loads tool default)

## WhatsApp → Supabase Backend (YENİ — Faz: test aşamasında)

Lojistik firmalarının gönderdiği gerçek WhatsApp ilanları otomatik olarak uygulamaya düşsün diye `backend/` klasöründe ayrı Node.js servisi.

**Yol:** `WhatsApp DM/Grup forward → Baileys → regex filter → splitter → Gemini → Supabase → Flutter`

### Backend akış sırası

1. **Baileys (`wa.ts`)** — QR tabanlı WhatsApp Web oturumu. Session `./auth/` içinde kalıcı. `@s.whatsapp.net` + `@lid` DM olarak kabul edilir, `@g.us` atlanır.
2. **Mesaj kuyruğu** — iki mesaj aynı anda Gemini'ye koşmaz. Paralel çağrı 429 çığına yol açıyordu, tek-sıra kuyruğa alındı.
3. **Opt-in** — ilk DM'de hoşgeldin mesajı + `DURDUR` opt-out. JSON dosyada tutulur (`auth/opt_in.json`).
4. **Regex filtre (`filter.ts`)** — 3 kademe: 2+ şehir → geç; 1 şehir + 1 sinyal → geç; 0 şehir + 2+ güçlü sinyal (ton/fiyat/yük/araç/dorse) → geç. Lüleburgaz gibi ilçe-only mesajları yakalar.
5. **Splitter (`splitter.ts`)** — 2+ ok (`➡️→⇒`) içeren mesajı ilan-bloklarına ayırır. Header (firma başlığı) + footer (telefonlar) her bloka taşınır. Gemini "özetleme" eğilimi yenildi.
6. **Fast parse (`fast_parse.ts`)** — tek-rota basit mesajlar için Gemini'ye GİTMEDEN regex parse. Multi-ilan şüphesinde null döner.
7. **Gemini parse (`parse.ts`)** — `responseMimeType: application/json` + `responseSchema`. Model chain: `gemini-flash-latest` → `gemini-3.8-flash`. 429 → 20sn bekle × 1 retry. Multi-key round-robin (`GEMINI_API_KEY` + opsiyonel `GEMINI_API_KEY_2`).
8. **Rescue** — Gemini `origin_city` null ama `origin_district` verdiyse CITY_ALIASES'tan ili geri kurtar (lüleburgaz→Kırklareli).
9. **DB insert (`db.ts`)** — `wa_message_id = msgId#index` unique constraint ile gerçek double-delivery önlenir. **Rota-bazlı dedup KALDIRILDI** — aynı firma aynı rotada farklı yük (küspe/mısır/palet) ilanı atabildiği için 6-saat penceresi haksız yere eliyor.

### Supabase şema (loads tablosu — özet)

```
id, wa_message_id (unique), wa_sender, wa_sender_name, raw_text,
origin_city, origin_district, destination_city, destination_district,
vehicle_type, body_type, tonnage, price, payment_type,
contact_phone, contact_phones (jsonb), load_type, pickup_date,
source ('whatsapp'|'app'), is_active, expires_at (now+48h), created_at
```

### Prompt'ta özel kurallar

- `Avrupa` / `İst. Avrupa` → İstanbul + district=Avrupa Yakası (**yurtdışı DEĞİL**)
- `Anadolu` / `İst. Anadolu` → İstanbul + district=Anadolu Yakası
- `13.60` / `1360` / `KS Dorse` / `Kısa Dorse` → tır/dorse boyu (**tonaj DEĞİL**)
- İlçe → il eşlemesi: Lüleburgaz→Kırklareli, İskenderun/Dörtyol/Antakya→Hatay, Tarsus→Mersin, M.k.paşa→Bursa, Bornova/Karşıyaka→İzmir, Ataşehir/Beylikdüzü→İstanbul, Gebze→Kocaeli, Ünye/Fatsa→Ordu, vb (~50 ilçe)

### Flutter tarafı entegrasyonu

- `LoadService` abstract + `MockLoadService` / `SupabaseLoadService` + `data_source_config.dart` feature flag.
- `--dart-define=USE_SUPABASE=true --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- `Load` modeline eklenen alanlar: `contactPhones[]`, `loadType`, `pickupDate`.
- `LoadCard` yük cinsi chip + yükleme zamanı highlight + çoklu numara bottom sheet.

## Mevcut Blocker

**Gemini free tier quota tükenmiş durumda.** Günlük 1500 RPD + 15 RPM limit; 10 mesaj test ettiğimizde splitter 14 bloklu bir mesajı 14 req'ye yaydı (× retry = 28+) → quota eridi. Logda 10 ilan DB'ye düştü, ~20'si 429 ile yandı.

**Yarınki ilk adım:** quota 24 saatte reset olur. Opsiyonel: 2. Google hesabından `GEMINI_API_KEY_2` → `.env`'e ekle; `index.ts` round-robin ile ikiye katlıyor.

Alternatif kalıcı çözüm: Paid tier ($5 kredi yeterli — binlerce ilan işler) veya 429 kuyruğu (mesajı dosyaya yaz, 1dk sonra tekrar dene).

## Test için

- **Supabase temizle (gerekirse):** `delete from loads where source = 'whatsapp';`
- **Backend restart:** `cd backend && npm run dev`
- **Flutter restart:** `cd truckload && flutter run --dart-define=USE_SUPABASE=true --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- **Beklenti:** arkadaş 10 lojistik mesajı dakika başı yollasın → 25-30 ilan DB'de + uygulamada görünür.

## Sonraki Adımlar

1. **Quota çözümü** (yarınki ilk iş): 2. key veya paid tier.
2. **429 kuyruğu** (opsiyonel): quota aşımında mesajı retry queue'ya al.
3. **Grup okuma**: şu an sadece DM. ToS gri alan ama logistik grupları ana veri kaynağı; sonraki iterasyon.
4. **Admin paneli**: yanlış parse edilmiş ilanları manuel düzelt (basit web form).
5. **Realtime stream**: Flutter'da `PostgresChangeFilter` ile yeni ilan anında UI'da.
6. **Sesli TTS cevap** (chatbot için).
7. **Otomatik ilan doldurma** (yük veren tarafı, AI serbest metin → form).
8. **Fiyat önerisi tool'u** (rota + tonaj → aralık).

## Anahtar dosyalar — Backend

| Dosya | Amaç |
|---|---|
| `backend/src/index.ts` | Entry: env yükle, Supabase + Baileys başlat; multi-key round-robin |
| `backend/src/wa.ts` | Baileys bağlantı + mesaj kuyruğu + handleMessage + rescueCityFromDistrict |
| `backend/src/filter.ts` | 3-kademe regex ön filtre |
| `backend/src/splitter.ts` | 2+ ok tespit → her ok satırı ayrı blok |
| `backend/src/fast_parse.ts` | Tek-rota regex parse (Gemini bypass) |
| `backend/src/parse.ts` | Gemini çağrısı + 20sn 429 retry + pickGeminiKey round-robin |
| `backend/src/cities.ts` | 81 il + ~50 ilçe aliases + resolveCity |
| `backend/src/db.ts` | Supabase insert, 23505 sessiz geç (gerçek duplicate) |
| `backend/src/types.ts` | ParsedLoad / ParsedBatch / LoadInsert |
| `backend/schema.sql` | Supabase DDL (bir kez elle çalıştırıldı) |
| `backend/.env` | SUPABASE_URL, SUPABASE_SERVICE_KEY, GEMINI_API_KEY, [GEMINI_API_KEY_2] |

## Statik kontrol

```
cd backend && npx tsc --noEmit
cd truckload && flutter analyze
```
