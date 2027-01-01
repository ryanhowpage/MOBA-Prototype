package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"math"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

// fakeVultr keeps servers in memory. LIVE is among them from the start.
type fakeVultr struct {
	t       *testing.T
	list    map[string]vultrInstance
	data    map[string]string // decoded user data by id
	deletes []string
	posts   int
	refuse  bool // answers 400
	lose    bool // creates the server, but the answer gets lost
	noTag   bool // forgets the tags
}

func (v *fakeVultr) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if r.Header.Get("Authorization") != "Bearer vultr-fixture" {
		respond(w, 401, map[string]any{"error": "Invalid API token.", "status": 401})
		return
	}
	id := strings.TrimPrefix(r.URL.Path, "/v2/instances/")
	switch {
	case r.URL.Path == "/v2/os":
		respond(w, 200, map[string]any{"os": []any{map[string]any{"id": 1, "name": "Debian"}, map[string]any{"id": 2284, "name": extraOS}}})
	case r.Method == "GET" && r.URL.Path == "/v2/instances":
		out := []vultrInstance{} // the filter is ignored on purpose
		for _, x := range v.list {
			out = append(out, x)
		}
		respond(w, 200, map[string]any{"instances": out, "meta": map[string]any{"total": len(out), "links": map[string]string{"next": "", "prev": ""}}})
	case r.Method == "POST" && r.URL.Path == "/v2/instances":
		v.posts++
		if v.refuse {
			respond(w, 400, map[string]any{"error": "Server limit reached", "status": 400})
			return
		}
		var in struct {
			Region, Plan, Label, Backups string
			Tags                         []string
			OS                           int    `json:"os_id"`
			Data                         string `json:"user_data"`
		}
		if json.NewDecoder(r.Body).Decode(&in) != nil || in.Plan != "vhf-1c-2gb" || in.Region != "ord" || in.OS != 2284 || in.Backups != "disabled" {
			v.t.Errorf("order %+v", in)
		}
		data, _ := base64.StdEncoding.DecodeString(in.Data)
		x := vultrInstance{ID: fmt.Sprint("id-", v.posts), IP: "0.0.0.0", Label: in.Label, Tags: in.Tags}
		if v.noTag {
			x.Tags = nil
		}
		v.list[x.ID], v.data[x.ID] = x, string(data)
		if v.lose {
			w.WriteHeader(502)
			return
		}
		respond(w, 202, map[string]any{"instance": x})
	case v.list[id].ID == "":
		respond(w, 404, map[string]any{"error": "instance not found", "status": 404})
	case r.Method == "GET":
		x := v.list[id]
		x.IP = "192.0.2." + fmt.Sprint(100+len(strings.TrimPrefix(id, "id-"))+v.posts)
		v.list[id] = x
		respond(w, 200, map[string]any{"instance": x})
	case r.Method == "DELETE":
		v.deletes = append(v.deletes, id)
		delete(v.list, id)
		w.WriteHeader(204)
	default:
		w.WriteHeader(405)
	}
}

type extraFixture struct {
	*rankedFixture
	v *fakeVultr
}

func extraSetup(t *testing.T, players, max int) *extraFixture {
	f := &extraFixture{unrankedSetup(t, players), &fakeVultr{t: t, list: map[string]vultrInstance{"live": {ID: "live", IP: "192.0.2.9", Label: "relay-live"}}, data: map[string]string{}}}
	server := httptest.NewServer(f.v)
	t.Cleanup(server.Close)
	f.s.extra.api, f.s.vultrAPIKey = server.URL, "vultr-fixture"
	f.s.rules.Extra.Max = map[string]int{"dev": max}
	return f
}

func (f *extraFixture) extra() {
	f.t.Helper()
	if e := f.s.extraTick(context.Background()); e != nil {
		f.t.Fatal(e)
	}
}

// pass lets time go by in steps, with everyone's game open. ask runs each step.
func (f *extraFixture) pass(d time.Duration, ask func()) {
	f.t.Helper()
	for end := f.time.Add(d); f.time.Before(end); {
		f.time = f.time.Add(5 * time.Second)
		for i := range f.jwt {
			f.me(i)
		}
		if ask != nil {
			ask()
		}
		f.tick()
		f.extra()
	}
}

func (f *extraFixture) only() *extraServer {
	f.t.Helper()
	rows, e := f.s.extraRows("1 ORDER BY created_at DESC,label")
	if e != nil || len(rows) == 0 {
		f.t.Fatal("no extra server", e)
	}
	return rows[0]
}

