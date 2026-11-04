# YükBul (TruckLoad) — Akıllı Lojistik & Yük Platformu 🚛

WhatsApp lojistik gruplarından ve özel mesajlardan yapay zeka (Gemini AI) ile yük ilanlarını otomatik ayrıştıran, doğrulayan ve tır şoförlerine modern bir mobil uygulama ile sunan uçtan uca lojistik platformu.

---

## 📁 Proje Mimarisi

```
TruckLoad/
├── backend/          # Node.js + TypeScript + Baileys WhatsApp botu & Gemini AI ayrıştırıcı
├── truckload/        # Flutter mobil uygulaması (Android & iOS)
├── docker-compose.yml# Tek komutla backend çalıştırma desteği
└── README.md
```

---

## 🚀 Hızlı Başlangıç (Geliştirici Kurulumu)

### 1. Backend Kurulumu (WhatsApp Servisi)

```bash
cd backend
npm install
```

Ortam değişkenlerini hazırlayın:
```bash
# Windows:
copy .env.example .env

# Mac / Linux:
cp .env.example .env
```

`.env` dosyasını açıp **Supabase** ve **Gemini API** bilgilerinizi girin:
- `SUPABASE_URL`: Supabase proje URL'i
- `SUPABASE_SERVICE_KEY`: Supabase `service_role` gizli anahtarı
- `GEMINI_API_KEY`: Google AI Studio Gemini API anahtarı

Servisi başlatın:
```bash
npm run dev
# veya
npx tsx src/index.ts
```
*İlk çalıştırmada terminalde QR kod çıkacaktır veya `backend/whatsapp_qr.png` olarak kaydedilecektir. WhatsApp uygulamanızdan "Bağlı Cihazlar" menüsüyle taratın.*

---

### 2. Mobil Uygulama Kurulumu (Flutter)

```bash
cd truckload
flutter pub get
flutter run
```

Release APK derlemek için:
```bash
cd truckload
flutter build apk --release
```
Derlenen dosya: `truckload/build/app/outputs/flutter-apk/app-release.apk`

---

## 🛡️ Güvenlik & İş Birliği Notları

- **ASLA `backend/.env` veya `backend/auth/` klasörünü commit etmeyin.** (Zaten `.gitignore` dosyasında engellenmiştir).
- Her geliştirici backend'i ilk çalıştırdığında kendi WhatsApp oturumunu taratır veya ortak bir hat kullanılır.
- Kodlar üzerinde çalışırken ana dallara doğrudan basmak yerine özellik dalları (`feature/xxx`) açıp PR ile ilerleyebilirsiniz.
