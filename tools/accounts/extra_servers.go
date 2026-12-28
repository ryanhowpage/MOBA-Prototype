package main

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"html/template"
	"io"
	"log"
	"math"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
)

// Extra match servers for the unranked queue. When players wait and no server
// of their channel is free, this service rents one at Vultr by the hour. The
// new server sets itself up (deploy/server/cloud-init-extra.sh), asks for
// matches like the always-on ones and is deleted once nobody needs it. Vultr
// bills whole hours, so a server stays until its paid hour is nearly over.
//
// Nothing is rented without the Actions secret VULTR_API_KEY and a limit above
// zero in "max" (ranked.json, extra_servers). The one exception is the test
// button on /admin/servers, which also needs the key.
//
// Lock order: extra.mu, then ranked.mu, then the database.

const extraSchema = `CREATE TABLE IF NOT EXISTS extra_servers(label TEXT PRIMARY KEY,channel TEXT NOT NULL,instance TEXT NOT NULL DEFAULT '',ip TEXT NOT NULL DEFAULT '',state TEXT NOT NULL,note TEXT NOT NULL DEFAULT '',created_at INTEGER NOT NULL,ready_at INTEGER NOT NULL DEFAULT 0,ended_at INTEGER NOT NULL DEFAULT 0,price REAL NOT NULL);
CREATE INDEX IF NOT EXISTS extra_server_state ON extra_servers(state);`

// A rented server goes through these states. "gone" rows stay for the costs.
const (
	extraStarting = "starting" // ordered, hasn't asked for a match yet
	extraReady    = "ready"
	extraRemoving = "removing" // gets no more matches, being deleted
	extraGone     = "gone"
)

// Everything this service rents carries the tag and a label that starts with
// it. It only deletes a server whose label is on its list, or one that has
// both.
const extraTag = "relay-extra"

const extraOS = "Ubuntu 24.04 LTS x64"

type extraRules struct {
	Max            map[string]int // servers at once, by channel
	Plan, Region   string
	DollarsPerHour float64 `json:"dollars_per_hour"`
	MonthDollars   float64 `json:"month_dollars"` // no new server past this
	WaitSeconds    int64   `json:"wait_seconds"`  // how long the queue must need one
	BootMinutes    int64   `json:"boot_minutes"`  // deleted if it isn't up by then
	LostMinutes    int64   `json:"lost_minutes"`  // deleted when silent for this long
	RetryMinutes   int64   `json:"retry_minutes"` // pause after one that failed
	RemoveAtMinute int64   `json:"remove_at_minute"`
}

func (r *extraRules) check() error {
	if r.Plan == "" || r.Region == "" || r.DollarsPerHour <= 0 || r.MonthDollars < 0 || r.WaitSeconds < 0 || r.BootMinutes < 1 || r.LostMinutes < 1 || r.RetryMinutes < 1 || r.RemoveAtMinute < 1 || r.RemoveAtMinute > 58 {
		return errors.New("invalid extra server numbers")
	}
	for channel, n := range r.Max {
		if !settingsChannels[channel] || n < 0 || n > 5 {
			return fmt.Errorf("invalid extra servers for %q", channel)
		}
	}
	return nil
}

type extraServers struct {
	mu      sync.Mutex
	api     string
	client  *http.Client
	since   map[string]int64 // when a channel started to need a server
	alive   map[string]int64 // when a server was last free or in a match, by label
	sweep   int64            // next comparison with Vultr's own list
	started int64
	warned  int64

	heardMu sync.Mutex // taken last, holds nothing else
	heard   map[string]int64
}

type extraServer struct {
	Label, Channel, Instance, IP, State, Note string
	Created, Ready, Ended                     int64
	Price                                     float64
}

func (s *service) openExtra() error {
	now := s.now().Unix()
	s.extra = &extraServers{api: "https://api.vultr.com", client: &http.Client{Timeout: 30 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}, since: map[string]int64{}, alive: map[string]int64{}, heard: map[string]int64{}, started: now}
	_, e := s.db.Exec(extraSchema)
	return e
}

// ------------------------------------------------------------ who may report

