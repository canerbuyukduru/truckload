# YükBul — İlerleme Notu

**Son güncelleme:** 2026-10-06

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

## 6. Kaldığımız Yer (2026-10-06)

**Öncelik:** Mesajlardaki ilanları eksiksiz ve doğru çekmek.

**Yapılanlar:**
- `backend/test/eval_fixtures.ts` eklendi. 10 fixture mesajını (30 ilan) canlı pipeline'dan geçirir, ilan sayısı + rotaları karşılaştırır, detayı `logs/eval-*.json`'a yazar.
  - Çalıştır: `cd backend && npx tsx test/eval_fixtures.ts [fixture-id]`
- İlk eval: 4/10 mesaj işlendi, 4'ü de doğru (7/7 ilan, telefonlar tam). Kalan 6 mesaj Gemini kotası (429, `gemini-3.8-flash` günlük 20 istek) ve 503 nedeniyle test edilemedi.
- `two_stage_parser.ts`'e OmniRoute desteği eklendi: `OMNIROUTE_URL` tanımlıysa önce OmniRoute'a gider, hata olursa doğrudan Gemini'ye düşer.
- OmniRoute (v3.8.48) global kuruldu: `omniroute serve --daemon --no-open --no-tray` → `http://localhost:20128`. Henüz provider bağlı değil.

**Yarın yapılacaklar:**
1. Kullanıcı provider anahtarlarını eklesin: `omniroute keys add google|groq|openrouter <KEY>`.
2. Combo oluştur (Gemini → Groq → OpenRouter), `backend/.env`'e `OMNIROUTE_URL=http://localhost:20128/v1` ve `OMNIROUTE_MODEL=<combo>` yaz.
3. Eval'i tüm 10 mesajla tekrar çalıştır; özellikle `hatay-dortyol-7-rotalar`, `mkpasa-7-rota-separator`, `origin-fgl-3-rota`.
4. Gemini dışı modellerin `[ILAN]` şablonuna uyumunu `rawTemplate` üzerinden kontrol et.
