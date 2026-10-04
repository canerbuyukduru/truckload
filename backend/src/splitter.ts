// Çok-ilanlı WhatsApp mesajlarını ilan bloklarına böl.
//
// Lojistik mesajları tipik olarak şöyle gelir:
//
//   [HEADER]  (firma başlığı, "YARIN YÜKLEME" gibi ortak context)
//   Rota 1 (ok veya tire ile)
//   Rota 2
//   Rota 3
//   [FOOTER]  (telefonlar, iletişim, imza)
//
// Her rota satırını AYRI blok yap + header + footer ekle (ortak context'i taşı).
// Gemini bu bloku tek-ilan olarak sağlıklı parse eder.
//
// 1 blok veya 0 ok paterni → mesajı olduğu gibi tek blok döndür.

const ARROW_RE = /➡️|⟶|⇒|→|=>|>>|➜|⇨/u;
// "Şehir1 - Şehir2" / "Şehir1 / Şehir2" / "Şehir1 Şehir2" tireli rota ayracı
// (tek sayı tirelerini elemek için her iki tarafta en az 2 harf arıyoruz).
const DASH_ROUTE_RE = /\b[\p{L}][\p{L}.]{1,}\s*[-/]\s*[\p{L}][\p{L}.]{1,}/u;

/// Blok: bir ilana karşılık gelen (header + rota satırı + footer) birleşik metin.
export interface IlanBlock {
  /// Gemini'ye yollanacak nihai metin (header + bu satır + footer)
  text: string;
  /// Orijinal mesajdaki satır — logging için
  anchor: string;
}

/// Mesajdan ilan bloklarını üret. Tek blok dönerse mesajın tamamını tek Gemini çağrısıyla işle.
export function splitIntoBlocks(text: string): IlanBlock[] {
  const lines = text
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l.length > 0);

  if (lines.length === 0) return [{ text, anchor: text }];

  // 1) Ok içeren satırları işaretle — bunlar "ana rota" adayları.
  const arrowIdx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (ARROW_RE.test(lines[i])) arrowIdx.push(i);
  }

  // 2) Ok yoksa ama birden fazla "A - B" paterni varsa onları ilan say.
  if (arrowIdx.length === 0) {
    const dashIdx: number[] = [];
    for (let i = 0; i < lines.length; i++) {
      if (DASH_ROUTE_RE.test(lines[i])) dashIdx.push(i);
    }
    // 2+ dash-rota varsa parçala, değilse tek blok.
    if (dashIdx.length >= 2) return buildBlocks(lines, dashIdx);
    return [{ text, anchor: text }];
  }

  // 3) Tek ok → tek ilan, bütün mesaj tek bloka gider.
  if (arrowIdx.length === 1) return [{ text, anchor: text }];

  // 4) 2+ ok → her ok satırı ayrı blok, header+footer ortak.
  return buildBlocks(lines, arrowIdx);
}

function buildBlocks(lines: string[], routeIdx: number[]): IlanBlock[] {
  const first = routeIdx[0];
  const last = routeIdx[routeIdx.length - 1];

  // Header: ilk rota satırının üstü (firma başlığı, tarih etiketi).
  const headerLines = lines.slice(0, first);
  // Footer: son rota satırının altı (telefonlar, imza).
  const footerLines = lines.slice(last + 1);

  // Rota satırları arası "ara açıklamalar" (örn. "YARIN YÜKLEME:" gibi bir sub-header)
  // basitlik adına context'e dahil etmiyoruz — Gemini zaten header'ı görecek.

  const header = headerLines.join('\n');
  const footer = footerLines.join('\n');

  const blocks: IlanBlock[] = [];
  for (const idx of routeIdx) {
    const routeLine = lines[idx];
    const parts: string[] = [];
    if (header) parts.push(header);
    parts.push(routeLine);
    if (footer) parts.push(footer);
    blocks.push({ text: parts.join('\n'), anchor: routeLine });
  }
  return blocks;
}
