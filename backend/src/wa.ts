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
import QRCode from 'qrcode';
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import path from 'node:path';
import { looksLikeLoad } from './filter.js';
import {
  parseWithGeminiTemplate,
  pickGeminiKey,
  type PipelineResult,
} from './two_stage_parser.js';
import { insertLoad } from './db.js';
import type { LoadInsert } from './types.js';
import { appendFile } from 'node:fs/promises';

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

// Mesaj kuyruğu: iki WhatsApp mesajı aynı anda Gemini'ye yüklenmesin.
let _queue: Promise<void> = Promise.resolve();
function enqueue(task: () => Promise<void>): Promise<void> {
  const next = _queue
    .catch(() => {})
    .then(() => task().catch((e) => console.error('[QUEUE] task hatası:', e)));
  _queue = next;
  return next;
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
  let m = msg.message;
  if (!m) return null;

  // Çeşitli WhatsApp sarmalayıcılarını (disappearing, viewOnce, edited, documentWithCaption, vb.) aç
  if (m.ephemeralMessage?.message) m = m.ephemeralMessage.message;
  if (m?.viewOnceMessage?.message) m = m.viewOnceMessage.message;
  if (m?.viewOnceMessageV2?.message) m = m.viewOnceMessageV2.message;
  if ((m as any)?.documentWithCaptionMessage?.message) m = (m as any).documentWithCaptionMessage.message;
  if ((m as any)?.editedMessage?.message?.protocolMessage?.editedMessage) {
    m = (m as any).editedMessage.message.protocolMessage.editedMessage;
  }

  if (!m) return null;

  // 1. Doğrudan yazılan veya İletilen (Forwarded) ana metin
  const directText =
    m.conversation ??
    m.extendedTextMessage?.text ??
    m.imageMessage?.caption ??
    m.videoMessage?.caption ??
    (m as any)?.documentMessage?.caption ??
    null;

  if (directText && directText.trim().length > 0) {
    return directText;
  }

  // 2. Alıntılanarak veya aktarılarak iletilen (Quoted / Context forward) metin
  const quoted = m.extendedTextMessage?.contextInfo?.quotedMessage;
  if (quoted) {
    let qm: any = quoted;
    if (qm.ephemeralMessage?.message) qm = qm.ephemeralMessage.message;
    if (qm.viewOnceMessage?.message) qm = qm.viewOnceMessage.message;
    const quotedText =
      qm.conversation ??
      qm.extendedTextMessage?.text ??
      qm.imageMessage?.caption ??
      qm.videoMessage?.caption ??
      qm.documentMessage?.caption ??
      null;
    if (quotedText && quotedText.trim().length > 0) {
      return quotedText;
    }
  }

  return null;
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
    markOnlineOnConnect: true,
    fireInitQueries: false,
    syncFullHistory: false,
    connectTimeoutMs: 60_000,
    defaultQueryTimeoutMs: 60_000,
    keepAliveIntervalMs: 10_000,
    getMessage: async () => undefined,
    // Çakışma sonrası retry'da offline mesaj geçmişini atla.
    shouldSyncHistoryMessage: () => false,
  });

  sock.ev.on('creds.update', saveCreds);

  sock.ev.on('connection.update', async (u) => {
    const { connection, lastDisconnect, qr, isNewLogin, receivedPendingNotifications } = u;
    if (qr) {
      console.log('\n[WA] QR kodu — WhatsApp → Bağlı cihazlar → cihaz ekle:\n');
      qrcode.generate(qr, { small: true });
      try {
        const dataUrl = await QRCode.toDataURL(qr, { scale: 8 });
        const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><title>WhatsApp QR</title></head><body style="display:flex;justify-content:center;align-items:center;height:100vh;background:#0b141a;color:white;font-family:sans-serif;flex-direction:column;margin:0;"><h2 style="color:#00a884;margin-bottom:10px;">WhatsApp Bağlantı QR Kodu</h2><p style="color:#8696a0;margin-top:0;">Telefonunuzdan: WhatsApp &gt; Bağlı Cihazlar &gt; Cihaz Bağla</p><img src="${dataUrl}" style="border:16px solid white;border-radius:16px;box-shadow:0 10px 30px rgba(0,0,0,0.5);"/><p style="color:#00a884;margin-top:20px;font-weight:bold;">Taramayı yaptıktan sonra pencereyi kapatabilirsiniz.</p></body></html>`;
        await writeFile(path.resolve('../whatsapp_qr.html'), html, 'utf8');
        await writeFile(path.resolve('./whatsapp_qr.html'), html, 'utf8');
        await QRCode.toFile(path.resolve('../whatsapp_qr.png'), qr, { scale: 8 });
        await QRCode.toFile(path.resolve('./whatsapp_qr.png'), qr, { scale: 8 });
        console.log(`[WA] QR kod html/png dosyaları hazırlandı.`);
      } catch (e) {
        console.warn('[WA] QR görseli kaydedilemedi:', e);
      }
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
    for (const msg of messages) {
      console.log(`[WA/raw-msg] id=${msg.key?.id} fromMe=${msg.key?.fromMe} remoteJid=${msg.key?.remoteJid}`);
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
  if (jid === '-') {
    return;
  }

  const text = extractText(msg);
  if (!text) {
    return;
  }

  // Sadece gelen mesajları işle; kullanıcının kendi gönderdiği mesajları atla
  if (msg.key.fromMe) {
    return;
  }

  const isDm = jid.endsWith('@s.whatsapp.net') || jid.endsWith('@lid');
  const isGroup = jid.endsWith('@g.us');

  // Hem özel mesajları (DM) hem de WhatsApp gruplarını (@g.us) kabul et
  if (!isDm && !isGroup) {
    console.log(`[WA/skip] Desteklenmeyen mesaj kaynağı (jid=${jid})`);
    return;
  }

  const senderName = msg.pushName ?? null;
  const msgId = msg.key.id!;
  const upper = text.trim().toUpperCase();

  // Opt-in / opt-out ve hoşgeldin mesajı SADECE DM (özel mesaj) için geçerlidir (gruplarda bot yanıt vermez)
  if (isDm && !msg.key.fromMe) {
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
      return;
    }

    if (!optIn.opted_in.includes(jid)) {
      optIn.opted_in.push(jid);
      await saveOptIn(opts.authDir, optIn);
      // Sessiz Dinleyici Modu: Kullanıcıları rahatsız etmemek ve normal sohbetleri bölmemek
      // için otomatik hoş geldin veya bilgilendirme mesajı gönderilmez.
      console.log(`[WA] yeni kaynak sessizce kaydedildi: ${jid}`);
    }
  }

  console.log(`[WA] msg from ${jid} (${isGroup ? 'Grup' : 'DM'}, ${senderName ?? 'anon'}): ${text.slice(0, 80)}`);

  // Regex ön filtre
  if (!looksLikeLoad(text)) {
    console.log('[FILTER] atlandı (ilan görünümünde değil)');
    return;
  }
  console.log('[FILTER] geçti → parse');

  // ─── 3 Ayaklı Anlama & Doğrulama Pipeline'ı (Tek Çağrı + Kural Kalkanı) ────
  const key = pickGeminiKey(opts.geminiKeys);
  let pipelineResult: PipelineResult;
  try {
    pipelineResult = await parseWithGeminiTemplate(text, key);
  } catch (err: any) {
    console.error(`[PIPELINE] Parse hatası: ${err.message}`);
    await debugLog({
      jid,
      msgId,
      textLen: text.length,
      error: err.message,
      verdict: 'pipeline_error',
    });
    return;
  }

  const { loads, validations } = pipelineResult;
  console.log(
    `[PIPELINE] ${loads.length} onaylı ilan çıkarıldı (toplam aday: ${validations.length})`,
  );

  if (loads.length === 0) {
    console.log('[PIPELINE] geçerli ilan bulunamadı');
    await debugLog({
      jid,
      msgId,
      textLen: text.length,
      final: 0,
      verdict: 'not_load',
    });
    return;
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

    if (!p.origin_city || !p.destination_city) {
      console.log(
        `  [SKIP #${i}] rota eksik (origin=${p.origin_city ?? '-'}, dest=${p.destination_city ?? '-'})`,
      );
      skipCount++;
      continue;
    }

    // Mesaj metninden ve ilandan gelen tüm telefon numaralarını topla
    const allTextPhones: string[] = [];
    const phoneRegex = /(?:(?:\+?90)|0)?\s*(5\d{2})[\s.-]*(\d{3})[\s.-]*(\d{2})[\s.-]*(\d{2})/g;
    let pm: RegExpExecArray | null;
    while ((pm = phoneRegex.exec(text)) !== null) {
      const full = `0${pm[1]}${pm[2]}${pm[3]}${pm[4]}`;
      if (!allTextPhones.includes(full)) {
        allTextPhones.push(full);
      }
    }

    const combinedPhones = Array.from(
      new Set([
        ...(p.contact_phones ?? []),
        ...allTextPhones,
        ...(phoneFromAltPn ? [phoneFromAltPn.replace(/^\+/, '')] : []),
        ...(phoneFromJid ? [phoneFromJid.replace(/^\+/, '')] : []),
      ]),
    ).filter((ph) => ph.length >= 10);

    const phones = combinedPhones.length > 0 ? combinedPhones : null;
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

  // Sessiz Dinleyici (Silent Aggregator): Gruplarda veya özel mesajlarda bot mesajı
  // atarak ortamı rahatsız etmez, doğrudan Supabase veri tabanına işler.
  if (okCount > 0) {
    console.log(`[WA] ${okCount} adet yük sessizce veritabanına işlendi (${jid})`);
  }

  // Pipeline durumu — hata ayıklama ve ölçüm için JSONL log.
  await debugLog({
    jid,
    msgId,
    strategy: '3-pillar-pipeline',
    candidates: validations.length,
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
