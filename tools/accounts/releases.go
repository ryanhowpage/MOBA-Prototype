package main

import (
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strings"
)

// Which skins are out. An administrator sets it per channel at
// /admin/releases: off (players don't see the skin), soon ("Coming Later") or
// on, and can give a day when a skin goes on by itself. A skin nobody touched is on,
// except a paid one on LIVE, which waits for its release. Whoever owns a skin
// keeps and sees it whatever its state.

const (
	releaseOff  = "off"
	releaseSoon = "soon"
	releaseOn   = "on"
	// The most skins one request can change: more than there are.
	releaseMost = 5000
	// A day further away than this is a typo.
	releaseFar = 3 * 366 * 86400
)

const releasesSchema = `CREATE TABLE IF NOT EXISTS skin_releases(channel TEXT NOT NULL,item TEXT NOT NULL,state TEXT NOT NULL,at INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(channel,item));
`

//go:embed releases.json
var releasesJSON []byte

//go:embed releases_admin.html
var releasesAdminHTML []byte

type releaseDrop struct {
	Date  string   `json:"date"`
	Title string   `json:"title"`
	Skins []string `json:"skins"`
}

// releasePlan is only for the admin page: it puts nothing on sale.
type releasePlan struct {
	Drops []releaseDrop     `json:"drops"`
	Names map[string]string `json:"names"`
}

func loadReleasePlan(data []byte) (releasePlan, error) {
	var p releasePlan
	return p, json.Unmarshal(data, &p)
}

// release is what was set for a skin. At is when it goes on by itself, 0 for
// never; until then State counts.
type release struct {
	State string `json:"state"`
	At    int64  `json:"at"`
}

func (r release) now(now int64) string {
	if r.At > 0 && now >= r.At {
		return releaseOn
	}
	return r.State
}

func defaultRelease(k skin, channel string) release {
	if channel == "main" && k.Tier > 0 {
		return release{State: releaseOff}
	}
	return release{State: releaseOn}
}

// releasesOf has every skin's release on a channel. Season skins come from
// their season and are always on.
func (s *service) releasesOf(q queryAll, channel string) (map[string]release, error) {
	set := map[string]release{}
	e := rowsOf(q, func(r *sql.Rows) error {
		var id string
		var x release
		e := r.Scan(&id, &x.State, &x.At)
		set[id] = x
		return e
	}, "SELECT item,state,at FROM skin_releases WHERE channel=?", channel)
	if e != nil {
		return nil, e
	}
	out := map[string]release{}
	for _, k := range s.prog.Skins {
		x, ok := set[k.ID]
		if !ok || k.Season != "" {
			x = defaultRelease(k, channel)
		}
		out[k.ID] = x
	}
	return out, nil
}

// released is true once a skin is out on a channel.
func (s *service) released(q queryOne, k skin, channel string) (bool, error) {
	x := release{}
	e := q.QueryRow("SELECT state,at FROM skin_releases WHERE channel=? AND item=?", channel, k.ID).Scan(&x.State, &x.At)
	if errors.Is(e, sql.ErrNoRows) || k.Season != "" {
		x, e = defaultRelease(k, channel), nil
	}
	return x.now(s.now().Unix()) == releaseOn, e
}

// shownSkins lists the skins a player gets to see, and those of them that are
// still to come.
func (s *service) shownSkins(q queryAll, channel string, owned []string) (all, later []string, e error) {
	all, later = []string{}, []string{}
	set, e := s.releasesOf(q, channel)
	if e != nil {
		return nil, nil, e
	}
	now := s.now().Unix()
	for _, k := range s.prog.Skins {
		state := set[k.ID].now(now)
		if slices.Contains(owned, k.ID) {
			state = releaseOn
		}
		if state != releaseOff {
			all = append(all, k.ID)
		}
		if state == releaseSoon {
			later = append(later, k.ID)
		}
	}
	return all, later, nil
}

// ------------------------------------------------------------- admin page

