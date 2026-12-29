package main

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

func cupFixture(t *testing.T) *fixture {
	f := setup(t, true)
	deadline := f.time.Unix() + 86400
	f.s.cup.cfg = cupConfig{Name: "Test Cup", Slug: "test-cup", Cap: 3, Open: true, CheckinMinutes: 60, Origins: []string{"https://relaymoba.com"}, Blocklist: []string{"badword"}, deadline: deadline, firstMatch: deadline + 7*86400}
	return f
}
func cupTeamBody(n, size int) map[string]any {
	players := []map[string]string{}
	for i := 0; i < size; i++ {
		players = append(players, map[string]string{"ign": fmt.Sprintf("Player %d-%d", n, i), "discord": fmt.Sprintf("p%d_%d", n, i)})
	}
	return map[string]any{"name": fmt.Sprintf("Team %d", n), "tricode": fmt.Sprintf("T%dX", n), "color": "4fc3f7", "players": players}
}
func (f *fixture) register(n int) map[string]any {
	f.t.Helper()
	r := httptest.NewRequest("POST", "/cup/v1/teams", strings.NewReader(mustJSON(cupTeamBody(n, 5))))
	r.Header.Set("Content-Type", "application/json")
	f.ip++
	r.RemoteAddr = fmt.Sprintf("198.51.100.%d:1", f.ip)
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	if w.Code != 200 {
		f.t.Fatalf("register %d: %d %s", n, w.Code, w.Body.String())
	}
	var out map[string]any
	_ = json.Unmarshal(w.Body.Bytes(), &out)
	return out
}
func mustJSON(v any) string { b, _ := json.Marshal(v); return string(b) }
func (f *fixture) cupJSON(method, path, token string, data any) (int, map[string]any) {
	f.t.Helper()
	var body *strings.Reader
	if data != nil {
		body = strings.NewReader(mustJSON(data))
	} else {
		body = strings.NewReader("")
	}
	r := httptest.NewRequest(method, path, body)
	if data != nil {
		r.Header.Set("Content-Type", "application/json")
	}
	if token != "" {
		r.Header.Set("Authorization", "Bearer "+token)
	}
	f.ip++
	r.RemoteAddr = fmt.Sprintf("198.51.100.%d:1", f.ip)
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	var out map[string]any
	_ = json.Unmarshal(w.Body.Bytes(), &out)
	return w.Code, out
}

func TestCupBerthsWaitlistAndWithdraw(t *testing.T) {
	f := cupFixture(t)
	first := f.register(1)
	if first["status"] != "berth" || first["position"] != 1.0 || first["token"] == "" {
		t.Fatalf("first team: %v", first)
	}
	for n := 2; n <= 4; n++ {
		f.register(n)
	}
	code, ev := f.cupJSON("GET", "/cup/v1/event", "", nil)
	if code != 200 || ev["berths_taken"] != 3.0 || ev["waitlist"] != 1.0 || ev["phase"] != "open" {
		t.Fatalf("overview: %v", ev)
	}
	_, list := f.cupJSON("GET", "/cup/v1/teams", "", nil)
	if strings.Contains(mustJSON(list), "p1_0") {
		t.Fatal("public listing leaks Discord names")
	}
	id, token := first["id"].(string), first["token"].(string)
	if code, _ := f.cupJSON("GET", "/cup/v1/teams/"+id, "wrong", nil); code != 403 {
		t.Fatal("edit link check")
	}
	code, mine := f.cupJSON("GET", "/cup/v1/teams/"+id, token, nil)
	if code != 200 || !strings.Contains(mustJSON(mine), "p1_0") {
		t.Fatal("captain view")
	}
	edit := cupTeamBody(1, 6)
	edit["name"] = "Team One"
	if code, body := f.cupJSON("PUT", "/cup/v1/teams/"+id, token, edit); code != 200 || body["name"] != "Team One" || body["position"] != 1.0 {
		t.Fatalf("edit keeps place: %d %v", code, body)
	}
	if code, _ := f.cupJSON("DELETE", "/cup/v1/teams/"+id, token, nil); code != 200 {
		t.Fatal("withdraw")
	}
	_, list = f.cupJSON("GET", "/cup/v1/teams", "", nil)
	teams := list["teams"].([]any)
	last := teams[len(teams)-1].(map[string]any)
	if len(teams) != 3 || last["name"] != "Team 4" || last["status"] != "berth" {
		t.Fatalf("waitlist did not move up: %v", teams)
	}
}

