package main

import (
	"bytes"
	"compress/gzip"
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

type socialState struct {
	Friends                             []socialFriend
	Incoming, Outgoing, Blocked, Recent []socialPerson
	Invites                             []socialInvite
	Hidden                              bool
	Discord                             struct{ Available, Linked bool }
	URL                                 string
}

func (f *fixture) as(id, name string) sessionResult {
	f.discordID.Store(id)
	f.discordName = name
	f.roleCase.Store("without")
	return f.login()
}

func (f *fixture) social(p sessionResult, path string, data any, code int) socialState {
	f.t.Helper()
	w := f.request("POST", "/v1/social"+path, p.JWT, data)
	if w.Code != code {
		f.t.Fatalf("%s: expected HTTP %d, got %d %s", path, code, w.Code, w.Body)
	}
	var out socialState
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func (f *fixture) act(p sessionResult, action string, data any, code int) socialState {
	f.t.Helper()
	return f.social(p, "/"+action+"?channel=dev", data, code)
}

type fields = map[string]any

var inMenu = fields{"status": "menu", "protocol": 1}

func (f *fixture) sync(p sessionResult, data fields) socialState {
	f.t.Helper()
	return f.social(p, "?channel=dev", data, 200)
}

func TestFriendsListZipped(t *testing.T) {
	f := setup(t, true)
	a := f.as("1", "Ada")
	ask := func(encoding string) *httptest.ResponseRecorder {
		r := httptest.NewRequest("POST", "/v1/social?channel=dev", strings.NewReader(`{"status":"menu","protocol":1}`))
		r.Header.Set("Authorization", "Bearer "+a.JWT)
		r.Header.Set("Accept-Encoding", encoding)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		expect(t, w, 200)
		return w
	}
	if w := ask("gzip, deflate"); w.Header().Get("Content-Encoding") != "" {
		t.Fatal("a short list was compressed")
	}
	for i := range 20 {
		n := fmt.Sprint("friend", i)
		if _, e := f.s.db.Exec("INSERT INTO accounts(id,discord_id,discord_username,avatar,display_name,display_name_lower,created_at,last_login_at) VALUES(?1,?1,?1,'',?1,?1,1,1)", n); e != nil {
			t.Fatal(e)
		}
		if _, e := f.s.db.Exec("INSERT INTO friends(account_id,friend_id,since,source) VALUES(?,?,1,'')", a.Account.ID, n); e != nil {
			t.Fatal(e)
		}
	}
	plain := ask("")
	if plain.Header().Get("Content-Encoding") != "" || !json.Valid(plain.Body.Bytes()) {
		t.Fatal("compressed for a caller that didn't ask")
	}
	for range 2 { // the second one reuses the compressor
		zipped := ask("gzip, deflate")
		z, e := gzip.NewReader(zipped.Body)
		if e != nil || zipped.Header().Get("Content-Encoding") != "gzip" {
			t.Fatal(e)
		}
		if got, e := io.ReadAll(z); e != nil || !bytes.Equal(got, plain.Body.Bytes()) {
			t.Fatal("not the same list", e)
		}
	}
}

func id(p sessionResult) fields { return fields{"id": p.Account.ID} }

func TestBlockedRequestsLeaveRoom(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	if _, e := f.s.db.Exec(`WITH RECURSIVE numbers(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM numbers WHERE n<?)
		INSERT INTO accounts(id,discord_id,discord_username,avatar,display_name,display_name_lower,created_at,last_login_at)
		SELECT 'hidden'||n,'hidden'||n,'hidden'||n,'','Hidden'||n,'hidden'||n,1,1 FROM numbers`, 4*maxRequests); e != nil {
		t.Fatal(e)
	}
	for _, q := range []string{
		"INSERT INTO friend_blocks SELECT ?,id,1 FROM accounts WHERE id LIKE 'hidden%'",
		"INSERT INTO friend_requests SELECT id,?,2 FROM accounts WHERE id LIKE 'hidden%'",
	} {
		if _, e := f.s.db.Exec(q, a.Account.ID); e != nil {
			t.Fatal(e)
		}
	}
	f.act(b, "request", id(a), 200)
	if got := f.sync(a, inMenu).Incoming; len(got) != 1 || got[0].Name != "Bix" {
		t.Fatal("visible requests", got)
	}
	if _, e := f.s.db.Exec("DELETE FROM friend_blocks WHERE account_id=?", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.act(c, "request", id(a), 409)
}

func TestFriendRequests(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	expect(t, f.request("POST", "/v1/social?channel=dev", "", inMenu), 401)
	f.social(a, "?channel=nope", inMenu, 400)
	f.social(a, "?channel=dev", fields{"status": "napping"}, 400)
	f.act(a, "request", fields{"name": "Nobody Here"}, 404)
	f.act(a, "request", fields{"name": "ada"}, 400)
	f.act(a, "nonsense", id(b), 404)
	if got := f.act(a, "request", fields{"name": " bIx "}, 200); len(got.Outgoing) != 1 || got.Outgoing[0].Name != "Bix" || len(got.Friends) != 0 {
		t.Fatalf("request %+v", got)
	}
	f.act(a, "request", id(b), 409)
	f.act(c, "accept", id(a), 404)
	if got := f.sync(b, inMenu); len(got.Incoming) != 1 || got.Incoming[0].Name != "Ada" || got.Incoming[0].Level != 1 {
		t.Fatalf("incoming %+v", got)
	}
	if got := f.act(b, "accept", id(a), 200); len(got.Friends) != 1 || len(got.Incoming) != 0 || got.Friends[0].Status != "offline" {
		t.Fatalf("accept %+v", got)
	}
	f.act(a, "request", id(b), 409)
	// Both asking makes them friends.
	f.act(a, "request", id(c), 200)
	if got := f.act(c, "request", id(a), 200); len(got.Friends) != 1 || len(got.Incoming)+len(got.Outgoing) != 0 {
		t.Fatalf("mutual %+v", got)
	}
	if got := f.act(a, "remove", id(b), 200); len(got.Friends) != 1 || got.Friends[0].Name != "Cyd" {
		t.Fatalf("remove %+v", got)
	}
	if got := f.sync(b, inMenu); len(got.Friends) != 0 {
		t.Fatal("removing goes both ways")
	}
	f.act(b, "request", id(a), 200)
	if got := f.act(a, "decline", id(b), 200); len(got.Incoming) != 0 {
		t.Fatal("decline")
	}
	f.act(b, "request", id(a), 200)
	if got := f.act(b, "cancel", id(a), 200); len(got.Outgoing) != 0 {
		t.Fatal("cancel")
	}
}

func TestBlocking(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
	if got := f.act(a, "block", id(b), 200); len(got.Friends) != 0 || len(got.Blocked) != 1 {
		t.Fatalf("block %+v", got)
	}
	f.act(a, "request", id(b), 409)
	if got := f.act(b, "request", id(a), 200); len(got.Outgoing) != 1 || len(got.Blocked) != 0 {
		t.Fatal("a blocked player must not be told")
	}
	if got := f.sync(a, inMenu); len(got.Incoming) != 0 {
		t.Fatal("a blocked player's request shows")
	}
	f.act(a, "accept", id(b), 404)
	for _, pair := range [][2]string{{a.Account.ID, b.Account.ID}, {b.Account.ID, a.Account.ID}} {
		if on, e := blocked(f.s.db, pair[0], pair[1]); e != nil || !on {
			t.Fatal("blocked either way", e)
		}
	}
	if got := f.act(a, "unblock", id(b), 200); len(got.Blocked) != 0 || len(got.Incoming) != 0 {
		t.Fatal("unblock")
	}
	f.act(a, "request", id(b), 200)
}

func TestPresenceAndInvites(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
	f.act(a, "invite", id(b), 409)
	lobby := fields{"status": "lobby", "protocol": 1, "server": "64.177.120.206:7778", "map": "prime", "size": 5, "players": 3, "seats": 10, "open": true}
	f.sync(a, lobby)
	f.act(a, "invite", id(b), 409) // offline
	got := f.sync(b, inMenu)
	if fr := got.Friends[0]; fr.Status != "lobby" || !fr.Open || fr.Server != "64.177.120.206:7778" || fr.Players != 3 || fr.Channel != "dev" {
		t.Fatalf("open lobby %+v", fr)
	}
	// DEV and main can't play together.
	if fr := f.social(b, "?channel=main", inMenu, 200).Friends[0]; fr.Status != "lobby" || fr.Open || fr.Server != "" {
		t.Fatalf("other channel %+v", fr)
	}
	f.act(a, "invite", id(b), 409)
	f.sync(b, inMenu)
	lobby["open"] = false
	f.sync(a, lobby)
	if fr := f.sync(b, inMenu).Friends[0]; fr.Server != "" || fr.Open {
		t.Fatal("a private server's address shows without an invite")
	}
	f.sync(b, lobby)
	if fr := f.sync(a, lobby).Friends[0]; fr.Server != "64.177.120.206:7778" || fr.Open {
		t.Fatal("friends in the same lobby don't see each other there")
	}
	f.sync(b, inMenu)
	f.act(a, "invite", id(c), 403)
	f.act(a, "invite", id(b), 200)
	if got = f.sync(b, inMenu); len(got.Invites) != 1 || got.Invites[0].Server != "64.177.120.206:7778" || got.Invites[0].Name != "Ada" || got.Invites[0].At != 0 && got.Invites[0].Map != "prime" {
		t.Fatalf("invite %+v", got.Invites)
	}
	if got = f.act(b, "dismiss", id(a), 200); len(got.Invites) != 0 {
		t.Fatal("dismiss")
	}
	f.act(a, "invite", id(b), 200)
	f.sync(a, inMenu)
	if got = f.sync(b, inMenu); len(got.Invites) != 0 {
		t.Fatal("the invite outlives the lobby")
	}
	f.sync(a, lobby)
	f.act(a, "invite", id(b), 200)
	for range 4 {
		f.time = f.time.Add(40 * time.Second)
		f.sync(a, lobby)
	}
	if got = f.sync(b, inMenu); len(got.Invites) != 0 {
		t.Fatal("the invite never ends")
	}
	// Different game versions.
	lobby["protocol"] = 2
	f.sync(a, lobby)
	f.act(a, "invite", id(b), 409)
	// Offline after silence, with the time they were last here.
	last := f.time.Unix()
	f.time = f.time.Add(time.Minute)
	if fr := f.sync(b, inMenu).Friends[0]; fr.Status != "offline" || fr.Seen == 0 || fr.Seen > last || fr.Server != "" {
		t.Fatalf("offline %+v", fr)
	}
	// Appear offline.
	if !f.act(a, "hidden", fields{"on": true}, 200).Hidden {
		t.Fatal("hidden")
	}
	f.time = f.time.Add(10 * time.Minute)
	f.sync(a, inMenu)
	if fr := f.sync(b, inMenu).Friends[0]; fr.Status != "offline" || fr.Seen > last {
		t.Fatalf("hidden player shows %+v", fr)
	}
	f.act(a, "hidden", fields{"on": false}, 200)
	if fr := f.sync(b, inMenu).Friends[0]; fr.Status != "menu" {
		t.Fatal("visible again")
	}
	f.time = f.time.Add(2 * time.Hour)
	f.s.tidySocial()
	if len(f.s.social.presence)+len(f.s.social.cards)+len(f.s.social.invites) != 0 {
		t.Fatal("tidy")
	}
}

func TestRecentPlayers(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	f.play("beta", a.Account.ID, 0, 30, func(me, other map[string]any) { other["account"] = b.Account.ID })
	f.time = f.time.Add(time.Hour)
	f.play("beta", a.Account.ID, 0, 30, func(me, other map[string]any) { other["account"] = c.Account.ID })
	if got := f.sync(a, inMenu); got.Recent != nil {
		t.Fatal("recent players only come when asked for")
	}
	full := fields{"status": "menu", "full": true}
	if got := f.sync(a, full).Recent; len(got) != 2 || got[0].Name != "Cyd" || got[1].Name != "Bix" || got[0].Ally {
		t.Fatalf("recent %+v", got)
	}
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
	f.act(c, "block", id(a), 200)
	if got := f.sync(a, full).Recent; len(got) != 1 || got[0].Name != "Cyd" {
		t.Fatalf("friends are left out, and a block doesn't show: %+v", got)
	}
	f.act(a, "block", id(c), 200)
	if got := f.sync(a, full).Recent; len(got) != 0 {
		t.Fatalf("players you blocked are left out: %+v", got)
	}
}

// discordFake answers like Discord for the friends flow only.
type discordFake struct {
	me, friends, scope atomic.Value
	status             atomic.Int32
	refreshes          atomic.Int32
}

func (f *fixture) fakeFriends() *discordFake {
	d := &discordFake{}
	d.me.Store("1")
	d.friends.Store([]string{})
	d.scope.Store(discordFriends)
	d.status.Store(200)
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/oauth2/token":
			token := "r0"
			if r.FormValue("grant_type") == "refresh_token" {
				n := d.refreshes.Add(1)
				if r.FormValue("refresh_token") != fmt.Sprintf("r%d", n-1) {
					respond(w, 400, map[string]string{"error": "invalid_grant"})
					return
				}
				token = fmt.Sprintf("r%d", n)
			}
			respond(w, 200, map[string]string{"access_token": "x", "refresh_token": token, "scope": d.scope.Load().(string)})
		case "/users/@me":
			respond(w, 200, map[string]string{"id": d.me.Load().(string), "username": "x"})
		case "/users/@me/relationships":
			if d.status.Load() != 200 {
				w.WriteHeader(int(d.status.Load()))
				return
			}
			rows := []any{map[string]any{"id": "77", "type": 3}}
			for _, id := range d.friends.Load().([]string) {
				rows = append(rows, map[string]any{"id": id, "type": 1, "user": map[string]string{"id": id}})
			}
			respond(w, 200, rows)
		default:
			w.WriteHeader(404)
		}
	}))
	f.t.Cleanup(srv.Close)
	f.s.cfg.discordAPI = srv.URL
	f.s.social.discord = true
	return d
}