// gameServer says whether an address belongs to one of our game servers: the
// always-on ones from the settings, or a rented one until it is deleted.
func (s *service) gameServer(ip string) bool {
	if s.cfg.servers[ip] {
		return true
	}
	channel, _ := s.extraAt(ip)
	return channel != ""
}

// matchServer is gameServer for calls about a match. They show that a rented
// server is still playing one, even one this service has given up on.
func (s *service) matchServer(ip string) bool {
	if s.cfg.servers[ip] {
		return true
	}
	if !s.gameServer(ip) {
		return false
	}
	s.extra.heardMu.Lock()
	defer s.extra.heardMu.Unlock()
	s.extra.heard[ip] = s.now().Unix()
	return true
}

func (s *service) heardAt(ip string) int64 {
	s.extra.heardMu.Lock()
	defer s.extra.heardMu.Unlock()
	return s.extra.heard[ip]
}

// extraAt finds the rented server with this address, "" if there is none.
func (s *service) extraAt(ip string) (channel, state string) {
	if ip == "" {
		return
	}
	if e := s.db.QueryRow("SELECT channel,state FROM extra_servers WHERE ip=? AND state<>'gone' ORDER BY created_at DESC LIMIT 1", ip).Scan(&channel, &state); e != nil && !errors.Is(e, sql.ErrNoRows) {
		log.Print("extra servers could not be read")
	}
	return
}

// extraStartingOn says whether a new server for this channel is on its way.
func (s *service) extraStartingOn(channel string) bool {
	n, e := count(s.db, "SELECT COUNT(*) FROM extra_servers WHERE channel=? AND state='starting'", channel)
	return e == nil && n > 0
}

// ------------------------------------------------------------ Vultr

type vultrInstance struct {
	ID    string   `json:"id"`
	IP    string   `json:"main_ip"`
	Label string   `json:"label"`
	Tags  []string `json:"tags"`
}

func (v vultrInstance) labeled() bool { return strings.HasPrefix(v.Label, extraTag+"-") }
func (v vultrInstance) tagged() bool  { return slices.Contains(v.Tags, extraTag) }

// vultrError is an answer that says no. Any other error leaves open whether
// the call did something.
type vultrError struct {
	status int
	text   string
}

func (e vultrError) Error() string { return fmt.Sprintf("Vultr answered %d: %s", e.status, e.text) }

func isStatus(e error, status int) bool {
	var v vultrError
	return errors.As(e, &v) && v.status == status
}

func (s *service) vultrKey() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.vultrAPIKey
}

func (s *service) vultr(ctx context.Context, method, path string, in, out any) error {
	var payload io.Reader
	if in != nil {
		b, e := json.Marshal(in)
		if e != nil {
			return e
		}
		payload = bytes.NewReader(b)
	}
	r, e := http.NewRequestWithContext(ctx, method, s.extra.api+path, payload)
	if e != nil {
		return e
	}
	r.Header.Set("Authorization", "Bearer "+s.vultrKey())
	r.Header.Set("Content-Type", "application/json")
	res, e := s.extra.client.Do(r)
	if e != nil {
		return e
	}
	defer res.Body.Close()
	b, e := io.ReadAll(io.LimitReader(res.Body, 4<<20))
	if e != nil {
		return e
	}
	if res.StatusCode >= 500 {
		return fmt.Errorf("Vultr is unavailable (%d)", res.StatusCode)
	}
	if res.StatusCode < 200 || res.StatusCode > 299 {
		var v struct{ Error string }
		_ = json.Unmarshal(b, &v)
		return vultrError{res.StatusCode, clip(v.Error, 200)}
	}
	if out == nil {
		return nil
	}
	return json.Unmarshal(b, out)
}

// vultrOurs lists the servers with one of our labels. It reads the whole
// account, so a server whose tag got lost is still found.
func (s *service) vultrOurs(ctx context.Context) (map[string]vultrInstance, error) {
	out, cursor := map[string]vultrInstance{}, ""
	for range 20 {
		var page struct {
			Instances []vultrInstance `json:"instances"`
			Meta      struct{ Links struct{ Next string } }
		}
		if e := s.vultr(ctx, "GET", "/v2/instances?"+url.Values{"per_page": {"100"}, "cursor": {cursor}}.Encode(), nil, &page); e != nil {
			return nil, e
		}
		if page.Instances == nil {
			return nil, errors.New("Vultr sent no server list")
		}
		for _, v := range page.Instances {
			if v.labeled() {
				out[v.Label] = v
			}
		}
		if cursor = page.Meta.Links.Next; cursor == "" {
			return out, nil
		}
	}
	return nil, errors.New("too many servers at Vultr")
}

