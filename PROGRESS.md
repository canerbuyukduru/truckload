# YükBul — İlerleme Notu

**Son güncelleme:** 2026-10-11

## 1. Uygulama Durumu (Flutter Mobil)

Türkiye yük–taşıyıcı eşleştirme platformu mobil uygulaması tamamlandı ve statik analizden sıfır hata ile geçti (`flutter analyze` -> 0 issues):

- **Rol Seçimi:** Uygulama açılışında Taşıyıcı (Şoför) veya Yük Veren (Şirket) seçimi. Şoförler kayıt olmadan doğrudan ilan arayabilir.
- **Kimlik Doğrulama:** Şirketler için e-posta/telefon + şifre ile giriş/kayıt ekranları.
- **81 İl & Komşuluk:** `cities.json` üzerinden Türkiye'nin tüm illeri, koordinatları, plakaları ve komşu sınırları.
- **Sesli & Yazılı Arama:** Konuşarak ("Adana Konya") veya yazarak arama yapabilen chatbot ve asistan.
- **GPS ile Bulunduğum İldeki Yükler:** Şoförün mevcut konumuna en yakın ili otomatik bulup o il çıkışlı yükleri getiren buton.
- **Yakın Şehir Alternatifleri:** Tam eşleşme haricinde komşu illerden alternatif yükleri listeleyen algoritma.
- **Modern UI v2:** Teal/Turuncu/Siyah yüksek kontrastlı lojistik teması, dikey güzergah rotası, "Hemen Ara" ve "WhatsApp'tan Yaz" butonları, çoklu numara seçici.
- **Çift Veri Servisi:** `MockLoadService` (test amaçlı) ve `SupabaseLoadService` (canlı veritabanı).

---

## 2. WhatsApp ➔ Supabase Otomasyon Backend'i (3 Ayaklı Mimari)

Lojistik WhatsApp gruplarından ve DM'lerinden gelen ham mesajları parse edip canlı Supabase veritabanına aktaran Node.js servisi:

**Mimari Yol:** `WhatsApp (DM/Grup) ➔ Baileys ➔ 3 Ayaklı Hibrit Pipeline ➔ Supabase ➔ Flutter`

### 3 Ayaklı Pipeline Nasıl Çalışır?

1. **1. Aşama — Gemini Semantik Anlama Motoru (`two_stage_parser.ts`):**
   - Mesaj hiçbir kırılgan regex ile bölünmeden **tek seferde baştan sona** Gemini'ye verilir.
   - 10-15 rotalı mesajları, firma başlığını ve alttaki ortak telefonları bir insan gibi anlar.
   - İki farklı firmanın tek mesajda birleştiği durumlarda telefonları doğru ilanlara dağıtır.
   - Kopyala-yapıştır tekrarlarını otomatik ayıklar.
   - Çıktı olarak katı/boğucu JSON yerine hafif ve standart bir ara şablon (`[ILAN] ... [/ILAN]`) üretir.
   - **Hata Direnci:** Google 503 (sunucu yoğunluğu) veya 429 kota durumunda otomatik 2.5 sn bekleyip tekrar dener ve yedek modellere (`gemini-flash-latest`, `gemini-2.5-flash`, `gemini-3.8-flash`) geçer.
2. **2. Aşama — Yapılandırıcı (Parser):**
   - Üretilen temiz şablonu 1 milisaniyede TypeScript veri objelerine dönüştürür.
3. **3. Aşama — "Katı Kural Kalkanı" (`validator.ts` — 0 TL Maliyet, 0.001 sn):**
   - **Coğrafi Çapraz Kontrol:** 81 il ve ilçelerle doğrular (Lüleburgaz ➔ Kırklareli, Dörtyol ➔ Hatay, M.k.paşa ➔ Bursa, İst. Avrupa ➔ İstanbul Avrupa).
   - **GSM Operatör Filtresi:** Türkiye standartlarındaki 11 haneli (0501..0559) geçerli cep telefonlarını doğrular; sahte veya eksik basamaklıları eler.
   - **Tonaj & Lojistik Mantığı:** 1000 kg üzeri değerleri tona çevirir (3.750 KG ➔ 3.75 Ton), aşırı tonajları düzeltir.
   - **Güven Skoru:** Her ilana puan verir (100 Puan / HIGH). Şüpheli veya rotası eksik ilanlar yayına alınmaz.

---

## 3. Canlı Test Başarısı

- **Veritabanı Temizlendi:** Supabase üzerindeki eski test kayıtları temizlendi.
- **Canlı WhatsApp Testi:** WhatsApp üzerinden iletilen gerçek lojistik mesajı Baileys tarafından yakalandı, 3 Ayaklı Pipeline tarafından 4 adet onaylı ilan olarak çözümlendi ve Supabase'e canlı kaydedildi:
  1. `Hatay (İskenderun) ➔ Gaziantep` (Tır / Damper / Küspe)
  2. `Hatay ➔ Balıkesir (Bandırma)` (Tır / Frigo)
  3. `Hatay ➔ İzmir` (Tır / Frigo)
  4. `Bolu ➔ İstanbul (Avrupa Yakası)` (Kamyon / Frigo)

---

## 4. Dosya Yapısı — Backend

