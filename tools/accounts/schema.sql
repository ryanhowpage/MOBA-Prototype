PRAGMA journal_mode=WAL;
CREATE TABLE IF NOT EXISTS accounts(id TEXT PRIMARY KEY,discord_id TEXT UNIQUE NOT NULL,discord_username TEXT,discord_global_name TEXT,avatar TEXT,display_name TEXT NOT NULL,display_name_lower TEXT UNIQUE NOT NULL,name_changed_at INTEGER NOT NULL DEFAULT 0,created_at INTEGER NOT NULL,last_login_at INTEGER NOT NULL,banned_until INTEGER,ban_reason TEXT NOT NULL DEFAULT '',tokens_valid_after INTEGER NOT NULL DEFAULT 0,is_admin INTEGER NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS refresh_tokens(hash TEXT PRIMARY KEY,account_id TEXT NOT NULL REFERENCES accounts(id),created_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,revoked_at INTEGER,client TEXT);
CREATE INDEX IF NOT EXISTS refresh_account ON refresh_tokens(account_id);
CREATE TABLE IF NOT EXISTS pending_auth(nonce TEXT PRIMARY KEY,state TEXT,port INTEGER,challenge TEXT,mode TEXT,expires_at INTEGER);
CREATE TABLE IF NOT EXISTS handoffs(code_hash TEXT PRIMARY KEY,account_id TEXT REFERENCES accounts(id),challenge TEXT,expires_at INTEGER,used INTEGER DEFAULT 0);
CREATE TABLE IF NOT EXISTS matches(id TEXT PRIMARY KEY,instance TEXT,finished_at INTEGER,map TEXT,team_size INTEGER,duration_seconds REAL,winner INTEGER,protocol INTEGER,build TEXT,result_json TEXT);
CREATE TABLE IF NOT EXISTS match_players(match_id TEXT REFERENCES matches(id),account_id TEXT REFERENCES accounts(id),team INTEGER,voyager TEXT,won INTEGER,kills INTEGER,deaths INTEGER,assists INTEGER,PRIMARY KEY(match_id,account_id));
CREATE INDEX IF NOT EXISTS history_account ON match_players(account_id,match_id);