func (s *service) vultrOS(ctx context.Context) (int, error) {
	var page struct {
		OS []struct {
			ID   int
			Name string
		}
	}
	if e := s.vultr(ctx, "GET", "/v2/os?per_page=500", nil, &page); e != nil {
		return 0, e
	}
	for _, os := range page.OS {
		if os.Name == extraOS {
			return os.ID, nil
		}
	}
	return 0, errors.New("Vultr doesn't offer " + extraOS)
}

// vultrDelete deletes one of our servers. It looks first, so a wrong id can
// never take LIVE, DEV or anything else down.
func (s *service) vultrDelete(ctx context.Context, id, label string) error {
	var got struct {
		Instance vultrInstance `json:"instance"`
	}
	e := s.vultr(ctx, "GET", "/v2/instances/"+url.PathEscape(id), nil, &got)
	if isStatus(e, 404) {
		return nil
	}
	if e != nil {
		return e
	}
	if got.Instance.ID != id || got.Instance.Label != label || !got.Instance.labeled() {
		return fmt.Errorf("server %s isn't the rented server %s, so it was left alone", id, label)
	}
	if e = s.vultr(ctx, "DELETE", "/v2/instances/"+url.PathEscape(id), nil, nil); isStatus(e, 404) {
		return nil
	}
	return e
}

// ------------------------------------------------------------ rows and costs

func (s *service) extraRows(where string, args ...any) (out []*extraServer, e error) {
	e = rowsOf(s.db, func(r *sql.Rows) error {
		x := &extraServer{}
		e := r.Scan(&x.Label, &x.Channel, &x.Instance, &x.IP, &x.State, &x.Note, &x.Created, &x.Ready, &x.Ended, &x.Price)
		out = append(out, x)
		return e
	}, "SELECT label,channel,instance,ip,state,note,created_at,ready_at,ended_at,price FROM extra_servers WHERE "+where, args...)
	return
}

func (s *service) saveExtra(x *extraServer) error {
	_, e := s.db.Exec("UPDATE extra_servers SET instance=?,ip=?,state=?,note=?,ready_at=?,ended_at=? WHERE label=?", x.Instance, x.IP, x.State, x.Note, x.Ready, x.Ended, x.Label)
	return e
}

// hours counts what Vultr bills between from and now: every hour begun.
func (x *extraServer) hours(from, now int64) float64 {
	if x.State == extraGone {
		if x.Instance == "" {
			return 0 // it never existed
		}
		now = x.Ended
	}
	return math.Max(1, math.Ceil(float64(now-max(from, x.Created))/3600))
}

// extraSpent adds up this month's servers, in dollars.
func (s *service) extraSpent(now int64) (dollars float64, e error) {
	t := time.Unix(now, 0).UTC()
	month := time.Date(t.Year(), t.Month(), 1, 0, 0, 0, 0, time.UTC).Unix()
	rows, e := s.extraRows("state<>'gone' OR ended_at>?", month)
	for _, x := range rows {
		dollars += x.hours(month, now) * x.Price
	}
	return
}

// ------------------------------------------------------------ renting

// extraUserData is the new server's first-boot script. The setup files come
// from the private storage once that is in use, like for every other server.
func (s *service) extraUserData(channel string) string {
	s.mu.RLock()
	files := s.serverFiles
	s.mu.RUnlock()
	instance, ref, branch := "main", "main", "main"
	if channel == "dev" {
		instance, ref, branch = "beta", "dev", "beta/nebula-touched"
	}
	setup := "https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/" + branch + "/deploy/server" // public repository only
	if files != "" {
		setup = files + "/setup/" + ref
	}
	return "#!/bin/bash\nexport MOBA_INSTANCE=" + instance + " MOBA_SETUP=" + setup + " MOBA_FILES=" + files + "\ncurl -fsSL --retry 5 \"$MOBA_SETUP/cloud-init-extra.sh\" | bash\n"
}