func TestCupValidationAndPhases(t *testing.T) {
	f := cupFixture(t)
	f.register(1)
	bad := func(mut func(map[string]any), field string) {
		t.Helper()
		b := cupTeamBody(2, 5)
		mut(b)
		code, out := f.cupJSON("POST", "/cup/v1/teams", "", b)
		if code < 400 || out["field"] != field {
			t.Fatalf("expected refusal on %s, got %d %v", field, code, out)
		}
	}
	bad(func(b map[string]any) { b["name"] = "x" }, "name")
	bad(func(b map[string]any) { b["name"] = "Team 1" }, "name")
	bad(func(b map[string]any) { b["name"] = "Blue" }, "name")
	bad(func(b map[string]any) { b["name"] = "Bad Word Squad" }, "name")
	bad(func(b map[string]any) { b["tricode"] = "TOOLONG" }, "tricode")
	bad(func(b map[string]any) { b["tricode"] = "T1X" }, "tricode")
	bad(func(b map[string]any) { b["color"] = "blue" }, "color")
	bad(func(b map[string]any) { b["players"] = b["players"].([]map[string]string)[:4] }, "players")
	bad(func(b map[string]any) { b["players"].([]map[string]string)[1]["discord"] = "P1_0" }, "players.1.discord")
	bad(func(b map[string]any) { b["players"].([]map[string]string)[2]["ign"] = "Player 1-0" }, "players.2.ign")
	bad(func(b map[string]any) { b["players"].([]map[string]string)[0]["ign"] = "a" }, "players.0.ign")

	f.s.cup.cfg.Open = false
	if code, out := f.cupJSON("POST", "/cup/v1/teams", "", cupTeamBody(2, 5)); code != 409 || out["error"] != "Signups Are Not Open Yet" {
		t.Fatal("closed signups accepted a team")
	}
	f.s.cup.cfg.Open = true
	team := f.register(3)
	f.time = time.Unix(f.s.cup.cfg.deadline+1, 0)
	if code, out := f.cupJSON("PUT", "/cup/v1/teams/"+team["id"].(string), team["token"].(string), cupTeamBody(3, 5)); code != 409 || out["error"] != "Rosters Are Locked" {
		t.Fatal("edit after roster lock")
	}
	if code, _ := f.cupJSON("POST", "/cup/v1/teams/"+team["id"].(string)+"/checkin", team["token"].(string), nil); code != 409 {
		t.Fatal("check-in before the window")
	}
	f.time = time.Unix(f.s.cup.cfg.firstMatch-1800, 0)
	if code, out := f.cupJSON("POST", "/cup/v1/teams/"+team["id"].(string)+"/checkin", team["token"].(string), nil); code != 200 || out["checked_in"] != true {
		t.Fatal("check-in")
	}
}

