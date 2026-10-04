// Gerçek WhatsApp lojistik mesajı test fixture'ları.
// Her mesaj + beklenen ilan sayısı → splitter + Gemini pipeline smoke test.

export interface WaMessageFixture {
  id: string;
  description: string;
  text: string;
  /// Mesajda semantik olarak kaç ayrı ilan var (manuel annotation).
  expectedCount: number;
  /// Beklenen origin→destination rotaları (sırayla, assertion için).
  expectedRoutes: Array<{ origin: string; destination: string }>;
}

export const FIXTURES: WaMessageFixture[] = [
  {
    id: 'hatay-dortyol-7-rotalar',
    description: 'HATAY-DÖRTYOL × 7 rota, phone her satırda tekrarlı, boş satırlı',
    expectedCount: 7,
    expectedRoutes: [
      { origin: 'Hatay', destination: 'Tekirdağ' },
      { origin: 'Hatay', destination: 'İstanbul' },
      { origin: 'Hatay', destination: 'İzmir' },
      { origin: 'Hatay', destination: 'Ordu' },
      { origin: 'Hatay', destination: 'Iğdır' },
      { origin: 'Hatay', destination: 'Eskişehir' },
      { origin: 'Hatay', destination: 'Balıkesir' },
    ],
    text: `HATAY-DÖRTYOL ➡️ MARMARA EREĞLİSİ
3 PALET 3.750 KG
0 532 632 69 58


HATAY-DÖRTYOL ➡️ ATAŞEHİR
1 PALET Lİ 200 KG
0 532 632 69 58


HATAY-DÖRTYOL ➡️ BORNOVA
4 KOLİ 200 KG
0 532 632 69 58


HATAY-DÖRTYOL ➡️ ORDU-ÜNYE
1 PALET 1 TON
0 532 632 69 58




HATAY-DÖRTYOL ➡️ IĞDIR
4 PALET 3.700 KG.
0 532 632 69 58




HATAY-DÖRTYOL ➡️ ESKİŞEHİR
2 PALET 2 TON
0 532 632 69 58




HATAY-DÖRTYOL ➡️ BALIKESİR
1 PALET 1 TON
0 532 632 69 58`,
  },
  {
    id: 'acar-lojistik-2-rota',
    description: 'Açar Lojistik 2 rota, 3 iletişim, "+Bandırma" ikinci şehir',
    expectedCount: 2,
    expectedRoutes: [
      { origin: 'Bolu', destination: 'İstanbul' },
      { origin: 'Hatay', destination: 'İzmir' },
    ],
    text: `❄️ Açar Lojistik ❄️

👉 YARIN(PERŞEMBE) YÜKLEME 👈

Bolu ➡️ Avrupa (Frigo Kamyon / Kırkayak)

Hatay ➡️ İzmir + Bandırma (Frigo Tır)

~ Umut Açar
+90 501 321 31 00

~ Hamitcan Mirioğlu
+90 543 683 87 33

~ Alican Mirioğlu
+90 534 895 75 74`,
  },
  {
    id: 'ceyhan-tek-rota',
    description: 'İSKENDERUN-ANTEP tek rota, çoklu telefon',
    expectedCount: 1,
    expectedRoutes: [{ origin: 'Hatay', destination: 'Gaziantep' }],
    text: `İSKENDERUNDAN
ANTEP
YÜK KÜSPE ARAÇLAR KS DORSE OLACAK

CEYHAN YILDIZ LOJİSTİK
0533 310 6472
0541 310 6432
0542 310 6472
0535 219 8623`,
  },
  {
    id: 'luleburgaz-fastlog',
    description: 'Lüleburgaz→İst. Avrupa tek rota, 4 telefon',
    expectedCount: 1,
    expectedRoutes: [{ origin: 'Kırklareli', destination: 'İstanbul' }],
    text: `HEMEN YÜKLEME
AYNI GÜN BOŞALTMA

Lüleburgaz ➡️ İst. Avrupa Frigo Tır


0 506 156 32 10
0 555 028 32 06
0 507 692 05 70
0 552 327 32 13

FASTLOG LOJİSTİK`,
  },
  {
    id: 'ceyhan-3-rota-duplicate',
    description: '3 rota, DASH-prefix (-İSKENDERUNDAN-ERZURUM), mesaj copy-paste tekrarlı',
    expectedCount: 3,
    expectedRoutes: [
      { origin: 'Hatay', destination: 'Erzurum' },
      { origin: 'Mersin', destination: 'Bolu' },
      { origin: 'Mersin', destination: 'Sakarya' },
    ],
    text: `-İSKENDERUNDAN-ERZURUM
YÜK KÜSPE KS DORSE ARAÇ OLACAK

-TARSUSDAN-BOLU
YÜK MISIR KS DORSE ARAÇ OLACAKLAR

-TARSUSDAN-ADAPAZARI KAYNARCA
YÜK MISIR KS DORSE VEYA 1360 AÇIK TIR OLACAK

CEYHAN YILDIZ LOJİSTİK
0533 310 6472
0541 310 6432
0542 310 6472
0535 219 8623-İSKENDERUNDAN-ERZURUM
YÜK KÜSPE KS DORSE ARAÇ OLACAK

-TARSUSDAN-BOLU
YÜK MISIR KS DORSE ARAÇ OLACAKLAR

-TARSUSDAN-ADAPAZARI KAYNARCA
YÜK MISIR KS DORSE VEYA 1360 AÇIK TIR OLACAK

CEYHAN YILDIZ LOJİSTİK
0533 310 6472
0541 310 6432
0542 310 6472
0535 219 8623`,
  },
  {
    id: 'fastlog-antalya-2',
    description: 'Antalya 2 rota (İst. Avrupa + Ankara)',
    expectedCount: 2,
    expectedRoutes: [
      { origin: 'Antalya', destination: 'İstanbul' },
      { origin: 'Antalya', destination: 'Ankara' },
    ],
    text: `YARIN (PERŞEMBE) YÜKLEME

Antalya ➡️ İst. Avrupa Frigo Tır
Antalya ➡️ Ankara Frigo Tır



0 555 028 32 06
0 507 692 05 70
0 506 156 32 10
0 552 327 32 13

FASTLOG LOJİSTİK`,
  },
  {
    id: 'ceyhan-3-rota-tekli',
    description: 'Ceyhan 3 rota (duplicate olmayan versiyon)',
    expectedCount: 3,
    expectedRoutes: [
      { origin: 'Hatay', destination: 'Erzurum' },
      { origin: 'Mersin', destination: 'Bolu' },
      { origin: 'Mersin', destination: 'Sakarya' },
    ],
    text: `-İSKENDERUNDAN-ERZURUM
YÜK KÜSPE KS DORSE ARAÇ OLACAK

-TARSUSDAN-BOLU
YÜK MISIR KS DORSE ARAÇ OLACAKLAR

-TARSUSDAN-ADAPAZARI KAYNARCA
YÜK MISIR KS DORSE VEYA 1360 AÇIK TIR OLACAK

CEYHAN YILDIZ LOJİSTİK
0533 310 6472
0541 310 6432
0542 310 6472
0535 219 8623`,
  },
  {
    id: 'mkpasa-7-rota-separator',
    description: 'M.k.paşa 7 rota, separator (•••), mesaj tekrarlı yapıştırılmış',
    expectedCount: 7,
    expectedRoutes: [
      { origin: 'Bursa', destination: 'Bursa' }, // M.k.paşa→Y.şehir ikisi de Bursa ilçeleri
      { origin: 'Bursa', destination: 'İzmir' },
      { origin: 'Eskişehir', destination: 'Bursa' },
      { origin: 'Eskişehir', destination: 'Balıkesir' },
      { origin: 'Eskişehir', destination: 'Ankara' },
      { origin: 'Eskişehir', destination: 'Afyonkarahisar' },
      { origin: 'Denizli', destination: 'Afyonkarahisar' },
    ],
    text: `M.k.paşa➡️Bursa Y.şehir 10 Teker
•••••••••••••••••••••••••••
Karacabey➡️İzmir 2 Yer 13.60
•••••••••••••••••••••••••••
Eskişehir➡️Bursa 13.60
Eskişehir➡️Balıkesir 13.60
Eskişehir➡️Ankara 13.60
Eskişehir➡️Afyon+Antalya 13.60
•••••••••••••••••••••••••••
Denizli➡️Afyon 13.60

Kapalı-Tente-Frigo-Açık Yüksek İlave
💰Ödemeler Peşindir
📞05362051655
📞05161625126M.k.paşa➡️Bursa Y.şehir 10 Teker
•••••••••••••••••••••••••••
Karacabey➡️İzmir 2 Yer 13.60
•••••••••••••••••••••••••••
Eskişehir➡️Bursa 13.60
Eskişehir➡️Balıkesir 13.60
Eskişehir➡️Ankara 13.60
Eskişehir➡️Afyon+Antalya 13.60
•••••••••••••••••••••••••••
Denizli➡️Afyon 13.60

Kapalı-Tente-Frigo-Açık Yüksek İlave
💰Ödemeler Peşindir
📞05362051655
📞05161625126`,
  },
  {
    id: 'origin-fgl-3-rota',
    description: 'ORİGİN FGL 3 rota, nokta ayraçlı (....)',
    expectedCount: 3,
    expectedRoutes: [
      { origin: 'Manisa', destination: 'Bingöl' },
      { origin: 'Sakarya', destination: 'İzmir' },
      { origin: 'İzmir', destination: 'Çankırı' },
    ],
    text: `🚛 ORİGİN FGL LOJİSTİK 🚛
 =============================

MANİSA SALİHLİ…BİNGÖL SOLHAN

SAKARYA HENDEK....İZMİR ALİAĞA TIR

İZMİR ÇİĞLİ....ÇANKIRI ÇERKEŞ TIR

==============================

❌KOMİSYON YOK❌

 🌍 ORİGİN FGL LOJİSTİK 🌍

📞 0536 267 36 98
📞 0535 455 35 91`,
  },
  {
    id: 'luleburgaz-fastlog-x',
    description: 'Lüleburgaz Fastlog (duplicate test, "xxx" footer ekli)',
    expectedCount: 1,
    expectedRoutes: [{ origin: 'Kırklareli', destination: 'İstanbul' }],
    text: `HEMEN YÜKLEME
AYNI GÜN BOŞALTMA

Lüleburgaz ➡️ İst. Avrupa Frigo Tır


0 506 156 32 10
0 555 028 32 06
0 507 692 05 70
0 552 327 32 13

FASTLOG LOJİSTİK
xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`,
  },
];

/// Toplam beklenen ilan: 7+2+1+1+3+2+3+7+3+1 = 30
export const TOTAL_EXPECTED_LOADS = FIXTURES.reduce(
  (sum, f) => sum + f.expectedCount,
  0,
);