// from sends a server question from any address.
func (f *extraFixture) from(ip string, code int) (r serverReply) {
	f.t.Helper()
	b, _ := json.Marshal(map[string]any{"address": ip + ":7778", "instance": "beta", "idle": true})
	req := httptest.NewRequest("POST", "/v1/ranked/servers", strings.NewReader(string(b)))
	req.RemoteAddr = ip + ":4000"
	w := httptest.NewRecorder()
	f.s.routes().ServeHTTP(w, req)
	expect(f.t, w, code)
	if code == 200 && json.Unmarshal(w.Body.Bytes(), &r) != nil {
		f.t.Fatal("reply")
	}
	return
}

// As shipped nothing is ever ordered: no key and no servers allowed.
func TestExtraShipsOff(t *testing.T) {
	rules, e := loadRanked(rankedJSON)
	if e != nil || rules.Extra.Max["dev"] != 0 || rules.Extra.Max["main"] != 0 {
		t.Fatal("extra servers must ship switched off", e)
	}
	f := extraSetup(t, 2, 0)
	f.queueUnranked(0, 1)
	f.pass(5*time.Minute, nil)
	f.s.rules.Extra.Max["dev"], f.s.vultrAPIKey = 2, ""
	f.pass(5*time.Minute, nil)
	if f.v.posts != 0 || len(f.v.list) != 1 {
		t.Fatal("ordered a server while off")
	}
}

func TestExtraServerLife(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.s.serverFiles = "https://files.example/bucket/servers/abc"
	free := func() { f.ask(true) }
	busy := func() { f.ask(false) }
	f.pass(time.Minute, free)
	f.queueUnranked(0)
	f.pass(time.Minute, busy)
	if f.v.posts != 0 {
		t.Fatal("one player is no match")
	}
	f.queueUnranked(1)
	f.pass(time.Minute, free)
	if f.v.posts != 0 {
		t.Fatal("the always-on server is free")
	}
	f.pass(15*time.Second, busy)
	if f.v.posts != 0 {
		t.Fatal("too early")
	}
	f.pass(15*time.Second, busy)
	x := f.only()
	if f.v.posts != 1 || x.State != extraStarting || x.Instance != "id-1" || !strings.HasPrefix(x.Label, "relay-extra-dev-") {
		t.Fatalf("order %+v", x)
	}
	want := "#!/bin/bash\nexport MOBA_INSTANCE=beta MOBA_SETUP=https://files.example/bucket/servers/abc/setup/dev MOBA_FILES=https://files.example/bucket/servers/abc\n"
	if !strings.HasPrefix(f.v.data["id-1"], want) {
		t.Fatal("user data", f.v.data["id-1"])
	}
	if !f.s.extraStartingOn("dev") || f.s.extraStartingOn("main") {
		t.Fatal("players hear that a server is starting")
	}
	f.from("192.0.2.200", 403) // a stranger
	f.pass(20*time.Second, busy)
	ip := f.only().IP
	if ip == "" || f.v.posts != 1 {
		t.Fatal("address", ip, f.v.posts)
	}
	// It comes up and is kept for the queue.
	if !f.from(ip, 200).Held {
		t.Fatal("walk-ins must stay out of a rented server")
	}
	f.extra()
	if x = f.only(); x.State != extraReady || x.Ready == 0 {
		t.Fatalf("ready %+v", x)
	}
	// Both servers free: the always-on one goes first.
	f.ask(true)
	f.s.ranked.mu.Lock()
	first := f.s.ranked.freeServer("dev", f.time.Unix())
	f.s.ranked.mu.Unlock()
	if first == nil || first.address != "192.0.2.9:7778" {
		t.Fatal("rented server went first")
	}
	ask := func() { f.ask(false); f.from(ip, 200) }
	for i := 0; f.me(0).Queue.State != "found"; i++ {
		if i > 40 {
			t.Fatal("no match on the rented server")
		}
		f.pass(5*time.Second, ask)
	}
	for i := range f.jwt {
		f.call(i, "POST", "accept", nil, 200)
	}
	match := ""
	for i := 0; i < 400 && match == ""; i++ {
		match = f.from(ip, 200).Match
		time.Sleep(5 * time.Millisecond)
	}
	req := httptest.NewRequest("GET", "/v1/ranked/matches/"+match, nil)
	req.RemoteAddr = ip + ":4000"
	w := httptest.NewRecorder()
	f.s.routes().ServeHTTP(w, req)
	expect(t, w, 200)
	for i := 0; i < 400 && f.me(0).Queue.State != "ready"; i++ {
		time.Sleep(5 * time.Millisecond)
	}
	if got := f.me(0).Queue; got.Address != ip+":7778" {
		t.Fatalf("queue %+v", got)
	}
	// Deep into the match and past the paid hour it stays.
	playing := func() {
		f.ask(true)
		if _, e := f.s.db.Exec("UPDATE ranked_matches SET seen_at=? WHERE id=?", f.time.Unix(), match); e != nil {
			t.Fatal(e)
		}
	}
	f.pass(70*time.Minute, playing)
	if x = f.only(); x.State != extraReady || len(f.v.deletes) != 0 {
		t.Fatalf("deleted during a match: %+v", x)
	}
	if _, e := f.s.db.Exec("UPDATE ranked_matches SET state='done' WHERE id=?", match); e != nil {
		t.Fatal(e)
	}
	// The post-game screen and the restart: silent, but still there.
	f.pass(2*time.Minute, free)
	if f.only().State != extraReady {
		t.Fatal("deleted while players look at the result")
	}
	// Free, but the hour is paid. Then it goes.
	both := func() { f.ask(true); f.fromAny(ip) }
	for f.only().State == extraReady && f.time.Unix()-x.Created < 3*3600 {
		f.pass(5*time.Second, both)
	}
	x = f.only()
	if x.State != extraGone || x.Note != "not_needed" || len(f.v.deletes) != 1 || f.v.deletes[0] != "id-1" {
		t.Fatalf("end %+v %v", x, f.v.deletes)
	}
	if after := (x.Ended - x.Created) / 60; after < 110 || after > 111 || x.hours(0, 0) != 2 {
		t.Fatal("ended after", after, "minutes, hours", x.hours(0, 0))
	}
	f.from(ip, 403) // the address may belong to someone else now
	if f.v.list["live"].ID == "" {
		t.Fatal("LIVE is gone")
	}
}