var filesAddress = regexp.MustCompile(`^https://[A-Za-z0-9./_-]+[A-Za-z0-9]$`)

// rentExtra orders one server. extra.mu is held.
func (s *service) rentExtra(ctx context.Context, channel string) error {
	rules, now := s.rules.Extra, s.now().Unix()
	os, e := s.vultrOS(ctx)
	if e != nil {
		return e
	}
	x := &extraServer{Label: extraTag + "-" + channel + "-" + newUUID()[:8], Channel: channel, State: extraStarting, Created: now, Price: rules.DollarsPerHour}
	// The row comes first: a server whose order got lost on the way is found
	// by its label.
	if _, e = s.db.Exec("INSERT INTO extra_servers(label,channel,state,created_at,price) VALUES(?,?,?,?,?)", x.Label, x.Channel, x.State, x.Created, x.Price); e != nil {
		return e
	}
	var got struct {
		Instance vultrInstance `json:"instance"`
	}
	e = s.vultr(ctx, "POST", "/v2/instances", map[string]any{
		"region": rules.Region, "plan": rules.Plan, "os_id": os, "label": x.Label, "hostname": x.Label, "tags": []string{extraTag},
		"user_data":   base64.StdEncoding.EncodeToString([]byte(s.extraUserData(channel))),
		"enable_ipv6": false, "backups": "disabled", "ddos_protection": false, "activation_email": false,
	}, &got)
	var refused vultrError
	if errors.As(e, &refused) {
		x.State, x.Note, x.Ended = extraGone, "refused", now
		return errors.Join(e, s.saveExtra(x))
	}
	if e == nil && got.Instance.ID == "" {
		e = errors.New("Vultr sent no server id")
	}
	if e != nil {
		s.extra.sweep = now + 30
		return e
	}
	x.Instance = got.Instance.ID
	log.Printf("extra server %s: ordered", x.Label)
	return s.saveExtra(x)
}

// extraAllowed says why no server may be rented now, "" if one may.
func (s *service) extraAllowed(channel string, limit int, now int64) (why string, e error) {
	open, e := count(s.db, "SELECT COUNT(*) FROM extra_servers WHERE channel=? AND state<>'gone'", channel)
	if e != nil {
		return "", e
	}
	if open >= limit {
		return "The limit of extra servers is reached.", nil
	}
	failed, e := count(s.db, "SELECT COUNT(*) FROM extra_servers WHERE channel=? AND note IN('refused','never_ready','lost') AND ended_at>?", channel, now-s.rules.Extra.RetryMinutes*60)
	if e != nil {
		return "", e
	}
	if failed > 0 {
		return "The last one failed a few minutes ago.", nil
	}
	spent, e := s.extraSpent(now)
	if e != nil {
		return "", e
	}
	if spent+s.rules.Extra.DollarsPerHour > s.rules.Extra.MonthDollars {
		return "This month's limit in dollars is reached.", nil
	}
	return "", nil
}

// extraNeed counts the servers the waiting players would fill, and those that
// could take them now.
func (s *service) extraNeed(channel string, now int64) (need, free int) {
	q := s.ranked
	if why, _, _ := s.queueOpen(channel, modeUnranked); why != "" {
		return
	}
	players := 0 // every player has their own key
	for _, entry := range q.waiting {
		if entry.channel == channel && entry.mode == modeUnranked && entry.offer == nil {
			players++
		}
	}
	if players >= s.rules.Unranked.MinPlayers {
		seats := 2 * s.rules.Channels[channel].TeamSize
		need = (players + seats - 1) / seats
	}
	version, offering := q.protocol(channel, now), q.offering(channel)
	for _, server := range q.servers {
		if server.channel == channel && server.protocol == version && server.idle && server.match == "" && now-server.seen <= serverGoneSeconds && !(server.held && offering) {
			free++
		}
	}
	return
}

