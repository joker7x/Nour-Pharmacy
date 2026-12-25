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
  received_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS ops_entity ON ops(entity, entity_id);
CREATE INDEX IF NOT EXISTS ops_at ON ops(at);

-- The newest state of each record, folded from ops. A lower rev never wins.
CREATE TABLE IF NOT EXISTS records (
  entity     TEXT NOT NULL,
  entity_id  TEXT NOT NULL,
  action     TEXT NOT NULL,
  rev        INTEGER NOT NULL DEFAULT 1,
  payload    TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (entity, entity_id)
);
CREATE INDEX IF NOT EXISTS records_entity ON records(entity);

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
