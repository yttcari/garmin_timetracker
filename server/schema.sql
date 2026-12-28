-- Times are UTC epoch seconds. Deleted rows stay so a late watch resend can't bring them back.
CREATE TABLE IF NOT EXISTS blocks (
  id TEXT PRIMARY KEY,
  category TEXT NOT NULL,
  start INTEGER NOT NULL,
  end INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0,
  updated INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS blocks_start ON blocks (start);

-- The block running on the watch: one row, id NULL when idle.
CREATE TABLE IF NOT EXISTS running (
  k INTEGER PRIMARY KEY CHECK (k = 1),
  id TEXT,
  category TEXT,
  start INTEGER,
  at INTEGER NOT NULL
);
