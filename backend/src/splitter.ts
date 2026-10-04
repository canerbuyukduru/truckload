// Çok-ilanlı WhatsApp mesajlarını ilan bloklarına böl.
//
// Lojistik mesajları öngörülemeyen formatlarda gelir — splitter 6 farklı
// delimiter stratejisi ile ayrıştırmayı dener. İlki eşleşen kazanır.
//
// Hiyerarşi (en güvenilirden en aşağıya):
//   1. ARROW         — ➡️ → ⇒ ok karakteri (en net rota göstergesi)
//   2. NUMBERED      — "1.", "2.", "1)", "2)" ile başlayan satırlar
//   3. SEPARATOR     — ---, ===, ***, •••, ~~~ gibi ayraç satırları
//   4. DASH_ROUTE    — "Şehir1 - Şehir2" paterni (en az 2 adet)
//   5. PHONE_ANCHOR  — her ilan kendi GSM numarasıyla bitiyor
//   6. BLANK_LINE    — boş satırlarla ayrılmış birden fazla segment
//
// Hiçbir strateji 2+ blok vermezse tek blok döner.

const ARROW_RE = /➡️|⟶|⇒|→|=>|>>|➜|⇨/u;
// Nokta ayraçları: "…" (U+2026 ellipsis), "...", "...." gibi 3+ nokta dizisi
// "MANİSA SALİHLİ…BİNGÖL" veya "SAKARYA....İZMİR" rota göstergeleridir.
const DOT_ROUTE_RE = /…|\.{3,}/u;
const DASH_ROUTE_RE =
  /\b[\p{L}][\p{L}.]{1,}\s*[-/]\s*[\p{L}][\p{L}.]{1,}/u;
const NUMBERED_PREFIX_RE = /^\s*\(?\d{1,2}[.)\-:]\s+/;
const BULLET_PREFIX_RE = /^\s*[•*▪▫◦●○■►▸]\s+/;
const SEPARATOR_LINE_RE =
  /^(?:[-=_~.*•●★#]{3,}|[─━═╌╍]{3,})\s*$/u;
// Türkiye GSM: 05XX XXX XX XX, +90 5XX..., 5XX ... — telefon tespiti için
// (splitter boundary'si olarak; validation değil).
const PHONE_LIKE_RE =
  /(?:\+?90[\s.()-]*)?0?5\d{2}[\s.()-]*\d{3}[\s.()-]*\d{2}[\s.()-]*\d{2}/;

/// Blok: bir ilana karşılık gelen (header + rota içeriği + footer) birleşik metin.
export interface IlanBlock {
  /// Gemini'ye yollanacak nihai metin
  text: string;
  /// Orijinal mesajdaki anchor satırı — logging için
  anchor: string;
  /// Hangi strateji ile üretildi — debug/istatistik için
  strategy:
    | 'single'
    | 'arrow'
    | 'numbered'
    | 'separator'
    | 'dot_route'
    | 'dash_route'
    | 'phone_anchor'
    | 'blank_line';
}

/// Mesajdan ilan bloklarını üret.
export function splitIntoBlocks(text: string): IlanBlock[] {
  // Duplicate-concatenated mesaj tespit: aynı mesaj iki kez üst üste
  // yapıştırılmışsa (WhatsApp forward hatası, copy-paste accident) ilk yarıyı al.
  const dedup = detectAndTrimDuplicate(text);
  const effectiveText = dedup ?? text;

  const rawLines = effectiveText.split(/\r?\n/);
  const lines = rawLines.map((l) => l.trim());
  const nonEmpty = lines.filter((l) => l.length > 0);

  if (nonEmpty.length === 0) {
    return [{ text, anchor: text, strategy: 'single' }];
  }

  // ─── HIYERARŞI ────────────────────────────────────────────────────────
  // Ok (ARROW) en net rota göstergesidir. 1 ok VARSA = tek-rota ilan, diğer
  // stratejilere KESİNLİKLE düşme (phone/blank_line bu durumda yanlış patlar).
  const arrowCount = countArrowLines(lines);
  if (arrowCount === 1) {
    return [{ text: effectiveText, anchor: effectiveText, strategy: 'single' }];
  }

  const tryOrder: Array<() => IlanBlock[] | null> = [
    () => trySplitByArrow(lines),
    () => trySplitByNumberedList(lines),
    () => trySplitBySeparator(lines, rawLines),
    () => trySplitByDotRoute(lines),
    () => trySplitByDashRoute(lines),
    () => trySplitByBlankLine(rawLines),
    () => trySplitByPhoneAnchor(lines),
  ];

  for (const tryFn of tryOrder) {
    const result = tryFn();
    if (result && result.length >= 2) return result;
  }

  return [{ text: effectiveText, anchor: effectiveText, strategy: 'single' }];
}

function countArrowLines(lines: string[]): number {
  let n = 0;
  for (const l of lines) {
    if (l.length > 0 && ARROW_RE.test(l)) n++;
  }
  return n;
}

/// Mesaj iki kez üst üste yapıştırılmışsa (ikinci yarı ilk yarının birebir
/// kopyası veya "footer+baş" chain'i), ilk yarıyı döndür. Değilse null.
function detectAndTrimDuplicate(text: string): string | null {
  const trimmed = text.trim();
  const len = trimmed.length;
  if (len < 200) return null;

  // "0535 219 8623-İSKENDERUNDAN-ERZURUM" veya "📞05161625126M.k.paşa➡..."
  // gibi phone-anchor + yeni mesaj concat'i.
  // Strateji 1: metnin tam ortasından başlayarak, hemen hemen ikinci yarı
  // ilk yarının son kısmıyla benzerlik gösteriyor mu?
  const mid = Math.floor(len / 2);
  // Yakın bir "split noktası" ara: ilk yarıyı +/- 60 karakter kaydırarak.
  for (let offset = -80; offset <= 80; offset += 1) {
    const splitAt = mid + offset;
    if (splitAt < 100 || splitAt > len - 100) continue;
    const firstHalf = trimmed.slice(0, splitAt).trim();
    const secondHalf = trimmed.slice(splitAt).trim();
    // İkinci yarının BAŞI, ilk yarının herhangi bir satır başına eşleşiyor mu?
    const firstLines = firstHalf.split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
    const secondHead = secondHalf.split(/\r?\n/).map((l) => l.trim()).filter(Boolean)[0] ?? '';
    if (secondHead.length < 10) continue;
    const matchIdx = firstLines.findIndex((l) => l === secondHead);
    if (matchIdx !== -1 && matchIdx < 5) {
      // İkinci yarının başı ilk yarının ilk birkaç satırıyla eşleşiyor →
      // duplicate concat. İlk yarıyı döndür.
      return firstHalf;
    }
  }
  return null;
}

// ─── Strateji 1: Ok (en net rota göstergesi) ─────────────────────────────

function trySplitByArrow(lines: string[]): IlanBlock[] | null {
  const idx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].length > 0 && ARROW_RE.test(lines[i])) idx.push(i);
  }
  if (idx.length < 2) return null;
  return buildBlocksFromIndices(lines, idx, 'arrow');
}