func (f *extraFixture) fromAny(ip string) {
	b, _ := json.Marshal(map[string]any{"address": ip + ":7778", "instance": "beta", "idle": true})
	req := httptest.NewRequest("POST", "/v1/ranked/servers", strings.NewReader(string(b)))
	req.RemoteAddr = ip + ":4000"
	f.s.routes().ServeHTTP(httptest.NewRecorder(), req)
}

func TestExtraNeverReady(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.queueUnranked(0, 1)
	f.pass(14*time.Minute, nil)
	if f.v.posts != 1 || len(f.v.deletes) != 0 {
		t.Fatal("one order, still waiting", f.v.posts, f.v.deletes)
	}
	f.pass(2*time.Minute, nil)
	if x := f.only(); x.State != extraGone || x.Note != "never_ready" || len(f.v.list) != 1 {
		t.Fatalf("%+v", x)
	}
	f.pass(8*time.Minute, nil)
	if f.v.posts != 1 {
		t.Fatal("no new order right after a failure")
	}
	f.pass(3*time.Minute, nil)
	if f.v.posts != 2 {
		t.Fatal("it tries again later", f.v.posts)
	}
}

// A server that goes quiet outside of a match is deleted.
func TestExtraLost(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.queueUnranked(0, 1)
	f.pass(time.Minute, nil)
	f.from(f.only().IP, 200)
	f.extra()
	for i := range f.jwt {
		f.call(i, "POST", "leave", nil, 200)
	}
	f.pass(4*time.Minute, nil)
	if f.only().State != extraReady {
		t.Fatal("too early")
	}
	f.pass(2*time.Minute, nil)
	if x := f.only(); x.State != extraGone || x.Note != "lost" {
		t.Fatalf("%+v", x)
	}
}

func TestExtraOrderTrouble(t *testing.T) {
	// The answer gets lost, so the server is found by its label.
	f := extraSetup(t, 2, 1)
	f.v.lose = true
	f.queueUnranked(0, 1)
	failures := 0
	for range 20 {
		f.time = f.time.Add(5 * time.Second)
		f.me(0)
		f.me(1)
		f.tick()
		if f.s.extraTick(context.Background()) != nil {
			failures++
		}
	}
	if x := f.only(); failures != 1 || f.v.posts != 1 || x.Instance != "id-1" {
		t.Fatalf("%d failures, %d orders, %+v", failures, f.v.posts, x)
	}
	// Vultr says no.
	f = extraSetup(t, 2, 1)
	f.v.refuse = true
	f.queueUnranked(0, 1)
	failures = 0
	for range 60 {
		f.time = f.time.Add(5 * time.Second)
		f.me(0)
		f.me(1)
		f.tick()
		if e := f.s.extraTick(context.Background()); e != nil {
			failures++
			if !strings.Contains(e.Error(), "Server limit reached") || strings.Contains(e.Error(), "vultr-fixture") {
				t.Fatal(e)
			}
		}
	}
	if spent, _ := f.s.extraSpent(f.time.Unix()); failures != 1 || f.only().State != extraGone || spent != 0 {
		t.Fatal(failures, spent)
	}
}

