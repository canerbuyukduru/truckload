// Gemini ile WhatsApp mesajını yük ilan ARRAY'ine çevir.
// Bir mesajda birden fazla ilan olabilir (farklı rotalar, tek firma).
// responseMimeType=application/json + schema → saf JSON garantili.

import type { ParsedBatch } from './types.js';

const BASE_ENDPOINT = 'https://generativelanguage.googleapis.com/v1beta/models';
// Lite model structured-output'da destination alanını kayıp düşürüyor;
// chain'den çıkardık. Flash-latest ve 3.8-flash tam schema destekli.
const MODEL_CHAIN = ['gemini-flash-latest', 'gemini-3.8-flash'];

const SYSTEM_INSTRUCTION = `Sen YükBul backend parseresin. Türkiye yük taşımacılığı WhatsApp mesajlarını yapılandırılmış veriye çevirirsin.

GÖREV:
- Verilen mesajı incele. Bir mesajda BİRDEN FAZLA ilan olabilir.
- Yük ilanı yoksa: {"is_load": false, "loads": []} dön.
- İlan(lar) varsa: {"is_load": true, "loads": [...]} her ilan ayrı obje.

OK/ROTA MANTIĞI — ÇOK ÖNEMLİ:
- Mesajda "➡️" / "→" / "⇒" / "..." / "-" gibi ayraçlar varsa, BU bir rota göstergesidir.
- Her satır/bloktaki "A ➡️ B" veya "A - B" için: A=origin, B=destination.
- "A dan B ye", "ADANDAN KONYAYA", "A YOLUNDAN B YE" paternlerinde: A=origin (-dan/-den eki), B=destination (-a/-e eki).
- "İSKENDERUNDAN ANTEP" → origin=Hatay (İskenderun'un ili), destination=Gaziantep.
- "A B" (sadece boşlukla ayrılmış iki şehir) → ilki origin, ikincisi destination.
- destination_city HER İLAN için ZORUNLU çıkar — tam metni oku, ikinci şehri atlama.

KURALLAR — Her ilan için:
- origin_city, destination_city: Türkiye'nin 81 il adından biri (ör. "İstanbul", "Ankara", "Şanlıurfa"). Türkiye dışı destinasyon ASLA kullanma.
- İl kısaltma/takma adları (ZORUNLU çevirisi):
  * "ANK" / "Ank" → Ankara
  * "İst" / "İST" / "ist" → İstanbul
  * "İzm" / "İZM" → İzmir
  * "ADN" → Adana
  * "Antep" / "ANTEP" → Gaziantep
  * "Urfa" / "URFA" → Şanlıurfa
  * "Maraş" / "MARAŞ" → Kahramanmaraş
  * "İzmit" / "İZMİT" → Kocaeli
  * "Afyon" / "AFYON" → Afyonkarahisar
- "Avrupa" veya "İst. Avrupa" veya "İST AVRUPA" veya "İst Avrupa" → "İstanbul" + district = "Avrupa Yakası". (YURTDIŞI DEĞİL, İstanbul Avrupa yakası!)
- "Anadolu" veya "İst. Anadolu" veya "İst Anadolu" → "İstanbul" + district = "Anadolu Yakası".
- İlçe → il eşlemesi (bilinen önemli ilçeler):
  * "M.k.paşa" / "Mkpaşa" → İl: Bursa, İlçe: Mustafakemalpaşa
  * "Y.şehir" / "Yşehir" → İl: Bursa, İlçe: Yenişehir (Bursa'nın ilçesi; "Mersin Yenişehir" ise İl=Mersin)
  * "Dörtyol" → İl: Hatay, İlçe: Dörtyol
  * "İskenderun" / "İSKENDERUN" → İl: Hatay, İlçe: İskenderun
  * "Ataşehir" / "Kadıköy" / "Üsküdar" / "Pendik" / "Beykoz" → İl: İstanbul (Anadolu Yakası)
  * "Beylikdüzü" / "Esenyurt" / "Bakırköy" / "Hadımköy" → İl: İstanbul (Avrupa Yakası)
  * "Bornova" / "Karşıyaka" / "Aliağa" / "Çiğli" → İl: İzmir
  * "Ünye" / "Fatsa" → İl: Ordu
  * "Marmara Ereğlisi" / "Çorlu" → İl: Tekirdağ
  * "Lüleburgaz" → İl: Kırklareli
  * "Tarsus" → İl: Mersin
  * "Ceyhan" → İl: Adana
  * "Kadirli" → İl: Osmaniye
  * "Adapazarı" → İl: Sakarya
  * "Hendek" / "Kaynarca" → İl: Sakarya
  * "Elmadağ" / "Sincan" / "Polatlı" → İl: Ankara
  * "Döşemealtı" / "Alanya" / "Manavgat" → İl: Antalya
  * "Salihli" → İl: Manisa
  * "Solhan" → İl: Bingöl
  * "Çerkeş" → İl: Çankırı
  * "Karacabey" → İl: Bursa
- Hiçbir eşleme bulamazsan bile mantıklı tahmin yap (il adı Türkiye'nin 81 ilinden biri olmalı); yoksa null.
- vehicle_type: tir | kamyon | kamyonet | cekici | diger. "10 teker" → kamyon. "F-Max" / "çekici" → cekici. "KS Dorse", "Kısa Dorse", "1360", "1360TR", "13.60" → tir (DORSE/TIR BOYU demek, tonaj DEĞİL). Bilinmiyor → null.
- body_type: tenteli | kapali | acik | frigo | damper | lowbed | sal | diger. "KS" (kısa dorse) → kapali. Bilinmiyor → null.
- tonnage: TON cinsinden sayı. "20 ton" → 20. "3.750 KG" → 3.75 (kg/1000). "15.5 ton" → 15.5. "13.60" ASLA tonaj DEĞİL (dorse boyu). Yoksa null.
- price: ORİJİNAL metin. "40.000 TL", "40 bin", "40k", "25 bin lira". Yoksa null.
- payment_type: pesin | vadeli | belirtilmemis. "peşindir" / "peşin" / "havale" → pesin.
- load_type: Yük cinsi/ambalaj (ör. "küspe", "mısır", "palet", "dondurma", "koli", "sac", "rulo"). Yoksa null.
- pickup_date: Yükleme zamanı serbest metin (ör. "yarın (perşembe)", "hemen", "aynı gün"). Yoksa null.
- contact_phones: Mesajdaki TÜM Türkiye GSM numaraları, 11 haneli "05XXXXXXXXX" formatında LİSTE olarak. "0 532 123 45 67" / "+90 532 123 45 67" / "0532-123-45-67" / "532 123 45 67" hepsi "05321234567".
  BİR MESAJDAKİ TÜM TELEFONLARI HER İLANA EKLE (hepsi aynı firmanın contact'ı).

Belirsizse null bırak, UYDURMA.

ÖRNEK 1 (çoklu ilan):
Mesaj:
"❄️ Açar Lojistik ❄️
YARIN(PERŞEMBE) YÜKLEME
Bolu ➡️ Avrupa (Frigo Kamyon)
Hatay ➡️ İzmir (Frigo Tır)
+90 501 321 31 00
+90 543 683 87 33"
Çıktı:
{"is_load":true,"loads":[
  {"origin_city":"Bolu","destination_city":"İstanbul","destination_district":"Avrupa Yakası","vehicle_type":"kamyon","body_type":"frigo","pickup_date":"yarın (perşembe)","contact_phones":["05013213100","05436838733"]},
  {"origin_city":"Hatay","destination_city":"İzmir","vehicle_type":"tir","body_type":"frigo","pickup_date":"yarın (perşembe)","contact_phones":["05013213100","05436838733"]}
]}

ÖRNEK 2 (kg + ilçe + çoklu rota):
Mesaj:
"HATAY-DÖRTYOL ➡️ MARMARA EREĞLİSİ   3 PALET 3.750 KG   0 532 632 69 58
HATAY-DÖRTYOL ➡️ ATAŞEHİR   1 PALET 200 KG   0 532 632 69 58"
Çıktı:
{"is_load":true,"loads":[
  {"origin_city":"Hatay","origin_district":"Dörtyol","destination_city":"Tekirdağ","destination_district":"Marmara Ereğlisi","tonnage":3.75,"load_type":"palet","contact_phones":["05326326958"]},
  {"origin_city":"Hatay","origin_district":"Dörtyol","destination_city":"İstanbul","destination_district":"Ataşehir","tonnage":0.2,"load_type":"palet","contact_phones":["05326326958"]}
]}`;

