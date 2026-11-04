// backend/src/two_stage_parser.ts
// İki Aşamalı Anlama Mimarisi (Two-Stage Pipeline)
// 1. Aşama: Gemini mesajın TAMAMINI okur ve standart [ILAN] ... [/ILAN] formatında yazar.
// 2. Aşama: TypeScript kodu bu temiz metni %100 deterministik olarak ParsedLoad dizisine çevirir.

import type { ParsedLoad } from './types.js';
import { normalize, resolveCity } from './cities.js';
import { validateAndEnrichLoad, type ValidationResult } from './validator.js';

const BASE_ENDPOINT = 'https://generativelanguage.googleapis.com/v1beta/models';

let _keyIndex = 0;
export function pickGeminiKey(keys: string[]): string {
  if (keys.length === 1) return keys[0];
  const k = keys[_keyIndex % keys.length];
  _keyIndex++;
  return k;
}

export const SYSTEM_PROMPT = `Sen Türkiye lojistik ve yük taşımacılığı uzmanısın.
Sana WhatsApp lojistik gruplarından ve firmalardan gelen ham, dağınık mesajlar verilecek.

GÖREVİN:
Mesajı baştan sona dikkatlice oku ve anla. İçindeki TÜM yük ilanlarını tek tek ayıkla.
Her bir ilan için aşağıdaki STANDART ŞABLONU eksiksiz doldur.
Eğer mesajda yük ilanı YOKSA hiçbir şey yazma (boş bırak).

STANDART İLAN ŞABLONU:
[ILAN]
CIKIS_IL: [Türkiye'nin 81 ilinden biri]
CIKIS_ILCE: [Varsa ilçe adı, yoksa -]
VARIS_IL: [Türkiye'nin 81 ilinden biri]
VARIS_ILCE: [Varsa ilçe adı veya yaka, yoksa -]
ARAC: [tir | kamyon | kamyonet | cekici | diger | -]
KASA: [kapali | acik | damper | frigo | tenteli | lowbed | sal | diger | -]
TONAJ: [Mesajdaki ağırlığı BİRİMİYLE AYNEN yaz, örn: 3.750 KG, 1 TON, 24 ton, yoksa -]
YUK: [Yük cinsi örn: palet, küspe, mısır, koli, yoksa -]
FIYAT: [Metin olarak örn: 18.000 TL, yoksa -]
ODEME: [pesin | vadeli | belirtilmemis]
TARIH: [Yükleme zamanı örn: Yarın, Hemen, yoksa -]
TELEFONLAR: [05XXXXXXXXX formatında virgülle ayrılmış telefonlar]
ORIJINAL_METIN: [Bu ilana ait WhatsApp mesajındaki orijinal satır/paragraf kesiti, sadece bu yükle ilgili olan kısım]
[/ILAN]

KRİTİK LOJİSTİK KURALLARI:
1. ÇOKLU İLANLAR & TÜM ROTALAR:
   - Mesajda 5, 10, 15 rota olabilir ("➡️", "->", "...", "-", "/" veya alt alta satırlar ile).
   - HER BİR ROTA İÇİN AYRI BİR [ILAN] ... [/ILAN] BLOKU OLUŞTUR. ASLA ÖZETLEME YAPMA.
2. ORTAK TELEFONLAR & BAĞLAM:
   - Mesajın en başında veya en altında yazan iletişim telefonları, mesajdaki TÜM ilanlara aittir.
   - Her [ILAN] bloğunun TELEFONLAR alanına bu numaraları ekle.
3. KOPYALA-YAPIŞTIR TEKRARLARI (DUPLICATE):
   - Eğer mesajda aynı liste iki kez yapıştırılmışsa (WhatsApp forward hatası), sadece 1 kez listele.
4. İL VE İLÇE EŞLEŞTİRMELERİ (ÇOK ÖNEMLİ):
   - "Avrupa" / "İst. Avrupa" → CIKIS_IL veya VARIS_IL: İstanbul, İLCE: Avrupa Yakası
   - "Anadolu" / "İst. Anadolu" → CIKIS_IL veya VARIS_IL: İstanbul, İLCE: Anadolu Yakası
   - İlçe adlarını doğru illere bağla:
     * Dörtyol, İskenderun, Antakya → Hatay
     * Tarsus → Mersin
     * Ceyhan → Adana
     * Lüleburgaz → Kırklareli
     * Çorlu, Marmara Ereğlisi → Tekirdağ
     * Gebze, Dilovası, İzmit → Kocaeli
     * M.k.paşa, Karacabey, Gemlik, İnegöl → Bursa
     * Hendek, Adapazarı, Kaynarca → Sakarya
     * Salihli, Turgutlu, Akhisar → Manisa
     * Çerkeş → Çankırı
     * Solhan → Bingöl
     * Bornova, Aliağa, Çiğli → İzmir
     * Ünye, Fatsa → Ordu
   - Şehir kısaltmaları: Antep→Gaziantep, Urfa→Şanlıurfa, Maraş→Kahramanmaraş, Afyon→Afyonkarahisar.
5. ARAÇ, KASA VE TONAJ BİLGİSİ:
   - "13.60", "KS", "Kısa Dorse" ifadeleri TONAJ DEĞİLDİR; dorse/araç boyudur → ARAC: tir, KASA: kapali/tenteli.
   - "10 teker", "Kırkayak" → ARAC: kamyon (bunlar YUK değildir).
   - Ağırlığı DÖNÜŞTÜRME, birimiyle aynen yaz: "3.750 KG" → TONAJ: 3.750 KG, "1 TON" → TONAJ: 1 TON.
6. ÇOKLU VARIŞ ("+" İLE BİRLEŞİK DURAKLAR):
   - "Hatay ➡️ İzmir + Bandırma" veya "Eskişehir➡️Afyon+Antalya" TEK araçla iki durağa teslimattır → TEK [ILAN] yaz, ASLA bölme.
   - VARIS_IL = "+" işaretinden ÖNCEKİ İLK şehir (örn: İzmir, Afyonkarahisar).
   - VARIS_ILCE = "+ <ikinci durak> uğramalı" (örn: "+ Bandırma uğramalı", "+ Antalya uğramalı").
7. TELEFON NUMARASI FORMATI:
   - Tüm telefon numaralarını 11 haneli "05XXXXXXXXX" formatına getir (örn: 05326326958).
8. ORİJİNAL İLAN KESİTİ (ORIJINAL_METIN):
   - Bir mesajda birden çok yük ilanı varsa, ORIJINAL_METIN alanına SADECE o ilana ait olan orijinal satırı/paragrafı yaz (ve varsa iletişim numarasını ekle).
   - ASLA diğer ilanları bu ilanın metnine dahil etme! Sadece ilgili ilanın satırını kesip yaz.
9. ADET BİLGİSİ (ÇOK ÖNEMLİ):
   - Mesajda "2 adet tır", "3 araç", "2 tane tenteli", "2 kapak 13.60" gibi adet belirtilmişse:
   - Kaç adet araç isteniyorsa O KADAR AYRI [ILAN] ... [/ILAN] BLOKU ÇIKAR!
   - Örneğin "Konya - İstanbul 2 adet tenteli tır" için 2 adet [ILAN] bloğu oluştur.
10. İLÇE VE KISALTMALARIN TAM VE DÜZGÜN TÜRKÇE HALİ:
   - İlçe adlarındaki kısaltmaları ASLA kısaltma olarak bırakma, resmi tam adını yaz:
     * "M.k.paşa" ➔ "Mustafakemalpaşa"
     * "Y.şehir" ➔ "Yenişehir"
     * "İst. Avrupa" ➔ "Avrupa Yakası"
     * "İst. Anadolu" ➔ "Anadolu Yakası"
   - İlanın açıklamasındaki ve metnindeki bariz yazım hatalarını düzelterek temiz, akıcı Türkçeyle yaz.`;

