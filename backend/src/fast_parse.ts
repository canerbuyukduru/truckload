// Basit (düz paternli) TEK ilan mesajlarını Gemini'ye GİTMEDEN parse et.
// Multi-ilan, kısaltma, ilçe karışık mesajlarda null döner → Gemini'ye düşer.

import { ALL_CITY_TOKENS, normalize, resolveCity } from './cities.js';
import type {
  BodyType,
  ParsedLoad,
  PaymentType,
  VehicleType,
} from './types.js';

const VEHICLE_MAP: Record<string, VehicleType> = {
  tir: 'tir',
  kamyon: 'kamyon',
  kamyonet: 'kamyonet',
  cekici: 'cekici',
};
const BODY_MAP: Record<string, BodyType> = {
  tenteli: 'tenteli',
  kapali: 'kapali',
  acik: 'acik',
  frigo: 'frigo',
  damper: 'damper',
  lowbed: 'lowbed',
  sal: 'sal',
};

function escapeRegex(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

const CITY_RE = new RegExp(
  '\\b(' + ALL_CITY_TOKENS.map(escapeRegex).join('|') + ')\\b',
  'gi',
);
const TONNAGE_RE = /\b(\d+(?:[.,]\d+)?)\s*(?:ton|tonluk)\b/;
const PHONE_RE =
  /(?:\+?90)?[\s.()-]*0?5\d{2}[\s.()-]*\d{3}[\s.()-]*\d{2}[\s.()-]*\d{2}/g;
const VEHICLE_RE = /\b(tir|kamyon|kamyonet|cekici)\b/;
const BODY_RE = /\b(tenteli|kapali|acik|frigo|damper|lowbed|sal)\b/;
const PAYMENT_RE = /\b(pesin|vadeli|cek|senet|havale|kart|kapida)\b/;

function extractPrice(text: string): string | null {
  const unitRe =
    /\b\d{1,3}(?:[.,]?\d{3})*(?:[.,]\d+)?\s*(?:tl|lira|₺|\+?\s*kdv|euro|eur|dolar|usd)/i;
  const m1 = text.match(unitRe);
  if (m1) return m1[0].trim();

  const binRe = /\b\d{1,4}(?:[.,]\d+)?\s*(?:bin|k)\b/i;
  const m2 = text.match(binRe);
  if (m2) return m2[0].trim();

  // Fallback: 4-6 haneli sayı, telefon ve yıl değil.
  const withoutPhone = text.replace(PHONE_RE, ' ');
  const digitRe = /\b(\d{4,6})\b/g;
  for (const m of withoutPhone.matchAll(digitRe)) {
    const num = m[1];
    const n = parseInt(num, 10);
    if (num.length === 4 && n >= 1900 && n <= 2100) continue;
    if (n < 3000) continue;
    return num + ' TL';
  }
  return null;
}

function extractPhones(text: string): string[] {
  const phones: string[] = [];
  const seen = new Set<string>();
  for (const m of text.matchAll(PHONE_RE)) {
    const digits = m[0].replace(/\D/g, '').replace(/^90/, '');
    let normalized: string | null = null;
    if (digits.length === 10 && digits.startsWith('5')) normalized = '0' + digits;
    else if (digits.length === 11 && digits.startsWith('05')) normalized = digits;
    if (normalized && !seen.has(normalized)) {
      seen.add(normalized);
      phones.push(normalized);
    }
  }
  return phones;
}

function cityOriginal(normName: string): string | undefined {
  return resolveCity(normName) ?? undefined;
}

export function tryFastParse(text: string): ParsedLoad | null {
  if (!text || text.length < 15) return null;
  const t = normalize(text);

  const cityHits: string[] = [];
  const seen = new Set<string>();
  for (const m of t.matchAll(CITY_RE)) {
    const original = cityOriginal(m[1]);
    if (!original || seen.has(original)) continue;
    seen.add(original);
    cityHits.push(original);
  }
  // Multi-ilan şüphesi: 3+ farklı il → fast parse yetmez, Gemini'ye düş.
  if (cityHits.length < 2 || cityHits.length > 2) return null;

  // Multi-ilan oklu paternleri (⟶, ➡️, >>, =====) var mı?
  const arrowCount = (text.match(/➡️|→|⟶|=>|>>|⇒/g) || []).length;
  if (arrowCount >= 2) return null;

  const originCity = cityHits[0];
  const destCity = cityHits[1];

  const tonM = t.match(TONNAGE_RE);
  const vMatch = t.match(VEHICLE_RE);
  const bMatch = t.match(BODY_RE);
  const payMatch = t.match(PAYMENT_RE);
  const price = extractPrice(text);

  if (!tonM && !price && !vMatch && !bMatch) return null;

  const tonnage = tonM ? parseFloat(tonM[1].replace(',', '.')) : null;

  const vehicle_type: VehicleType | null =
    vMatch ? (VEHICLE_MAP[vMatch[1]] ?? null) : null;
  const body_type: BodyType | null =
    bMatch ? (BODY_MAP[bMatch[1]] ?? null) : null;

  let payment_type: PaymentType = 'belirtilmemis';
  if (payMatch) {
    const w = payMatch[1];
    if (w === 'pesin' || w === 'havale' || w === 'kart' || w === 'kapida') {
      payment_type = 'pesin';
    } else if (w === 'vadeli' || w === 'cek' || w === 'senet') {
      payment_type = 'vadeli';
    }
  }

  const contact_phones = extractPhones(text);

  return {
    origin_city: originCity,
    destination_city: destCity,
    vehicle_type,
    body_type,
    tonnage,
    price,
    payment_type,
    contact_phones: contact_phones.length > 0 ? contact_phones : null,
  };
}