// extraWanted says whether a channel has needed another server for long
// enough. extra.mu is held.
func (s *service) extraWanted(channel string, now int64) (bool, error) {
	starting, e := count(s.db, "SELECT COUNT(*) FROM extra_servers WHERE channel=? AND state='starting'", channel)
	if e != nil {
		return false, e
	}
	s.ranked.mu.Lock()
	need, free := s.extraNeed(channel, now)
	s.ranked.mu.Unlock()
	if need <= free+starting {
		delete(s.extra.since, channel)
		return false, nil
	}
	if s.extra.since[channel] == 0 {
		s.extra.since[channel] = now
	}
	return now-s.extra.since[channel] >= s.rules.Extra.WaitSeconds, nil
}

// ------------------------------------------------------------ running

// extraTick looks after the rented servers and orders one when needed.
func (s *service) extraTick(ctx context.Context) error {
	x, now := s.extra, s.now().Unix()
	x.mu.Lock()
	defer x.mu.Unlock()
	if s.vultrKey() == "" {
		if n, e := count(s.db, "SELECT COUNT(*) FROM extra_servers WHERE state<>'gone'"); e != nil || n == 0 {
			return e
		}
		if now-x.warned >= 3600 {
			x.warned = now
			log.Print("extra servers are still rented, but the Vultr key is gone: delete them at Vultr")
		}
		return nil
	}
	rows, e := s.extraRows("state<>'gone' ORDER BY created_at")
	if e != nil {
		return e
	}
	var failed error
	for _, row := range rows {
		failed = errors.Join(failed, s.extraStep(ctx, row, now))
	}
	if now >= x.sweep {
		x.sweep = now + 300
		failed = errors.Join(failed, s.extraSweep(ctx, now))
	}
	for channel, limit := range s.rules.Extra.Max {
		if limit == 0 {
			continue
		}
		wanted, e := s.extraWanted(channel, now)
		if e != nil || !wanted {
			failed = errors.Join(failed, e)
			continue
		}
		why, e := s.extraAllowed(channel, limit, now)
		if e != nil || why != "" {
			failed = errors.Join(failed, e)
			continue
		}
		delete(x.since, channel)
		failed = errors.Join(failed, s.rentExtra(ctx, channel))
	}
	return failed
}

// extraStep moves one rented server along. extra.mu is held.
func (s *service) extraStep(ctx context.Context, x *extraServer, now int64) error {
	switch x.State {
	case extraStarting:
		if x.Instance == "" {
			return nil // extraSweep finds out whether it exists
		}
		if x.IP == "" {
			var got struct {
				Instance vultrInstance `json:"instance"`
			}
			if e := s.vultr(ctx, "GET", "/v2/instances/"+url.PathEscape(x.Instance), nil, &got); e != nil && !isStatus(e, 404) {
				return e
			}
			if ip, e := netip.ParseAddr(got.Instance.IP); e == nil && ip.Is4() && !ip.IsUnspecified() {
				x.IP = ip.String()
				if e = s.saveExtra(x); e != nil {
					return e
				}
			}
		}
		if s.extraUp(x) {
			x.State, x.Ready = extraReady, now
			log.Printf("extra server %s: ready after %d s", x.Label, now-x.Created)
			return s.saveExtra(x)
		}
		if now-x.Created < s.rules.Extra.BootMinutes*60 {
			return nil
		}
		if e := s.dropExtra(x, "never_ready"); e != nil {
			return e
		}
	case extraReady:
		why, e := s.extraDone(x, now)
		if e != nil || why == "" {
			return e
		}
	}
	if x.State != extraRemoving {
		return nil
	}
	if e := s.vultrDelete(ctx, x.Instance, x.Label); e != nil {
		return e
	}
	x.State, x.Ended = extraGone, now
	delete(s.extra.alive, x.Label)
	s.extra.heardMu.Lock()
	delete(s.extra.heard, x.IP)
	s.extra.heardMu.Unlock()
	log.Printf("extra server %s: deleted (%s), %.0f hours", x.Label, x.Note, x.hours(0, now))
	return s.saveExtra(x)
}

// serverAt finds what the server at this address last told the queue.
func (q *rankedQueue) serverAt(ip string) *queueServer {
	if ip != "" {
		for _, server := range q.servers {
			if host, _, _ := net.SplitHostPort(server.address); host == ip {
				return server
			}
		}
	}
	return nil
}

