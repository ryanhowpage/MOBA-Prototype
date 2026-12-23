package main

import (
	"bytes"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"slices"
	"strings"
)

// Deleting an account, when its player asks for it (the privacy page says how).
// Every row that belongs to it goes. Matches stay for the others who were in
// them, without the account or what it typed.

var errPlaying = fail(409, "playing", "This player is in a party, a queue or a match. Try again when they are out.")

// deleteAccount removes the account and everything about it. Copies in the
// daily backups go when those expire.
func (s *service) deleteAccount(tx *sql.Tx, a account) error {
	now := s.now().Unix()
	if a.did == s.cfg.creator {
		return fail(409, "creator", "The Creator's account can't be deleted.")
	}
	if a.banned.Valid && (a.banned.Int64 == -1 || a.banned.Int64 > now) {
		return fail(409, "banned", "This account is banned. Unban it first, or wait until the ban ends.")
	}
	playing, e := count(tx, "SELECT COUNT(*) FROM ranked_seats x JOIN ranked_matches m ON m.id=x.match_id WHERE x.account_id=? AND m.ended_at=0", a.ID)
	if e != nil {
		return e
	}
	if playing > 0 {
		return errPlaying
	}
	if e = forgetInMatches(tx, a.ID); e != nil {
		return e
	}
	// Read from the database, so a table added later is never forgotten.
	columns := [][2]string{}
	e = rowsOf(tx, func(r *sql.Rows) error {
		var c [2]string
		e := r.Scan(&c[0], &c[1])
		columns = append(columns, c)
		return e
	}, `SELECT m.name,f."from" FROM sqlite_master m JOIN pragma_foreign_key_list(m.name) f WHERE m.type='table' AND f."table"='accounts'`)
	if e != nil {
		return e
	}
	for _, c := range columns {
		if _, e = tx.Exec(fmt.Sprintf(`DELETE FROM "%s" WHERE "%s"=?`, c[0], c[1]), a.ID); e != nil {
			return e
		}
	}
	// An administrator's reports about others stay.
	if _, e = tx.Exec("UPDATE reports SET handled_by='' WHERE handled_by=?", a.ID); e != nil {
		return e
	}
	_, e = tx.Exec("DELETE FROM accounts WHERE id=?", a.ID)
	return e
}

// forgetInMatches takes the account off the stored results of its matches and
// its lines out of their chat.
func forgetInMatches(tx *sql.Tx, id string) error {
	matches := []string{}
	e := rowsOf(tx, func(r *sql.Rows) error {
		var match string
		e := r.Scan(&match)
		matches = append(matches, match)
		return e
	}, "SELECT match_id FROM match_players WHERE account_id=?1 UNION SELECT match_id FROM match_replaced WHERE account_id=?1", id)
	if e != nil {
		return e
	}
	for _, match := range matches {
		var raw string
		if e = tx.QueryRow("SELECT result_json FROM matches WHERE id=?", match).Scan(&raw); e != nil {
			return e
		}
		kept, e := forgetInResult([]byte(raw), id)
		if e != nil {
			return e
		}
		if _, e = tx.Exec("UPDATE matches SET result_json=? WHERE id=?", string(kept), match); e != nil {
			return e
		}
		var chat string
		e = tx.QueryRow("SELECT lines FROM match_chat WHERE match_id=?", match).Scan(&chat)
		if errors.Is(e, sql.ErrNoRows) {
			continue
		}
		if e != nil {
			return e
		}
		var lines []chatLine
		if e = json.Unmarshal([]byte(chat), &lines); e != nil {
			return e
		}
		left, e := json.Marshal(slices.DeleteFunc(lines, func(l chatLine) bool { return l.Account == id }))
		if e != nil {
			return e
		}
		if _, e = tx.Exec("UPDATE match_chat SET lines=? WHERE match_id=?", string(left), match); e != nil {
			return e
		}
	}
	return nil
}

// forgetInResult is a stored match result without these accounts.
func forgetInResult(raw []byte, ids ...string) ([]byte, error) {
	var result any
	d := json.NewDecoder(bytes.NewReader(raw))
	d.UseNumber()
	if e := d.Decode(&result); e != nil {
		return nil, e
	}
	for _, id := range ids {
		forgetAccount(result, id)
	}
	var out bytes.Buffer
	enc := json.NewEncoder(&out)
	enc.SetEscapeHTML(false)
	e := enc.Encode(result)
	return bytes.TrimSpace(out.Bytes()), e
}

// forgetMissing takes accounts that no longer exist out of a match report that
// just came in: someone can leave a match and be deleted before it ends.
func forgetMissing(tx *sql.Tx, m report, raw []byte, chat []chatLine) ([]byte, []chatLine, error) {
	ids := map[string]bool{}
	for _, t := range m.Teams {
		for _, p := range t.Players {
			ids[p.Account] = true
		}
	}
	for _, p := range m.Replaced {
		ids[p.Account] = true
	}
	for _, l := range chat {
		ids[l.Account] = true
	}
	delete(ids, "")
	gone := []string{}
	for id := range ids {
		n, e := count(tx, "SELECT COUNT(*) FROM accounts WHERE id=?", id)
		if e != nil {
			return nil, nil, e
		}
		if n == 0 {
			gone = append(gone, id)
		}
	}
	if len(gone) == 0 {
		return raw, chat, nil
	}
	raw, e := forgetInResult(raw, gone...)
	return raw, slices.DeleteFunc(chat, func(l chatLine) bool { return slices.Contains(gone, l.Account) }), e
}

// forgetAccount blanks every value that is this account's id. Its rows are
// marked deleted and lose the account card (their name is the Voyager's).
func forgetAccount(v any, id string) {
	switch v := v.(type) {
	case map[string]any:
		if v["account"] == any(id) {
			v["deleted"] = true
			delete(v, "card")
		}
		delete(v, id) // a queue match keeps its seconds away by account
		for key, value := range v {
			if value == any(id) {
				v[key] = ""
			} else {
				forgetAccount(value, id)
			}
		}
	case []any:
		for i, value := range v {
			if value == any(id) {
				v[i] = ""
			} else {
				forgetAccount(value, id)
			}
		}
	}
}

// has is true while the account is in a queue or a party on any channel. Ask it
// outside a transaction: the queue reads the database while it holds its lock.
func (q *rankedQueue) has(account string) bool {
	q.mu.Lock()
	defer q.mu.Unlock()
	for channel := range settingsChannels {
		key := rankedKey(channel, account)
		if q.waiting[key] != nil || q.parties[key] != nil {
			return true
		}
	}
	return false
}

// playing is true while the account's game says it is on a server. The report
// of that match would come in after the account is gone.
func (x *social) playing(account string, now int64) bool {
	x.mu.Lock()
	defer x.mu.Unlock()
	p := x.presence[account]
	return p.Server != "" && p.online(now)
}

// forget drops what is only in memory: presence, invites and name cards.
func (x *social) forget(account string) {
	x.mu.Lock()
	defer x.mu.Unlock()
	delete(x.presence, account)
	delete(x.invites, account)
	delete(x.tries, account)
	for _, from := range x.invites {
		delete(from, account)
	}
	for key := range x.cards {
		if strings.Contains(key, account) {
			delete(x.cards, key)
		}
	}
}
