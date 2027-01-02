// The chat thread inside the app, and the email that carries it to the shop's
// own Instinct.
//
// The split this file keeps:
//  - the shop's Instinct reads the photograph and says what the lines are; it
//    never computes a total, a count, or a match
//  - this file owns the invoice: it matches each line against the catalogue,
//    adds the money up, applies what he asked for, and says what changed
//
// Every number the app draws comes from here, computed from the lines. Nothing
// is typed into a screen.

export const CHAT_SCHEMA = 1;

const money = (value) => Math.round(Number(value || 0) * 100) / 100;
const piasters = (value) => Math.round(Number(value || 0) * 100);

/** One line's money: boxes × cost, less the percent, in piasters. */
export function lineTotal(line) {
  const cost = Number(line?.cost || 0);
  const packs = Number(line?.packs || 0);
  const percent = Number(line?.discount || 0);
  return Math.round((piasters(cost) * packs * (100 - percent)) / 100) / 100;
}

/** What the reader said, as the invoice this chat works on. */
export function draftFromReading(reading, { number = '', supplier = '' } = {}) {
  const rows = Array.isArray(reading?.lines) ? reading.lines : [];
  const lines = rows.map((line, index) => {
    const item = line.item || null;
    const candidates = (Array.isArray(line.candidates) ? line.candidates : [])
      .filter((candidate) => candidate && candidate.id)
      .slice(0, 3)
      .map((candidate) => ({
        id: String(candidate.id),
        name: String(candidate.name || ''),
        nameAr: candidate.nameAr ?? null,
        cost: candidate.cost == null ? null : money(candidate.cost),
        score: Number(candidate.score || 0),
      }));
    const cost = money(
      line.cost ?? (item ? item.cost : null) ?? (candidates[0] ? candidates[0].cost : 0) ?? 0,
    );
    return {
      no: index + 1,
      name: String(line.name || ''),
      itemId: item ? String(item.id) : null,
      itemName: item ? String(item.nameAr || item.name || '') : null,
      packs: Math.max(1, Number(line.packs || 1)),
      cost,
      discount: Math.max(0, Math.min(100, Number(line.discount || 0))),
      status: item ? 'matched' : candidates.length ? 'choice' : 'missing',
      candidates,
    };
  });
  return {
    supplier: String(supplier || reading?.supplier || ''),
    number: String(number || ''),
    lines,
    saved: false,
    editedAt: null,
  };
}

/** Every count and every pound, from the lines themselves. */
export function draftTotals(draft) {
  const lines = Array.isArray(draft?.lines) ? draft.lines : [];
  let sum = 0;
  for (const line of lines) sum += piasters(lineTotal(line));
  const count = (status) => lines.filter((line) => line.status === status).length;
  return {
    lines: lines.length,
    matched: count('matched'),
    choice: count('choice'),
    missing: count('missing'),
    total: sum / 100,
  };
}

/** The first line still waiting for him, or null when the invoice is settled. */
export function firstChoice(draft) {
  const lines = Array.isArray(draft?.lines) ? draft.lines : [];
  return lines.find((line) => line.status === 'choice') || null;
}

function lineFor(draft, no) {
  return (draft?.lines || []).find((line) => Number(line.no) === Number(no)) || null;
}

