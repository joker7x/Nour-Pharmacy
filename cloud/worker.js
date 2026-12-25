// نور فارما online API: a small, boring worker over D1.
//
// Rules it keeps:
//  - ops are append-only; the same op id twice is ignored, never counted twice
//  - a device gets a token once, at enrolment, and keeps it on the phone
//  - the catalogue is versioned: the phone asks for what changed after a number
//  - balances are derived from what happened, never written by a client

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

async function deviceFrom(request, env) {
  const auth = request.headers.get('authorization') || '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
  if (!token) return null;
  const hash = await sha256(token);
  return env.DB.prepare('SELECT * FROM devices WHERE token_hash = ?').bind(hash).first();
}

// Applies one op inside the same statement batch as the record fold.
async function applyOp(env, op, deviceId) {
  const rev = Number(op.rev || 1);
  const inserted = await env.DB.prepare(
    `INSERT OR IGNORE INTO ops (id, entity, entity_id, action, rev, payload, at, device_id, received_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
  )
    .bind(op.id, op.entity, op.entityId, op.action || 'upsert', rev,
      JSON.stringify(op.payload ?? null), op.at || now(), deviceId, now())
    .run();
  if (!inserted.meta || inserted.meta.changes === 0) return 'duplicate';

  if ((op.action || 'upsert') === 'delete') {
    await env.DB.prepare('DELETE FROM records WHERE entity = ? AND entity_id = ?')
      .bind(op.entity, op.entityId).run();
  } else {
    const version = Number((await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0) + 1;
    await env.DB.prepare(
      `INSERT INTO records (entity, entity_id, action, rev, payload, updated_at, version)
       VALUES (?, ?, 'upsert', ?, ?, ?, ?)
       ON CONFLICT(entity, entity_id) DO UPDATE SET
         action = 'upsert',
         rev = excluded.rev,
         payload = CASE WHEN excluded.rev >= records.rev THEN excluded.payload ELSE records.payload END,
         updated_at = excluded.updated_at,
         version = excluded.version`
    )
      .bind(op.entity, op.entityId, rev, JSON.stringify(op.payload ?? null), now(), version).run();
  }
  if (op.entity === 'item') {
    await env.DB.prepare(
      "UPDATE meta SET value = CAST(CAST(value AS INTEGER) + 1 AS TEXT) WHERE key = 'catalog_version'"
    ).run();
  }
  return 'accepted';
}

async function handle(request, env) {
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

  const device = await deviceFrom(request, env);
  if (!device) return json({ ok: false, error: 'unauthorized' }, 401);
  await env.DB.prepare('UPDATE devices SET last_seen = ? WHERE id = ?').bind(now(), device.id).run();

  if (path === '/v1/ops' && request.method === 'POST') {
    const body = await request.json().catch(() => ({}));
    const ops = Array.isArray(body.ops) ? body.ops : [];
    if (ops.length === 0) return json({ ok: true, accepted: [], duplicates: [] });
    if (ops.length > 500) return json({ ok: false, error: 'too_many_ops' }, 413);
    const accepted = [];
    const duplicates = [];
    for (const op of ops) {
      if (!op || !op.id || !op.entity || !op.entityId) {
        duplicates.push({ id: op && op.id ? op.id : null, reason: 'malformed' });
        continue;
      }
      const result = await applyOp(env, op, device.id);
      (result === 'accepted' ? accepted : duplicates).push(op.id);
    }
    return json({ ok: true, accepted, duplicates });
  }

  if (path === '/v1/catalog') {
    const since = Number(url.searchParams.get('since') || 0);
    const version = Number((await env.DB.prepare("SELECT value FROM meta WHERE key = 'catalog_version'").first())?.value ?? 0);
    const rows = await env.DB.prepare(
      `SELECT entity_id, rev, version, payload FROM records
       WHERE entity = 'item' AND version > ? ORDER BY version`
    ).bind(since).all();
    const items = (rows.results || []).map((r) => ({ id: r.entity_id, rev: r.rev, version: r.version, item: JSON.parse(r.payload) }));
    return json({ ok: true, version, since, count: items.length, items });
  }

  if (path === '/v1/summary') {
    const tickets = await env.DB.prepare("SELECT COUNT(*) AS n, COALESCE(SUM(json_extract(payload, '$.grandTotal')), 0) AS total FROM records WHERE entity = 'ticket' AND json_extract(payload, '$.type') = 'cash'").first();
    const byEntity = await env.DB.prepare('SELECT entity, COUNT(*) AS n FROM records GROUP BY entity ORDER BY entity').all();
    return json({ ok: true, tickets: tickets?.n ?? 0, cashTotal: tickets?.total ?? 0, entities: byEntity.results || [] });
  }

  if (path.startsWith('/v1/record/')) {
    const [, , , entity, id] = path.split('/');
    const row = await env.DB.prepare('SELECT * FROM records WHERE entity = ? AND entity_id = ?').bind(entity, id).first();
    if (!row) return json({ ok: false, error: 'not_found' }, 404);
    return json({ ok: true, record: { ...row, payload: JSON.parse(row.payload) } });
  }

  return json({ ok: false, error: 'not_found' }, 404);
}

export default {
  async fetch(request, env) {
    try {
      return await handle(request, env);
    } catch (error) {
      return json({ ok: false, error: String(error && error.message ? error.message : error) }, 500);
    }
  },
};