func (s *service) extraUp(x *extraServer) bool {
	s.ranked.mu.Lock()
	defer s.ranked.mu.Unlock()
	server := s.ranked.serverAt(x.IP)
	return server != nil && server.seen >= x.Created
}

// extraDone takes a server out of the queue when it isn't needed any more, and
// says why. Deciding and taking it out happen under one lock, so no match can
// be given to it in between.
func (s *service) extraDone(x *extraServer, now int64) (why string, e error) {
	q, rules := s.ranked, s.rules.Extra
	q.mu.Lock()
	defer q.mu.Unlock()
	server := q.serverAt(x.IP)
	matches, e := count(s.db, "SELECT COUNT(*) FROM ranked_matches WHERE state='live' AND address LIKE ?", x.IP+":%")
	if e != nil {
		return "", e
	}
	busy := matches > 0 || server != nil && (server.match != "" && now-server.seen <= 60 || server.held && q.offering(x.Channel))
	free := server != nil && server.idle && now-server.seen <= serverGoneSeconds
	if busy || free {
		s.extra.alive[x.Label] = now
	}
	switch {
	case busy:
	case free:
		if (now-x.Created)%3600 < rules.RemoveAtMinute*60 {
			break // this hour is paid
		}
		spent, e := s.extraSpent(now)
		if e != nil {
			return "", e
		}
		if need, _ := s.extraNeed(x.Channel, now); need == 0 {
			why = "not_needed"
		} else if spent+x.Price > rules.MonthDollars {
			why = "month_limit" // even if players wait
		}
	case now-max(s.extra.alive[x.Label], s.heardAt(x.IP), x.Ready, s.extra.started) >= rules.LostMinutes*60:
		why = "lost"
	}
	if why != "" {
		e = s.dropExtraLocked(x, why)
	}
	return why, e
}

func (s *service) dropExtra(x *extraServer, why string) error {
	s.ranked.mu.Lock()
	defer s.ranked.mu.Unlock()
	return s.dropExtraLocked(x, why)
}

// dropExtraLocked marks a server for deletion. It gets no more matches.
func (s *service) dropExtraLocked(x *extraServer, why string) error {
	x.State, x.Note = extraRemoving, why
	if e := s.saveExtra(x); e != nil {
		return e
	}
	if server := s.ranked.serverAt(x.IP); server != nil {
		delete(s.ranked.servers, server.address)
	}
	return nil
}

// extraSweep compares our list with Vultr's: it finds servers whose order got
// lost, deletes ours that nobody keeps track of and forgets those that are
// gone. extra.mu is held.
func (s *service) extraSweep(ctx context.Context, now int64) error {
	theirs, e := s.vultrOurs(ctx)
	if e != nil {
		return e
	}
	rows, e := s.extraRows("state<>'gone'")
	if e != nil {
		return e
	}
	var failed error
	for _, x := range rows {
		v, there := theirs[x.Label]
		delete(theirs, x.Label)
		switch {
		case there && x.Instance == "":
			x.Instance = v.ID
		case !there && now-x.Created > 180:
			x.Note, x.Ended = map[bool]string{true: "refused", false: "deleted_at_vultr"}[x.Instance == ""], now
			if e = s.dropExtra(x, x.Note); e != nil {
				failed = errors.Join(failed, e)
				continue
			}
			x.State = extraGone
		default:
			continue
		}
		failed = errors.Join(failed, s.saveExtra(x))
	}
	for label, v := range theirs {
		if !v.tagged() {
			log.Printf("extra server %s: not on our list and without our tag, so it was left alone: check it at Vultr", label)
			continue
		}
		log.Printf("extra server %s: not on our list, deleting it", label)
		failed = errors.Join(failed, s.vultrDelete(ctx, v.ID, label))
	}
	return failed
}

func (s *service) runExtra(ctx context.Context) {
	tick := time.NewTicker(5 * time.Second)
	defer tick.Stop()
	var last string
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			text := ""
			if e := s.extraTick(ctx); e != nil && ctx.Err() == nil {
				text = e.Error()
			}
			if text != "" && text != last { // once, not every five seconds
				log.Print("extra servers: ", text)
			}
			last = text
		}
	}
}

