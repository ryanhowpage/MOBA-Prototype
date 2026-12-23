package main

import "database/sql"

// Approved casters, marked on the admin page. Their join tickets say so, and a
// game server then lets them watch a tournament match live, without its
// password, on the lighter spectator view (net/dedicated_server.gd).
const casterSchema = `
CREATE TABLE IF NOT EXISTS casters(account_id TEXT PRIMARY KEY REFERENCES accounts(id),at INTEGER NOT NULL);
`

func setCaster(tx *sql.Tx, id string, on bool, now int64) error {
	if !on {
		_, e := tx.Exec("DELETE FROM casters WHERE account_id=?", id)
		return e
	}
	_, e := tx.Exec("INSERT OR IGNORE INTO casters(account_id,at) VALUES(?,?)", id, now)
	return e
}

// isCaster: the Creator always is.
func (s *service) isCaster(a account) (bool, error) {
	if s.cfg.creator != "" && a.did == s.cfg.creator {
		return true, nil
	}
	n, e := count(s.db, "SELECT COUNT(*) FROM casters WHERE account_id=?", a.ID)
	return n > 0, e
}