// ─── Strateji 2: Numaralı liste ───────────────────────────────────────────

function trySplitByNumberedList(lines: string[]): IlanBlock[] | null {
  const idx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (
      lines[i].length > 0 &&
      (NUMBERED_PREFIX_RE.test(lines[i]) || BULLET_PREFIX_RE.test(lines[i]))
    ) {
      idx.push(i);
    }
  }
  if (idx.length < 2) return null;
  // Her numaralı satır → bir sonraki numaralı satıra kadar olan bölümü ilana ekle.
  return buildBlocksFromRanges(lines, idx, 'numbered');
}

// ─── Strateji 3: Separator satırı (---, ===) ──────────────────────────────

function trySplitBySeparator(
  trimmedLines: string[],
  rawLines: string[],
): IlanBlock[] | null {
  const sepIdx: number[] = [];
  for (let i = 0; i < trimmedLines.length; i++) {
    if (SEPARATOR_LINE_RE.test(trimmedLines[i])) sepIdx.push(i);
  }
  if (sepIdx.length < 1) return null;

  // Separator'lar mesajı [0..sep0, sep0+1..sep1, ..., sepN+1..end] bölümlerine ayırır.
  const sections: string[][] = [];
  let start = 0;
  for (const s of sepIdx) {
    const section = trimmedLines
      .slice(start, s)
      .filter((l) => l.length > 0);
    if (section.length > 0) sections.push(section);
    start = s + 1;
  }
  const tail = trimmedLines.slice(start).filter((l) => l.length > 0);
  if (tail.length > 0) sections.push(tail);

  // En az 2 "ilan-like" section (içinde ok veya dash-route var)
  const ilanSections = sections.filter(
    (sec) =>
      sec.some((l) => ARROW_RE.test(l)) ||
      sec.some((l) => DASH_ROUTE_RE.test(l)),
  );
  if (ilanSections.length < 2) return null;

  return sections
    .filter((sec) => sec.length > 0)
    .map((sec) => ({
      text: sec.join('\n'),
      anchor: sec[0].slice(0, 60),
      strategy: 'separator' as const,
    }));
}

// ─── Strateji 3.5: Nokta rotaları ("..." veya "…") ────────────────────────

function trySplitByDotRoute(lines: string[]): IlanBlock[] | null {
  const idx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].length > 0 && DOT_ROUTE_RE.test(lines[i])) idx.push(i);
  }
  if (idx.length < 2) return null;
  return buildBlocksFromIndices(lines, idx, 'dot_route');
}

// ─── Strateji 4: Dash-route (A - B pattern) ───────────────────────────────

function trySplitByDashRoute(lines: string[]): IlanBlock[] | null {
  const idx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].length > 0 && DASH_ROUTE_RE.test(lines[i])) idx.push(i);
  }
  if (idx.length < 2) return null;
  return buildBlocksFromIndices(lines, idx, 'dash_route');
}

// ─── Strateji 5: Boş satır segmentasyonu ──────────────────────────────────

