// نور فارما online API: a small, boring worker over D1.
//
// Rules it keeps:
//  - ops are append-only; the same op id twice is ignored, never counted twice
//  - a device gets a token once, at enrolment, and keeps it on the phone
//  - the catalogue is versioned: the phone asks for what changed after a number
//  - balances are derived from what happened, never written by a client

import { EXTRACT_PROMPT, NAMES_PROMPT, buildInvoice, readJson, promptFor, aliasKeys, normalizeAr, cleanNames } from './ai_invoice.js';
import { readImage, readText, transcribe } from './providers.js';
import { applyIntent, chatEmail, verifyReply, choiceCard, draftFromReading, draftTotals, firstChoice, invoiceCard, readReplyData, resultCard, sendChatEmail } from './chat.js';

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });

const now = () => new Date().toISOString();

// The shop code is the one thing a stranger could use to claim his data, so it
// has to be long enough not to be guessed and it is refused if it is weak.
function codeProblem(code) {
  if (code.length < 12) return 'code_too_short';
  if (!/[a-z]/i.test(code)) return 'code_needs_a_letter';
  if (!/[0-9]/.test(code)) return 'code_needs_a_digit';
  if (new Set(code.toLowerCase()).size < 5) return 'code_too_repetitive';
  return null;
}

// Ten tries an hour from one address. The counter lives in the database so it
// survives the worker being restarted.
async function tooManyAttempts(env, request, bucket) {
  const ip = request.headers.get('cf-connecting-ip') || 'unknown';
  const key = `${bucket}:${ip}`;
  const hourAgo = new Date(Date.now() - 3600 * 1000).toISOString();
  const row = await env.DB.prepare('SELECT COUNT(*) AS n FROM attempts WHERE key = ? AND at > ?').bind(key, hourAgo).first();
  if ((row?.n ?? 0) >= 10) return true;
  await env.DB.prepare('INSERT INTO attempts (key, at) VALUES (?, ?)').bind(key, now()).run();
  return false;
}

async function sha256(text) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

const randomToken = () => {
  const bytes = new Uint8Array(24);
  crypto.getRandomValues(bytes);
  return [...bytes].map((b) => b.toString(16).padStart(2, '0')).join('');
};


// --- identity: the shop is a phone number and a password -------------------
//
// The phone number is the shop's name here, so it is unique and normalised
// before anything else looks at it. The password never leaves the phone in
// clear over a log: it is hashed with PBKDF2 here, and only the hash and its
// salt are stored.

// Every number he can type, in one shape: 01xxxxxxxxx, no spaces, no dashes.
function normalPhone(raw) {
  let digits = String(raw || '').replace(/[^0-9+]/g, '');
  if (digits.startsWith('+20')) digits = '0' + digits.slice(3);
  else if (digits.startsWith('0020')) digits = '0' + digits.slice(4);
  else if (digits.startsWith('20') && digits.length === 12) digits = '0' + digits.slice(2);
  return digits;
}

function phoneProblem(phone) {
  if (!/^01[0-9]{9}$/.test(phone)) return 'bad_phone';
  return null;
}

function passwordProblem(password) {
  const value = String(password || '');
  if (value.length < 8) return 'password_too_short';
  if (!/[a-z]/i.test(value) && !/[0-9]/.test(value)) return 'password_too_weak';
  return null;
}

const bytesToHex = (bytes) =>
  [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, '0')).join('');

async function hashPassword(password, saltHex, iterations) {
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(password), 'PBKDF2', false, ['deriveBits']);
  const salt = new Uint8Array(saltHex.match(/.{2}/g).map((h) => parseInt(h, 16)));
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations, hash: 'SHA-256' }, key, 256);
  return bytesToHex(bits);
}

const randomHex = (bytes) => {
  const buf = new Uint8Array(bytes);
  crypto.getRandomValues(buf);
  return bytesToHex(buf);
};

// A short code a man can read out loud: no 0/O, no 1/I/L.
const CODE_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
function shortCode(length = 8) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  return [...bytes].map((b) => CODE_ALPHABET[b % CODE_ALPHABET.length]).join('');
}

async function tooManyFor(env, bucket, key, limit) {
  const hourAgo = new Date(Date.now() - 3600 * 1000).toISOString();
  const row = await env.DB
    .prepare('SELECT COUNT(*) AS n FROM attempts WHERE key = ? AND at > ?')
    .bind(`${bucket}:${key}`, hourAgo).first();
  if ((row?.n ?? 0) >= limit) return true;
  await env.DB.prepare('INSERT INTO attempts (key, at) VALUES (?, ?)')
    .bind(`${bucket}:${key}`, now()).run();
  return false;
}

async function newDevice(env, shopId, deviceId, name) {
  const id = deviceId ? String(deviceId) : crypto.randomUUID();
  const token = randomToken();
  await env.DB.prepare(
    `INSERT INTO devices (id, name, token_hash, created_at, last_seen, shop_id)
     VALUES (?, ?, ?, ?, ?, ?)
     ON CONFLICT(id) DO UPDATE SET name = excluded.name,
       token_hash = excluded.token_hash, last_seen = excluded.last_seen,
       shop_id = excluded.shop_id`
  ).bind(id, String(name || ''), await sha256(token), now(), now(), shopId).run();
  return { deviceId: id, token };
}

async function shopByPhone(env, phone) {
  return env.DB.prepare('SELECT * FROM shops WHERE phone = ?').bind(phone).first();
}

async function deviceFrom(request, env) {
  const auth = request.headers.get('authorization') || '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
  if (!token) return null;
  const hash = await sha256(token);
  return env.DB.prepare('SELECT * FROM devices WHERE token_hash = ?').bind(hash).first();
}