// ─── 2. Aşama: Standart Ara Metni JSON / ParsedLoad'a Çevirici ───────────────

/// Ham ağırlık metni → ton. Birim dönüşümü modelde değil burada (LLM'ler
/// "3.750 KG"yi 3,75 kg sanıp 0.00375 yazıyordu).
/// "3.750 KG" → 3.75, "200 KG" → 0.2, "1 TON" → 1, "3,5 ton" → 3.5, "3750" → 3.75
export function parseTonnage(raw: string): number | null {
  const s = raw.toUpperCase();
  const m = s.match(/\d+(?:[.,]\d+)*/);
  if (!m) return null;
  let numStr = m[0];
  const isKg = /\bK(G|ILO)/.test(s) || /\d\s*KG/.test(s);

  if (/^\d{1,3}(\.\d{3})+$/.test(numStr) && !/TON/.test(s)) {
    numStr = numStr.replace(/\./g, ''); // TR binlik ayırıcı: 3.750 → 3750
  } else {
    numStr = numStr.replace(',', '.');
  }
  let num = parseFloat(numStr);
  if (isNaN(num) || num <= 0) return null;

  if (isKg || num >= 100) num = num / 1000; // birimsiz ≥100 → kg kabul et
  num = parseFloat(num.toFixed(2));
  return num > 0 && num <= 100 ? num : null;
}

