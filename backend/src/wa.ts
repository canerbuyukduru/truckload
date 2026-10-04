// Baileys WhatsApp bağlantısı + DM mesaj akışı + opt-in yönetimi.

import {
  makeWASocket,
  useMultiFileAuthState,
  DisconnectReason,
  fetchLatestBaileysVersion,
  type WAMessage,
  type WASocket,
} from 'baileys';
import pino from 'pino';
import qrcode from 'qrcode-terminal';
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import path from 'node:path';
import { looksLikeLoad } from './filter.js';
import { tryFastParse } from './fast_parse.js';
import {
  parseWithGemini,
  pickGeminiKey,
  enumerateLoadCount,
  parseWithGeminiForceMulti,
} from './parse.js';
import { splitIntoBlocks } from './splitter.js';
import { insertLoad } from './db.js';
import { normalize, resolveCity } from './cities.js';
import type { LoadInsert, ParsedLoad } from './types.js';
import { appendFile } from 'node:fs/promises';

// Enum fallback: tek-blok mesaj uzunluğu bu eşiği aşarsa Gemini'ye "kaç ilan?" sor.
const ENUM_MIN_CHARS = 220;

// Debug log — her mesaj için pipeline durumunu backend/logs/pipeline.jsonl'a yaz.
async function debugLog(entry: Record<string, unknown>): Promise<void> {
  try {
    const dir = path.resolve('./logs');
    await mkdir(dir, { recursive: true });
    const line = JSON.stringify({ ts: new Date().toISOString(), ...entry }) + '\n';
    await appendFile(path.join(dir, 'pipeline.jsonl'), line, 'utf8');
  } catch {
    // debug log başarısız olmasın asıl akış
  }
}

// Blok arası bekleme: free tier 15 RPM → 4s/req. 2 key varsa yarıya iner.
const BLOCK_DELAY_MS_1KEY = 4100;
const BLOCK_DELAY_MS_2KEY = 2100;

// Mesaj kuyruğu: iki WhatsApp mesajı aynı anda Gemini'ye yüklenmesin.
// Paralel işleme 429 patlamasına yol açıyordu.
let _queue: Promise<void> = Promise.resolve();
function enqueue(task: () => Promise<void>): Promise<void> {
  const next = _queue
    .catch(() => {})
    .then(() => task().catch((e) => console.error('[QUEUE] task hatası:', e)));
  _queue = next;
  return next;
}

/// Gemini origin_city veremediyse district'ten ili geri kurtar (lüleburgaz→Kırklareli vb).
function rescueCityFromDistrict(p: ParsedLoad): void {
  if (!p.origin_city && p.origin_district) {
    const r = resolveCity(normalize(p.origin_district));
    if (r) {
      p.origin_city = r;
      console.log(`  [RESCUE] origin: "${p.origin_district}" → ${r}`);
    }
  }
  if (!p.destination_city && p.destination_district) {
    const r = resolveCity(normalize(p.destination_district));
    if (r) {
      p.destination_city = r;
      console.log(`  [RESCUE] dest: "${p.destination_district}" → ${r}`);
    }
  }
}

function sleep(ms: number): Promise<void> {
  return new Promise((r) => setTimeout(r, ms));
}

const WELCOME =
  'Merhaba 👋 YükBul\'a hoş geldiniz. Attığınız yük ilanları otomatik olarak ' +
  'uygulamada yayımlanacaktır. Dilediğiniz zaman "DURDUR" yazarak çıkabilirsiniz.';
const OPT_OUT_ACK =
  'Mesajlarınız artık işlenmeyecek. Tekrar başlamak için "BAŞLA" yazın.';
const OPT_IN_ACK = 'Tekrar aramıza hoş geldiniz. Mesajlarınız işlenmeye başlandı.';

// ─── Opt-in deposu (basit JSON, bu sürüm için yeterli) ─────────────────────

interface OptInStore {
  opted_in: string[];
  opted_out: string[];
}

async function loadOptIn(authDir: string): Promise<OptInStore> {
  const file = path.join(authDir, 'opt_in.json');
  try {
    const raw = await readFile(file, 'utf8');
    return JSON.parse(raw) as OptInStore;
  } catch {
    return { opted_in: [], opted_out: [] };
  }
}

async function saveOptIn(authDir: string, s: OptInStore): Promise<void> {
  await writeFile(path.join(authDir, 'opt_in.json'), JSON.stringify(s, null, 2));
}

// ─── Mesaj metnini çıkar ───────────────────────────────────────────────────

function extractText(msg: WAMessage): string | null {
  const m = msg.message;
  if (!m) return null;
  return (
    m.conversation ??
    m.extendedTextMessage?.text ??
    m.imageMessage?.caption ??
    m.videoMessage?.caption ??
    null
  );
}

