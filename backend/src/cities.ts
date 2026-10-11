// Türkiye'nin 81 ili. Regex ön filtre + Gemini schema için kullanılır.

export const TR_CITIES: readonly string[] = [
  'Adana', 'Adıyaman', 'Afyonkarahisar', 'Ağrı', 'Amasya', 'Ankara', 'Antalya',
  'Artvin', 'Aydın', 'Balıkesir', 'Bilecik', 'Bingöl', 'Bitlis', 'Bolu', 'Burdur',
  'Bursa', 'Çanakkale', 'Çankırı', 'Çorum', 'Denizli', 'Diyarbakır', 'Edirne',
  'Elazığ', 'Erzincan', 'Erzurum', 'Eskişehir', 'Gaziantep', 'Giresun', 'Gümüşhane',
  'Hakkari', 'Hatay', 'Isparta', 'Mersin', 'İstanbul', 'İzmir', 'Kars', 'Kastamonu',
  'Kayseri', 'Kırklareli', 'Kırşehir', 'Kocaeli', 'Konya', 'Kütahya', 'Malatya',
  'Manisa', 'Kahramanmaraş', 'Mardin', 'Muğla', 'Muş', 'Nevşehir', 'Niğde', 'Ordu',
  'Rize', 'Sakarya', 'Samsun', 'Siirt', 'Sinop', 'Sivas', 'Tekirdağ', 'Tokat',
  'Trabzon', 'Tunceli', 'Şanlıurfa', 'Uşak', 'Van', 'Yozgat', 'Zonguldak', 'Aksaray',
  'Bayburt', 'Karaman', 'Kırıkkale', 'Batman', 'Şırnak', 'Bartın', 'Ardahan', 'Iğdır',
  'Yalova', 'Karabük', 'Kilis', 'Osmaniye', 'Düzce',
];

/// Türkçe karakterleri sadeleştir + lowercase. Regex eşlemesi için.
export function normalize(s: string): string {
  // İ'yi toLowerCase'den ÖNCE çevir: JS "İ".toLowerCase() → "i̇" (i + U+0307)
  // üretir ve "MANİSA"/"İZMİR" gibi büyük harfli il adları eşleşmez.
  return s
    .replace(/İ/g, 'i')
    .toLowerCase()
    .replace(/̇/g, '')
    .replace(/ı/g, 'i')
    .replace(/İ/g, 'i')
    .replace(/ş/g, 's')
    .replace(/Ş/g, 's')
    .replace(/ğ/g, 'g')
    .replace(/Ğ/g, 'g')
    .replace(/ü/g, 'u')
    .replace(/Ü/g, 'u')
    .replace(/ö/g, 'o')
    .replace(/Ö/g, 'o')
    .replace(/ç/g, 'c')
    .replace(/Ç/g, 'c');
}

export const NORMALIZED_CITIES = TR_CITIES.map(normalize);

/// Yaygın takma ad / kısaltma + bilinen BÜYÜK ilçeler → gerçek il adı.
/// (Lojistik WhatsApp mesajlarında sık geçen ilçeler il adı yerine geçebiliyor.)
export const CITY_ALIASES: Record<string, string> = {
  // İl kısaltmaları
  antep: 'Gaziantep',
  urfa: 'Şanlıurfa',
  maras: 'Kahramanmaraş',
  izmit: 'Kocaeli',
  afyon: 'Afyonkarahisar',
  ank: 'Ankara',
  ist: 'İstanbul',
  ists: 'İstanbul',
  izm: 'İzmir',
  adn: 'Adana',

  // Yaygın büyük ilçeler → il
  luleburgaz: 'Kırklareli',
  corlu: 'Tekirdağ',
  iskenderun: 'Hatay',
  dortyol: 'Hatay',
  antakya: 'Hatay',
  tarsus: 'Mersin',
  ceyhan: 'Adana',
  kadirli: 'Osmaniye',
  adapazari: 'Sakarya',
  hendek: 'Sakarya',
  kaynarca: 'Sakarya',
  elmadag: 'Ankara',
  sincan: 'Ankara',
  polatli: 'Ankara',
  dosemealti: 'Antalya',
  alanya: 'Antalya',
  manavgat: 'Antalya',
  salihli: 'Manisa',
  turgutlu: 'Manisa',
  solhan: 'Bingöl',
  cerkes: 'Çankırı',
  karacabey: 'Bursa',
  inegol: 'Bursa',
  gemlik: 'Bursa',
  mustafakemalpasa: 'Bursa',
  'm.k.pasa': 'Bursa',
  mkpasa: 'Bursa',
  bornova: 'İzmir',
  karsiyaka: 'İzmir',
  aliaga: 'İzmir',
  cigli: 'İzmir',
  bayrakli: 'İzmir',
  odemis: 'İzmir',
  unye: 'Ordu',
  fatsa: 'Ordu',
  atasehir: 'İstanbul',
  kadikoy: 'İstanbul',
  uskudar: 'İstanbul',
  pendik: 'İstanbul',
  beykoz: 'İstanbul',
  maltepe: 'İstanbul',
  tuzla: 'İstanbul',
  beylikduzu: 'İstanbul',
  esenyurt: 'İstanbul',
  bakirkoy: 'İstanbul',
  hadimkoy: 'İstanbul',
  gebze: 'Kocaeli',
  korfez: 'Kocaeli',
  derince: 'Kocaeli',
  cayirova: 'Kocaeli',
  bandirma: 'Balıkesir',
  edremit: 'Balıkesir',
  carsamba: 'Samsun',
  bafra: 'Samsun',
};

/// Normalize edilmiş kelime → gerçek il adı (il adı + takma ad listesinde)
export function resolveCity(normWord: string): string | null {
  const key = normWord.toLowerCase();
  // Önce 81 il
  const direct = TR_CITIES.find((c) => normalize(c).toLowerCase() === key);
  if (direct) return direct;
  // Sonra takma ad
  const alias = CITY_ALIASES[key];
  if (alias) return alias;
  return null;
}

/// Takma adlar dahil tüm il "token"ları (regex için).
export const ALL_CITY_TOKENS: string[] = [
  ...TR_CITIES.map((c) => normalize(c)),
  ...Object.keys(CITY_ALIASES),
];
