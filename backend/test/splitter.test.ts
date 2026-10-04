// Splitter smoke test: her fixture'ı splitter'dan geçir, kaç blok ürettiğini
// ve stratejisini raporla. Gemini yok — tamamen deterministic/ücretsiz.

import { splitIntoBlocks } from '../src/splitter.js';
import { FIXTURES, TOTAL_EXPECTED_LOADS } from './fixtures/wa_messages.js';

interface TestResult {
  id: string;
  expected: number;
  actual: number;
  strategy: string;
  anchors: string[];
  verdict: 'pass' | 'fail';
}

function run(): void {
  const results: TestResult[] = [];
  let pass = 0;
  let fail = 0;

  console.log(
    '═══════════════════════════════════════════════════════════════════',
  );
  console.log(
    '  SPLITTER v2 — Deterministic ayrıştırma testi',
  );
  console.log(
    '═══════════════════════════════════════════════════════════════════\n',
  );

  for (const fx of FIXTURES) {
    const blocks = splitIntoBlocks(fx.text);
    const strategy = blocks[0]?.strategy ?? '-';
    const anchors = blocks.map((b) => b.anchor.slice(0, 50));
    const ok = blocks.length === fx.expectedCount;

    const result: TestResult = {
      id: fx.id,
      expected: fx.expectedCount,
      actual: blocks.length,
      strategy,
      anchors,
      verdict: ok ? 'pass' : 'fail',
    };
    results.push(result);
    if (ok) pass++;
    else fail++;

    const mark = ok ? '✅' : '❌';
    console.log(
      `${mark} [${fx.id}]  bekleniyor=${fx.expectedCount}  bulundu=${blocks.length}  (strateji=${strategy})`,
    );
    console.log(`   "${fx.description}"`);
    for (let i = 0; i < anchors.length; i++) {
      console.log(`     ${i + 1}. ${anchors[i]}`);
    }
    console.log('');
  }

  const totalExpected = TOTAL_EXPECTED_LOADS;
  const totalActual = results.reduce((s, r) => s + r.actual, 0);

  console.log(
    '═══════════════════════════════════════════════════════════════════',
  );
  console.log(
    `  SONUÇ:  ${pass}/${results.length} fixture doğru bloklandı`,
  );
  console.log(
    `  TOPLAM: ${totalActual}/${totalExpected} blok (beklenen ilan sayısı)`,
  );
  console.log(
    '═══════════════════════════════════════════════════════════════════',
  );

  if (fail > 0) {
    console.log(`\n⚠️  ${fail} fixture başarısız — splitter iyileştirmesi gerekli.`);
    process.exit(1);
  } else {
    console.log('\n🎉 Tüm fixture doğru bloklandı.');
  }
}

run();
