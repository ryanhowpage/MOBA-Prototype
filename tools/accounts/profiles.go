package main

import (
	"database/sql"
	"errors"
	"net/http"
	"slices"
)

// Other players' profiles (game: ui/player_profile.gd). Any signed-in player
// can open one, unless its owner lets only friends, or nobody, in. A closed
// profile still answers with what every lobby shows: name, title, badge, banner
// and level.
const profilesSchema = `
CREATE TABLE IF NOT EXISTS profile_privacy(account_id TEXT PRIMARY KEY REFERENCES accounts(id),who TEXT NOT NULL);
`

const (
	profileEveryone = "everyone"
	profileFriends  = "friends"
	profileMe       = "me"
	profileMatches  = 7
	profileVoyagers = 5
)

var profileChoices = []string{profileEveryone, profileFriends, profileMe}

// profileMatchKeys are the parts of a match row that a profile shows. The match
// id and the replay stay with the players who were in it.
var profileMatchKeys = []string{"finished_at", "map", "team_size", "duration_seconds", "won", "place", "voyager", "champion", "kills", "deaths", "assists", "mvp", "ace"}

type playedVoyager struct {
	Voyager string `json:"voyager"` // its name, as the match report had it
	Matches int    `json:"matches"`
}

// profileWho is who may open the account's profile.
func profileWho(q queryOne, id string) (string, error) {
	who := profileEveryone
	e := q.QueryRow("SELECT who FROM profile_privacy WHERE account_id=?", id).Scan(&who)
	if errors.Is(e, sql.ErrNoRows) {
		e = nil
	}
	return who, e
}

// profile answers GET /v1/profile for ?id= or ?name=, or the caller's own.
func (s *service) profile(w http.ResponseWriter, r *http.Request) error {
	me, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	if !s.allowAt("profile:"+me.ID, 40) {
		return fail(429, "rate_limit", "Please wait a moment before trying again.")
	}
	in := socialInput{ID: r.URL.Query().Get("id"), Name: r.URL.Query().Get("name")}
	if in.ID == "" && in.Name == "" {
		in.ID = me.ID
	} else if e = s.findPerson(&in); e != nil {
		return e
	}
	a, e := s.getAccount(s.db, in.ID)
	if e != nil {
		return e
	}
	who, e := profileWho(s.db, a.ID)
	if e != nil {
		return e
	}
	friend, e := areFriends(s.db, me.ID, a.ID)
	if e != nil {
		return e
	}
	barred := false
	if e = s.db.QueryRow("SELECT EXISTS(SELECT 1 FROM friend_blocks WHERE account_id=? AND blocked_id=?)", a.ID, me.ID).Scan(&barred); e != nil {
		return e
	}
	// Someone who blocked you looks the same as someone who lets nobody in.
	open := a.ID == me.ID || s.prog.OpenProfiles[channel] && !barred && (who == profileEveryone || who == profileFriends && friend)

	st, e := s.progress(s.db, a, channel)
	if e != nil {
		return e
	}
	styles, e := s.stylesOf(s.db, a, st, channel)
	if e != nil {
		return e
	}
	level := 0
	if !st.noLevel(channel) {
		level, _, _ = s.prog.level(st.XP)
	}
	out := map[string]any{"id": a.ID, "name": a.Name, "level": level, "badge": st.worn(), "title": styles["title"].Worn, "banner": styles["banner"].Worn,
		"friend": friend, "private": !open}
	if a.ID == me.ID {
		out["who"] = who
	}
	if open {
		if e = s.fillProfile(out, a, st, channel); e != nil {
			return e
		}
	}
	respondZipped(w, r, out)
	return nil
}

// fillProfile adds what only those the player lets in may see.
func (s *service) fillProfile(out map[string]any, a account, st progressState, channel string) error {
	// "No Badge" takes them all off, on the profile too.
	badges := st.Badges
	if st.Choice == "none" {
		badges = []badge{}
	}
	mastery := map[string]int{}
	if !st.noLevel(channel) {
		xp, e := masteryOf(s.db, a, channel)
		if e != nil {
			return e
		}
		for id, n := range xp {
			if rank := s.prog.Mastery.rank(n); rank > 0 {
				mastery[id] = rank
			}
		}
	}
	played := []playedVoyager{}
	e := rowsOf(s.db, func(r *sql.Rows) error {
		var v playedVoyager
		e := r.Scan(&v.Voyager, &v.Matches)
		played = append(played, v)
		return e
	}, "SELECT p.voyager,COUNT(*) FROM matches m JOIN match_players p ON p.match_id=m.id WHERE p.account_id=? AND p.voyager<>''"+historyChannel+" GROUP BY p.voyager ORDER BY COUNT(*) DESC,MAX(m.finished_at) DESC,p.voyager LIMIT ?", a.ID, channel, channel, profileVoyagers)
	if e != nil {
		return e
	}
	rows, e := s.matchRows(a.ID, channel, profileMatches, true)
	if e != nil {
		return e
	}
	for _, row := range rows {
		for key := range row {
			if !slices.Contains(profileMatchKeys, key) {
				delete(row, key)
			}
		}
	}
	out["badges"], out["mastery"], out["mastery_ranks"], out["played"], out["matches"] = badges, mastery, len(s.prog.Mastery.Ranks), played, rows
	return nil
}

// saveProfileWho answers POST /v1/me/profile: who may open the caller's profile.
func (s *service) saveProfileWho(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	var in struct{ Who string }
	if e = body(w, r, &in); e != nil {
		return e
	}
	if !slices.Contains(profileChoices, in.Who) {
		return bad()
	}
	if _, e = s.db.Exec("INSERT INTO profile_privacy(account_id,who) VALUES(?,?) ON CONFLICT(account_id) DO UPDATE SET who=excluded.who", a.ID, in.Who); e != nil {
		return e
	}
	respond(w, 200, map[string]string{"who": in.Who})
	return nil
}

func (s *service) profileRoutes(mux *http.ServeMux) {
	mux.HandleFunc("GET /v1/profile", handle(s.profile))
	mux.HandleFunc("POST /v1/me/profile", handle(s.saveProfileWho))
}