// ------------------------------------------------------------ admin page

var extraPage = template.Must(template.New("servers").Parse(`<!doctype html><html lang="en"><title>Extra Match Servers</title><main><h1>Extra Match Servers</h1><p><a href="/admin">Relay Accounts</a></p>
<p>{{if .Key}}The Vultr key is set.{{else}}There is no Vultr key, so nothing can be rented.{{end}} Automatic: DEV up to {{.Dev}}, LIVE up to {{.Main}} at once. Each costs ${{printf "%.3f" .Price}} an hour. Spent this month: ${{printf "%.2f" .Spent}} of at most ${{printf "%.2f" .Month}}.</p>
{{if .Key}}<form method="post" action="/admin/servers/test"><button>Rent One DEV Server For A Test (${{printf "%.3f" .Price}} An Hour)</button> It deletes itself when its paid hour is nearly over.</form>{{end}}
<table><tr><th>Server</th><th>State</th><th>Ordered (UTC)</th><th>Ready After</th><th>Hours Billed</th><th>Cost</th></tr>{{range .Rows}}<tr><td>{{.Label}}</td><td>{{.State}}{{if .Note}} ({{.Note}}){{end}}</td><td>{{.Ordered}}</td><td>{{.Boot}}</td><td>{{.Hours}}</td><td>{{.Cost}}</td></tr>{{else}}<tr><td>None yet</td></tr>{{end}}</table></main></html>`))

func (s *service) extraAdmin(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		var p problem
		if errors.As(e, &p) && p.status == http.StatusUnauthorized {
			http.Redirect(w, r, "/auth/discord/start?mode=web", http.StatusFound)
			return nil
		}
		return e
	}
	now, rules := s.now().Unix(), s.rules.Extra
	spent, e := s.extraSpent(now)
	if e != nil {
		return e
	}
	rows, e := s.extraRows("1 ORDER BY created_at DESC LIMIT 50")
	if e != nil {
		return e
	}
	type line struct{ Label, State, Note, Ordered, Boot, Hours, Cost string }
	lines := []line{}
	for _, x := range rows {
		boot, hours := "", x.hours(0, now)
		if x.Ready > 0 {
			boot = fmt.Sprintf("%d s", x.Ready-x.Created)
		}
		lines = append(lines, line{x.Label, x.State, x.Note, time.Unix(x.Created, 0).UTC().Format("2006-01-02 15:04"), boot, fmt.Sprintf("%.0f", hours), fmt.Sprintf("$%.3f", hours*x.Price)})
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	return extraPage.Execute(w, map[string]any{"Key": s.vultrKey() != "", "Dev": rules.Max["dev"], "Main": rules.Max["main"], "Price": rules.DollarsPerHour, "Month": rules.MonthDollars, "Spent": spent, "Rows": lines})
}

// extraTest rents one DEV server now, whatever "max" says.
func (s *service) extraTest(w http.ResponseWriter, r *http.Request) error {
	if r.Header.Get("Origin") != strings.TrimRight(s.cfg.publicURL, "/") {
		return fail(403, "forbidden", "Open the account administration page to continue.")
	}
	a, e := s.adminIdentity(r)
	if e != nil {
		return e
	}
	if s.vultrKey() == "" {
		return fail(409, "no_key", "There is no Vultr key.")
	}
	s.extra.mu.Lock()
	defer s.extra.mu.Unlock()
	why, e := s.extraAllowed("dev", 1, s.now().Unix())
	if e != nil {
		return e
	}
	if why != "" {
		return fail(409, "not_now", why)
	}
	if e = s.audit(a.ID, "extra-server-test", ""); e != nil {
		return e
	}
	// The order must go through even if the browser gives up.
	if e = s.rentExtra(context.WithoutCancel(r.Context()), "dev"); e != nil {
		log.Print("extra servers: ", e)
		var refused vultrError
		if errors.As(e, &refused) {
			return fail(502, "vultr", refused.Error())
		}
		return e
	}
	http.Redirect(w, r, "/admin/servers", http.StatusSeeOther)
	return nil
}