// Only servers with our tag and label may ever be deleted.
func TestExtraDeletesOnlyOurs(t *testing.T) {
	f := extraSetup(t, 0, 1)
	f.v.list["orphan"] = vultrInstance{ID: "orphan", Label: "relay-extra-dev-0", Tags: []string{extraTag}}
	f.v.list["tagged"] = vultrInstance{ID: "tagged", Label: "relay-dev", Tags: []string{extraTag}}
	f.v.list["named"] = vultrInstance{ID: "named", Label: "relay-extra-old"}
	f.extra()
	if len(f.v.deletes) != 1 || f.v.deletes[0] != "orphan" {
		t.Fatal(f.v.deletes)
	}
	if e := f.s.vultrDelete(context.Background(), "live", "relay-live"); e == nil || len(f.v.deletes) != 1 {
		t.Fatal("LIVE could be deleted")
	}
	// A server deleted by hand at Vultr is forgotten.
	now := f.time.Unix()
	if _, e := f.s.db.Exec("INSERT INTO extra_servers(label,channel,instance,ip,state,created_at,ready_at,price) VALUES('relay-extra-dev-1','dev','x','192.0.2.50','ready',?,?,1)", now-600, now-300); e != nil {
		t.Fatal(e)
	}
	f.pass(6*time.Minute, func() { f.fromAny("192.0.2.50") })
	if x := f.only(); x.State != extraGone || x.Note != "deleted_at_vultr" {
		t.Fatalf("%+v", x)
	}
	f.from("192.0.2.50", 403)
}

func TestExtraLimits(t *testing.T) {
	f := extraSetup(t, 0, 2)
	many := func(n int) {
		for i := range n {
			id := fmt.Sprint("p", i)
			f.s.ranked.waiting[rankedKey("dev", id)] = &rankedEntry{channel: "dev", mode: modeUnranked, accounts: []string{id}, rating: float64(i * 5000), since: f.time.Unix()}
			f.s.ranked.seen[rankedKey("dev", id)] = f.time.Unix()
		}
	}
	step := func(n int) {
		for range n {
			f.time = f.time.Add(5 * time.Second)
			for k := range f.s.ranked.waiting {
				f.s.ranked.seen[k] = f.time.Unix()
			}
			f.extra()
		}
	}
	f.s.rules.Unranked.BotsAfterSeconds = 1 << 40
	many(10)
	step(20)
	if f.v.posts != 1 {
		t.Fatal("ten players need one server, not", f.v.posts)
	}
	many(45)
	step(40)
	if f.v.posts != 2 {
		t.Fatal("two at once is the limit, not", f.v.posts)
	}
	// The month's limit counts every hour begun.
	f = extraSetup(t, 0, 2)
	now := f.time.Unix()
	if _, e := f.s.db.Exec("INSERT INTO extra_servers(label,channel,instance,state,created_at,ended_at,price) VALUES('a','dev','x','gone',?,?,3.3),('old','dev','y','gone',?,?,99)", now-7201, now, now-90*86400, now-89*86400); e != nil {
		t.Fatal(e)
	}
	if spent, e := f.s.extraSpent(now); e != nil || math.Abs(spent-9.9) > 1e-9 {
		t.Fatal(spent, e)
	}
	many(10)
	step(20)
	if f.v.posts != 1 {
		t.Fatal("9.90 + 0.018 is still below 10")
	}
	if _, e := f.s.db.Exec("UPDATE extra_servers SET price=3.33 WHERE label='a'"); e != nil {
		t.Fatal(e)
	}
	if why, _ := f.s.extraAllowed("dev", 5, now); !strings.Contains(why, "dollars") {
		t.Fatal("over the limit", why)
	}
}