/** What he asked for, applied to the invoice. One op, one line, one number. */
export function applyIntent(draft, intent) {
  const next = {
    ...draft,
    lines: (draft?.lines || []).map((line) => ({ ...line })),
    // One step back, kept with the invoice: the button that undoes a command
    // has to work from the server's own copy, not from what the screen thinks.
    previous: {
      lines: JSON.parse(JSON.stringify(draft?.lines || [])),
      saved: Boolean(draft?.saved),
    },
  };
  const actions = [];
  const diff = [];
  const op = String(intent?.op || 'none');
  const line = intent?.line == null ? null : lineFor(next, intent.line);

  const record = (target, before) => {
    const after = target.status === 'removed' ? 0 : lineTotal(target);
    diff.push({
      no: target.no,
      name: target.name,
      before: money(before),
      after: money(after),
      delta: money(after - before),
    });
  };

  if (op === 'remove' && line) {
    const before = lineTotal(line);
    line.status = 'removed';
    line.removed = true;
    record(line, before);
    actions.push(`حذف السطر ${line.no}`);
  } else if (op === 'discount' && line) {
    const before = lineTotal(line);
    line.discount = Math.max(0, Math.min(100, Number(intent.value || 0)));
    record(line, before);
    actions.push(`خصم السطر ${line.no} = ${line.discount}%`);
  } else if (op === 'packs' && line) {
    const before = lineTotal(line);
    line.packs = Math.max(1, Number(intent.value || 1));
    record(line, before);
    actions.push(`علب السطر ${line.no} = ${line.packs}`);
  } else if (op === 'price' && line) {
    const before = lineTotal(line);
    line.cost = money(intent.value);
    record(line, before);
    actions.push(`سعر السطر ${line.no} = ${line.cost}`);
  } else if (op === 'resolve' && line) {
    const before = lineTotal(line);
    const pick = (line.candidates || []).find((candidate) => String(candidate.id) === String(intent.itemId));
    if (pick) {
      line.itemId = pick.id;
      line.itemName = String(pick.nameAr || pick.name || '');
      if (pick.cost != null) line.cost = money(pick.cost);
      line.status = 'matched';
      record(line, before);
      actions.push(`اختار السطر ${line.no}: ${line.itemName}`);
    }
  } else if (op === 'missing' && line) {
    line.status = 'missing';
    line.itemId = null;
    line.itemName = null;
    actions.push(`السطر ${line.no} مش في الكتالوج`);
  } else if (op === 'undo') {
    const back = draft?.previous;
    if (back && Array.isArray(back.lines)) {
      next.lines = JSON.parse(JSON.stringify(back.lines));
      next.saved = Boolean(back.saved);
      next.previous = null;
      actions.push('رجّع اللي قبله');
    }
  } else if (op === 'save') {
    next.saved = true;
    actions.push('حفظ الفاتورة');
  }

  // A line that was removed stops being a line: the count he sees is the
  // invoice he is left with.
  next.lines = next.lines.filter((row) => !row.removed);
  next.editedAt = new Date().toISOString();
  return { draft: next, diff, actions };
}

/** The card the app draws for the invoice itself. */
export function invoiceCard(draft) {
  const totals = draftTotals(draft);
  return {
    card: 'invoice',
    supplier: draft.supplier || '',
    number: draft.number || '',
    saved: Boolean(draft.saved),
    ...totals,
    items: (draft.lines || []).map((line) => ({
      no: line.no,
      name: line.name,
      itemName: line.itemName || '',
      packs: line.packs,
      cost: line.cost,
      discount: line.discount,
      total: lineTotal(line),
      status: line.status,
    })),
  };
}

/** One decision, with the shop's own closest rows and how close each is. */
export function choiceCard(draft, line) {
  const totals = draftTotals(draft);
  return {
    card: 'choice',
    line: line.no,
    name: line.name,
    packs: line.packs,
    cost: line.cost,
    discount: line.discount,
    lineTotal: lineTotal(line),
    candidates: (line.candidates || []).map((candidate) => ({
      id: candidate.id,
      name: candidate.name,
      nameAr: candidate.nameAr || '',
      cost: candidate.cost,
      score: candidate.score,
      percent: Math.round(Number(candidate.score || 0) * 100),
    })),
    remaining: totals.choice,
    total: totals.total,
  };
}

/** What changed, line by line, and the total after it. */
export function resultCard(draft, { diff = [], actions = [], before = 0 } = {}) {
  const totals = draftTotals(draft);
  return {
    card: 'result',
    actions,
    diff: diff.filter((row) => Math.abs(Number(row.delta || 0)) > 0.001),
    totals: {
      before: money(before),
      after: totals.total,
      delta: money(totals.total - before),
    },
    lines: totals.lines,
    matched: totals.matched,
    choice: totals.choice,
    missing: totals.missing,
    saved: Boolean(draft.saved),
  };
}

// --- the email that carries one message to the shop's Instinct ------------