func (s *service) releasesPage(w http.ResponseWriter, r *http.Request) error {
	if ok, e := s.adminOnPage(w, r); !ok {
		return e
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; form-action 'none'")
	_, e := w.Write(releasesAdminHTML)
	return e
}

type releaseRow struct {
	ID      string `json:"id"`
	Name    string `json:"name"`
	Voyager string `json:"voyager"`
	Cents   int    `json:"cents"`
	// Held is true while the Voyager itself isn't out on the channel.
	Held bool `json:"held"`
	// Now is what players get at this moment.
	Now string `json:"now"`
	release
}

func releaseChannel(r *http.Request) (string, error) {
	c := r.URL.Query().Get("channel")
	if c != "main" && c != "dev" {
		return "", bad()
	}
	return c, nil
}

func (s *service) releasesList(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		return e
	}
	channel, e := releaseChannel(r)
	if e != nil {
		return e
	}
	set, e := s.releasesOf(s.db, channel)
	if e != nil {
		return e
	}
	now := s.now().Unix()
	rows := []releaseRow{}
	for _, k := range s.prog.Skins {
		if k.Season != "" {
			continue
		}
		name := s.releasePlan.Names[k.ID]
		if name == "" {
			name = strings.ReplaceAll(strings.TrimPrefix(k.ID, k.Voyager+"_"), "_", " ")
		}
		i := slices.IndexFunc(s.prog.Voyagers, func(v progressionVoyager) bool { return v.ID == k.Voyager })
		rows = append(rows, releaseRow{ID: k.ID, Name: name, Voyager: k.Voyager, Cents: s.prog.Store.Cents[k.Tier], Held: i < 0 || !s.prog.Voyagers[i].released(channel, now), Now: set[k.ID].now(now), release: set[k.ID]})
	}
	respond(w, 200, map[string]any{"skins": rows, "drops": s.releasePlan.Drops, "selling": s.selling(channel), "credits": s.prog.SkinCredits, "day_starts": s.prog.DayStarts})
	return nil
}

// setReleases changes some skins and answers with the new list.
func (s *service) setReleases(w http.ResponseWriter, r *http.Request) error {
	if r.Header.Get("Origin") != strings.TrimRight(s.cfg.publicURL, "/") {
		return fail(403, "forbidden", "Open the skin releases page to continue.")
	}
	admin, e := s.adminIdentity(r)
	if e != nil {
		return e
	}
	channel, e := releaseChannel(r)
	if e != nil {
		return e
	}
	// Every skin of a drop fits; body() allows less than that.
	var in struct {
		Skins []string
		State string
		At    int64
	}
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 256<<10))
	d.DisallowUnknownFields()
	if d.Decode(&in) != nil || len(in.Skins) == 0 || len(in.Skins) > releaseMost || !slices.Contains([]string{releaseOff, releaseSoon, releaseOn}, in.State) {
		return bad()
	}
	now := s.now().Unix()
	if in.At != 0 && (in.State == releaseOn || in.At <= now || in.At > now+releaseFar) {
		return fail(400, "date", "Pick a day that is still to come.")
	}
	for _, id := range in.Skins {
		if k, ok := s.prog.skin(id); !ok || k.Season != "" {
			return fail(404, "unknown_skin", "One of these skins isn't in the game any more. Load the page again.")
		}
	}
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		for _, id := range in.Skins {
			if _, e := tx.Exec("INSERT INTO skin_releases(channel,item,state,at) VALUES(?,?,?,?) ON CONFLICT(channel,item) DO UPDATE SET state=excluded.state,at=excluded.at", channel, id, in.State, in.At); e != nil {
				return e
			}
		}
		return s.audit(admin.ID, fmt.Sprintf("skins-%s-%s at %d: %s", channel, in.State, in.At, strings.Join(in.Skins, " ")), "")
	})
	if e != nil {
		return e
	}
	return s.releasesList(w, r)
}

func (s *service) releasesRoutes(mux *http.ServeMux) {
	mux.HandleFunc("GET /admin/releases", handle(s.releasesPage))
	mux.HandleFunc("GET /admin/releases/api/list", handle(s.releasesList))
	mux.HandleFunc("POST /admin/releases/api/set", handle(s.setReleases))
}