function trySplitByBlankLine(rawLines: string[]): IlanBlock[] | null {
  // Birbirini takip eden en az 1 boş satır segment ayracı sayılır.
  const segments: string[][] = [];
  let current: string[] = [];
  for (const l of rawLines) {
    const t = l.trim();
    if (t.length === 0) {
      if (current.length > 0) {
        segments.push(current);
        current = [];
      }
    } else {
      current.push(t);
    }
  }
  if (current.length > 0) segments.push(current);

  // En az 2 segment VE her birinde rota göstergesi (ok veya dash veya yeter uzunluk)
  const ilanSegments = segments.filter(
    (seg) =>
      seg.some((l) => ARROW_RE.test(l)) ||
      seg.some((l) => DASH_ROUTE_RE.test(l)) ||
      seg.some((l) => PHONE_LIKE_RE.test(l)),
  );
  if (ilanSegments.length < 2) return null;

  return segments
    .filter((seg) => seg.length > 0)
    .map((seg) => ({
      text: seg.join('\n'),
      anchor: seg[0].slice(0, 60),
      strategy: 'blank_line' as const,
    }));
}

// ─── Strateji 6: Phone-anchor (her ilan kendi numarasıyla biter) ──────────

function trySplitByPhoneAnchor(lines: string[]): IlanBlock[] | null {
  // Satırda telefon numarası varsa → o satırın SONU bir ilan sınırı.
  const phoneIdx: number[] = [];
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].length > 0 && PHONE_LIKE_RE.test(lines[i])) phoneIdx.push(i);
  }
  if (phoneIdx.length < 2) return null;

  // Boundaries: [0..phoneIdx[0]], [phoneIdx[0]+1..phoneIdx[1]], ...
  const sections: string[][] = [];
  let start = 0;
  for (const p of phoneIdx) {
    const section = lines
      .slice(start, p + 1)
      .filter((l) => l.length > 0);
    if (section.length > 0) sections.push(section);
    start = p + 1;
  }
  // Son kalan (phone sonrası footer) varsa ekle — ama ilan değil, ignore edilir.

  if (sections.length < 2) return null;
  return sections.map((sec) => ({
    text: sec.join('\n'),
    anchor: sec[0].slice(0, 60),
    strategy: 'phone_anchor' as const,
  }));
}

// ─── Yardımcı: ok/dash-route gibi "tek satır anchor" stratejileri için ─────

function buildBlocksFromIndices(
  lines: string[],
  routeIdx: number[],
  strategy: 'arrow' | 'dash_route' | 'dot_route',
): IlanBlock[] {
  const nonEmpty = lines.map((_, i) => i).filter((i) => lines[i].length > 0);
  const first = routeIdx[0];
  const last = routeIdx[routeIdx.length - 1];
  const headerLines = nonEmpty.filter((i) => i < first).map((i) => lines[i]);
  const footerLines = nonEmpty.filter((i) => i > last).map((i) => lines[i]);
  const header = headerLines.join('\n');
  const footer = footerLines.join('\n');

  return routeIdx.map((idx) => {
    const routeLine = lines[idx];
    const parts: string[] = [];
    if (header) parts.push(header);
    parts.push(routeLine);
    if (footer) parts.push(footer);
    return { text: parts.join('\n'), anchor: routeLine, strategy };
  });
}

// ─── Yardımcı: numaralı/bullet listesi için "aralık" tabanlı bloklama ──────

function buildBlocksFromRanges(
  lines: string[],
  startIdx: number[],
  strategy: 'numbered',
): IlanBlock[] {
  // Her start → bir sonraki start'a kadar olan tüm non-empty satırlar bir ilan.
  const nonEmptyLines = lines.filter((l) => l.length > 0);
  const headerLines: string[] = [];
  // Header: ilk numaralı satırdan ÖNCE gelen tüm non-empty satırlar (firma başlığı)
  const firstStart = startIdx[0];
  for (let i = 0; i < firstStart; i++) {
    if (lines[i].length > 0) headerLines.push(lines[i]);
  }
  const header = headerLines.join('\n');

  // Footer: son numaralı satır başlangıcından sonraki tüm satırları o ilana ait sayarız,
  // ayrıca TÜM phone numaralarını her bloka ekleriz (ortak context).
  const allPhoneLines = nonEmptyLines.filter((l) => PHONE_LIKE_RE.test(l));
  const phoneFooter = allPhoneLines.join('\n');

  const blocks: IlanBlock[] = [];
  for (let k = 0; k < startIdx.length; k++) {
    const from = startIdx[k];
    const to = k + 1 < startIdx.length ? startIdx[k + 1] : lines.length;
    const bodyLines: string[] = [];
    for (let i = from; i < to; i++) {
      if (lines[i].length > 0) bodyLines.push(lines[i]);
    }
    const body = bodyLines.join('\n');
    const parts: string[] = [];
    if (header) parts.push(header);
    parts.push(body);
    if (phoneFooter && !body.match(PHONE_LIKE_RE)) parts.push(phoneFooter);
    blocks.push({
      text: parts.join('\n'),
      anchor: bodyLines[0] ?? lines[from],
      strategy,
    });
  }
  return blocks;
}
