// Regex ön filtre: Gemini'ye alakasız sohbet gitmesin diye hızlı eleme.
// Mesaj yük ilanı GÖRÜNÜMÜNDE mi? Kesin karar Gemini'nin.
//
// Mantık: en az 1 Türkiye ili + (2+ şehir | ton | fiyat | lojistik kelime) → geç.
// 2 şehir tek başına geçer (origin-destination klasik ilan paterni).

import { ALL_CITY_TOKENS, normalize } from './cities.js';

function escapeRegex(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

const CITY_PATTERN = new RegExp(
  '\\b(?:' + ALL_CITY_TOKENS.map(escapeRegex).join('|') + ')\\b',
  'gi',
);
const TONNAGE_PATTERN = /\b\d+(?:[.,]\d+)?\s*(?:ton|tonluk|t)\b/;
const PRICE_PATTERN =
  /\b\d{3,}(?:[.,]\d{3})*(?:[.,]\d+)?\s*(?:tl|lira|₺|\+?\s*kdv|euro|eur|dolar|usd)\b/;
const LOAD_KEYWORDS =
  /\b(?:yuk|tasima|nakliye|sefer|parsiyel|komple|dolum|bosaltma|yukleme)\b/;
const VEHICLE_KEYWORDS = /\b(?:tir|kamyon|kamyonet|cekici|cekici)\b/;
const BODY_KEYWORDS =
  /\b(?:tenteli|kapali|acik|frigo|damper|lowbed|sal|dorse|silobas|rulo|palet|konteyner|sac)\b/;

export function looksLikeLoad(text: string): boolean {
  if (!text || text.length < 10) return false;
  const t = normalize(text);

  const cityHits = t.match(CITY_PATTERN) || [];
  const uniqueCities = new Set(cityHits).size;

  // 2+ farklı şehir → yüksek olasılıkla rota ilanı.
  if (uniqueCities >= 2) return true;

  const hasTon = TONNAGE_PATTERN.test(t);
  const hasPrice = PRICE_PATTERN.test(t);
  const hasLoadKw = LOAD_KEYWORDS.test(t);
  const hasVehicle = VEHICLE_KEYWORDS.test(t);
  const hasBody = BODY_KEYWORDS.test(t);

  // Şehir varsa 1 sinyal yeter.
  if (uniqueCities >= 1 && (hasTon || hasPrice || hasLoadKw || hasVehicle || hasBody)) {
    return true;
  }

  // Hiç şehir tanınamadıysa (örn. tüm isimler ilçe): 2+ güçlü sinyal → yine ilan.
  // Örn: "YÜKLEME, Frigo Tır, 05XX..." → yukleme + frigo + tir = 3 sinyal.
  const signals = [hasTon, hasPrice, hasLoadKw, hasVehicle, hasBody].filter(Boolean).length;
  return signals >= 2;
}
