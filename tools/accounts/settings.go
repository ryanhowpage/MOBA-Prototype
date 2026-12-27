package main

import (
	"bytes"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
)

// The game's settings, item builds and Reactor pages, saved with the account
// so they follow the player to another computer (game: core/settings_sync.gd).
// The service stores one JSON object per account and channel and never looks
// inside it. DEV and main keep separate copies, so a DEV build can't change
// what LIVE players load.
const settingsLimit = 256 << 10

var settingsChannels = map[string]bool{"main": true, "dev": true}

type savedSettings struct {
	Rev     int64           `json:"rev"`
	Updated int64           `json:"updated_at"`
	Data    json.RawMessage `json:"data"`
}

// loadSettings returns rev 0 and null data when nothing is saved yet.
func loadSettings(q queryOne, id, channel string) (savedSettings, error) {
	out := savedSettings{Data: json.RawMessage("null")}
	var data string
	e := q.QueryRow("SELECT rev,updated_at,data FROM account_settings WHERE account_id=? AND channel=?", id, channel).Scan(&out.Rev, &out.Updated, &data)
	if errors.Is(e, sql.ErrNoRows) {
		return out, nil
	}
	if e == nil {
		out.Data = json.RawMessage(data)
	}
	return out, e
}

func (s *service) settings(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	channel := r.URL.Query().Get("channel")
	if !settingsChannels[channel] {
		return bad()
	}
	saved, e := loadSettings(s.db, a.ID, channel)
	if e != nil {
		return e
	}
	respond(w, 200, saved)
	return nil
}

// saveSettings replaces the saved copy when rev is the one the client last
// saw. Otherwise another computer saved in between: 409 carries that copy so
// the client can merge and try again.
func (s *service) saveSettings(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	channel := r.URL.Query().Get("channel")
	if !settingsChannels[channel] {
		return bad()
	}
	var input struct {
		Rev  *int64          `json:"rev"`
		Data json.RawMessage `json:"data"`
	}
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, settingsLimit))
	e = d.Decode(&input)
	if e == nil {
		if e = d.Decode(&struct{}{}); e == nil {
			return bad()
		}
	}
	var large *http.MaxBytesError
	if errors.As(e, &large) {
		return fail(http.StatusRequestEntityTooLarge, "too_large", "These settings are too large to save.")
	}
	if e != io.EOF || input.Rev == nil || len(input.Data) == 0 || input.Data[0] != '{' {
		return bad()
	}
	var data bytes.Buffer
	if json.Compact(&data, input.Data) != nil {
		return bad()
	}
	var now int64
	conflict := false
	var saved savedSettings
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		if _, e := s.identity(tx, bearer(r)); e != nil {
			return e
		}
		var e error
		if saved, e = loadSettings(tx, a.ID, channel); e != nil {
			return e
		}
		if saved.Rev != *input.Rev {
			conflict = true
			return nil
		}
		now = s.now().Unix()
		_, e = tx.Exec("INSERT INTO account_settings(account_id,channel,rev,updated_at,data) VALUES(?,?,?,?,?) ON CONFLICT(account_id,channel) DO UPDATE SET rev=excluded.rev,updated_at=excluded.updated_at,data=excluded.data", a.ID, channel, saved.Rev+1, now, data.String())
		return e
	})
	if e != nil {
		return e
	}
	if conflict {
		return problem{http.StatusConflict, "conflict", "Another computer saved newer settings.", map[string]any{"rev": saved.Rev, "updated_at": saved.Updated, "data": saved.Data}}
	}
	respond(w, 200, map[string]any{"rev": saved.Rev + 1, "updated_at": now})
	return nil
}