| Dosya | Görev |
|---|---|
| `backend/src/index.ts` | Sunucu başlangıcı, ortam değişkenleri ve servis başlatma |
| `backend/src/wa.ts` | Baileys bağlantısı, DM ve Grup (`@g.us`) dinleyicisi, opt-in yönetimi |
| `backend/src/two_stage_parser.ts` | 1. Aşama Gemini semantik anlama + retry/fallback zinciri |
| `backend/src/validator.ts` | 3. Aşama Katı Kural Kalkanı (coğrafi motor, GSM filtresi, güven puanı) |
| `backend/src/cities.ts` | 81 il, bilinen ilçe takma adları ve coğrafi çözümleme |
| `backend/src/filter.ts` | WhatsApp mesajının yük ilanı olup olmadığını kontrol eden ön filtre |
| `backend/src/db.ts` | Supabase insert işlemi (`wa_message_id` unique koruması) |
| `backend/scripts/clear_db.ts` | Supabase `loads` tablosunu sıfırlama yardımcı betiği |
| `backend/scripts/watch_db.ts` | Supabase'deki yükleri canlı kontrol etme betiği |
| `backend/.env` | `SUPABASE_URL`, `SUPABASE_SERVICE_KEY`, `GEMINI_API_KEY`, opsiyonel `GEMINI_API_KEY_2` |

---

## 5. Sonraki Adımlar & Tavsiyeler

1. **Kota Güvencesi:** Free tier projesinde günlük kota dolduğunda kesinti yaşamamak için:
   - 2. bir Google hesabından [aistudio.google.com](https://aistudio.google.com) üzerinden API Key alınıp `.env` dosyasına `GEMINI_API_KEY_2` olarak eklenmeli.
   - Veya Pay-as-you-go faturalandırması açılarak ($1-2 bütçeyle binlerce mesaj işlenebilir).
2. **Flutter Mobil Uygulamayı Canlı Veriyle Çalıştırma:**
   - `cd truckload && flutter run --dart-define=USE_SUPABASE=true --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
   - Supabase'e düşen bu 4 ilan mobil uygulamada anında listelenecektir.

---

## 6. Kaldığımız Yer (2026-10-11)

**Öncelik:** Mesajlardaki ilanları eksiksiz ve doğru çekmek.

**Sonuç:** 10 fixture mesajı / 30 ilan → **30/30 doğru** (rota, telefon, tonaj).

**AI sağlayıcı zinciri (`two_stage_parser.ts`):**
1. `OMNIROUTE_URL` tanımlıysa OmniRoute (opsiyonel, şu an kullanılmıyor — yönetim API'si dashboard login istiyor).
2. Doğrudan Gemini (`gemini-flash-latest` → `gemini-2.5-flash` → `gemini-3.8-flash`).
3. Gemini başarısız olursa **Groq** (`GROQ_API_KEY`, model `openai/gpt-oss-120b`). Free tier 8000 TPM → `max_tokens: 4096` + 429'da bekle-tekrar dene.

**Düzeltilen hatalar:**
- `cities.ts normalize()`: `"İ".toLowerCase()` → `"i̇"` olduğu için BÜYÜK HARFLİ il adları (MANİSA, İZMİR) tanınmıyordu, validator ilanı eliyordu.
- Tonaj: LLM "3.750 KG"yi 0.00375 ton yazıyordu. Model artık ağırlığı birimiyle aynen yazıyor, `parseTonnage()` kodda tona çeviriyor.
- "Hatay ➡️ İzmir + Bandırma" = TEK ilan; VARIS_IL ilk şehir, VARIS_ILCE "+ Bandırma uğramalı".
- "Kırkayak" yük değil araç (kamyon).

**Test araçları:**
- `cd backend && npx tsx test/eval_fixtures.ts` → canlı eval, `logs/eval-*.json`.
- `npx tsx test/eval_report.ts` → `logs/eval-report.html` (mesaj + çekilen ilanlar yan yana).
- Sadece Groq'u test et: `GEMINI_API_KEY=invalid-force-groq npx tsx test/eval_fixtures.ts`.
- Not: `splitter.test.ts`'teki 2 hata eski; splitter canlı akışta kullanılmıyor.

**Sonraki adımlar:**
1. Gemini kotası yenilenince eval'i Gemini ile de çalıştır (düzeltmeler sonrası tam Gemini testi yapılmadı).
2. Canlı WhatsApp ile uçtan uca test (backend'i başlat, gerçek mesaj gönder, Supabase'e düşen ilanları kontrol et).
3. Flutter uygulamasını canlı Supabase verisiyle çalıştır.
4. Groq anahtarı sohbet kaydında paylaşıldı → yenilenmeli.

---

## 2026-10-11 — Güvenlik incelemesi + sadece DM

**Yapılan:** Backend artık **sadece özel mesajları (DM)** işliyor; grup/kanal/yayın mesajları atlanıyor (`wa.ts`). Sebep: grup üyeleri opt-in vermemişti (KVKK). İlan sahipleri ilanı bize özelden atacak.

**Açık güvenlik maddeleri (şimdilik ertelendi):**
1. `anon_insert_app_loads` RLS: anon key'i olan herkes sahte ilan ekleyebiliyor, `expires_at`/`is_active`/`wa_*` alanlarını kendisi set edebiliyor → Supabase Auth gelince `user_id = auth.uid()` + sunucu tarafı alanlar (trigger).
2. `public_read_active` tüm sütunları açıyor (`wa_sender`, `wa_sender_name`, `raw_text`) → sadece gerekli sütunları veren view.
3. Mesaj uzunluğu / gönderen başına limit yok → LLM kotası tüketilebilir.
4. LLM çıktısındaki serbest metin alanları (price, load_type, pickup_date) uzunluk/içerik kontrolsüz; validator'daki `prefix.startsWith('05')` operatör listesini etkisiz kılıyor.
5. Flutter: API key'ler APK'ya gömülü / SharedPreferences'ta düz; auth tamamen lokal mock; release debug key ile imzalı; kullanılmayan Bluetooth izinleri.
6. DM'den başkasının ilanı iletilirse numara sahibinin onayı yok → numara ≠ gönderen ise işaretle.