// Applies one op inside the same statement batch as the record fold.
async function applyOp(env, op, deviceId, shopId) {
  const rev = Number(op.rev || 1);
  const inserted = await env.DB.prepare(
    `INSERT OR IGNORE INTO ops (id, entity, entity_id, action, rev, payload, at, device_id, received_at, shop_id)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
  )
    // The id the phone chose is unique on the phone; the row here is unique
    // per shop, so two shops can carry the same ticket id without colliding.
    .bind(`${shopId}:${op.id}`, op.entity, op.entityId, op.action || 'upsert',
      rev, JSON.stringify(op.payload ?? null), op.at || now(), deviceId, now(),
      shopId)
    .run();
  if (!inserted.meta || inserted.meta.changes === 0) return 'duplicate';

  if ((op.action || 'upsert') === 'delete') {
    await env.DB.prepare(
      'DELETE FROM records WHERE shop_id = ? AND entity = ? AND entity_id = ?')
      .bind(shopId, op.entity, op.entityId).run();
  } else {
    const version = Number((await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0) + 1;
    await env.DB.prepare(
      `INSERT INTO records (shop_id, entity, entity_id, action, rev, payload, updated_at, version)
       VALUES (?, ?, ?, 'upsert', ?, ?, ?, ?)
       ON CONFLICT(shop_id, entity, entity_id) DO UPDATE SET
         action = 'upsert',
         rev = excluded.rev,
         payload = CASE WHEN excluded.rev >= records.rev THEN excluded.payload ELSE records.payload END,
         updated_at = excluded.updated_at,
         version = excluded.version`
    )
      .bind(shopId, op.entity, op.entityId, rev, JSON.stringify(op.payload ?? null), now(), version).run();
  }
  if (op.entity === 'item') {
    await env.DB.prepare(
      "UPDATE meta SET value = CAST(CAST(value AS INTEGER) + 1 AS TEXT) WHERE key = 'catalog_version'"
    ).run();
  }
  return 'accepted';
}

// A whole page of ops in two database round trips: one batch of
// insert-or-ignore for the ids, one batch of record writes for the ones that
// were new. Same rules as applyOp, same idempotence, far fewer waits.
async function applyOps(env, ops, deviceId, shopId) {
  const accepted = [];
  const duplicates = [];
  const fresh = [];
  const inserts = [];
  for (const op of ops) {
    if (!op || !op.id || !op.entity || !op.entityId) {
      duplicates.push({ id: op && op.id ? op.id : null, reason: 'malformed' });
      continue;
    }
    fresh.push(op);
    inserts.push(env.DB.prepare(
      `INSERT OR IGNORE INTO ops (id, entity, entity_id, action, rev, payload, at, device_id, received_at, shop_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
    ).bind(`${shopId}:${op.id}`, op.entity, op.entityId, op.action || 'upsert',
      Number(op.rev || 1), JSON.stringify(op.payload ?? null), op.at || now(),
      deviceId, now(), shopId));
  }
  if (fresh.length === 0) return { accepted, duplicates };
  const inserted = await env.DB.batch(inserts);

  const writes = [];
  let version = Number((await env.DB.prepare(
    "SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0);
  const startVersion = version;
  for (let i = 0; i < fresh.length; i++) {
    const op = fresh[i];
    const changes = (inserted[i] && inserted[i].meta && inserted[i].meta.changes) || 0;
    if (changes === 0) {
      duplicates.push(op.id);
      continue;
    }
    if ((op.action || 'upsert') === 'delete') {
      writes.push(env.DB.prepare(
        'DELETE FROM records WHERE shop_id = ? AND entity = ? AND entity_id = ?')
        .bind(shopId, op.entity, op.entityId));
    } else {
      version += 1;
      writes.push(env.DB.prepare(
        `INSERT INTO records (shop_id, entity, entity_id, action, rev, payload, updated_at, version)
         VALUES (?, ?, ?, 'upsert', ?, ?, ?, ?)
         ON CONFLICT(shop_id, entity, entity_id) DO UPDATE SET
           action = 'upsert',
           rev = excluded.rev,
           payload = CASE WHEN excluded.rev >= records.rev THEN excluded.payload ELSE records.payload END,
           updated_at = excluded.updated_at,
           version = excluded.version`
      ).bind(shopId, op.entity, op.entityId, Number(op.rev || 1),
        JSON.stringify(op.payload ?? null), now(), version));
    }
    accepted.push(op.id);
  }
  if (writes.length > 0) await env.DB.batch(writes);
  if (version > startVersion) {
    await env.DB.prepare(
      "UPDATE meta SET value = ? WHERE key = 'catalog_version'")
      .bind(String(version)).run();
  }
  return { accepted, duplicates };
}

// --- reading a supplier invoice -----------------------------------------
// Nothing below writes. The catalogue is read, the model is asked what the
// page says, and the answer is a list of lines he approves on the phone.

// Base64 that a phone can send in one request without the worker choking on
// it: a 6 MB photo or a long voice note, and no more.
const MAX_B64 = 8_000_000;

// What a reply may carry. The words of an answer, and the lines of a reading,
// are small; anything larger is not an answer and is refused rather than
// stored.
const MAX_REPLY_TEXT = 8_000;
const MAX_REPLY_DATA = 60_000;

// The catalogue the matcher reads. The version number is the one the sync
// already bumps, so a copy kept between requests is never older than the
// shop's own data.
let catalogCache = { shopId: null, version: -1, at: 0, items: [] };

/** The names the shop has already learned for its items, for the names this
 *  invoice printed. One small indexed read, so the dictionary costs the reading
 *  nothing on a shop that has twenty thousand items. */
async function loadAliases(env, shopId, keys) {
  const map = new Map();
  if (!keys.length) return map;
  const marks = keys.map(() => '?').join(',');
  const rows = await env.DB.prepare(
    `SELECT item_id, alias_normalized, source FROM aliases WHERE shop_id = ? AND alias_normalized IN (${marks}) LIMIT 5000`
  ).bind(shopId, ...keys).all();
  for (const row of rows.results || []) {
    const list = map.get(row.alias_normalized) || [];
    list.push({ itemId: row.item_id, source: row.source });
    map.set(row.alias_normalized, list);
  }
  return map;
}

async function loadCatalog(env, shopId) {
  const version = Number(
    (await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0
  );
  const fresh = catalogCache.shopId === shopId && catalogCache.version === version &&
    Date.now() - catalogCache.at < 10 * 60 * 1000;
  if (fresh) return catalogCache.items;
  const rows = await env.DB.prepare(
    "SELECT entity_id AS id, payload FROM records WHERE shop_id = ? AND entity = 'item' LIMIT 20000"
  ).bind(shopId).all();
  const items = [];
  for (const row of rows.results || []) {
    let payload;
    try { payload = JSON.parse(row.payload); } catch { continue; }
    const codes = Array.isArray(payload.barcodes) ? payload.barcodes.map(String) : [];
    items.push({
      id: row.id,
      name: payload.name ?? '',
      nameAr: payload.nameAr ?? null,
      englishName: payload.englishName ?? null,
      barcode: codes[0] ?? null,
      barcodes: codes,
      parts: payload.parts ?? null,
      costPrice: payload.costPrice ?? null,
      salesPrice: payload.salesPrice ?? null,
    });
  }
  catalogCache = { shopId, version, at: Date.now(), items };
  return items;
}

async function loadVendors(env, shopId) {
  const rows = await env.DB.prepare(
    "SELECT entity_id AS id, payload FROM records WHERE shop_id = ? AND entity = 'vendor' LIMIT 2000"
  ).bind(shopId).all();
  const vendors = [];
  for (const row of rows.results || []) {
    let payload;
    try { payload = JSON.parse(row.payload); } catch { continue; }
    vendors.push({ id: row.id, name: payload.name ?? '', nameAr: payload.nameAr ?? null });
  }
  return vendors;
}

/** Whatever shape the model answers in, the text is in one of these. */
function aiText(out) {
  if (!out) return '';
  if (typeof out === 'string') return out;
  if (typeof out.response === 'string') return out.response;
  const choice = out.choices && out.choices[0];
  const content = choice && choice.message && choice.message.content;
  if (typeof content === 'string') return content;
  if (Array.isArray(content)) return content.map((part) => part.text || '').join('');
  if (typeof out.result === 'string') return out.result;
  return '';
}

async function readInvoiceImage(env, base64, mime, prompt = EXTRACT_PROMPT) {
  return readImage(env, { base64, mime, prompt });
}

async function transcribeArabic(env, base64) {
  return transcribe(env, { base64 });
}

async function parseInvoiceWords(env, text) {
  const { text: answer } = await readText(env, { prompt: `${EXTRACT_PROMPT}\n\nالكلام:\n${text}` });
  return answer;
}


// --- chat: the thread, its messages, and the invoice it works on ----------

async function chatThread(env, shopId, threadId) {
  if (threadId) {
    const row = await env.DB.prepare(
      'SELECT * FROM chat_threads WHERE id = ? AND shop_id = ?').bind(String(threadId), shopId).first();
    if (row) return row;
  }
  const latest = await env.DB.prepare(
    'SELECT * FROM chat_threads WHERE shop_id = ? ORDER BY updated_at DESC LIMIT 1').bind(shopId).first();
  if (latest) return latest;
  const id = 'thr_' + crypto.randomUUID().replace(/-/g, '').slice(0, 20);
  await env.DB.prepare(
    'INSERT INTO chat_threads (id, shop_id, created_at, updated_at) VALUES (?, ?, ?, ?)')
    .bind(id, shopId, now(), now()).run();
  return { id, shop_id: shopId };
}

async function addMessage(env, threadId, shopId, { role, kind, text = '', data = null, status = 'sent' }) {
  const id = 'msg_' + crypto.randomUUID().replace(/-/g, '').slice(0, 22);
  const last = await env.DB.prepare(
    'SELECT COALESCE(MAX(seq), 0) AS n FROM chat_messages WHERE thread_id = ?').bind(threadId).first();
  const seq = Number(last?.n ?? 0) + 1;
  await env.DB.prepare(
    `INSERT INTO chat_messages (id, thread_id, shop_id, role, kind, body, data, status, seq, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`)
    .bind(id, threadId, shopId, role, kind, text, data ? JSON.stringify(data) : null, status, seq, now()).run();
  return { id, seq };
}

async function chatMessages(env, threadId, after = 0) {
  const rows = await env.DB.prepare(
    'SELECT * FROM chat_messages WHERE thread_id = ? AND seq > ? ORDER BY seq').bind(threadId, Number(after) || 0).all();
  return (rows.results || []).map((row) => ({
    id: row.id,
    seq: row.seq,
    role: row.role,
    kind: row.kind,
    text: row.body || '',
    data: row.data ? JSON.parse(row.data) : null,
    status: row.status,
    at: row.created_at,
  }));
}

async function chatDraft(env, threadId) {
  const row = await env.DB.prepare(
    'SELECT state FROM chat_drafts WHERE thread_id = ?').bind(threadId).first();
  if (!row) return null;
  try { return JSON.parse(row.state); } catch { return null; }
}

async function saveDraft(env, threadId, shopId, draft) {
  await env.DB.prepare(
    `INSERT INTO chat_drafts (thread_id, shop_id, state, updated_at) VALUES (?, ?, ?, ?)
     ON CONFLICT(thread_id) DO UPDATE SET state = excluded.state, updated_at = excluded.updated_at`)
    .bind(threadId, shopId, JSON.stringify(draft), now()).run();
}

/** One reply from the shop's Instinct, or one choice he made himself, applied
 *  to the invoice and written back as the messages the screen draws. */
async function applyChatChange(env, threadId, shopId, { draft, intent, text = '' }) {
  const written = [];
  const beforeTotals = draftTotals(draft);
  const applied = applyIntent(draft, intent);
  await saveDraft(env, threadId, shopId, applied.draft);
  if (text) {
    written.push(await addMessage(env, threadId, shopId, { role: 'assistant', kind: 'text', text }));
  }
  written.push(await addMessage(env, threadId, shopId, {
    role: 'assistant',
    kind: 'card',
    data: resultCard(applied.draft, {
      diff: applied.diff,
      actions: applied.actions,
      before: beforeTotals.total,
    }),
  }));
  const waiting = firstChoice(applied.draft);
  if (waiting) {
    written.push(await addMessage(env, threadId, shopId, {
      role: 'assistant', kind: 'card', data: choiceCard(applied.draft, waiting),
    }));
  }
  return { written, draft: applied.draft };
}

async function handle(request, env, ctx) {
  const url = new URL(request.url);
  const path = url.pathname.replace(/\/+$/, '') || '/';

  if (path === '/health') {
    const row = await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first();
    const count = await env.DB.prepare('SELECT COUNT(*) AS n FROM ops').first();
    // `claimed` lets the settings screen know whether to offer «أنشئ كود
    // للمزامنة» or «ادخل الكود», without trying and reading the error.
    const claimed = await env.DB.prepare("SELECT value FROM meta WHERE key = 'shop_code_hash'").first();
    return json({ ok: true, service: 'nour-pharmacy', claimed: Boolean(claimed), catalogVersion: Number(row?.value ?? 0), ops: count?.n ?? 0, at: now() });
  }

  // The first phone to run the app sets the code for the shop. Nothing secret
  // has to travel to him: he picks it, on his own phone, once.
  if (path === '/v1/claim' && request.method === 'POST') {
    if (await tooManyAttempts(env, request, 'claim')) return json({ ok: false, error: 'too_many_attempts' }, 429);
    const body = await request.json().catch(() => ({}));
    const code = String(body.code || '').trim();
    const problem = codeProblem(code);
    if (problem) return json({ ok: false, error: problem }, 400);
    const claimed = await env.DB.prepare("SELECT value FROM meta WHERE key = 'shop_code_hash'").first();
    if (claimed) return json({ ok: false, error: 'already_claimed' }, 409);
    await env.DB.prepare("INSERT INTO meta(key, value) VALUES ('shop_code_hash', ?)").bind(await sha256(code)).run();
    return json({ ok: true, claimed: true });
  }

  if (path === '/v1/enroll' && request.method === 'POST') {
    if (await tooManyAttempts(env, request, 'enroll')) return json({ ok: false, error: 'too_many_attempts' }, 429);
    const body = await request.json().catch(() => ({}));
    const code = String(body.code || '').trim();
    const stored = await env.DB.prepare("SELECT value FROM meta WHERE key = 'shop_code_hash'").first();
    const wanted = stored?.value || (env.SHOP_CODE ? await sha256(env.SHOP_CODE) : null);
    if (!wanted || (await sha256(code)) !== wanted) return json({ ok: false, error: 'bad_code' }, 403);
    const id = body.deviceId ? String(body.deviceId) : crypto.randomUUID();
    const token = randomToken();
    await env.DB.prepare(
      `INSERT INTO devices (id, name, token_hash, created_at, last_seen) VALUES (?, ?, ?, ?, ?)
       ON CONFLICT(id) DO UPDATE SET name = excluded.name, token_hash = excluded.token_hash, last_seen = excluded.last_seen`
    ).bind(id, String(body.name || ''), await sha256(token), now(), now()).run();
    return json({ ok: true, deviceId: id, token });
  }


  // --- identity -----------------------------------------------------------
  // A shop is created here, once, by the phone number and the password he
  // chooses. There is no shop code to type and nothing derived from a device:
  // the same two things open the same shop on any phone.
  if (path === '/v1/signup' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const phone = normalPhone(body.phone);
    const problem = phoneProblem(phone) || passwordProblem(body.password);
    if (problem) return json({ ok: false, error: problem }, 400);
    if (await tooManyFor(env, 'signup', phone, 5)) {
      return json({ ok: false, error: 'too_many_attempts' }, 429);
    }
    if (await shopByPhone(env, phone)) {
      // Two shops for one pharmacy is worse than no login: the number is the
      // shop, so it can only be created once.
      return json({ ok: false, error: 'phone_taken' }, 409);
    }
    const salt = randomHex(16);
    const iterations = 100000;
    const id = crypto.randomUUID();
    await env.DB.prepare(
      `INSERT INTO shops (id, phone, password_hash, salt, iterations, name, created_at, last_login)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
    ).bind(id, phone, await hashPassword(String(body.password), salt, iterations),
      salt, iterations, String(body.name || ''), now(), now()).run();
    const device = await newDevice(env, id, body.deviceId, body.deviceName);
    return json({ ok: true, shopId: id, phone, ...device });
  }

  if (path === '/v1/login' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const phone = normalPhone(body.phone);
    const problem = phoneProblem(phone);
    if (problem) return json({ ok: false, error: problem }, 400);
    if (await tooManyFor(env, 'login', phone, 5)) {
      return json({ ok: false, error: 'too_many_attempts' }, 429);
    }
    const shop = await shopByPhone(env, phone);
    // The same answer for an unknown number and a wrong password: a stranger
    // learns nothing about which shops exist here.
    if (!shop) return json({ ok: false, error: 'bad_login' }, 403);
    const hash = await hashPassword(String(body.password || ''), shop.salt, shop.iterations);
    if (hash !== shop.password_hash) {
      return json({ ok: false, error: 'bad_login' }, 403);
    }
    await env.DB.prepare('UPDATE shops SET last_login = ? WHERE id = ?')
      .bind(now(), shop.id).run();
    const device = await newDevice(env, shop.id, body.deviceId, body.deviceName);
    return json({ ok: true, shopId: shop.id, phone: shop.phone, ...device });
  }

  // A reset that proves the number, without him typing anything clever: the
  // app asks for a request code, he sends it in the chat he already uses, and
  // the shop's own Instinct turns it into a code he types once.
  if (path === '/v1/reset/request' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const phone = normalPhone(body.phone);
    const problem = phoneProblem(phone);
    if (problem) return json({ ok: false, error: problem }, 400);
    if (await tooManyFor(env, 'reset', phone, 5)) {
      return json({ ok: false, error: 'too_many_attempts' }, 429);
    }
    const shop = await shopByPhone(env, phone);
    // A number with no shop gets the same shape of answer, and a code that
    // will never be minted: the reset cannot be used to discover shops.
    const requestCode = shortCode(8);
    if (shop) {
      await env.DB.prepare(
        `INSERT INTO resets (id, shop_id, code_hash, created_at) VALUES (?, ?, ?, ?)`
      ).bind(crypto.randomUUID(), shop.id, await sha256('request:' + requestCode), now()).run();
    }
    return json({ ok: true, requestCode, minutes: 15 });
  }

  // The minting side. Only a task agent on his account holds this token; the
  // code it returns is useless without the request code it was minted for and
  // dies the moment it is used.
  if (path === '/v1/admin/reset/mint' && request.method === 'POST') {
    const admin = (request.headers.get('x-admin-token') || '').trim();
    if (!env.ADMIN_TOKEN || admin !== env.ADMIN_TOKEN) {
      return json({ ok: false, error: 'unauthorized' }, 401);
    }
    if (await tooManyFor(env, 'mint', admin.slice(0, 8), 30)) {
      return json({ ok: false, error: 'too_many_attempts' }, 429);
    }
    const body = await request.json().catch(() => ({}));
    const requestCode = String(body.requestCode || '').trim().toUpperCase();
    const wanted = await sha256('request:' + requestCode);
    const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
    const row = await env.DB.prepare(
      `SELECT * FROM resets WHERE code_hash = ? AND used_at IS NULL AND created_at > ?`
    ).bind(wanted, since).first();
    if (!row) return json({ ok: false, error: 'bad_request_code' }, 404);
    const code = shortCode(8);
    await env.DB.prepare(
      `INSERT INTO resets (id, shop_id, code_hash, created_at) VALUES (?, ?, ?, ?)`
    ).bind(crypto.randomUUID(), row.shop_id, await sha256('reset:' + code), now()).run();
    await env.DB.prepare('UPDATE resets SET used_at = ? WHERE id = ?')
      .bind(now(), row.id).run();
    return json({ ok: true, code, minutes: 15 });
  }

  if (path === '/v1/reset/complete' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const phone = normalPhone(body.phone);
    const code = String(body.code || '').trim().toUpperCase();
    const problem = phoneProblem(phone) || passwordProblem(body.password);
    if (problem) return json({ ok: false, error: problem }, 400);
    if (await tooManyFor(env, 'reset_complete', phone, 5)) {
      return json({ ok: false, error: 'too_many_attempts' }, 429);
    }
    const shop = await shopByPhone(env, phone);
    if (!shop) return json({ ok: false, error: 'bad_code' }, 403);
    const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
    const row = await env.DB.prepare(
      `SELECT * FROM resets WHERE shop_id = ? AND code_hash = ? AND used_at IS NULL AND created_at > ?`
    ).bind(shop.id, await sha256('reset:' + code), since).first();
    if (!row) return json({ ok: false, error: 'bad_code' }, 403);
    const salt = randomHex(16);
    const iterations = 100000;
    await env.DB.prepare(
      'UPDATE shops SET password_hash = ?, salt = ?, iterations = ? WHERE id = ?'
    ).bind(await hashPassword(String(body.password), salt, iterations),
      salt, iterations, shop.id).run();
    await env.DB.prepare('UPDATE resets SET used_at = ? WHERE id = ?')
      .bind(now(), row.id).run();
    // The reset proves the number, so the phones already signed in stay signed
    // in: a forgotten password is not a lost phone.
    return json({ ok: true, shopId: shop.id, phone: shop.phone });
  }

  // --- the chat bridge ----------------------------------------------------
  // His own Instinct answers here. A dedicated token, so a reply can be
  // delivered by opening a link from the email itself.
  //
  // Two doors to the same answer: a GET whose words and JSON ride in the URL
  // (one clickable line, nothing to assemble), and a POST that takes the same
  // three things in a JSON body for an answer too long to be a URL. Both share
  // one idempotency key, so an answer that arrives twice — a link opened
  // again, a fetch retried — changes the invoice once.
  if (path === '/v1/chat/reply') {
    const fromQuery = {
      token: url.searchParams.get('token') || '',
      id: url.searchParams.get('id') || '',
      text: url.searchParams.get('text') || '',
      data: url.searchParams.get('data') || '',
      json: url.searchParams.get('json') === '1',
      t: url.searchParams.get('t') || '',
      e: url.searchParams.get('e') || '',
    };
    let given = fromQuery;
    if (request.method === 'POST') {
      const body = await request.json().catch(() => ({}));
      given = {
        token: String(body.token ?? fromQuery.token ?? ''),
        id: String(body.id ?? fromQuery.id ?? ''),
        text: String(body.text ?? ''),
        data: body.data == null
          ? ''
          : (typeof body.data === 'string' ? body.data : JSON.stringify(body.data)),
        json: body.json === true || fromQuery.json,
        t: String(body.t ?? fromQuery.t ?? ''),
        e: String(body.e ?? fromQuery.e ?? ''),
      };
    }
    const wanted = env.BRIDGE_TOKEN || '';
    const messageId = given.id.trim();
    // Two ways in: the shop's own key (a person answering by hand) or the
    // signature that was minted for this one message, which is all the email
    // carries. Neither is spent by a refusal, and neither is ever logged.
    let allowed = Boolean(wanted) && given.token === wanted;
    if (!allowed && messageId) {
      allowed = await verifyReply(wanted, messageId, given.t, given.e);
    }
    if (!allowed) return json({ ok: false, error: 'forbidden' }, 403);
    if (!messageId) return json({ ok: false, error: 'no_id' }, 400);
    const text = given.text.trim();
    const rawData = String(given.data || '').trim();
    // A reply has to say something. This endpoint is a GET behind a token in an
    // email, so a link preview or a mail scanner that fetches the URL would
    // otherwise write an empty answer into his thread. Nothing is written, and
    // the token is not spent, when the call carries no answer.
    if (!text && !rawData) return json({ ok: false, error: 'empty_reply' }, 400);
    if (text.length > MAX_REPLY_TEXT || rawData.length > MAX_REPLY_DATA) {
      return json({ ok: false, error: 'too_big' }, 413);
    }
    const data = readReplyData(rawData);
    const hasData = data && typeof data === 'object' && Object.keys(data).length > 0;
    // A `data` that was sent but did not parse is a mistake, not an empty
    // answer: saying so beats writing half a reply.
    if (rawData && !hasData) return json({ ok: false, error: 'bad_data' }, 400);
    const message = await env.DB.prepare('SELECT * FROM chat_messages WHERE id = ?').bind(messageId).first();
    if (!message) return json({ ok: false, error: 'no_message' }, 404);
    // A reply answers something he asked. A card or a note is never the
    // question, and an id from another thread is refused rather than followed.
    if (message.role !== 'user') return json({ ok: false, error: 'not_a_question' }, 400);
    const askedThread = (url.searchParams.get('thread') || '').trim();
    if (askedThread && askedThread !== message.thread_id) {
      return json({ ok: false, error: 'wrong_thread' }, 400);
    }
    const shopId = message.shop_id || 'legacy';
    const threadId = message.thread_id;

    // The same answer twice is one answer: a link opened again, or a mail
    // client that retried, must not double a discount.
    const hash = await sha256(`${text}|${JSON.stringify(data)}`);
    const seen = await env.DB.prepare(
      'SELECT 1 AS x FROM chat_replies WHERE message_id = ? AND reply_hash = ?').bind(messageId, hash).first();
    if (seen) {
      return given.json
        ? json({ ok: true, duplicate: true, messageId })
        : new Response('OK 0', { headers: { 'content-type': 'text/plain; charset=utf-8' } });
    }
    await env.DB.prepare('INSERT INTO chat_replies (message_id, reply_hash, created_at) VALUES (?, ?, ?)')
      .bind(messageId, hash, now()).run();

    const written = [];
    let draft = await chatDraft(env, threadId);
    const type = String(data.type || (Array.isArray(data.lines) ? 'invoice' : data.intent ? 'intent' : 'text'));
    if (type === 'invoice' && Array.isArray(data.lines) && data.lines.length) {
      // The lines are his reading of the page; the catalogue, the matches and
      // the money are this shop's own, computed here and never sent back.
      const catalog = await loadCatalog(env, shopId);
      const vendors = await loadVendors(env, shopId);
      const rows = data.lines.map((line) => ({
        name: String(line?.name ?? ''),
        name_page: '',
        name_latin: String(line?.nameLatin ?? line?.name_latin ?? ''),
        packs: line?.packs ?? null,
        cost: line?.cost ?? null,
        discount: line?.discount ?? null,
        expiry: line?.expiry ?? null,
        total: line?.total ?? null,
        barcode: line?.barcode ?? null,
      }));
      const aliases = await loadAliases(env, shopId, [...new Set(rows.flatMap((line) => aliasKeys(line)))]);
      const built = buildInvoice({ supplier: data.supplier || '', lines: rows }, { catalog, vendors, aliases });
      draft = draftFromReading(built, { number: data.number || '', supplier: data.supplier || '' });
      await saveDraft(env, threadId, shopId, draft);
      if (text) written.push(await addMessage(env, threadId, shopId, { role: 'assistant', kind: 'text', text }));
      written.push(await addMessage(env, threadId, shopId, {
        role: 'assistant', kind: 'card', data: invoiceCard(draft),
      }));
      const waiting = firstChoice(draft);
      if (waiting) {
        written.push(await addMessage(env, threadId, shopId, {
          role: 'assistant', kind: 'card', data: choiceCard(draft, waiting),
        }));
      }
    } else if (type === 'intent' && draft) {
      const applied = await applyChatChange(env, threadId, shopId, { draft, intent: data.intent || {}, text });
      draft = applied.draft;
      written.push(...applied.written);
    } else if (text) {
      written.push(await addMessage(env, threadId, shopId, { role: 'assistant', kind: 'text', text }));
    }
    await env.DB.prepare('UPDATE chat_messages SET status = ?, replied_at = ? WHERE id = ?')
      .bind('answered', now(), messageId).run();
    await env.DB.prepare('UPDATE chat_threads SET updated_at = ? WHERE id = ?').bind(now(), threadId).run();
    const totals = draft ? draftTotals(draft) : null;
    if (given.json) {
      return json({ ok: true, threadId, messageId, messages: written.map((row) => row.id), totals });
    }
    // A short line a fetch can read without parsing anything.
    return new Response(`OK ${written.length}`, {
      headers: { 'content-type': 'text/plain; charset=utf-8' },
    });
  }

  const device = await deviceFrom(request, env);
  if (!device) return json({ ok: false, error: 'unauthorized' }, 401);
  await env.DB.prepare('UPDATE devices SET last_seen = ? WHERE id = ?').bind(now(), device.id).run();

  // --- chat: the screen in the app ---------------------------------------
  if (path === '/v1/chat/thread' && request.method === 'GET') {
    const shopId = device.shop_id || 'legacy';
    const thread = await chatThread(env, shopId, url.searchParams.get('threadId'));
    const messages = await chatMessages(env, thread.id, url.searchParams.get('after') || 0);
    const draft = await chatDraft(env, thread.id);
    return json({
      ok: true,
      threadId: thread.id,
      messages,
      draft: draft ? {
        ...draftTotals(draft),
        supplier: draft.supplier || '',
        number: draft.number || '',
        saved: Boolean(draft.saved),
      } : null,
      // What the screen needs to know to keep asking: a message he sent that
      // has not been answered yet.
      pending: messages.some((row) => row.role === 'user' && row.status !== 'answered' && row.status !== 'failed'),
    });
  }

  if (path === '/v1/chat/send' && request.method === 'POST') {
    const body = await request.json().catch(() => null);
    if (!body || typeof body !== 'object') return json({ ok: false, error: 'bad_body' }, 400);
    const shopId = device.shop_id || 'legacy';
    const thread = await chatThread(env, shopId, body.threadId);
    const text = typeof body.text === 'string' ? body.text.trim() : '';
    const image = typeof body.image === 'string' ? body.image : '';
    const pick = body.pick && typeof body.pick === 'object' ? body.pick : null;
    const action = typeof body.action === 'string' ? body.action : '';
    if (image.length > MAX_B64) return json({ ok: false, error: 'too_big' }, 413);
    if ([text, image, pick, action].filter(Boolean).length !== 1) {
      return json({ ok: false, error: 'one_input' }, 400);
    }

    // A choice he made from a shortlist the server already showed him, or a
    // save: nothing to read, nothing to wait for, the same second.
    if (pick || action) {
      const draft = await chatDraft(env, thread.id);
      if (!draft) return json({ ok: false, error: 'no_draft' }, 409);
      const intent = pick
        ? { op: 'resolve', line: Number(pick.lineNo), itemId: pick.itemId }
        : { op: action === 'undo' ? 'undo' : action === 'save' ? 'save' : 'none' };
      const applied = await applyChatChange(env, thread.id, shopId, { draft, intent });
      await env.DB.prepare('UPDATE chat_threads SET updated_at = ? WHERE id = ?').bind(now(), thread.id).run();
      return json({
        ok: true,
        threadId: thread.id,
        instant: true,
        messages: applied.written.map((row) => row.id),
        totals: draftTotals(applied.draft),
      });
    }

    const kind = image ? 'photo' : 'text';
    const message = await addMessage(env, thread.id, shopId, {
      role: 'user', kind, text, status: 'queued',
    });
    await env.DB.prepare('UPDATE chat_threads SET updated_at = ? WHERE id = ?').bind(now(), thread.id).run();

    // The email goes out after this answer is on its way: his screen never
    // waits for a mail provider, and a send that fails is a status on the
    // message, not a message that vanished.
    const deliver = (async () => {
      const shop = await env.DB.prepare('SELECT name, phone FROM shops WHERE id = ?').bind(shopId).first();
      const base = url.origin;
      const mail = await chatEmail({
        message: { id: message.id, kind, text },
        threadId: thread.id,
        shop: shop ? (shop.name || shop.phone) : '',
        base,
        secret: env.BRIDGE_TOKEN || '',
      });
      const sent = await sendChatEmail(env, {
        to: env.CHAT_TO_EMAIL || 'youvet-preview@mail.instinct.com',
        from: env.CHAT_FROM_EMAIL || '',
        fromName: shop?.name || 'Nour Pharmacy',
        subject: mail.subject,
        text: mail.text,
        html: mail.html,
        attachment: image ? { content: image, name: 'invoice.jpg' } : null,
      });
      await env.DB.prepare('UPDATE chat_messages SET status = ? WHERE id = ?')
        .bind(sent.ok ? 'delivered' : 'failed', message.id).run();
      if (!sent.ok) {
        console.log('chat email failed', sent.error, (sent.detail || '').slice(0, 200));
        await addMessage(env, thread.id, shopId, {
          role: 'assistant',
          kind: 'note',
          text: 'الإيميل مش راجع من السيرفر',
          data: { card: 'note', reason: sent.error },
        });
      }
    })();
    if (ctx && ctx.waitUntil) ctx.waitUntil(deliver);
    else await deliver;

    return json({ ok: true, threadId: thread.id, messageId: message.id, seq: message.seq, status: 'queued' });
  }

  if (path === '/v1/logout' && request.method === 'POST') {
    // One phone is cut off, deliberately, and the other stays signed in.
    await env.DB.prepare('DELETE FROM devices WHERE id = ?').bind(device.id).run();
    return json({ ok: true, deviceId: device.id });
  }

  if (path === '/v1/me') {
    const shop = device.shop_id
      ? await env.DB.prepare('SELECT id, phone, name FROM shops WHERE id = ?')
          .bind(device.shop_id).first()
      : null;
    return json({ ok: true, deviceId: device.id, shop });
  }

  if (path === '/v1/ops' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const ops = Array.isArray(body.ops) ? body.ops : [];
    if (ops.length === 0) return json({ ok: true, accepted: [], duplicates: [] });
    if (ops.length > 500) return json({ ok: false, error: 'too_many_ops' }, 413);
    // Two round trips for the whole page instead of four per operation: the
    // phone sends a page of history, and 49,000 tickets must not take hours of
    // one statement at a time.
    const result = await applyOps(env, ops, device.id, device.shop_id || 'legacy');
    return json({ ok: true, accepted: result.accepted, duplicates: result.duplicates });
  }

  if (path === '/v1/catalog') {
    const since = Number(url.searchParams.get('since') || 0);
    const version = Number((await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0);
    const rows = await env.DB.prepare(
      `SELECT entity_id, rev, version, payload FROM records
       WHERE shop_id = ? AND entity = 'item' AND version > ? ORDER BY version`
    ).bind(device.shop_id || 'legacy', since).all();
    const items = (rows.results || []).map((r) => ({ id: r.entity_id, rev: r.rev, version: r.version, item: JSON.parse(r.payload) }));
    return json({ ok: true, version, since, count: items.length, items });
  }

  // One page of a shop's own history, by entity. The phone asks for a page at
  // a time so a wiped phone can rebuild 49,000 tickets without holding them
  // all in memory.
  if (path === '/v1/history') {
    const shopId = device.shop_id || 'legacy';
    const entity = String(url.searchParams.get('entity') || '');
    const offset = Math.max(0, Number(url.searchParams.get('offset') || 0));
    // Keyset, not offset: «after this id» reads one index range instead of
    // walking every row before it, so page 200 costs what page one costs.
    const after = String(url.searchParams.get('after') || '');
    const limit =
      Math.min(5000, Math.max(1, Number(url.searchParams.get('limit') || 200)));
    if (!entity) return json({ ok: false, error: 'entity_required' }, 400);
    const total = (await env.DB.prepare(
      'SELECT COUNT(*) AS n FROM records WHERE shop_id = ? AND entity = ?')
      .bind(shopId, entity).first())?.n ?? 0;
    const rows = await env.DB.prepare(
      `SELECT entity_id, rev, payload FROM records
       WHERE shop_id = ? AND entity = ? AND entity_id > ?
       ORDER BY entity_id LIMIT ?`)
      .bind(shopId, entity, after, limit).all();
    return json({
      ok: true,
      entity,
      total,
      offset,
      count: (rows.results || []).length,
      rows: (rows.results || []).map((r) => ({
        id: r.entity_id,
        rev: r.rev,
        payload: JSON.parse(r.payload),
      })),
    });
  }

  // The whole shop in one request. A fresh phone asks for this instead of
  // sixty pages: the body is newline-delimited JSON, streamed, and gzipped
  // here so the bytes on his carrier are small. One line is one record; the
  // first line says how many of each, so the phone can show a real total from
  // the first second instead of guessing.
  if (path === '/v1/snapshot') {
    const shopId = device.shop_id || 'legacy';
    const chunk = Math.min(
      5000,
      Math.max(200, Number(url.searchParams.get('chunk') || 2000))
    );
    const encoder = new TextEncoder();
    const entities = ['item', 'vendor', 'ticket', 'purchase'];
    const raw = new ReadableStream({
      async start(controller) {
        const send = (obj) =>
          controller.enqueue(encoder.encode(JSON.stringify(obj) + '\n'));
        try {
          const counts = {};
          for (const entity of entities) {
            counts[entity] =
              (await env.DB.prepare(
                'SELECT COUNT(*) AS n FROM records WHERE shop_id = ? AND entity = ?'
              ).bind(shopId, entity).first())?.n ?? 0;
          }
          const catalogVersion = Number(
            (await env.DB.prepare(
              "SELECT value FROM meta WHERE key = 'catalog_version'"
            ).first())?.value ?? 0
          );
          send({ t: 'meta', v: 1, counts, catalogVersion });
          for (const entity of entities) {
            let after = '';
            let sent = 0;
            while (true) {
              const rows = await env.DB.prepare(
                `SELECT entity_id, rev, payload FROM records
                 WHERE shop_id = ? AND entity = ? AND entity_id > ?
                 ORDER BY entity_id LIMIT ?`
              ).bind(shopId, entity, after, chunk).all();
              const list = rows.results || [];
              if (list.length === 0) break;
              for (const row of list) {
                send([entity, row.entity_id, row.rev, JSON.parse(row.payload)]);
              }
              sent += list.length;
              after = list[list.length - 1].entity_id;
              if (list.length < chunk) break;
            }
            send({ t: 'done', entity, n: sent });
          }
          send({ t: 'end' });
          controller.close();
        } catch (error) {
          controller.error(error);
        }
      },
    });
    // Not gzipped here: the edge already compresses this, and doing it twice
    // costs the phone a decode of a decode. The body leaves as plain lines and
    // arrives small.
    return new Response(raw, {
      headers: {
        'content-type': 'application/json; charset=utf-8',
        'cache-control': 'no-store',
      },
    });
  }

  // What the phone says about its own launch: per-step timings and the frame
  // stats it saw. Written small and read by the shop's own agent, so nobody
  // has to ask him for a log or a setting.
  if (path === '/v1/diag') {
    if (request.method !== 'POST') return json({ ok: false, error: 'post' }, 405);
    const body = await request.json().catch(() => null);
    if (!body || typeof body !== 'object') {
      return json({ ok: false, error: 'bad_body' }, 400);
    }
    const text = JSON.stringify(body).slice(0, 20000);
    await env.DB.prepare(
      "INSERT INTO meta (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value"
    ).bind('diag.' + (device.shop_id || 'legacy'), text).run();
    return json({ ok: true });
  }

  // A supplier invoice, read from a photo, a voice note, or the words of one.
  // The answer is what each line says and what it most likely is; the line he
  // has not chosen stays unsure and nothing is written anywhere.
  if (path === '/v1/ai/invoice' && request.method === 'POST') {
    if (!env.AI) return json({ ok: false, error: 'ai_unavailable' }, 503);
    const shopId = device.shop_id || 'legacy';
    if (await tooManyFor(env, 'ai-invoice', shopId, 120)) {
      return json({ ok: false, error: 'too_many' }, 429);
    }
    const body = await request.json().catch(() => null);
    if (!body || typeof body !== 'object') return json({ ok: false, error: 'bad_body' }, 400);
    const image = typeof body.image === 'string' ? body.image : '';
    // The name column on its own, cropped and enlarged by the phone. Optional:
    // a photo that arrives without it is still read, only with weaker names.
    const namesImage = typeof body.names === 'string' ? body.names : '';
    const audio = typeof body.audio === 'string' ? body.audio : '';
    const words = typeof body.text === 'string' ? body.text.trim() : '';
    if ([image, audio, words].filter(Boolean).length !== 1) {
      return json({ ok: false, error: 'one_input' }, 400);
    }
    if (image.length > MAX_B64 || audio.length > MAX_B64) {
      return json({ ok: false, error: 'too_big' }, 413);
    }
    let heard = '';
    let raw = null;
    let reading_model = '';
    let reading_note = '';
    let peek = '';
    try {
      if (image) {
        const mime = typeof body.mime === 'string' ? body.mime : 'image/jpeg';
        const asked = Date.now();
        // Asked one after the other, not side by side: two readings at once
        // against the same model took seventy seconds where the two in turn
        // take thirty. The numbers first, because without them there is no
        // invoice to name.
        const read = await readInvoiceImage(env, image, mime, promptFor(body.fields));
        peek = String(read.text || '');
        raw = readJson(read.text);
        reading_model = read.provider || '';
        reading_note = read.note || '';
        // A model that answers with prose has not read the invoice. Asking once
        // more is cheap next to telling him his invoice could not be read — but
        // only while there is still time for the phone to get the answer: a
        // reading takes about half a minute, so the guard has to allow one.
        if (!raw && Date.now() - asked < 40000) {
          const again = await readInvoiceImage(env, image, mime, promptFor(body.fields));
          const second = readJson(again.text);
          if (second) {
            raw = second;
            reading_model = again.provider || reading_model;
          } else {
            peek = String(again.text || '');
            reading_note = [reading_note, again.note].filter(Boolean).join('; ');
          }
        }
      } else {
        heard = audio ? await transcribeArabic(env, audio) : words;
        if (heard) raw = readJson(await parseInvoiceWords(env, heard));
      }
    } catch (error) {
      return json({ ok: false, error: 'model_failed', detail: String(error && error.message ? error.message : error) }, 502);
    }
    // The model answered with something that is not a reading: say so and show
    // him what was heard. Never a made-up line.
    if (!raw) {
      // What the model actually said, for whoever has to fix it — never sent to
      // the phone, where it would only look like a reading.
      console.log('unreadable', reading_model, peek.slice(0, 600));
      return json({ ok: false, error: 'unreadable', heard, provider: reading_model, note: reading_note }, 200);
    }
    const catalog = await loadCatalog(env, shopId);
    const vendors = await loadVendors(env, shopId);
    const aliasesFor = (lines) => loadAliases(env, shopId, [...new Set(lines.flatMap((line) => aliasKeys({
      name: String(line?.name ?? ''),
      nameLatin: String(line?.name_latin ?? ''),
    })))]).catch(() => new Map());
    let aliases = await aliasesFor(Array.isArray(raw?.lines) ? raw.lines : []);
    let draft = buildInvoice(raw, { catalog, vendors, aliases });
    // The names are read a second time only when the first reading did not
    // settle the page: a clean invoice costs one reading, and the slow second
    // one is spent where it buys something. Six lines out of ten is the line
    // between «the page was read» and «the page needs help».
    const weakLines = (Array.isArray(raw?.lines) ? raw.lines : []).filter((line) => {
      const name = String(line?.name ?? '').trim();
      return name.length < 4 || !/[\u0600-\u06FF]{4,}|[A-Za-z]{4,}/.test(name);
    }).length;
    const weak = `${weakLines} of ${draft.counts.lines} names weak`;
    const needsNames = weakLines > 0 || draft.counts.matched < Math.ceil(draft.counts.lines * 0.6);
    if (namesImage && draft.counts.lines && needsNames) {
      try {
        const namesRead = await readImage(env, {
          base64: namesImage,
          mime: typeof body.mime === 'string' ? body.mime : 'image/jpeg',
          prompt: NAMES_PROMPT,
        });
        const names = cleanNames(readJson(namesRead.text));
        const rows = Array.isArray(raw?.lines) ? raw.lines : [];
        if (names.length && names.length === rows.length) {
          raw = {
            ...raw,
            lines: rows.map((line, i) => ({
              ...line,
              // The cropped column names the line, and it is the only name
              // used: the page's own reading of a name that small is what was
              // wrong in the first place, and keeping it beside the good one
              // gave the reader two names to disagree about.
              name: names[i].name || line.name,
              name_page: names[i].name ? '' : line.name,
              name_latin: names[i].nameLatin || line.name_latin,
            })),
          };
          aliases = await aliasesFor(raw.lines);
          draft = buildInvoice(raw, { catalog, vendors, aliases });
          reading_note = [reading_note, 'names read twice: ' + weak].filter(Boolean).join('; ');
        }
      } catch (error) {
        reading_note = [reading_note, 'names failed'].filter(Boolean).join('; ');
      }
    } else {
      reading_note = [reading_note, 'one reading: names ' + weak].filter(Boolean).join('; ');
    }
    return json({
      ok: true,
      heard,
      model: reading_model,
      provider: reading_model,
      note: reading_note,
      ...draft,
    });
  }

  // Making the shop's dictionary, once: the Arabic name of every item he has
  // actually bought, most-bought first. Batched, so a day's free quota is a
  // pause and not a loss, and each item is marked when it is done.
  if (path === '/v1/ai/alias-gen' && request.method === 'POST') {
    const shopId = device.shop_id || 'legacy';
    const body = await request.json().catch(() => ({}));
    const wanted = Math.min(Math.max(Number(body?.items) || 100, 1), 600);
    const started = Date.now();
    const pending = await env.DB.prepare(
      `SELECT r.item_id AS id, json_extract(rec.payload, '$.name') AS name,
              json_extract(rec.payload, '$.nameAr') AS nameAr
         FROM item_rank r
         JOIN records rec ON rec.shop_id = r.shop_id AND rec.entity = 'item' AND rec.entity_id = r.item_id
        WHERE r.shop_id = ?
          AND NOT EXISTS (SELECT 1 FROM alias_jobs j WHERE j.shop_id = r.shop_id AND j.item_id = r.item_id)
        ORDER BY r.lines DESC
        LIMIT ?`
    ).bind(shopId, wanted).all();
    const rows = pending.results || [];
    const left = await env.DB.prepare(
      `SELECT COUNT(*) AS n FROM item_rank r WHERE r.shop_id = ?
          AND NOT EXISTS (SELECT 1 FROM alias_jobs j WHERE j.shop_id = r.shop_id AND j.item_id = r.item_id)`
    ).bind(shopId).first();
    if (!rows.length) return json({ ok: true, done: 0, remaining: 0, aliases: 0 });

    const now = new Date().toISOString();
    const save = async (itemId, alias, source) => {
      const key = normalizeAr(alias);
      if (key.length < 3) return 0;
      // A name that two items answer to is not evidence for either: it makes
      // the reader stop at a shortlist where one row was about to match. So a
      // made-up name is dropped rather than written a second time.
      if (source === 'generated') {
        const other = await env.DB.prepare(
          "SELECT item_id FROM aliases WHERE shop_id = ? AND alias_normalized = ? AND item_id <> ? LIMIT 1"
        ).bind(shopId, key, String(itemId)).first();
        if (other) return 0;
      }
      await env.DB.prepare(
        "INSERT INTO aliases (shop_id, item_id, alias_normalized, lang, source, hits, created_at) VALUES (?, ?, ?, 'ar', ?, 0, ?) ON CONFLICT(shop_id, item_id, alias_normalized) DO NOTHING"
      ).bind(shopId, String(itemId), key, source, now).run();
      return 1;
    };
    let done = 0;
    let written = 0;
    let note = '';
    const BATCH = 40;
    for (let i = 0; i < rows.length && Date.now() - started < 88000; i += BATCH) {
      const chunk = rows.slice(i, i + BATCH);
      for (const row of chunk) {
        if (row.nameAr) written += await save(row.id, row.nameAr, 'catalogue');
      }
      const list = chunk.filter((row) => row.name).map((row) => ({ id: String(row.id), name: row.name }));
      if (list.length) {
        const prompt = `أنت صيدلي مصري. لكل صنف في القائمة (الاسم اللاتيني زي ما هو مكتوب في كتالوج الموردين) اكتب الاسم العربي اللي بيتكتب في فاتورة المورد واللي بيقوله الصيدلي في الصيدلية. اسم واحد أو اسمين بالكتير، من غير شرح ومن غير زيادة جرعة.
أرجع JSON فقط بالشكل ده: [{"id":"12847","ar":["اسم عربي","اسم تاني"]}]
الأصناف: ${JSON.stringify(list)}`;
        let answer = '';
        try {
          answer = (await readText(env, { prompt })).text;
        } catch (error) {
          note = String(error && error.message ? error.message : error);
        }
        const from = answer.indexOf('[');
        const to = answer.lastIndexOf(']');
        let parsed = null;
        if (from >= 0 && to > from) {
          try { parsed = JSON.parse(answer.slice(from, to + 1)); } catch { parsed = null; }
        }
        if (Array.isArray(parsed)) {
          for (const entry of parsed) {
            const id = entry && entry.id != null ? String(entry.id) : '';
            const names = entry && Array.isArray(entry.ar) ? entry.ar : (entry && typeof entry.ar === 'string' ? [entry.ar] : []);
            if (!id || !names.length) continue;
            for (const alias of names.slice(0, 3)) {
              if (typeof alias === 'string') written += await save(id, alias, 'generated');
            }
          }
        }
      }
      for (const row of chunk) {
        await env.DB.prepare(
          "INSERT INTO alias_jobs (shop_id, item_id, generated_at, aliases) VALUES (?, ?, ?, 0) ON CONFLICT(shop_id, item_id) DO NOTHING"
        ).bind(shopId, String(row.id), now).run();
        done++;
      }
    }
    return json({ ok: true, done, remaining: Math.max((left?.n || 0) - done, 0), aliases: written, note });
  }

  // What he picked, remembered: the name the invoice printed, tied to the item
  // he says it is. From then on that name is an answer, not a guess. A name
  // that later points at a second item stops being an answer for both — the
  // dictionary never chooses between two items on its own.
  if (path === '/v1/ai/alias' && request.method === 'POST') {
    const shopId = device.shop_id || 'legacy';
    const body = await request.json().catch(() => null);
    const itemId = body && typeof body.itemId === 'string' ? body.itemId : '';
    const name = body && typeof body.name === 'string' ? body.name.trim() : '';
    const nameLatin = body && typeof body.nameLatin === 'string' ? body.nameLatin.trim() : '';
    const keys = aliasKeys({ name, nameLatin }).filter((key) => key.length > 1).slice(0, 4);
    if (!itemId || !keys.length) return json({ ok: false, error: 'bad_body' }, 400);
    const known = await env.DB.prepare(
      "SELECT entity_id FROM records WHERE shop_id = ? AND entity = 'item' AND entity_id = ? LIMIT 1"
    ).bind(shopId, itemId).first();
    if (!known) return json({ ok: false, error: 'no_item' }, 404);
    const now = new Date().toISOString();
    for (const key of keys) {
      await env.DB.prepare(
        "INSERT INTO aliases (shop_id, item_id, alias_normalized, lang, source, hits, created_at) VALUES (?, ?, ?, ?, 'learned', 1, ?) ON CONFLICT(shop_id, item_id, alias_normalized) DO UPDATE SET hits = aliases.hits + 1, source = 'learned'"
      ).bind(shopId, itemId, key, /[a-z]/.test(key) ? 'latin' : 'ar', now).run();
    }
    return json({ ok: true, keys: keys.length });
  }

  if (path === '/v1/summary') {
    const shopId = device.shop_id || 'legacy';
    const tickets = await env.DB.prepare("SELECT COUNT(*) AS n, COALESCE(SUM(json_extract(payload, '$.grandTotal')), 0) AS total FROM records WHERE shop_id = ? AND entity = 'ticket' AND json_extract(payload, '$.type') = 'cash'").bind(shopId).first();
    const byEntity = await env.DB.prepare('SELECT entity, COUNT(*) AS n FROM records WHERE shop_id = ? GROUP BY entity ORDER BY entity').bind(shopId).all();
    // tickets is the cash ones, which is what the takings mean; ticketsAll is
    // every ticket, which is what the phone holds and what the mirror has to
    // compare against. Without it the two panels never agree and a shop that
    // is fully uploaded is told it is not.
    const allTickets = (await env.DB.prepare(
      "SELECT COUNT(*) AS n FROM records WHERE shop_id = ? AND entity = 'ticket'"
    ).bind(shopId).first())?.n ?? 0;
    return json({ ok: true, tickets: tickets?.n ?? 0, ticketsAll: allTickets, cashTotal: tickets?.total ?? 0, entities: byEntity.results || [] });
  }

  if (path.startsWith('/v1/record/')) {
    const [, , , entity, id] = path.split('/');
    const row = await env.DB.prepare('SELECT * FROM records WHERE shop_id = ? AND entity = ? AND entity_id = ?').bind(device.shop_id || 'legacy', entity, id).first();
    if (!row) return json({ ok: false, error: 'not_found' }, 404);
    return json({ ok: true, record: { ...row, payload: JSON.parse(row.payload) } });
  }

  return json({ ok: false, error: 'not_found' }, 404);
}

export default {
  async fetch(request, env, ctx) {
    try {
      return await handle(request, env, ctx);
    } catch (error) {
      return json({ ok: false, error: String(error && error.message ? error.message : error) }, 500);
    }
  },
};