// ─── Ana giriş ─────────────────────────────────────────────────────────────

export async function startWhatsApp(opts: {
  authDir: string;
  geminiKeys: string[];
}): Promise<WASocket> {
  await mkdir(opts.authDir, { recursive: true });
  const { state, saveCreds } = await useMultiFileAuthState(opts.authDir);
  const optIn = await loadOptIn(opts.authDir);

  const logger = pino({ level: 'warn' });

  // En son protokol sürümünü al — WhatsApp sık değişiyor; sabit kalırsa init queries timeout.
  const { version } = await fetchLatestBaileysVersion();

  const sock = makeWASocket({
    version,
    auth: state,
    logger,
    printQRInTerminal: false,
    markOnlineOnConnect: false,
    syncFullHistory: false,
    connectTimeoutMs: 60_000,
    defaultQueryTimeoutMs: 60_000,
    keepAliveIntervalMs: 10_000,
    // Çakışma sonrası retry'da offline mesaj geçmişini atla.
    shouldSyncHistoryMessage: () => false,
  });

  sock.ev.on('creds.update', saveCreds);

  sock.ev.on('connection.update', (u) => {
    const { connection, lastDisconnect, qr, isNewLogin, receivedPendingNotifications } = u;
    if (qr) {
      console.log('\n[WA] QR kodu — WhatsApp → Bağlı cihazlar → cihaz ekle:\n');
      qrcode.generate(qr, { small: true });
    }
    console.log(
      `[WA/state] connection=${connection ?? '-'} newLogin=${isNewLogin ?? '-'} pending=${receivedPendingNotifications ?? '-'}`,
    );
    if (connection === 'open') {
      console.log('[WA] bağlandı ✅  — mesaj dinlemeye hazır');
    } else if (connection === 'close') {
      const err: any = lastDisconnect?.error;
      const code = err?.output?.statusCode;
      const reason = err?.data?.reason ?? err?.message ?? 'bilinmeyen';
      const shouldReconnect = code !== DisconnectReason.loggedOut;
      console.log(
        `[WA] bağlantı koptu (code=${code}, reason=${reason}); reconnect=${shouldReconnect}`,
      );
      if (shouldReconnect) {
        setTimeout(() => startWhatsApp(opts).catch(console.error), 3000);
      }
    }
  });

  sock.ev.on('messages.upsert', async ({ messages, type }) => {
    console.log(`[WA/upsert] type=${type} count=${messages.length}`);
    if (type !== 'notify' && type !== 'append') return;
    // Mesajları KUYRUĞA al — iki mesaj aynı anda Gemini'ye koşmasın (429 kırımı).
    for (const msg of messages) {
      enqueue(() => handleMessage(sock, msg, opts, optIn));
    }
  });

  return sock;
}

// ─── Her gelen mesaj için akış ─────────────────────────────────────────────