export function cleanDistrictName(name: string | null | undefined): string | null {
  if (!name || name.trim() === '-' || name.trim().toLowerCase() === 'yok') return null;
  let s = name.trim();
  const lower = s.toLowerCase().replace(/['’]/g, '');

  const map: Record<string, string> = {
    'm.k.pasa': 'Mustafakemalpaşa',
    'm.k.paşa': 'Mustafakemalpaşa',
    'm.kemalpasa': 'Mustafakemalpaşa',
    'm.kemalpaşa': 'Mustafakemalpaşa',
    'mkpasa': 'Mustafakemalpaşa',
    'mkpaşa': 'Mustafakemalpaşa',
    'y.sehir': 'Yenişehir',
    'y.şehir': 'Yenişehir',
    'ysehir': 'Yenişehir',
    'yşehir': 'Yenişehir',
    'ist. avrupa': 'Avrupa Yakası',
    'ist avrupa': 'Avrupa Yakası',
    'avrupa': 'Avrupa Yakası',
    'ist. anadolu': 'Anadolu Yakası',
    'ist anadolu': 'Anadolu Yakası',
    'anadolu': 'Anadolu Yakası',
    'k.bakkalkoy': 'Küçükbakkalköy',
    'k.bakkalköy': 'Küçükbakkalköy',
    'b.cekmece': 'Büyükçekmece',
    'b.çekmece': 'Büyükçekmece',
    'k.cekmece': 'Küçükçekmece',
    'k.çekmece': 'Küçükçekmece',
    'aliaga': 'Aliağa',
    'cigli': 'Çiğli',
    'cerkes': 'Çerkeş',
    'corlu': 'Çorlu',
    'cerkezkoy': 'Çerkezköy',
  };

  for (const [k, v] of Object.entries(map)) {
    if (lower === k || lower.startsWith(k + ' ') || lower.endsWith(' ' + k)) {
      return v;
    }
  }
  return s;
}

function extractQuantity(originalText: string, blockContent: string): number {
  const combined = `${blockContent} ${originalText}`.toLowerCase();
  // "2 adet", "3 tane", "2 tır", "3 araç", "2 kapak", "4 adet 13.60"
  const m = combined.match(/\b([2-9])\s*(?:adet|tane|arac|araç|tir|tır|kamyon|dorse|kapak)\b/i);
  if (m) {
    const qty = parseInt(m[1], 10);
    if (qty >= 2 && qty <= 10) return qty;
  }
  return 1;
}

export function parseTemplateText(rawTemplateText: string): ParsedLoad[] {
  const loads: ParsedLoad[] = [];
  const ilanBlockRegex = /\[ILAN\]([\s\S]*?)\[\/ILAN\]/gi;

  let match: RegExpExecArray | null;
  while ((match = ilanBlockRegex.exec(rawTemplateText)) !== null) {
    const blockContent = match[1];
    const parsed = parseSingleBlock(blockContent);
    if (parsed) {
      // ADET KONTROLÜ (Item 3):
      const count = extractQuantity(parsed.original_text, blockContent);
      for (let i = 0; i < count; i++) {
        loads.push(i === 0 ? parsed : {
          ...parsed,
          original_text: count > 1 ? `${parsed.original_text} (Araç ${i + 1}/${count})` : parsed.original_text,
        });
      }
    }
  }

  return loads;
}

function parseSingleBlock(block: string): ParsedLoad | null {
  const lines = block.split(/\r?\n/);
  const data: Record<string, string> = {};

  for (const line of lines) {
    const colonIdx = line.indexOf(':');
    if (colonIdx === -1) continue;
    const key = line.slice(0, colonIdx).trim().toUpperCase();
    const value = line.slice(colonIdx + 1).trim();
    if (value && value !== '-') {
      data[key] = value;
    }
  }

  // Zorunlu alanlar: CIKIS_IL veya VARIS_IL olmalı
  const rawOriginCity = data['CIKIS_IL'];
  const rawOriginDistrict = data['CIKIS_ILCE'];
  const rawDestCity = data['VARIS_IL'];
  const rawDestDistrict = data['VARIS_ILCE'];

  if (!rawOriginCity && !rawDestCity) {
    return null; // Rota yoksa geç
  }

  // Şehirleri doğrula
  const originCity = rawOriginCity ? resolveCity(normalize(rawOriginCity)) ?? rawOriginCity : null;
  const destCity = rawDestCity ? resolveCity(normalize(rawDestCity)) ?? rawDestCity : null;

  const tonnage = data['TONAJ'] ? parseTonnage(data['TONAJ']) : null;

  // Araç tipi
  const validVehicles = ['tir', 'kamyon', 'kamyonet', 'cekici', 'diger'];
  const rawVehicle = data['ARAC']?.toLowerCase();
  const vehicleType = validVehicles.includes(rawVehicle ?? '') ? (rawVehicle as ParsedLoad['vehicle_type']) : null;

  // Kasa tipi
  const validBodies = ['kapali', 'acik', 'damper', 'frigo', 'tenteli', 'lowbed', 'sal', 'diger'];
  const rawBody = data['KASA']?.toLowerCase();
  const bodyType = validBodies.includes(rawBody ?? '') ? (rawBody as ParsedLoad['body_type']) : null;

  // Ödeme tipi
  const validPayments = ['pesin', 'vadeli', 'belirtilmemis'];
  const rawPayment = data['ODEME']?.toLowerCase();
  const paymentType = validPayments.includes(rawPayment ?? '') ? (rawPayment as ParsedLoad['payment_type']) : 'belirtilmemis';

  // Telefonlar
  const phones: string[] = [];
  if (data['TELEFONLAR']) {
    const phoneCandidates = data['TELEFONLAR'].split(/[,;\s/]+/);
    for (const cand of phoneCandidates) {
      const digits = cand.replace(/\D/g, '');
      let normalizedPhone: string | null = null;
      if (digits.length === 11 && digits.startsWith('05')) {
        normalizedPhone = digits;
      } else if (digits.length === 10 && digits.startsWith('5')) {
        normalizedPhone = `0${digits}`;
      } else if (digits.length === 12 && digits.startsWith('905')) {
        normalizedPhone = `0${digits.slice(2)}`;
      }
      if (normalizedPhone && !phones.includes(normalizedPhone)) {
        phones.push(normalizedPhone);
      }
    }
  }

  // Orijinal metin kesiti
  const rawTextMatch = block.match(/ORIJINAL_METIN:\s*([\s\S]*?)(?=\n[A-Z_]+:|$)/i);
  const rawText = rawTextMatch && rawTextMatch[1].trim() !== '-'
    ? rawTextMatch[1].trim()
    : (data['ORIJINAL_METIN'] && data['ORIJINAL_METIN'] !== '-' ? data['ORIJINAL_METIN'] : null);

  return {
    origin_city: originCity,
    origin_district: cleanDistrictName(rawOriginDistrict),
    destination_city: destCity,
    destination_district: cleanDistrictName(rawDestDistrict),
    vehicle_type: vehicleType,
    body_type: bodyType,
    tonnage: tonnage,
    price: data['FIYAT'] ?? null,
    payment_type: paymentType ?? 'belirtilmemis',
    load_type: data['YUK'] ?? null,
    pickup_date: data['TARIH'] ?? null,
    contact_phones: phones,
    raw_text: rawText,
  };
}

const SLEEP = (ms: number) => new Promise((r) => setTimeout(r, ms));

export interface PipelineResult {
  rawTemplate: string;
  loads: ParsedLoad[];
  validations: ValidationResult[];
}

// ─── 1. Aşama: Gemini Çağrısı (Tek Seferde Tüm Mesaj + Otomatik Yeniden Deneme) ────

// 2. + 3. Aşama: şablon metni → ParsedLoad[] → validator.
function processTemplate(rawText: string): PipelineResult {
  const rawLoads = parseTemplateText(rawText);
  const validations: ValidationResult[] = [];
  const validatedLoads: ParsedLoad[] = [];

  for (const rawLoad of rawLoads) {
    const v = validateAndEnrichLoad(rawLoad);
    validations.push(v);
    if (v.isValid) {
      validatedLoads.push(v.enrichedLoad);
    } else {
      console.warn(`[VALIDATOR] Güven skoru düşük ilan elendi: ${v.issues.join(' | ')}`);
    }
  }

  return { rawTemplate: rawText, loads: validatedLoads, validations };
}

// OpenAI-uyumlu /chat/completions çağrısı (OmniRoute, Groq...).
// Hata olursa null döner → çağıran bir sonraki sağlayıcıya düşer.
async function callOpenAICompat(
  label: string,
  baseUrl: string,
  model: string,
  apiKey: string | undefined,
  text: string,
): Promise<string | null> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  if (apiKey) headers.Authorization = `Bearer ${apiKey}`;

  const body = JSON.stringify({
    model,
    messages: [
      { role: 'system', content: SYSTEM_PROMPT },
      { role: 'user', content: text },
    ],
    // Groq max_tokens'ı TPM limitinden (free: 8000) düşer → reasoning + ~15 ilan için yeterli, limiti zorlamaz.
    max_tokens: 4096,
    temperature: 0.1,
  });

  try {
    let res = await fetch(`${baseUrl.replace(/\/$/, '')}/chat/completions`, { method: 'POST', headers, body });
    // 429 (dakikalık limit) → retry-after kadar bekle (en fazla 30sn), 1 kez tekrar dene.
    if (res.status === 429) {
      const waitSec = Math.min(Number(res.headers.get('retry-after')) || 15, 30);
      console.warn(`[${label}] ${model} HTTP 429 → ${waitSec}sn bekleniyor…`);
      await SLEEP(waitSec * 1000);
      res = await fetch(`${baseUrl.replace(/\/$/, '')}/chat/completions`, { method: 'POST', headers, body });
    }
    if (!res.ok) {
      const errText = await res.text();
      console.warn(`[${label}] ${model} HTTP ${res.status}: ${errText.slice(0, 200)}`);
      return null;
    }
    const json = (await res.json()) as any;
    const rawText: string = json.choices?.[0]?.message?.content ?? '';
    if (!rawText) {
      console.warn(`[${label}] ${model} boş cevap`);
      return null;
    }
    console.log(`[${label}] ${model} → ${json.model ?? '?'} OK`);
    return rawText;
  } catch (e: any) {
    console.warn(`[${label}] network hatası: ${e.message}`);
    return null;
  }
}

// Gemini kotası dolunca / çökünce Groq'a düş (GROQ_API_KEY tanımlıysa).
async function callGroq(text: string): Promise<string | null> {
  const key = process.env.GROQ_API_KEY;
  if (!key) return null;
  const model = process.env.GROQ_MODEL || 'openai/gpt-oss-120b';
  return callOpenAICompat('GROQ', 'https://api.groq.com/openai/v1', model, key, text);
}

export async function parseWithGeminiTemplate(
  text: string,
  apiKey: string,
): Promise<PipelineResult> {
  // 1) Groq Turbo (LPU hızlandırıcı — 0.5-1 sn ultra hızlı yanıt)
  if (process.env.GROQ_API_KEY) {
    try {
      const groqText = await callGroq(text);
      if (groqText !== null && groqText.includes('[ILAN]')) {
        console.log('[PARSER] Groq Turbo ile 1 sn altında başarıyla ayrıştırıldı ⚡');
        return processTemplate(groqText);
      }
    } catch (e: any) {
      console.warn('[PARSER] Groq geçici hata, Gemini deneniyor:', e.message);
    }
  }

  // 2) OmniRoute gateway (OMNIROUTE_URL tanımlıysa)
  if (process.env.OMNIROUTE_URL) {
    const omniText = await callOpenAICompat(
      'OMNIROUTE',
      process.env.OMNIROUTE_URL,
      process.env.OMNIROUTE_MODEL || 'auto',
      process.env.OMNIROUTE_API_KEY,
      text,
    );
    if (omniText !== null) return processTemplate(omniText);
  }

  // 3) Doğrudan Gemini (Flash modelleri)
  try {
    return await callGeminiDirect(text, apiKey);
  } catch (e) {
    const groqText = await callGroq(text);
    if (groqText !== null) return processTemplate(groqText);
    throw e;
  }
}

async function callGeminiDirect(text: string, apiKey: string): Promise<PipelineResult> {
  const body = {
    systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
    contents: [{ role: 'user', parts: [{ text }] }],
    generationConfig: {
      maxOutputTokens: 2048,
      temperature: 0.1, // Düşük sıcaklık — tutarlı ve kesin şablon üretimi
    },
  };

  const models = ['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-1.5-flash', 'gemini-flash-latest'];
  let lastError = '';

  for (const model of models) {
    const url = `${BASE_ENDPOINT}/${model}:generateContent?key=${apiKey}`;

    // Her model için 503 veya 429 durumunda 2 deneme hakkı
    for (let attempt = 0; attempt < 2; attempt++) {
      try {
        const res = await fetch(url, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(body),
        });

        if (res.status === 503 || res.status === 429) {
          const errText = await res.text();
          lastError = `${model} HTTP ${res.status}: ${errText}`;
          console.warn(`[GEMINI] ${model} HTTP ${res.status} (deneme ${attempt + 1}/2). 2.5sn sonra tekrar deneniyor...`);
          await SLEEP(2500);
          continue;
        }

        if (!res.ok) {
          const errText = await res.text();
          lastError = `${model} HTTP ${res.status}: ${errText}`;
          break; // Diğer modele geç
        }

        const json = (await res.json()) as any;
        const rawText = json.candidates?.[0]?.content?.parts?.[0]?.text ?? '';

        return processTemplate(rawText);
      } catch (e: any) {
        lastError = `${model} network hatası: ${e.message}`;
        await SLEEP(1500);
      }
    }
  }

  throw new Error(`Gemini çağrısı başarısız oldu: ${lastError}`);
}

