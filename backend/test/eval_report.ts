// backend/test/eval_report.ts
// Son eval sonucunu (logs/eval-*.json) fixture mesajlarıyla yan yana HTML rapora çevirir.
// Çalıştır: npx tsx test/eval_report.ts  → logs/eval-report.html

import { readdir, readFile, writeFile } from 'node:fs/promises';
import { FIXTURES } from './fixtures/wa_messages.js';

const files = (await readdir('./logs')).filter((f) => /^eval-.*\.json$/.test(f)).sort();
if (!files.length) throw new Error('logs/ altında eval-*.json yok — önce eval_fixtures.ts çalıştır');
const latest = files[files.length - 1];
const report: any[] = JSON.parse(await readFile(`./logs/${latest}`, 'utf8'));

const esc = (s: unknown) =>
  String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
const dash = (v: unknown) => (v === null || v === undefined || v === '' ? '<span class="muted">—</span>' : esc(v));

const totalExp = report.reduce((s, r) => s + (r.expected ?? 0), 0);
const totalFound = report.reduce((s, r) => s + (r.found ?? 0), 0);
const okCount = report.filter((r) => r.ok).length;

const sections = report
  .map((r, i) => {
    const fx = FIXTURES.find((f) => f.id === r.id);
    const loads: any[] = r.loads ?? [];
    const rows = loads
      .map(
        (l, j) => `<tr>
  <td class="num">${j + 1}</td>
  <td><b>${esc(l.origin_city)}</b>${l.origin_district ? `<div class="sub">${esc(l.origin_district)}</div>` : ''}</td>
  <td><b>${esc(l.destination_city)}</b>${l.destination_district ? `<div class="sub">${esc(l.destination_district)}</div>` : ''}</td>
  <td>${dash(l.vehicle_type)}</td><td>${dash(l.body_type)}</td>
  <td>${l.tonnage != null ? esc(l.tonnage) + ' t' : dash(null)}</td>
  <td>${dash(l.load_type)}</td><td>${dash(l.price)}</td><td>${dash(l.payment_type)}</td><td>${dash(l.pickup_date)}</td>
  <td class="phones">${(l.contact_phones ?? []).map(esc).join('<br>') || dash(null)}</td>
</tr>`,
      )
      .join('');
    const status = r.error
      ? `<span class="badge bad">HATA</span>`
      : r.ok
        ? `<span class="badge ok">✓ ${r.found}/${r.expected}</span>`
        : `<span class="badge bad">✗ ${r.found}/${r.expected}</span>`;
    const diff = [
      r.missing?.length ? `<div class="diff bad">Eksik: ${esc(r.missing.join(' | '))}</div>` : '',
      r.extra?.length ? `<div class="diff bad">Fazla: ${esc(r.extra.join(' | '))}</div>` : '',
      r.error ? `<div class="diff bad">${esc(String(r.error).slice(0, 300))}</div>` : '',
    ].join('');
    return `<section>
  <header><span class="idx">${i + 1}</span><div><h2>${esc(r.id)}</h2><p>${esc(fx?.description)}</p></div>${status}</header>
  <div class="grid">
    <div><h3>Ham WhatsApp mesajı</h3><pre>${esc(fx?.text)}</pre></div>
    <div><h3>Çekilen ilanlar (${loads.length})</h3>${diff}
      <div class="tablewrap"><table>
        <thead><tr><th>#</th><th>Çıkış</th><th>Varış</th><th>Araç</th><th>Kasa</th><th>Tonaj</th><th>Yük</th><th>Fiyat</th><th>Ödeme</th><th>Tarih</th><th>Telefon</th></tr></thead>
        <tbody>${rows}</tbody>
      </table></div>
    </div>
  </div>
</section>`;
  })
  .join('\n');

const html = `<!doctype html>
<html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>İlan Çıkarma Raporu</title>
<style>
:root{--bg:#f6f7f8;--card:#fff;--fg:#1b1f23;--muted:#6b7280;--line:#e5e7eb;--accent:#0f766e;--ok:#15803d;--okbg:#dcfce7;--bad:#b91c1c;--badbg:#fee2e2;--pre:#f3f4f6}
@media (prefers-color-scheme:dark){:root{--bg:#0f1214;--card:#171b1f;--fg:#e5e7eb;--muted:#9ca3af;--line:#2a3036;--accent:#2dd4bf;--ok:#4ade80;--okbg:#14301f;--bad:#f87171;--badbg:#3a1616;--pre:#0f1316}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:14px/1.5 system-ui,-apple-system,"Segoe UI",sans-serif}
main{max-width:1400px;margin:0 auto;padding:24px 16px}
h1{margin:0 0 4px;font-size:22px}.meta{color:var(--muted);margin-bottom:20px}
.summary{display:flex;gap:12px;flex-wrap:wrap;margin-bottom:24px}.stat{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px 16px}
.stat b{display:block;font-size:22px;color:var(--accent)}
section{background:var(--card);border:1px solid var(--line);border-radius:12px;margin-bottom:20px;overflow:hidden}
section header{display:flex;align-items:center;gap:12px;padding:14px 16px;border-bottom:1px solid var(--line)}
section header div{flex:1}h2{margin:0;font-size:15px;font-family:ui-monospace,monospace}section header p{margin:2px 0 0;color:var(--muted);font-size:13px}
.idx{width:28px;height:28px;border-radius:50%;background:var(--accent);color:var(--card);display:grid;place-items:center;font-weight:700;flex:none}
.badge{padding:4px 10px;border-radius:999px;font-weight:600;font-size:13px;white-space:nowrap}.ok{background:var(--okbg);color:var(--ok)}.bad{background:var(--badbg);color:var(--bad)}
.grid{display:grid;grid-template-columns:minmax(260px,360px) 1fr;gap:0}.grid>div{padding:14px 16px;min-width:0}.grid>div:first-child{border-right:1px solid var(--line)}
h3{margin:0 0 8px;font-size:12px;text-transform:uppercase;letter-spacing:.04em;color:var(--muted)}
pre{margin:0;background:var(--pre);padding:12px;border-radius:8px;white-space:pre-wrap;word-break:break-word;font:12.5px/1.45 ui-monospace,Consolas,monospace}
.tablewrap{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:13px}th,td{text-align:left;padding:7px 8px;border-bottom:1px solid var(--line);vertical-align:top}
th{color:var(--muted);font-weight:600;font-size:12px;white-space:nowrap}.num{color:var(--muted)}.sub{color:var(--muted);font-size:12px}.muted{color:var(--muted)}
.phones{font-family:ui-monospace,monospace;font-size:12px;white-space:nowrap}.diff{padding:6px 10px;border-radius:6px;margin-bottom:8px;font-size:13px}
@media (max-width:800px){.grid{grid-template-columns:1fr}.grid>div:first-child{border-right:0;border-bottom:1px solid var(--line)}}
</style></head><body><main>
<h1>İlan Çıkarma Raporu</h1>
<div class="meta">Kaynak: logs/${esc(latest)}</div>
<div class="summary">
  <div class="stat"><b>${okCount}/${report.length}</b>mesaj tam doğru</div>
  <div class="stat"><b>${totalFound}/${totalExp}</b>ilan çekildi</div>
</div>
${sections}
</main></body></html>`;

await writeFile('./logs/eval-report.html', html);
console.log(`Rapor: logs/eval-report.html (${latest})`);