func (f *fixture) allow(p sessionResult, code int) string {
	f.t.Helper()
	u, e := url.Parse(f.act(p, "discord", fields{}, 200).URL)
	if e != nil || u.Query().Get("scope") != discordFriends || u.Query().Get("state") == "" {
		f.t.Fatal("Discord page", u)
	}
	w := f.request("GET", "/auth/discord/callback?code=abc&state="+u.Query().Get("state"), "", nil)
	if w.Code != code {
		f.t.Fatalf("expected %d, got %d %s", code, w.Code, w.Body)
	}
	expect(f.t, f.request("GET", "/auth/discord/callback?code=abc&state="+u.Query().Get("state"), "", nil), 400)
	return w.Body.String()
}

func TestDiscordFriends(t *testing.T) {
	f := setup(t, true)
	a, b, c, x := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd"), f.as("4", "Dov")
	f.s.social.discord = false
	if f.sync(a, inMenu).Discord.Available {
		t.Fatal("switched off")
	}
	f.act(a, "discord", fields{}, 503)
	signIn := f.s.cfg.discordAPI
	d := f.fakeFriends()
	friendsAPI := f.s.cfg.discordAPI
	names := func(p sessionResult) string {
		out := []string{}
		for _, fr := range f.sync(p, inMenu).Friends {
			out = append(out, fr.Name+":"+fr.Source)
		}
		return strings.Join(out, " ")
	}
	// Time to ask Discord again, without waiting so long that everyone is signed out.
	overdue := func() {
		if _, e := f.s.db.Exec("UPDATE discord_links SET synced_at=0"); e != nil {
			t.Fatal(e)
		}
	}
	resync := func() {
		overdue()
		if e := f.s.syncDiscord(context.Background(), a.Account.ID); e != nil {
			t.Fatal(e)
		}
	}
	// Bix is a friend already, Cyd blocked Ada, 77 only sent a request and 99 has no account.
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
	f.act(c, "block", id(a), 200)
	d.friends.Store([]string{"2", "3", "4", "99"})
	d.me.Store("4")
	f.allow(a, 403) // the browser is signed in as someone else
	d.me.Store("1")
	d.scope.Store("identify")
	f.allow(a, 502)
	d.scope.Store(discordFriends)
	if f.sync(a, inMenu).Discord.Linked {
		t.Fatal("linked too early")
	}
	if page := f.allow(a, 200); !strings.Contains(page, "1 Discord friend was added") {
		t.Fatal(page)
	}
	if names(a) != "Bix:relay Dov:discord" || names(x) != "Ada:discord" || names(c) != "" || !f.sync(a, inMenu).Discord.Linked {
		t.Fatal(names(a), names(x))
	}
	var stored int
	if e := f.s.db.QueryRow("SELECT COUNT(*) FROM discord_links WHERE CAST(refresh AS TEXT) LIKE '%r0%'").Scan(&stored); e != nil || stored != 0 {
		t.Fatal("the Discord token is stored in the clear", e)
	}
	// Removed stays removed, until they ask again.
	f.act(x, "remove", id(a), 200)
	resync()
	if names(a) != "Bix:relay" {
		t.Fatal("a removed friend came back", names(a))
	}
	f.act(x, "request", id(a), 200)
	f.act(a, "accept", id(x), 200)
	// Someone new joins The Relay, and Bix ends the Discord friendship.
	f.s.cfg.discordAPI = signIn
	e := f.as("5", "Eve")
	f.s.cfg.discordAPI = friendsAPI
	d.friends.Store([]string{"4", "5"})
	resync()
	if names(a) != "Bix:relay Dov:relay Eve:discord" {
		t.Fatal(names(a))
	}
	// Discord is down: nothing changes.
	d.status.Store(500)
	overdue()
	if f.s.syncDiscord(context.Background(), a.Account.ID) == nil || !strings.Contains(names(a), "Eve") {
		t.Fatal("outage")
	}
	d.status.Store(200)
	d.friends.Store([]string{})
	resync()
	if names(a) != "Bix:relay Dov:relay" || names(e) != "" {
		t.Fatal("ended on Discord", names(a))
	}
	if f.act(a, "discord-off", fields{}, 200).Discord.Linked {
		t.Fatal("switch off")
	}
	// The player takes the permission back on Discord.
	f.allow(a, 200)
	d.refreshes.Store(50)
	resync()
	if f.sync(a, inMenu).Discord.Linked {
		t.Fatal("a revoked permission stays linked")
	}
}

