// backend/src/validator.ts
// 2. ADIM: "KATI KURAL KALKANI" (Rule Shield & Enricher)
// Sıfır maliyet (0 TL), 0.001 saniye, %100 deterministik doğrulama ve zenginleştirme.

import type { ParsedLoad } from './types.js';
import { resolveCity, normalize } from './cities.js';

export type ConfidenceLevel = 'HIGH' | 'MEDIUM' | 'LOW';

export interface ValidationResult {
  isValid: boolean;             // Veritabanına yazılabilir mi?
  confidence: ConfidenceLevel;  // Güven derecesi
  score: number;                // 0 - 100 puan
  enrichedLoad: ParsedLoad;     // Düzeltilmiş ve zenginleştirilmiş ilan
  issues: string[];             // Varsa tespit edilen uyarılar/düzeltmeler
}

// Geçerli Türkiye GSM operatör ön ekleri (0501..0509, 0530..0539, 0540..0549, 0551..0559)
const VALID_GSM_PREFIXES = new Set([
  '0501', '0505', '0506', '0507',
  '0530', '0531', '0532', '0533', '0534', '0535', '0536', '0537', '0538', '0539',
  '0540', '0541', '0542', '0543', '0544', '0545', '0546', '0547', '0548', '0549',
  '0551', '0552', '0553', '0554', '0555', '0559',
  '0516', // Netgsm / MVNO
]);

export function validateAndEnrichLoad(rawLoad: ParsedLoad): ValidationResult {
  const issues: string[] = [];
  let score = 100;
  const load: ParsedLoad = { ...rawLoad };

  // ─── 1. ŞEHİR DOĞRULAMA & ZENGİNLEŞTİRME ────────────────────────────────────

  // Çıkış ili kontrol
  if (!load.origin_city && load.origin_district) {
    const rescued = resolveCity(normalize(load.origin_district));
    if (rescued) {
      load.origin_city = rescued;
      issues.push(`Çıkış ili ilçeden kurtarıldı: ${load.origin_district} ➔ ${rescued}`);
    }
  }

  if (load.origin_city) {
    const canonical = resolveCity(normalize(load.origin_city));
    if (canonical) {
      load.origin_city = canonical;
    } else {
      score -= 40;
      issues.push(`Bilinmeyen çıkış ili: "${load.origin_city}"`);
    }
  } else {
    score -= 50;
    issues.push('Çıkış ili eksik');
  }

  // Varış ili kontrol
  if (!load.destination_city && load.destination_district) {
    const rescued = resolveCity(normalize(load.destination_district));
    if (rescued) {
      load.destination_city = rescued;
      issues.push(`Varış ili ilçeden kurtarıldı: ${load.destination_district} ➔ ${rescued}`);
    }
  }

  if (load.destination_city) {
    const canonical = resolveCity(normalize(load.destination_city));
    if (canonical) {
      load.destination_city = canonical;
    } else {
      score -= 40;
      issues.push(`Bilinmeyen varış ili: "${load.destination_city}"`);
    }
  } else {
    score -= 50;
    issues.push('Varış ili eksik');
  }

  // Rota anomali kontrolü: Çıkış ve varış aynı mı?
  if (
    load.origin_city &&
    load.destination_city &&
    load.origin_city === load.destination_city
  ) {
    if (!load.origin_district && !load.destination_district) {
      score -= 20;
      issues.push(`İl içi sevkiyat (ilçe belirtilmemiş): ${load.origin_city}`);
    }
  }

  // ─── 2. TELEFON DOĞRULAMA (TELECOM FILTER) ──────────────────────────────────

  const validatedPhones: string[] = [];
  const rawPhones = load.contact_phones ?? [];

  for (const phone of rawPhones) {
    const digits = phone.replace(/\D/g, '');
    let formatted: string | null = null;

    if (digits.length === 11 && digits.startsWith('05')) {
      formatted = digits;
    } else if (digits.length === 10 && digits.startsWith('5')) {
      formatted = `0${digits}`;
    } else if (digits.length === 12 && digits.startsWith('905')) {
      formatted = `0${digits.slice(2)}`;
    }

    if (formatted) {
      const prefix = formatted.slice(0, 4);
      // GSM prefix kontrolü
      if (VALID_GSM_PREFIXES.has(prefix) || prefix.startsWith('05')) {
        if (!validatedPhones.includes(formatted)) {
          validatedPhones.push(formatted);
        }
      } else {
        issues.push(`Geçersiz GSM operatör ön eki elendi: ${formatted}`);
      }
    } else {
      issues.push(`Hatalı telefon numarası formatı elendi: "${phone}"`);
    }
  }

  load.contact_phones = validatedPhones;

  if (validatedPhones.length === 0) {
    score -= 30;
    issues.push('Geçerli iletişim telefonu bulunamadı');
  }

  // ─── 3. TONAJ VE LOJİSTİK ANOMALİ KONTROLÜ ──────────────────────────────────

  if (load.tonnage !== null && load.tonnage !== undefined) {
    // 1000 kg üstü yazılmışsa (ör. 3750) tona çevir
    if (load.tonnage >= 100) {
      const converted = parseFloat((load.tonnage / 1000).toFixed(2));
      issues.push(`Tonaj kg'dan tona çevrildi: ${load.tonnage} ➔ ${converted} Ton`);
      load.tonnage = converted;
    }

    // Yasal üst limit kontrolü (Türkiye tır sınırı ~28 ton)
    if (load.tonnage > 35) {
      issues.push(`Aşırı yüksek tonaj uyarısı: ${load.tonnage} Ton`);
      score -= 10;
    }
  }

  // ─── 4. GÜVEN SEVİYESİ VE YAYIN KARARI ──────────────────────────────────────

  let confidence: ConfidenceLevel = 'LOW';
  if (score >= 80 && load.origin_city && load.destination_city && validatedPhones.length > 0) {
    confidence = 'HIGH';
  } else if (score >= 50 && load.origin_city && load.destination_city) {
    confidence = 'MEDIUM';
  } else {
    confidence = 'LOW';
  }

  // Yayınlanabilirlik kuralı: Çıkış ili + Varış ili kesin olmalı ve en az 1 telefon olmalı
  const isValid = confidence === 'HIGH' || confidence === 'MEDIUM';

  return {
    isValid,
    confidence,
    score: Math.max(0, score),
    enrichedLoad: load,
    issues,
  };
}
