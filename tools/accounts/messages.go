package main

import (
	"context"
	"database/sql"
	"encoding/binary"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"
	"unicode"
	"unicode/utf8"
)

// Messages between friends (game: core/messages.gd, ui/message_window.gd).
//
// Only friends can write to each other. A message is kept messageDays, sealed
// with the service's key, and nobody but the two friends gets to read it,
// unless one of them reports the other and sends the last messages along: the
// report keeps its own copy, until handledDays after it was handled.
//
// The game asks POST /v1/messages every few seconds for what is new.
// Removing or blocking a friend ends the chat for both (endChat): what was
// written stays out of sight, but can still go with a report.
const messagesSchema = `
CREATE TABLE IF NOT EXISTS messages(id INTEGER PRIMARY KEY AUTOINCREMENT,from_id TEXT NOT NULL REFERENCES accounts(id),to_id TEXT NOT NULL REFERENCES accounts(id),at INTEGER NOT NULL,text BLOB NOT NULL);
CREATE INDEX IF NOT EXISTS messages_to ON messages(to_id,id);
CREATE INDEX IF NOT EXISTS messages_pair ON messages(from_id,to_id,id);
CREATE INDEX IF NOT EXISTS messages_at ON messages(at);
CREATE TABLE IF NOT EXISTS message_marks(account_id TEXT NOT NULL REFERENCES accounts(id),other_id TEXT NOT NULL REFERENCES accounts(id),read_id INTEGER NOT NULL DEFAULT 0,start_id INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(account_id,other_id));
CREATE INDEX IF NOT EXISTS message_marks_other ON message_marks(other_id);
CREATE TABLE IF NOT EXISTS message_users(account_id TEXT PRIMARY KEY REFERENCES accounts(id),since INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS report_messages(report_id INTEGER PRIMARY KEY REFERENCES reports(id) ON DELETE CASCADE,lines BLOB NOT NULL);
`

const (
	messageDays    = 30
	maxMessage     = 300
	messagePage    = 50
	messagesPerDay = 1000
	// A burst of messages, then one every messageGap.
	messageBurst   = 4
	messageGap     = 1500 * time.Millisecond
	reportMessages = 20
)

// messenger is what the messages keep in memory.
type messenger struct {
	mu    sync.Mutex
	sends map[string]bucket
	users map[string]bool // whose game has messages, as in message_users
}

func newMessenger() *messenger {
	return &messenger{sends: map[string]bucket{}, users: map[string]bool{}}
}

// allowSend spends one of the messages the account may send now.
func (m *messenger) allowSend(id string, now time.Time) bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	b, ok := m.sends[id]
	if !ok {
		b.tokens = messageBurst
	} else {
		b.tokens = min(messageBurst, b.tokens+float64(now.Sub(b.last))/float64(messageGap))
	}
	b.last = now
	ok = b.tokens >= 1
	if ok {
		b.tokens--
	}
	m.sends[id] = b
	return ok
}

func (m *messenger) tidy(now time.Time) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, b := range m.sends {
		if now.Sub(b.last) > time.Minute {
			delete(m.sends, id)
		}
	}
}

type message struct {
	ID   int64  `json:"id"`
	From string `json:"from"`
	At   int64  `json:"at"`
	Text string `json:"text"`
}

func messageSeal(from, to string) []byte { return []byte("message:" + from + ":" + to) }

func reportSeal(report int64) []byte {
	return binary.BigEndian.AppendUint64([]byte("report-messages:"), uint64(report))
}

// cleanMessage is the text on one line: control characters become spaces,
// marks that turn the writing direction around go, and runs of spaces shrink.
func cleanMessage(raw string) string {
	return strings.Join(strings.Fields(strings.Map(func(r rune) rune {
		if r >= 0x202a && r <= 0x202e || r >= 0x2066 && r <= 0x2069 {
			return -1
		}
		if unicode.IsControl(r) {
			return ' '
		}
		return r
	}, raw)), " ")
}

func (s *service) readMessages(q queryAll, to func(from string) string, query string, args ...any) ([]message, int64, int, error) {
	var last int64
	scanned := 0
	out := []message{}
	e := rowsOf(q, func(r *sql.Rows) error {
		var m message
		var sealed []byte
		if e := r.Scan(&m.ID, &m.From, &m.At, &sealed); e != nil {
			return e
		}
		last = m.ID
		scanned++
		plain, e := s.tokenCipher.Open(nil, nil, sealed, messageSeal(m.From, to(m.From)))
		if e != nil {
			// One that can't be opened must not keep the others back.
			log.Print("a stored message could not be opened")
			return nil
		}
		m.Text = string(plain)
		out = append(out, m)
		return nil
	}, query, args...)
	return out, last, scanned, e
}

// between tells who a message between two accounts went to.
func between(a, b string) func(string) string {
	return func(from string) string {
		if from == a {
			return b
		}
		return a
	}
}