func TestCupCORSAndLogo(t *testing.T) {
	f := cupFixture(t)
	r := httptest.NewRequest("OPTIONS", "/cup/v1/teams", nil)
	r.Header.Set("Origin", "https://relaymoba.com")
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	if w.Code != 204 || w.Header().Get("Access-Control-Allow-Origin") != "https://relaymoba.com" {
		t.Fatal("preflight for the site")
	}
	r = httptest.NewRequest("GET", "/cup/v1/event", nil)
	r.Header.Set("Origin", "https://evil.invalid")
	w = httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	if w.Header().Get("Access-Control-Allow-Origin") != "" {
		t.Fatal("CORS for another site")
	}
	team := f.register(1)
	id, token := team["id"].(string), team["token"].(string)
	put := func(data []byte, ct string) int {
		r := httptest.NewRequest("PUT", "/cup/v1/teams/"+id+"/logo", strings.NewReader(string(data)))
		r.Header.Set("Content-Type", ct)
		r.Header.Set("Authorization", "Bearer "+token)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w.Code
	}
	png := func(w, h int) []byte {
		b := []byte("\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")
		b = append(b, byte(w>>24), byte(w>>16), byte(w>>8), byte(w), byte(h>>24), byte(h>>16), byte(h>>8), byte(h))
		return append(b, []byte("\x08\x06\x00\x00\x00xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx")...)
	}
	if put(png(512, 400), "image/png") != 400 || put(png(128, 128), "image/png") != 400 || put(png(512, 512), "image/gif") != 415 {
		t.Fatal("logo checks")
	}
	if put(png(512, 512), "image/png") != 200 {
		t.Fatal("logo upload")
	}
	_, list := f.cupJSON("GET", "/cup/v1/teams", "", nil)
	logo := list["teams"].([]any)[0].(map[string]any)["logo"].(string)
	w = f.request("GET", "/cup"+logo, "", nil)
	if w.Code != 200 || w.Header().Get("Content-Type") != "image/png" {
		t.Fatalf("logo download: %d", w.Code)
	}
}

func TestCupNoticesReachThePrivateChannel(t *testing.T) {
	f := cupFixture(t)
	var sent []string
	post := func(_, text string) error { sent = append(sent, text); return nil }
	f.s.cupNotices(post) // no webhook: nothing happens
	f.s.signupWebhook = "https://discord.com/api/webhooks/1/x"
	f.s.cupNotices(post) // first pass only sets the start point
	first := f.register(1)
	for n := 2; n <= 4; n++ {
		f.register(n)
	}
	f.s.cupNotices(post)
	if len(sent) != 4 || !strings.Contains(sent[0], "New signup: Team 1 [T1X]** (berth 1 of 3)") || !strings.Contains(sent[0], "Player 1-0 (p1_0)") || !strings.Contains(sent[3], "waitlist #1") || !strings.Contains(sent[3], "3/3 berths filled, 1 on the waitlist") {
		t.Fatalf("signup notices: %q", sent)
	}
	f.cupJSON("DELETE", "/cup/v1/teams/"+first["id"].(string), first["token"].(string), nil)
	f.s.cupNotices(func(_, _ string) error { return fmt.Errorf("discord down") })
	f.s.cupNotices(post)
	if len(sent) != 6 || !strings.Contains(sent[4], "Withdrew: Team 1") || !strings.Contains(sent[5], "Moved off the waitlist: Team 4") {
		t.Fatalf("notices after an outage: %q", sent[4:])
	}
	f.s.cupNotices(post)
	if len(sent) != 6 {
		t.Fatal("a notice was sent twice")
	}
}

func adminCookie(t *testing.T, f *fixture) *http.Cookie {
	t.Helper()
	w := f.request("GET", "/auth/discord/start?mode=web", "", nil)
	u, _ := url.Parse(w.Header().Get("Location"))
	r := httptest.NewRequest("GET", "/auth/discord/callback?code="+randomToken(16)+"&state="+u.Query().Get("state"), nil)
	r.AddCookie(w.Result().Cookies()[0])
	w = httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	for _, c := range w.Result().Cookies() {
		if c.Name == "ra_session" {
			return c
		}
	}
	t.Fatal("no admin session")
	return nil
}