const RESPONSE_SCHEMA = {
  type: 'object',
  properties: {
    is_load: { type: 'boolean' },
    loads: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          origin_city: { type: 'string', nullable: true },
          origin_district: { type: 'string', nullable: true },
          destination_city: { type: 'string', nullable: true },
          destination_district: { type: 'string', nullable: true },
          vehicle_type: {
            type: 'string',
            enum: ['tir', 'kamyon', 'kamyonet', 'cekici', 'diger'],
            nullable: true,
          },
          body_type: {
            type: 'string',
            enum: [
              'tenteli',
              'kapali',
              'acik',
              'frigo',
              'damper',
              'lowbed',
              'sal',
              'diger',
            ],
            nullable: true,
          },
          tonnage: { type: 'number', nullable: true },
          price: { type: 'string', nullable: true },
          payment_type: {
            type: 'string',
            enum: ['pesin', 'vadeli', 'belirtilmemis'],
            nullable: true,
          },
          load_type: { type: 'string', nullable: true },
          pickup_date: { type: 'string', nullable: true },
          contact_phones: {
            type: 'array',
            items: { type: 'string' },
            nullable: true,
          },
        },
      },
    },
  },
  required: ['is_load', 'loads'],
};

// Birden fazla key verildiyse çağrı sırası ile dönüşümlü kullan (free tier yastığı).
let _keyIndex = 0;
export function pickGeminiKey(keys: string[]): string {
  if (keys.length === 1) return keys[0];
  const k = keys[_keyIndex % keys.length];
  _keyIndex++;
  return k;
}