// endChat hides everything the two wrote so far from both.
func endChat(tx *sql.Tx, a, b string) error {
	for _, p := range [][2]string{{a, b}, {b, a}} {
		if _, e := tx.Exec(`INSERT INTO message_marks SELECT ?1,?2,newest,newest FROM (SELECT MAX(id) newest FROM messages WHERE (from_id=?1 AND to_id=?2) OR (from_id=?2 AND to_id=?1)) WHERE newest IS NOT NULL
ON CONFLICT(account_id,other_id) DO UPDATE SET read_id=excluded.read_id,start_id=excluded.start_id`, p[0], p[1]); e != nil {
			return e
		}
	}
	return nil
}

// hasMessages remembers that this player's game can show messages, so their
// friends aren't told otherwise.
func (s *service) hasMessages(id string) error {
	s.messenger.mu.Lock()
	known := s.messenger.users[id]
	s.messenger.mu.Unlock()
	if known {
		return nil
	}
	if _, e := s.db.Exec("INSERT INTO message_users VALUES(?,?) ON CONFLICT DO NOTHING", id, s.now().Unix()); e != nil {
		return e
	}
	s.messenger.mu.Lock()
	s.messenger.users[id] = true
	s.messenger.mu.Unlock()
	return nil
}

// newMessages answers with what friends wrote after a message id. The first
// call of a game has none (-1): it gets how many wait unread from each friend,
// and the id to go on from.
func (s *service) newMessages(w http.ResponseWriter, r *http.Request) error {
	a, _, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	in := struct {
		After int64 `json:"after"`
	}{-1}
	if e = body(w, r, &in); e != nil {
		return e
	}
	if e = s.hasMessages(a.ID); e != nil {
		return e
	}
	list, unread, last := []message{}, map[string]int{}, in.After
	if in.After < 0 {
		e = s.transact(r.Context(), func(tx *sql.Tx) error {
			if e := tx.QueryRow("SELECT COALESCE(MAX(id),0) FROM messages").Scan(&last); e != nil {
				return e
			}
			return rowsOf(tx, func(r *sql.Rows) error {
				var id string
				var n int
				e := r.Scan(&id, &n)
				unread[id] = n
				return e
			}, `SELECT m.from_id,COUNT(*) FROM messages m JOIN friends f ON f.account_id=?1 AND f.friend_id=m.from_id
LEFT JOIN message_marks k ON k.account_id=?1 AND k.other_id=m.from_id WHERE m.to_id=?1 AND m.id>COALESCE(k.read_id,0) AND m.at>=?2 GROUP BY m.from_id`, a.ID, s.oldestMessage())
		})
	} else {
		var scanned int
		list, last, scanned, e = s.readMessages(s.db, func(string) string { return a.ID }, `SELECT m.id,m.from_id,m.at,m.text FROM messages m JOIN friends f ON f.account_id=?1 AND f.friend_id=m.from_id
LEFT JOIN message_marks k ON k.account_id=?1 AND k.other_id=m.from_id WHERE m.to_id=?1 AND m.id>?2 AND m.id>COALESCE(k.start_id,0) ORDER BY m.id LIMIT ?3`, a.ID, in.After, messagePage)
		if scanned == 0 {
			last = in.After
		}
	}
	if e != nil {
		return e
	}
	respond(w, 200, map[string]any{"messages": list, "unread": unread, "last": last})
	return nil
}

func (s *service) oldestMessage() int64 { return s.now().Unix() - messageDays*86400 }