type cardReads struct {
	*sql.DB
	reads int
}

func (q *cardReads) Query(query string, args ...any) (*sql.Rows, error) {
	q.reads++
	return q.DB.Query(query, args...)
}
func (q *cardReads) QueryRow(query string, args ...any) *sql.Row {
	q.reads++
	return q.DB.QueryRow(query, args...)
}
func TestFriendCardsBatch(t *testing.T) {
	f := setup(t, true)
	people := make([]socialPerson, maxFriends)
	for i := range people {
		n := fmt.Sprint("friend", i)
		people[i].ID = n
		if _, e := f.s.db.Exec("INSERT INTO accounts(id,discord_id,discord_username,avatar,display_name,display_name_lower,created_at,last_login_at) VALUES(?1,?1,?1,'',?1,?1,1,1)", n); e != nil {
			t.Fatal(e)
		}
	}
	if _, e := f.s.db.Exec("INSERT INTO account_badges VALUES('friend0','developer','',1),('friend0','contributor','Sound',1); INSERT INTO badge_choice VALUES('friend0','contributor')"); e != nil {
		t.Fatal(e)
	}
	q := &cardReads{DB: f.s.db}
	for range 2 {
		if e := f.s.addCards(q, people, "dev"); e != nil || q.reads != 1 || people[0].Note != "Sound" || people[0].Badge != "contributor" || people[len(people)-1].Level == 0 {
			t.Fatal(q.reads, people[0], e)
		}
	}
}