func TestCupAdmin(t *testing.T) {
	f := cupFixture(t)
	f.s.cup.cfg.Open = false
	f.s.cup.cfg.deadline = f.time.Unix() + 600 // lock within the admin's one-day session
	if w := f.request("GET", "/admin/cup/api/teams", "", nil); w.Code != 401 {
		t.Fatal("signup list without sign-in")
	}
	session := adminCookie(t, f)
	call := func(method, path string, form url.Values) *httptest.ResponseRecorder {
		r := httptest.NewRequest(method, path, strings.NewReader(form.Encode()))
		r.AddCookie(session)
		if method == "POST" {
			r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
			r.Header.Set("Origin", f.s.cfg.publicURL)
		}
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w
	}
	if w := call("GET", "/admin/cup", nil); w.Code != 200 || !strings.Contains(w.Body.String(), "Tournament Signups") {
		t.Fatal("admin page")
	}
	expect(t, call("POST", "/admin/cup/api/open", nil), 200)
	a, b := f.register(1), f.register(2)
	f.register(3)
	f.register(4)
	w := call("GET", "/admin/cup/api/teams", nil)
	if w.Code != 200 || !strings.Contains(w.Body.String(), "p1_0") {
		t.Fatal("admin list shows Discord names")
	}
	expect(t, call("POST", "/admin/cup/api/remove", url.Values{"id": {b["id"].(string)}}), 200)
	expect(t, call("POST", "/admin/cup/api/checkin", url.Values{"id": {a["id"].(string)}}), 200)
	expect(t, call("POST", "/admin/cup/api/finalize", nil), 409) // signups still open
	f.time = time.Unix(f.s.cup.cfg.deadline+1, 0)
	w = call("POST", "/admin/cup/api/finalize", nil)
	if w.Code != 200 {
		t.Fatalf("finalize: %d %s", w.Code, w.Body.String())
	}
	var export struct {
		Final bool `json:"final"`
		Teams []struct {
			Name string `json:"name"`
			Draw int    `json:"stage1_draw"`
		} `json:"teams"`
	}
	_ = json.Unmarshal(w.Body.Bytes(), &export)
	if !export.Final || len(export.Teams) != 1 || export.Teams[0].Name != "Team 1" || export.Teams[0].Draw != 1 {
		t.Fatalf("final field is the checked-in teams: %+v", export)
	}
	r := httptest.NewRequest("POST", "/admin/cup/api/close", nil)
	r.AddCookie(session)
	r.Header.Set("Origin", "https://elsewhere.invalid")
	w = httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	expect(t, w, 403)
}

func TestCupRejectsEmptyField(t *testing.T) {
	f := cupFixture(t)
	f.register(1)
	f.time = f.time.Add(48 * time.Hour)
	if _, err := f.s.finalize(); err == nil || f.s.cupFinal() {
		t.Fatal("finalized without a check-in")
	}
}

type checkedBody struct {
	*strings.Reader
	check func()
}

func (b checkedBody) Read(p []byte) (int, error) { b.check(); return b.Reader.Read(p) }
func TestCupReadsOutsideLock(t *testing.T) {
	f := cupFixture(t)
	for _, tc := range []struct{ method, path, ct string }{
		{"POST", "/cup/v1/teams", "application/json"},
		{"PUT", "/cup/v1/teams/T12345678", "application/json"},
		{"PUT", "/cup/v1/teams/T12345678/logo", "image/png"},
	} {
		read := false
		body := checkedBody{strings.NewReader("{}"), func() {
			read = true
			if !f.s.cup.mu.TryLock() {
				t.Error("reading under lock", tc.path)
			} else {
				f.s.cup.mu.Unlock()
			}
		}}
		r := httptest.NewRequest(tc.method, tc.path, body)
		r.ContentLength = 2
		r.Header.Set("Content-Type", tc.ct)
		f.h.ServeHTTP(httptest.NewRecorder(), r)
		if !read {
			t.Error("body never read", tc.path)
		}
	}
}

func TestCupSignupOrder(t *testing.T) {
	f := cupFixture(t)
	f.register(1)
	f.register(2)
	if _, e := f.s.db.Exec("UPDATE cup_teams SET final_slot=seq,draw=3-seq; INSERT INTO cup_meta VALUES('final','1')"); e != nil {
		t.Fatal(e)
	}
	v, e := f.s.export()
	if e != nil {
		t.Fatal(e)
	}
	teams := v.(map[string]any)["teams"].([]map[string]any)
	if len(teams) != 2 || teams[0]["name"] != "Team 2" || teams[0]["signup_order"] != 2 || teams[1]["signup_order"] != 1 {
		t.Fatal(teams)
	}
}
