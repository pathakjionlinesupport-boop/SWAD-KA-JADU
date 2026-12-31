CREATE TABLE IF NOT EXISTS owner_security (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  pin_hash TEXT,
  failed_attempts INTEGER NOT NULL DEFAULT 0,
  locked INTEGER NOT NULL DEFAULT 0,
  reset_token_hash TEXT,
  reset_expires_at INTEGER,
  reset_email_verified INTEGER NOT NULL DEFAULT 0
);
INSERT OR IGNORE INTO owner_security (id, failed_attempts, locked, reset_email_verified) VALUES (1, 0, 0, 0);
CREATE TABLE IF NOT EXISTS owner_device_keys (id INTEGER PRIMARY KEY CHECK (id = 1), public_key_jwk TEXT NOT NULL, registered_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS owner_challenges (challenge_id TEXT PRIMARY KEY, challenge_hash TEXT NOT NULL, expires_at INTEGER NOT NULL, used INTEGER NOT NULL DEFAULT 0);