export async function parseWithGemini(
  text: string,
  apiKey: string,
): Promise<ParsedBatch> {
  const body = {
    systemInstruction: { parts: [{ text: SYSTEM_INSTRUCTION }] },
    contents: [{ role: 'user', parts: [{ text }] }],
    generationConfig: {
      responseMimeType: 'application/json',
      responseSchema: RESPONSE_SCHEMA,
      maxOutputTokens: 2048,
      temperature: 0.0,
    },
  };

  let lastError = '';
  for (const model of MODEL_CHAIN) {
    const url = `${BASE_ENDPOINT}/${model}:generateContent?key=${apiKey}`;
    for (let attempt = 0; attempt < 2; attempt++) {
      let resp: Response;
      try {
        resp = await fetch(url, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(body),
        });
      } catch (e) {
        lastError = `Ağ hatası: ${(e as Error).message}`;
        console.log(`[GEMINI] ${model} network err: ${lastError}`);
        break;
      }

      console.log(`[GEMINI] ${model} → HTTP ${resp.status}`);

      if (resp.ok) {
        const json = (await resp.json()) as {
          candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
        };
        const raw = json.candidates?.[0]?.content?.parts?.[0]?.text;
        if (!raw) throw new Error('Gemini boş cevap döndürdü');
        try {
          const parsed = JSON.parse(raw) as ParsedBatch;
          return parsed;
        } catch {
          throw new Error(`Gemini JSON parse edilemedi: ${raw.slice(0, 200)}`);
        }
      }

      const errText = (await resp.text()).slice(0, 200);
      lastError = `HTTP ${resp.status}: ${errText}`;

      if (resp.status === 429) {
        // Rate limit → quota minute window'u sıfırlansın: 20s. Sadece 1 retry.
        if (attempt === 0) {
          console.log(`[GEMINI] ${model} 429 → 20s bekleniyor…`);
          await new Promise((r) => setTimeout(r, 20000));
          continue;
        }
        break;
      }
      if (resp.status === 500 || resp.status === 503) {
        // Transient server hata → kısa bekle, 1 retry.
        if (attempt === 0) {
          await new Promise((r) => setTimeout(r, 2000));
          continue;
        }
        break;
      }
      break;
    }
  }

  throw new Error(`Gemini tüm modellerde başarısız → ${lastError}`);
}