const b64url = (bytes) =>
  btoa(String.fromCharCode(...bytes)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

/** A reply link that is worth only the message it was made for, and only for
 *  a day. The email travels; a key that opens one door is a different thing
 *  from a key that opens the house. */
export async function signReply(secret, messageId, expiresAt) {
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(String(secret)), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const signature = await crypto.subtle.sign(
    'HMAC', key, new TextEncoder().encode(`${messageId}.${expiresAt}`));
  return b64url(new Uint8Array(signature));
}

function sameString(a, b) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

/** True when [t] is this shop's signature for [messageId] and [e] has not
 *  passed. An expired or borrowed signature is a refusal, never a warning. */
export async function verifyReply(secret, messageId, t, e, at = Date.now()) {
  const expiry = Number(e || 0);
  if (!secret || !messageId || !t || !expiry) return false;
  if (expiry < at) return false;
  const wanted = await signReply(secret, messageId, expiry);
  return sameString(wanted, String(t));
}

export const REPLY_TTL_MS = 24 * 60 * 60 * 1000;

/** The one line in the email: complete, scoped to this message, and good for
 *  a day. Opening it with no words writes nothing. */
export async function replyUrl({ base, secret, messageId, ttl = REPLY_TTL_MS }) {
  const expires = Date.now() + ttl;
  const signature = await signReply(secret, messageId, expires);
  return `${base}/v1/chat/reply?id=${encodeURIComponent(messageId)}` +
    `&t=${signature}&e=${expires}&text=&data=`;
}

/** The message the shop's Instinct receives. Short, and machine-readable. */
export async function chatEmail({ message, threadId, shop, base, secret, ttl }) {
  const id = message.id;
  const isPhoto = message.kind === 'photo';
  const url = await replyUrl({ base, secret, messageId: id, ttl });
  const hours = Math.round((ttl || REPLY_TTL_MS) / 3600000);
  const lines = [
    `NourChat v${CHAT_SCHEMA}`,
    `shop: ${shop || '—'}`,
    `thread: ${threadId}`,
    `message: ${id}`,
    `kind: ${message.kind}`,
    `text: ${message.text || ''}`,
    isPhoto ? 'image: attached (the invoice photograph)' : 'image: none',
    '',
    `Reply — open this line, or append &text=...&data=... to it (valid ${hours}h, this message only):`,
    url,
    'Reply, when the answer is too long for a URL (same message, same result):',
    `POST ${base}/v1/chat/reply  {"id":"${id}","t":"<t from the line above>","e":<e from the line above>,"text":"...","data":{...}}`,
    'A successful reply answers with one plain line: OK <n>.',
    '',
    'data, one of (JSON; the GET carries it base64url-encoded, the POST as an object):',
    '{"v":1,"type":"invoice","supplier":"...","number":"...","lines":[{"name":"...","packs":1,"cost":120.45,"discount":29}]}',
    '{"v":1,"type":"intent","intent":{"op":"remove|discount|packs|price|resolve|missing|save|undo","line":7,"value":15,"itemId":"..."}}',
    '',
    'Totals, counts and matches are computed by the server. Send lines, not money.',
  ];
  const text = lines.join('\n');
  const html = `<div dir="rtl" style="font:14px/1.7 -apple-system,Segoe UI,sans-serif;white-space:pre-wrap">${escapeHtml(text)}</div>`;
  return { subject: `[NourChat] ${id}`, text, html };
}

function escapeHtml(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

/** Brevo, one POST. A failure is a status on the message, never a lost one. */
export async function sendChatEmail(env, { to, from, fromName, subject, text, html, attachment }) {
  const key = env.BREVO_API_KEY;
  if (!key) return { ok: false, error: 'email_not_configured' };
  const sender = from || env.CHAT_FROM_EMAIL || '';
  if (!sender) return { ok: false, error: 'email_sender_missing' };
  const body = {
    sender: { email: sender, name: fromName || 'Nour Pharmacy' },
    to: [{ email: to }],
    subject,
    textContent: text,
    htmlContent: html,
  };
  if (attachment && attachment.content) {
    body.attachment = [{
      content: attachment.content,
      name: attachment.name || 'invoice.jpg',
    }];
  }
  let response;
  try {
    response = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: { 'api-key': key, 'content-type': 'application/json', accept: 'application/json' },
      body: JSON.stringify(body),
    });
  } catch (error) {
    return { ok: false, error: 'email_failed', detail: String(error && error.message ? error.message : error) };
  }
  if (!response.ok) {
    let detail = '';
    try { detail = (await response.text()).slice(0, 300); } catch { /* nothing to say */ }
    return { ok: false, error: `email_${response.status}`, detail };
  }
  return { ok: true };
}

/** `data` from the reply URL: base64url JSON, or plain JSON when it is small. */
export function readReplyData(raw) {
  if (!raw) return {};
  const value = String(raw).trim();
  if (value.startsWith('{')) {
    try { return JSON.parse(value); } catch { return {}; }
  }
  try {
    const padded = value.replace(/-/g, '+').replace(/_/g, '/');
    const binary = atob(padded + '='.repeat((4 - (padded.length % 4)) % 4));
    const bytes = Uint8Array.from(binary, (char) => char.charCodeAt(0));
    return JSON.parse(new TextDecoder().decode(bytes));
  } catch {
    return {};
  }
}
