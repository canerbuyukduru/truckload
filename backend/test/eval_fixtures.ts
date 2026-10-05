// backend/test/eval_fixtures.ts
// Tüm fixture mesajlarını canlı pipeline'dan (Gemini/OmniRoute) geçirir,
// beklenen ilan sayısı + rotalarla karşılaştırır.
// Çalıştır: npx tsx test/eval_fixtures.ts [fixture-id]

import 'dotenv/config';
import { writeFile, mkdir } from 'node:fs/promises';
import { FIXTURES, TOTAL_EXPECTED_LOADS } from './fixtures/wa_messages.js';
import { parseWithGeminiTemplate } from '../src/two_stage_parser.js';
import { normalize } from '../src/cities.js';

const DELAY_MS = 5000; // 15 RPM limitinin altında kal

const key = process.env.GEMINI_API_KEY;
if (!key) throw new Error('GEMINI_API_KEY yok (.env)');

const only = process.argv[2];
const fixtures = only ? FIXTURES.filter((f) => f.id === only) : FIXTURES;

const routeKey = (o: string | null, d: string | null) => `${normalize(o ?? '?')}>${normalize(d ?? '?')}`;

let totalFound = 0;
let totalMatched = 0;
const report: unknown[] = [];

for (const [i, fx] of fixtures.entries()) {
  if (i > 0) await new Promise((r) => setTimeout(r, DELAY_MS));

  let result;
  try {
    result = await parseWithGeminiTemplate(fx.text, key);
  } catch (e: any) {
    console.log(`❌ ${fx.id}: HATA ${e.message}`);
    report.push({ id: fx.id, error: e.message });
    continue;
  }

  const got = result.loads.map((l) => routeKey(l.origin_city, l.destination_city));
  const remaining = [...got];
  const missing: string[] = [];
  for (const r of fx.expectedRoutes) {
    const k = routeKey(r.origin, r.destination);
    const idx = remaining.indexOf(k);
    if (idx >= 0) remaining.splice(idx, 1);
    else missing.push(k);
  }
  const matched = fx.expectedRoutes.length - missing.length;
  const noPhone = result.loads.filter((l) => !l.contact_phones?.length).length;
  const rejected = result.validations.filter((v) => !v.isValid).length;

  totalFound += result.loads.length;
  totalMatched += matched;

  const ok = missing.length === 0 && remaining.length === 0;
  console.log(
    `${ok ? '✅' : '❌'} ${fx.id}: beklenen ${fx.expectedCount}, bulunan ${result.loads.length}, eşleşen ${matched}` +
      (rejected ? `, validator eledi ${rejected}` : '') +
      (noPhone ? `, telefonsuz ${noPhone}` : ''),
  );
  if (missing.length) console.log(`   eksik: ${missing.join(' | ')}`);
  if (remaining.length) console.log(`   fazla: ${remaining.join(' | ')}`);

  report.push({
    id: fx.id,
    ok,
    expected: fx.expectedCount,
    found: result.loads.length,
    missing,
    extra: remaining,
    rejected: result.validations.filter((v) => !v.isValid).map((v) => v.issues),
    rawTemplate: result.rawTemplate,
    loads: result.loads,
  });
}

const expectedTotal = only ? fixtures.reduce((s, f) => s + f.expectedCount, 0) : TOTAL_EXPECTED_LOADS;
console.log(`\nTOPLAM: beklenen ${expectedTotal}, bulunan ${totalFound}, doğru rota ${totalMatched}`);

await mkdir('./logs', { recursive: true });
const out = `./logs/eval-${new Date().toISOString().replace(/[:.]/g, '-')}.json`;
await writeFile(out, JSON.stringify(report, null, 2));
console.log(`Detay: ${out}`);