async function handleMessage(
  sock: WASocket,
  msg: WAMessage,
  opts: { authDir: string; geminiKeys: string[] },
  optIn: OptInStore,
): Promise<void> {
  const jid = msg.key.remoteJid ?? '-';
  if (msg.key.fromMe) {
    console.log(`[WA/skip] fromMe (jid=${jid})`);
    return;
  }
  if (jid === '-') {
    console.log('[WA/skip] jid yok');
    return;
  }
  // Debug: WhatsApp'ın verdiği tüm JID/PN alternatiflerini gör.
  const keyExtras = {
    senderPn: (msg.key as any).senderPn,
    participantPn: (msg.key as any).participantPn,
    senderAlt: (msg.key as any).senderAlt,
    participantAlt: (msg.key as any).participantAlt,
    remoteJidAlt: (msg.key as any).remoteJidAlt,
  };
  const alts = Object.entries(keyExtras)
    .filter(([, v]) => v)
    .map(([k, v]) => `${k}=${v}`)
    .join(' ');
  if (alts) console.log(`[WA/debug] alt-id: ${alts}`);
  // DM suffix'leri: '@s.whatsapp.net' (klasik) veya '@lid' (WhatsApp'ın yeni privacy identity formatı).
  // Grup '@g.us', broadcast '@broadcast', newsletter '@newsletter' → atla.
  const isDm = jid.endsWith('@s.whatsapp.net') || jid.endsWith('@lid');
  if (!isDm) {
    console.log(`[WA/skip] DM değil (jid=${jid})`);
    return;
  }
  const text = extractText(msg);
  if (!text) {
    console.log(`[WA/skip] metin yok (type=${Object.keys(msg.message ?? {}).join(',')})`);
    return;
  }

  const senderName = msg.pushName ?? null;
  const msgId = msg.key.id!;
  const upper = text.trim().toUpperCase();

  // Opt-out kontrolleri
  if (upper === 'DURDUR' || upper === 'STOP') {
    if (!optIn.opted_out.includes(jid)) {
      optIn.opted_out.push(jid);
      optIn.opted_in = optIn.opted_in.filter((j) => j !== jid);
      await saveOptIn(opts.authDir, optIn);
    }
    await sock.sendMessage(jid, { text: OPT_OUT_ACK });
    console.log(`[WA] opt-out: ${jid}`);
    return;
  }

  if (optIn.opted_out.includes(jid)) {
    if (upper === 'BAŞLA' || upper === 'BASLA' || upper === 'START') {
      optIn.opted_out = optIn.opted_out.filter((j) => j !== jid);
      optIn.opted_in.push(jid);
      await saveOptIn(opts.authDir, optIn);
      await sock.sendMessage(jid, { text: OPT_IN_ACK });
      console.log(`[WA] opt-in geri döndü: ${jid}`);
    }
    // opt-out iken yük parse etme
    return;
  }

  // İlk mesaj → opt-in hoşgeldin (mesajın kendisini de işle)
  if (!optIn.opted_in.includes(jid)) {
    optIn.opted_in.push(jid);
    await saveOptIn(opts.authDir, optIn);
    await sock.sendMessage(jid, { text: WELCOME });
    console.log(`[WA] yeni opt-in: ${jid}`);
  }

  console.log(`[WA] msg from ${jid} (${senderName ?? 'anon'}): ${text.slice(0, 80)}`);

  // Regex ön filtre
  if (!looksLikeLoad(text)) {
    console.log('[FILTER] atlandı (ilan görünümünde değil)');
    return;
  }
  console.log('[FILTER] geçti → parse');

  // ─── Semantik anlama pipeline'ı ───────────────────────────────────────
  const blocks = splitIntoBlocks(text);
  const strategyUsed = blocks[0]?.strategy ?? 'single';
  console.log(`[SPLIT] ${blocks.length} blok (strateji=${strategyUsed})`);

  let loads: ParsedLoad[] = [];

  if (blocks.length === 1) {
    // Tek bloklu mesaj: fast parse dene (basit tek-rota)
    const fast = tryFastParse(text);
    if (fast) {
      console.log('[FAST] tek rota regex ile parse edildi');
      loads = [fast];
    } else {
      console.log('[FAST] belirsiz → Gemini parse');
      try {
        const batch = await parseWithGemini(text, pickGeminiKey(opts.geminiKeys));
        if (!batch.is_load || batch.loads.length === 0) {
          console.log('[GEMINI] yük değil, atlandı');
          await debugLog({
            jid, msgId, strategy: strategyUsed, blocks: 1,
            fastParsed: false, firstPass: 0, enumFallback: false,
            final: 0, verdict: 'not_load',
          });
          return;
        }
        loads = batch.loads;
        console.log(`[GEMINI] ${loads.length} ilan çıkarıldı`);

        // Enumeration fallback: Gemini 1 ilan dedi ama metin uzun → kontrol et.
        // Çoklu-ilan özetleme ihtimali varsa Gemini'ye "kaç ilan?" sor, N > 1 ise
        // FORCE_MULTI hint ile tekrar extract et.
        if (loads.length === 1 && text.length >= ENUM_MIN_CHARS) {
          console.log(`[ENUM] metin uzun (${text.length}), ikinci kontrol…`);
          try {
            const enumCount = await enumerateLoadCount(
              text,
              pickGeminiKey(opts.geminiKeys),
            );
            console.log(`[ENUM] Gemini "${enumCount} ilan var" dedi`);
            if (enumCount >= 2) {
              const forced = await parseWithGeminiForceMulti(
                text,
                pickGeminiKey(opts.geminiKeys),
                enumCount,
              );
              if (forced.is_load && forced.loads.length >= 2) {
                console.log(
                  `[FORCE_MULTI] 1 → ${forced.loads.length} ilan`,
                );
                loads = forced.loads;
              } else {
                console.log('[FORCE_MULTI] faydasız, tek ilan kalıyor');
              }
            }
          } catch (e) {
            console.log(`[ENUM] fallback hatası: ${(e as Error).message}`);
          }
        }
      } catch (e) {
        console.error(`[GEMINI] parse hatası: ${(e as Error).message}`);
        await debugLog({
          jid, msgId, strategy: strategyUsed, blocks: 1,
          error: (e as Error).message, verdict: 'gemini_error',
        });
        return;
      }
    }
  } else {
    // Çok bloklu mesaj: her bloku ayrı Gemini çağrısı. Blok arası rate-limit yastığı.
    const blockDelay =
      opts.geminiKeys.length >= 2 ? BLOCK_DELAY_MS_2KEY : BLOCK_DELAY_MS_1KEY;
    for (let bi = 0; bi < blocks.length; bi++) {
      const b = blocks[bi];
      console.log(
        `[BLOCK ${bi + 1}/${blocks.length}] (${b.strategy}) "${b.anchor.slice(0, 60)}"`,
      );
      try {
        const batch = await parseWithGemini(b.text, pickGeminiKey(opts.geminiKeys));
        if (!batch.is_load || batch.loads.length === 0) {
          console.log(`  [GEMINI b${bi}] yük değil, atlandı`);
        } else {
          loads.push(...batch.loads);
          console.log(`  [GEMINI b${bi}] ${batch.loads.length} ilan`);
        }
      } catch (e) {
        console.error(`  [GEMINI b${bi}] hata: ${(e as Error).message}`);
      }
      if (bi < blocks.length - 1) await sleep(blockDelay);
    }
    console.log(`[GEMINI] toplam ${loads.length} ilan (${blocks.length} blok)`);
    if (loads.length === 0) {
      console.log('[GEMINI] hiçbir blokta ilan çıkmadı');
      await debugLog({
        jid, msgId, strategy: strategyUsed, blocks: blocks.length,
        final: 0, verdict: 'empty_blocks',
      });
      return;
    }
  }

  // Alternatif numara (@lid durumunda) WhatsApp meta'sından.
  const altPn: string | undefined =
    (msg.key as any).senderPn ?? (msg.key as any).participantPn;
  const phoneFromAltPn = altPn ? jidToPhone(altPn) : '';
  const phoneFromJid = jidToPhone(jid);

  let okCount = 0;
  let skipCount = 0;
  for (let i = 0; i < loads.length; i++) {
    const p = loads[i];

    // Gemini ili atladıysa district'ten kurtarmayı dene.
    rescueCityFromDistrict(p);

    if (!p.origin_city || !p.destination_city) {
      console.log(
        `  [SKIP #${i}] rota eksik (origin=${p.origin_city ?? '-'}, dest=${p.destination_city ?? '-'})`,
      );
      skipCount++;
      continue;
    }

    const phones =
      p.contact_phones && p.contact_phones.length > 0
        ? p.contact_phones
        : phoneFromAltPn
            ? [phoneFromAltPn.replace(/^\+/, '')]
            : phoneFromJid
                ? [phoneFromJid.replace(/^\+/, '')]
                : null;
    const primaryPhone = phones ? phones[0] : null;

    const row: LoadInsert = {
      wa_message_id: `${msgId}#${i}`,
      wa_sender: jid,
      wa_sender_name: senderName,
      raw_text: text,
      source: 'whatsapp',
      origin_city: p.origin_city,
      origin_district: p.origin_district ?? null,
      destination_city: p.destination_city,
      destination_district: p.destination_district ?? null,
      vehicle_type: p.vehicle_type ?? null,
      body_type: p.body_type ?? null,
      tonnage: p.tonnage ?? null,
      price: p.price ?? null,
      payment_type: p.payment_type ?? 'belirtilmemis',
      contact_phone: primaryPhone,
      contact_phones: phones,
      load_type: p.load_type ?? null,
      pickup_date: p.pickup_date ?? null,
    };

    try {
      const id = await insertLoad(row);
      if (id) {
        console.log(
          `  [DB #${i}] eklendi id=${id} ${p.origin_city}→${p.destination_city}`,
        );
        okCount++;
      } else {
        console.log(`  [DB #${i}] duplicate, atlandı`);
        skipCount++;
      }
    } catch (e) {
      console.error(`  [DB #${i}] insert hata:`, (e as Error).message);
      skipCount++;
    }
  }
  console.log(`[DB] özet: ${okCount} eklendi, ${skipCount} atlandı`);

  // Pipeline durumu — hata ayıklama ve ölçüm için JSONL log.
  await debugLog({
    jid,
    msgId,
    strategy: strategyUsed,
    blocks: blocks.length,
    textLen: text.length,
    parsed: loads.length,
    inserted: okCount,
    skipped: skipCount,
    verdict: okCount > 0 ? 'ok' : 'no_insert',
    textHead: text.slice(0, 120).replace(/\n/g, ' '),
  });
}

function jidToPhone(jid: string): string {
  // 905321234567@s.whatsapp.net → +905321234567
  // @lid formatı gerçek telefon değil (LinkedID), numara olarak kullanılamaz → boş dön.
  if (jid.endsWith('@lid')) return '';
  const num = jid.split('@')[0];
  return num ? `+${num}` : '';
}