// ─── Enumeration pass — splitter 1 blok verince ikinci şans ──────────────
// Küçük Gemini call'u: "Bu mesajda kaç ayrı ilan var?" — ucuz (maxOutput 256).
// count ≥ 2 çıkarsa parseWithGemini'ye FORCE_MULTI hint ile tekrar çağır,
// Gemini artık mesajı özetlemek yerine N adet obje üretmek zorunda.

const ENUM_INSTRUCTION = `Sen bir yük ilan sayma asistanısın. Verilen WhatsApp mesajında KAÇ TANE AYRI yük ilanı olduğunu söyle.

AYRI İLAN KRİTERLERİ:
- Farklı rota (ör. "Bolu→İstanbul" + "Hatay→İzmir" = 2 ilan)
- Aynı rota ama farklı yük cinsi (ör. "Antep→İstanbul küspe" + "Antep→İstanbul mısır" = 2 ilan)
- Her satırda ok (➡️, →, ⇒) veya tireli rota (A - B) var → her biri ayrı ilan
- Firma başlığı, "YÜKLEME YARIN", telefon numaraları İLAN SAYILMAZ.

Çıktı yalnızca sayı: {"count": N}. Belirsizse 1 dön.`;

const ENUM_SCHEMA = {
  type: 'object',
  properties: {
    count: { type: 'integer' },
  },
  required: ['count'],
};

export async function enumerateLoadCount(
  text: string,
  apiKey: string,
): Promise<number> {
  const body = {
    systemInstruction: { parts: [{ text: ENUM_INSTRUCTION }] },
    contents: [{ role: 'user', parts: [{ text }] }],
    generationConfig: {
      responseMimeType: 'application/json',
      responseSchema: ENUM_SCHEMA,
      maxOutputTokens: 128,
      temperature: 0.0,
    },
  };
  // Tek deneme, 429/503 → 1 kabul (fallback).
  for (const model of MODEL_CHAIN) {
    const url = `${BASE_ENDPOINT}/${model}:generateContent?key=${apiKey}`;
    try {
      const resp = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
      });
      console.log(`[ENUM] ${model} → HTTP ${resp.status}`);
      if (!resp.ok) continue;
      const json = (await resp.json()) as {
        candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
      };
      const raw = json.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!raw) continue;
      const parsed = JSON.parse(raw) as { count?: number };
      if (typeof parsed.count === 'number' && parsed.count > 0) {
        return Math.min(parsed.count, 20); // güvenlik tavanı
      }
    } catch {
      // yut, bir sonraki modele geç
    }
  }
  return 1;
}

/// FORCE_MULTI hint ile parseWithGemini — "biliyoruz N ilan var, hepsini üret" vurgusu.
export async function parseWithGeminiForceMulti(
  text: string,
  apiKey: string,
  expectedCount: number,
): Promise<ParsedBatch> {
  const hint = `\n\n⚠️ DİKKAT: Bu mesajda ${expectedCount} AYRI ilan var. "loads" dizisinde TAM OLARAK ${expectedCount} obje üret. HİÇBİRİNİ ATLAMA, ÖZETLEME YAPMA.\n`;
  return parseWithGemini(text + hint, apiKey);
}
