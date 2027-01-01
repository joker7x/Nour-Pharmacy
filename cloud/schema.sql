-- نور فارما online: append-only operations, one row per thing that happened.
-- Nothing is overwritten here: a row that arrives twice with the same id is
-- ignored, so a phone that retries after a dropped connection cannot double
-- count a sale.

CREATE TABLE IF NOT EXISTS ops (
  id          TEXT PRIMARY KEY,
  entity      TEXT NOT NULL,
  entity_id   TEXT NOT NULL,
  action      TEXT NOT NULL,
  rev         INTEGER NOT NULL DEFAULT 1,
  payload     TEXT NOT NULL,
  at          TEXT NOT NULL,
  device_id   TEXT NOT NULL,
  received_at TEXT NOT NULL,
  shop_id     TEXT
);
CREATE INDEX IF NOT EXISTS ops_entity ON ops(entity, entity_id);
CREATE INDEX IF NOT EXISTS ops_at ON ops(at);

-- The newest state of each record, folded from ops. A lower rev never wins.
CREATE TABLE IF NOT EXISTS records (
  shop_id    TEXT NOT NULL DEFAULT 'legacy',
  entity     TEXT NOT NULL,
  entity_id  TEXT NOT NULL,
  action     TEXT NOT NULL,
  rev        INTEGER NOT NULL DEFAULT 1,
  payload    TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (shop_id, entity, entity_id)
);
CREATE INDEX IF NOT EXISTS records_entity ON records(shop_id, entity);

-- One row per phone. The token is a hash; the phone keeps the only copy.
CREATE TABLE IF NOT EXISTS devices (
  id         TEXT PRIMARY KEY,
  name       TEXT NOT NULL DEFAULT '',
  token_hash TEXT NOT NULL,
  created_at TEXT NOT NULL,
  last_seen  TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS meta (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

-- What the phone asks for when it wants only what changed: one number.
INSERT OR IGNORE INTO meta(key, value) VALUES ('catalog_version', '0');

-- One row per attempt at the shop code, so a stranger cannot sit there
-- guessing it. Read as "how many tries from this address in the last hour".
CREATE TABLE IF NOT EXISTS attempts (
  key TEXT NOT NULL,
  at  TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS attempts_key ON attempts(key, at);

-- One row per shop. The phone number is the shop's name on the server: the
-- same two things open the shop on a new phone, so the number is the one thing
-- that cannot be duplicated.
CREATE TABLE IF NOT EXISTS shops (
  id            TEXT PRIMARY KEY,
  phone         TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  salt          TEXT NOT NULL,
  iterations    INTEGER NOT NULL DEFAULT 100000,
  name          TEXT NOT NULL DEFAULT '',
  created_at    TEXT NOT NULL,
  last_login    TEXT
);

-- Which shop a device belongs to. A token per phone, so one phone can be cut
-- off without touching the other.
ALTER TABLE devices ADD COLUMN shop_id TEXT;

-- A reset that proves the number: the code is minted by the shop's own Instinct
-- through the app chat and dies once it is used.
CREATE TABLE IF NOT EXISTS resets (
  id         TEXT PRIMARY KEY,
  shop_id    TEXT NOT NULL,
  code_hash  TEXT NOT NULL,
  created_at TEXT NOT NULL,
  used_at    TEXT
);
CREATE INDEX IF NOT EXISTS resets_shop ON resets(shop_id, created_at);

-- The names a shop calls its own items. The catalogue is written in Latin
-- (HIPAMAX 20CAP.) while the invoice, the shelf and the man himself are Arabic
-- (هيباماكس بلس كبسول), so the reading only reaches the item when something
-- remembers that the two names are one item. `learned` rows come from his own
-- picks and beat `generated` ones, which are made once for the whole catalogue.
CREATE TABLE IF NOT EXISTS aliases (
  shop_id          TEXT NOT NULL,
  item_id          TEXT NOT NULL,
  alias_normalized TEXT NOT NULL,
  lang             TEXT NOT NULL DEFAULT 'ar',
  source           TEXT NOT NULL DEFAULT 'generated',
  hits             INTEGER NOT NULL DEFAULT 0,
  created_at       TEXT NOT NULL,
  PRIMARY KEY (shop_id, item_id, alias_normalized)
);
CREATE INDEX IF NOT EXISTS aliases_lookup ON aliases(shop_id, alias_normalized);

-- --- the chat inside the app ---------------------------------------------
-- One thread per shop, the messages in it, and the invoice the chat is working
-- on. The invoice lives here, not on the phone: every count and every pound is
-- computed from these lines on the way out, so two screens can never disagree.

CREATE TABLE IF NOT EXISTS chat_threads (
  id         TEXT PRIMARY KEY,
  shop_id    TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS chat_threads_shop ON chat_threads(shop_id, updated_at);

CREATE TABLE IF NOT EXISTS chat_messages (
  id         TEXT PRIMARY KEY,
  thread_id  TEXT NOT NULL,
  shop_id    TEXT NOT NULL,
  role       TEXT NOT NULL,          -- user | assistant
  kind       TEXT NOT NULL,          -- text | photo | card | note
  body       TEXT NOT NULL DEFAULT '',
  data       TEXT,                   -- the card, as JSON
  status     TEXT NOT NULL,          -- queued | delivered | failed | answered
  seq        INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  replied_at TEXT
);
CREATE INDEX IF NOT EXISTS chat_messages_thread ON chat_messages(thread_id, seq);

CREATE TABLE IF NOT EXISTS chat_drafts (
  thread_id  TEXT PRIMARY KEY,
  shop_id    TEXT NOT NULL,
  state      TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

-- The same answer delivered twice is one answer: the reply endpoint is a GET
-- behind a token, and a link opened again must not double a discount.
CREATE TABLE IF NOT EXISTS chat_replies (
  message_id TEXT NOT NULL,
  reply_hash TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (message_id, reply_hash)
);