func TestExtraAdmin(t *testing.T) {
	f := extraSetup(t, 1, 0)
	post := func(origin, cookie string) int {
		r := httptest.NewRequest("POST", "/admin/servers/test", strings.NewReader(url.Values{}.Encode()))
		r.Header.Set("Origin", origin)
		r.AddCookie(&http.Cookie{Name: "ra_session", Value: cookie})
		w := httptest.NewRecorder()
		f.s.routes().ServeHTTP(w, r)
		return w.Code
	}
	home := f.s.cfg.publicURL
	f.s.cfg.admins = map[string]bool{}
	if post(home, f.jwt[0]) != 403 || post("https://evil.example", f.jwt[0]) != 403 || f.v.posts != 0 {
		t.Fatal("only administrators may rent")
	}
	f.s.cfg.admins = map[string]bool{"9000": true}
	if post("https://evil.example", f.jwt[0]) != 403 {
		t.Fatal("other sites may not rent")
	}
	if got := post(home, f.jwt[0]); got != 303 || f.v.posts != 1 {
		t.Fatal("test server", got, f.v.posts)
	}
	if got := post(home, f.jwt[0]); got != 409 || f.v.posts != 1 {
		t.Fatal("one test at a time", got)
	}
	r := httptest.NewRequest("GET", "/admin/servers", nil)
	r.AddCookie(&http.Cookie{Name: "ra_session", Value: f.jwt[0]})
	w := httptest.NewRecorder()
	f.s.routes().ServeHTTP(w, r)
	if w.Code != 200 || !strings.Contains(w.Body.String(), "relay-extra-dev-") || !strings.Contains(w.Body.String(), "$0.02 of at most $10.00") {
		t.Fatal(w.Code, w.Body)
	}
	// Unused, it goes near the end of its hour.
	f.pass(20*time.Second, nil)
	ip := f.only().IP
	f.pass(51*time.Minute, func() { f.fromAny(ip) })
	if x := f.only(); x.State != extraGone || x.Note != "not_needed" || x.hours(0, 0) != 1 {
		t.Fatalf("%+v", x)
	}
}

// A server is kept while it reports about a match, even one that this service
// gave up on after a gap in contact or because it runs so long.
func TestExtraExpiredMatch(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.queueUnranked(0, 1)
	f.pass(time.Minute, nil)
	ip := f.only().IP
	f.from(ip, 200)
	f.extra()
	now := f.time.Unix()
	if _, e := f.s.db.Exec("INSERT INTO ranked_matches(id,channel,season,state,created_at,seen_at,address) VALUES('m','dev',0,'live',?,?,?)", now, now, ip+":7778"); e != nil {
		t.Fatal(e)
	}
	beat := func() {
		r := httptest.NewRequest("GET", "/v1/ranked/matches/m", nil)
		r.RemoteAddr = ip + ":4000"
		f.s.routes().ServeHTTP(httptest.NewRecorder(), r)
	}
	f.pass(270*time.Second, nil) // no contact
	var state string
	if e := f.s.db.QueryRow("SELECT state FROM ranked_matches WHERE id='m'").Scan(&state); e != nil || state != "expired" {
		t.Fatal(state, e)
	}
	f.pass(3*time.Hour, beat)
	if x := f.only(); x.State != extraReady {
		t.Fatalf("deleted during a match: %+v", x)
	}
	f.pass(6*time.Minute, nil)
	if x := f.only(); x.State != extraGone || x.Note != "lost" {
		t.Fatalf("kept after it went silent: %+v", x)
	}
}

// Past the month's limit a free server goes even if players still wait.
func TestExtraMonthLimitStops(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.s.rules.Extra.MonthDollars = 0.05
	f.s.rules.Unranked.BotsAfterSeconds = 1 << 40 // these two never get a match
	f.queueUnranked(0, 1)
	f.pass(time.Minute, nil)
	ip := f.only().IP
	f.pass(3*time.Hour, func() { f.fromAny(ip) })
	x := f.only()
	spent, _ := f.s.extraSpent(f.time.Unix())
	if x.State != extraGone || x.Note != "month_limit" || x.hours(0, 0) != 2 || spent > 0.05 || f.v.posts != 1 {
		t.Fatalf("%+v spent %f, %d orders", x, spent, f.v.posts)
	}
}

// A server whose tag got lost at Vultr is still tracked and deleted.
func TestExtraWithoutTag(t *testing.T) {
	f := extraSetup(t, 2, 1)
	f.v.noTag = true
	f.queueUnranked(0, 1)
	f.pass(10*time.Minute, nil)
	if x := f.only(); x.State != extraStarting {
		t.Fatalf("lost track of it: %+v", x)
	}
	f.pass(6*time.Minute, nil)
	if x := f.only(); x.State != extraGone || x.Note != "never_ready" || len(f.v.list) != 1 {
		t.Fatalf("still rented: %+v", x)
	}
}

func TestExtraAdminSignIn(t *testing.T) {
	f := setup(t, true)
	w := f.request("GET", "/admin/servers", "", nil)
	expect(t, w, http.StatusFound)
	if got := w.Header().Get("Location"); got != "/auth/discord/start?mode=web" {
		t.Fatal("sign-in redirect", got)
	}
}