func (s *service) messageAction(w http.ResponseWriter, r *http.Request) error {
	a, _, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	var in struct {
		ID     string `json:"id"`
		Text   string `json:"text"`
		Before int64  `json:"before"`
		Seen   int64  `json:"seen"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	friends, e := areFriends(s.db, a.ID, in.ID)
	if e != nil {
		return e
	}
	if !friends {
		return fail(403, "not_friends", "You can only message friends.")
	}
	var out any
	switch r.PathValue("action") {
	case "list":
		out, e = s.listMessages(a.ID, in.ID, in.Before)
	case "send":
		out, e = s.sendMessage(r.Context(), a.ID, in.ID, in.Text)
	case "seen":
		// Never past what was really written to them.
		_, e = s.db.Exec(`INSERT INTO message_marks(account_id,other_id,read_id) SELECT ?1,?2,newest FROM (SELECT MAX(id) newest FROM messages WHERE from_id=?2 AND to_id=?1 AND id<=?3) WHERE newest IS NOT NULL
ON CONFLICT(account_id,other_id) DO UPDATE SET read_id=MAX(read_id,excluded.read_id)`, a.ID, in.ID, in.Seen)
		out = map[string]bool{"ok": true}
	default:
		e = fail(404, "unknown_action", "The request is invalid.")
	}
	if e == nil {
		respondZipped(w, r, out)
	}
	return e
}

// listMessages is a page of the chat, oldest first: the newest messages, or
// those before a message id.
func (s *service) listMessages(me, friend string, before int64) (any, error) {
	if before <= 0 {
		before = 1 << 62
	}
	list := []message{}
	// Older clients page from the first readable message.
	more := false
	for {
		limit := messagePage + 1
		batch, last, scanned, e := s.readMessages(s.db, between(me, friend), `SELECT id,from_id,at,text FROM (
SELECT * FROM (SELECT * FROM messages WHERE from_id=?1 AND to_id=?2 AND id<?3 ORDER BY id DESC LIMIT ?4)
UNION ALL SELECT * FROM (SELECT * FROM messages WHERE from_id=?2 AND to_id=?1 AND id<?3 ORDER BY id DESC LIMIT ?4))
WHERE at>=?5 AND id>COALESCE((SELECT start_id FROM message_marks WHERE account_id=?1 AND other_id=?2),0) ORDER BY id DESC LIMIT ?4`, me, friend, before, limit, s.oldestMessage())
		if e != nil {
			return nil, e
		}
		more = scanned > messagePage
		list = batch
		if more && len(list) > 0 && list[len(list)-1].ID == last {
			list = list[:len(list)-1]
		}
		if !more || len(list) > 0 {
			break
		}
		// No readable cursor on this page. Include the lookahead row again.
		before = last + 1
	}
	for i, j := 0, len(list)-1; i < j; i, j = i+1, j-1 {
		list[i], list[j] = list[j], list[i]
	}
	n, e := count(s.db, "SELECT COUNT(*) FROM message_users WHERE account_id=?", friend)
	return map[string]any{"messages": list, "more": more, "can_read": n > 0}, e
}

func (s *service) sendMessage(ctx context.Context, me, friend, raw string) (any, error) {
	text := cleanMessage(raw)
	if text == "" || utf8.RuneCountInString(text) > maxMessage {
		return nil, bad()
	}
	if !s.messenger.allowSend(me, s.now()) {
		return nil, fail(429, "slow_down", "Slow down a little, then send it again.")
	}
	now := s.now().Unix()
	m := message{From: me, At: now, Text: text}
	e := s.transact(ctx, func(tx *sql.Tx) error {
		// They may have removed each other while this one waited.
		if ok, e := areFriends(tx, me, friend); e != nil {
			return e
		} else if !ok {
			return fail(403, "not_friends", "You can only message friends.")
		}
		n, e := count(tx, "SELECT COUNT(*) FROM messages WHERE from_id=? AND at>?", me, now-86400)
		if e != nil {
			return e
		}
		if n >= messagesPerDay {
			return fail(429, "too_many", "You've sent a lot of messages today. Try again tomorrow.")
		}
		res, e := tx.Exec("INSERT INTO messages(from_id,to_id,at,text) VALUES(?,?,?,?)", me, friend, now, s.tokenCipher.Seal(nil, nil, []byte(text), messageSeal(me, friend)))
		if e != nil {
			return e
		}
		m.ID, e = res.LastInsertId()
		return e
	})
	return m, e
}

// dropOldMessages keeps the promise on the privacy page.
func (s *service) dropOldMessages(ctx context.Context) error {
	s.messenger.tidy(s.now())
	if _, e := s.db.ExecContext(ctx, "DELETE FROM messages WHERE at<?", s.oldestMessage()); e != nil {
		return e
	}
	_, e := s.db.ExecContext(ctx, "DELETE FROM report_messages WHERE report_id IN (SELECT id FROM reports WHERE handled_at>0 AND handled_at<?)", s.now().Unix()-handledDays*86400)
	return e
}

// reportChat includes recent messages even after either player ended the chat.
func (s *service) reportChat(tx *sql.Tx, reporter, target string) ([]message, error) {
	list, _, _, e := s.readMessages(tx, between(reporter, target), "SELECT id,from_id,at,text FROM messages WHERE ((from_id=?1 AND to_id=?2) OR (from_id=?2 AND to_id=?1)) AND at>=?3 ORDER BY id DESC LIMIT ?4", reporter, target, s.oldestMessage(), reportMessages)
	return list, e
}

func (s *service) keepMessages(tx *sql.Tx, report int64, target string, list []message) error {
	lines := make([]reportLine, len(list))
	for i, m := range list {
		lines[len(list)-1-i] = reportLine{m.At, m.From == target, m.Text}
	}
	raw, e := json.Marshal(lines)
	if e != nil {
		return e
	}
	_, e = tx.Exec("INSERT INTO report_messages VALUES(?,?)", report, s.tokenCipher.Seal(nil, nil, raw, reportSeal(report)))
	return e
}

// reportLine is a message in a report. Target: the reported player wrote it.
type reportLine struct {
	At     int64  `json:"at"`
	Target bool   `json:"target"`
	Text   string `json:"text"`
}

func (s *service) reportedMessages(report int64) ([]reportLine, error) {
	out := []reportLine{}
	var sealed []byte
	e := s.db.QueryRow("SELECT lines FROM report_messages WHERE report_id=?", report).Scan(&sealed)
	if errors.Is(e, sql.ErrNoRows) {
		return out, nil
	}
	if e != nil {
		return nil, e
	}
	raw, e := s.tokenCipher.Open(nil, nil, sealed, reportSeal(report))
	if e != nil {
		return nil, e
	}
	return out, json.Unmarshal(raw, &out)
}

func (s *service) messagesRoutes(mux *http.ServeMux) {
	mux.HandleFunc("POST /v1/messages", handle(s.newMessages))
	mux.HandleFunc("POST /v1/messages/{action}", handle(s.messageAction))
}
