package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"io"
	"log"
	"net/http"
	"net/url"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
)

// The friends list (game: core/social.gd). Friendships, requests and blocks
// belong to the account, so DEV and main share them. Who is online, what they
// are doing and lobby invites are only kept in memory.
//
// The game calls POST /v1/social every few seconds with what the player is
// doing and gets the whole list back. POST /v1/social/{action} changes
// something and answers with the same list.
//
// Discord friends: the player allows it once in the browser
// (relationships.read, asked for apart from sign-in, so sign-in never depends
// on it). Their Discord friends who have a Relay account become friends here
// straight away. IDs of people without one are never stored; the list is read
// again every discordEvery seconds while the player is online.
const friendsSchema = `
CREATE TABLE IF NOT EXISTS social(account_id TEXT PRIMARY KEY REFERENCES accounts(id),hidden INTEGER NOT NULL DEFAULT 0,seen_at INTEGER NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS friends(account_id TEXT NOT NULL REFERENCES accounts(id),friend_id TEXT NOT NULL REFERENCES accounts(id),since INTEGER NOT NULL,source TEXT NOT NULL,PRIMARY KEY(account_id,friend_id));
CREATE TABLE IF NOT EXISTS friend_requests(from_id TEXT NOT NULL REFERENCES accounts(id),to_id TEXT NOT NULL REFERENCES accounts(id),at INTEGER NOT NULL,PRIMARY KEY(from_id,to_id));
CREATE INDEX IF NOT EXISTS friend_requests_to ON friend_requests(to_id);
CREATE TABLE IF NOT EXISTS friend_blocks(account_id TEXT NOT NULL REFERENCES accounts(id),blocked_id TEXT NOT NULL REFERENCES accounts(id),at INTEGER NOT NULL,PRIMARY KEY(account_id,blocked_id));
CREATE TABLE IF NOT EXISTS friend_removed(account_id TEXT NOT NULL REFERENCES accounts(id),other_id TEXT NOT NULL REFERENCES accounts(id),PRIMARY KEY(account_id,other_id));
CREATE TABLE IF NOT EXISTS discord_links(account_id TEXT PRIMARY KEY REFERENCES accounts(id),refresh BLOB NOT NULL,synced_at INTEGER NOT NULL);
`

const visibleIncoming = "r.to_id=?1 AND NOT EXISTS(SELECT 1 FROM friend_blocks b WHERE b.account_id=?1 AND b.blocked_id=r.from_id)"

const (
	maxFriends      = 300
	maxRequests     = 50
	maxBlocks       = 500
	inviteSeconds   = 120
	cardSeconds     = 300
	discordEvery    = 6 * 3600
	discordRetry    = 600
	relationships   = "relationships.read"
	discordFriends  = "identify " + relationships
	friendsPageHead = "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>The Relay</title><body style='background:#0B0F1A;color:#E8ECF4;font:18px system-ui;display:grid;place-items:center;min-height:90vh;text-align:center'><p>"
)

// Discord hands out relationships.read only to an app with the Social SDK
// switched on in its developer portal, which The Relay's app has (12/22). Off
// hides the button in the game. DISCORD_FRIENDS=on or off overrides this.
const discordFriendsDefault = "on"

// What a player can be doing, and how long the game may stay silent before
// they count as offline. It calls less often during a match.
var statusSeconds = map[string]int64{"menu": 45, "queue": 45, "lobby": 45, "draft": 45, "practice": 90, "bots": 90, "tutorial": 90, "watching": 150, "match": 150}
var mapID = regexp.MustCompile(`^[a-z0-9_]{0,24}$`)

type presence struct {
	Status   string `json:"status"`
	Map      string `json:"map"`
	Size     int    `json:"size"`
	Players  int    `json:"players"`
	Seats    int    `json:"seats"`
	Protocol int    `json:"protocol"`
	// Server is where they play. Friends only get it when Open (a public
	// server with a free seat in the lobby) or when they are there too.
	// Otherwise it takes an invite.
	Server  string `json:"server"`
	Open    bool   `json:"open"`
	channel string
	at      int64
	saved   int64
	hidden  bool
}

func (p presence) online(now int64) bool {
	return p.Status != "" && now-p.at < statusSeconds[p.Status]
}

type lobbyInvite struct {
	server string
	until  int64
}

type card struct {
	level int // 0: the account shows none
	badge badge
	until int64
}

type social struct {
	mu       sync.Mutex // never held while waiting for the database
	presence map[string]presence
	invites  map[string]map[string]lobbyInvite // to, from
	cards    map[string]card
	tries    map[string]int64 // last Discord sync, successful or not
	syncing  accountLocks
	discord  bool
}

func newSocial() *social {
	return &social{presence: map[string]presence{}, invites: map[string]map[string]lobbyInvite{}, cards: map[string]card{}, tries: map[string]int64{}, discord: envOr("DISCORD_FRIENDS", discordFriendsDefault) == "on"}
}

// blocked is true when either account has blocked the other.
func blocked(q queryOne, a, b string) (out bool, e error) {
	e = q.QueryRow("SELECT EXISTS(SELECT 1 FROM friend_blocks WHERE (account_id=? AND blocked_id=?) OR (account_id=? AND blocked_id=?))", a, b, b, a).Scan(&out)
	return out, e
}

func areFriends(q queryOne, a, b string) (out bool, e error) {
	e = q.QueryRow("SELECT EXISTS(SELECT 1 FROM friends WHERE account_id=? AND friend_id=?)", a, b).Scan(&out)
	return out, e
}

func count(q queryOne, query string, args ...any) (n int, e error) {
	e = q.QueryRow(query, args...).Scan(&n)
	return n, e
}

func dropFriend(tx *sql.Tx, a, b string) error {
	if _, e := tx.Exec("DELETE FROM friends WHERE (account_id=? AND friend_id=?) OR (account_id=? AND friend_id=?)", a, b, b, a); e != nil {
		return e
	}
	return endChat(tx, a, b)
}

func dropRequests(tx *sql.Tx, a, b string) error {
	_, e := tx.Exec("DELETE FROM friend_requests WHERE (from_id=? AND to_id=?) OR (from_id=? AND to_id=?)", a, b, b, a)
	return e
}

func (s *service) befriend(tx *sql.Tx, a, b, source string) error {
	for _, id := range []string{a, b} {
		n, e := count(tx, "SELECT COUNT(*) FROM friends WHERE account_id=?", id)
		if e != nil {
			return e
		}
		if n >= maxFriends {
			if id == a {
				return fail(409, "full", "Your friends list is full.")
			}
			return fail(409, "full", "That player's friends list is full.")
		}
	}
	now := s.now().Unix()
	if _, e := tx.Exec("INSERT INTO friends VALUES(?,?,?,?),(?,?,?,?) ON CONFLICT DO NOTHING", a, b, now, source, b, a, now, source); e != nil {
		return e
	}
	if _, e := tx.Exec("DELETE FROM friend_removed WHERE (account_id=? AND other_id=?) OR (account_id=? AND other_id=?)", a, b, b, a); e != nil {
		return e
	}
	return dropRequests(tx, a, b)
}

// ------------------------------------------------------------ the list

type socialPerson struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	// Level 0 means none is shown.
	Level  int    `json:"level"`
	Badge  string `json:"badge"`
	Note   string `json:"badge_note"`
	At     int64  `json:"at"`
	Source string `json:"source,omitempty"`
	// Ally is for recent players: they were on the same team.
	Ally bool `json:"ally,omitempty"`
}

type socialFriend struct {
	socialPerson
	presence
	Channel string `json:"channel"`
	Seen    int64  `json:"seen"`
}

type socialInvite struct {
	socialPerson
	Server   string `json:"server"`
	Map      string `json:"map"`
	Size     int    `json:"size"`
	Players  int    `json:"players"`
	Seats    int    `json:"seats"`
	Protocol int    `json:"protocol"`
}

// addCards loads all cold cards together, without fetching Voyager inventories.
func (s *service) addCards(q queryAll, people []socialPerson, channel string) error {
	now := s.now().Unix()
	cards := map[string]card{}
	missing := []string{}
	s.social.mu.Lock()
	for _, p := range people {
		if c, ok := s.social.cards[channel+" "+p.ID]; ok && c.until > now {
			cards[p.ID] = c
		} else {
			missing = append(missing, p.ID)
		}
	}
	s.social.mu.Unlock()
	if len(missing) > 0 {
		ids, e := json.Marshal(missing)
		if e != nil {
			return e
		}
		type profile struct {
			a       account
			st      progressState
			granted map[string]string
		}
		loaded := map[string]*profile{}
		e = rowsOf(q, func(r *sql.Rows) error {
			var a account
			var st progressState
			var id, note string
			if err := r.Scan(&a.ID, &a.did, &a.Created, &a.Dev, &st.XP, &st.AsNew, &st.Choice, &id, &note); err != nil {
				return err
			}
			if loaded[a.ID] == nil {
				loaded[a.ID] = &profile{a, st, map[string]string{}}
			}
			loaded[a.ID].granted[id] = note
			return nil
		}, `SELECT a.id,a.discord_id,a.created_at,
            (a.dev_override='always' OR (a.dev_override='auto' AND (a.dev_role OR (?1<>'' AND a.discord_id=?1)))),
            COALESCE(p.xp,0),COALESCE(p.as_new,0),COALESCE(c.badge,''),COALESCE(b.badge,''),COALESCE(b.note,'')
            FROM json_each(?2) j JOIN accounts a ON a.id=j.value
            LEFT JOIN progress p ON p.account_id=a.id AND p.channel=?3
            LEFT JOIN badge_choice c ON c.account_id=a.id
            LEFT JOIN account_badges b ON b.account_id=a.id`, s.cfg.creator, string(ids), channel)
		if e != nil {
			return e
		}
		for id, v := range loaded {
			s.fillBadges(&v.st, v.a, v.granted)
			c := card{badge: v.st.worn(), until: now + cardSeconds}
			if !v.st.noLevel(channel) {
				c.level, _, _ = s.prog.level(v.st.XP)
			}
			cards[id] = c
		}
		s.social.mu.Lock()
		for id := range loaded {
			s.social.cards[channel+" "+id] = cards[id]
		}
		s.social.mu.Unlock()
	}
	for i := range people {
		p := &people[i]
		c := cards[p.ID]
		p.Level, p.Badge, p.Note = c.level, c.badge.ID, c.badge.Note
	}
	return nil
}

func (s *service) people(channel, query string, args ...any) ([]socialPerson, error) {
	out := []socialPerson{}
	e := rowsOf(s.db, func(r *sql.Rows) error {
		var p socialPerson
		e := r.Scan(&p.ID, &p.Name, &p.At, &p.Source, &p.Ally)
		out = append(out, p)
		return e
	}, query, args...)
	if e == nil {
		e = s.addCards(s.db, out, channel)
	}
	return out, e
}

// Players who blocked you stay in it, or their vanishing would tell you.
const recentPlayers = `
WITH mine AS (SELECT p.match_id,p.team,m.finished_at FROM match_players p JOIN matches m ON m.id=p.match_id WHERE p.account_id=?1 ORDER BY m.finished_at DESC LIMIT 10)
SELECT a.id,a.display_name,MAX(mine.finished_at),'',o.team=mine.team FROM mine JOIN match_players o ON o.match_id=mine.match_id JOIN accounts a ON a.id=o.account_id
WHERE a.id<>?1 AND NOT EXISTS(SELECT 1 FROM friends f WHERE f.account_id=?1 AND f.friend_id=a.id)
AND NOT EXISTS(SELECT 1 FROM friend_blocks b WHERE b.account_id=?1 AND b.blocked_id=a.id)
GROUP BY a.id ORDER BY 3 DESC,a.id LIMIT 20`

// socialReply is everything the friends panel shows. The recent players only
// come with full, while the panel is open.
func (s *service) socialReply(a account, channel string, full bool) (map[string]any, error) {
	var hidden bool
	e := s.db.QueryRow("SELECT hidden FROM social WHERE account_id=?", a.ID).Scan(&hidden)
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return nil, e
	}
	list, e := s.people(channel, "SELECT a.id,a.display_name,f.since,f.source,0 FROM friends f JOIN accounts a ON a.id=f.friend_id WHERE f.account_id=? ORDER BY a.display_name_lower", a.ID)
	if e != nil {
		return nil, e
	}
	seen := map[string]int64{}
	e = rowsOf(s.db, func(r *sql.Rows) error {
		var id string
		var at int64
		e := r.Scan(&id, &at)
		seen[id] = at
		return e
	}, "SELECT s.account_id,s.seen_at FROM social s JOIN friends f ON f.friend_id=s.account_id WHERE f.account_id=?", a.ID)
	if e != nil {
		return nil, e
	}
	incoming, e := s.people(channel, "SELECT a.id,a.display_name,r.at,'',0 FROM friend_requests r JOIN accounts a ON a.id=r.from_id WHERE "+visibleIncoming+" ORDER BY r.at DESC", a.ID)
	if e != nil {
		return nil, e
	}
	outgoing, e := s.people(channel, "SELECT a.id,a.display_name,r.at,'',0 FROM friend_requests r JOIN accounts a ON a.id=r.to_id WHERE r.from_id=? ORDER BY r.at DESC", a.ID)
	if e != nil {
		return nil, e
	}
	barred, e := s.people(channel, "SELECT a.id,a.display_name,b.at,'',0 FROM friend_blocks b JOIN accounts a ON a.id=b.blocked_id WHERE b.account_id=? ORDER BY a.display_name_lower", a.ID)
	if e != nil {
		return nil, e
	}
	var synced int64
	e = s.db.QueryRow("SELECT synced_at FROM discord_links WHERE account_id=?", a.ID).Scan(&synced)
	linked := e == nil
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return nil, e
	}
	out := map[string]any{"hidden": hidden, "incoming": incoming, "outgoing": outgoing, "blocked": barred,
		"discord": map[string]any{"available": s.social.discord, "linked": linked, "synced_at": synced}}
	if full {
		if out["recent"], e = s.people(channel, recentPlayers, a.ID); e != nil {
			return nil, e
		}
	}

	now := s.now().Unix()
	friends, invites := []socialFriend{}, []socialInvite{}
	s.social.mu.Lock()
	defer s.social.mu.Unlock()
	here := s.social.presence[a.ID].Server
	for _, person := range list {
		f := socialFriend{socialPerson: person, Seen: seen[person.ID]}
		p := s.social.presence[person.ID]
		if p.online(now) && !p.hidden {
			f.presence, f.Channel, f.Seen = p, p.channel, now
			if !p.Open || p.channel != channel {
				f.Open = false
				// Someone on the same server knows its address already.
				if p.Server != here {
					f.Server = ""
				}
			}
		} else {
			f.Status = "offline"
		}
		friends = append(friends, f)
		if i, ok := s.social.invites[a.ID][person.ID]; ok {
			// It ends when the friend leaves that server.
			if i.until <= now || !p.online(now) || p.Server != i.server {
				delete(s.social.invites[a.ID], person.ID)
			} else if p.channel == channel {
				invites = append(invites, socialInvite{person, i.server, p.Map, p.Size, p.Players, p.Seats, p.Protocol})
			}
		}
	}
	out["friends"], out["invites"], out["drafts"] = friends, invites, s.draftInvites(a.ID, list)
	return out, nil
}

// socialSync notes what the player is doing and answers with their list.
func (s *service) socialSync(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	var in struct {
		presence
		Full bool `json:"full"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	p := in.presence
	if statusSeconds[p.Status] == 0 || !mapID.MatchString(p.Map) || p.Size < 0 || p.Size > 5 || p.Players < 0 || p.Players > 99 || p.Seats < 0 || p.Seats > 99 {
		return bad()
	}
	if p.Server != "" {
		var ok bool
		if p.Server, ok = ticketAudience(p.Server); !ok {
			return bad()
		}
	}
	p.Open = p.Open && p.Server != "" && p.Status == "lobby"
	e = s.db.QueryRow("SELECT hidden FROM social WHERE account_id=?", a.ID).Scan(&p.hidden)
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return e
	}
	now := s.now().Unix()
	p.channel, p.at = channel, now
	s.social.mu.Lock()
	if last, ok := s.social.presence[a.ID]; ok {
		// Newer than what was just read, if they switched it meanwhile.
		p.saved, p.hidden = last.saved, last.hidden
	}
	save := !p.hidden && now-p.saved >= 60
	if save {
		p.saved = now
	}
	s.social.presence[a.ID] = p
	s.social.mu.Unlock()
	if save {
		if _, e = s.db.Exec("INSERT INTO social(account_id,seen_at) VALUES(?,?) ON CONFLICT(account_id) DO UPDATE SET seen_at=excluded.seen_at", a.ID, now); e != nil {
			return e
		}
	}
	out, e := s.socialReply(a, channel, in.Full)
	if e != nil {
		return e
	}
	respondZipped(w, r, out)
	s.syncLater(a.ID)
	return nil
}

// tidySocial forgets players who left a while ago.
func (s *service) tidySocial() {
	now := s.now().Unix()
	s.social.mu.Lock()
	defer s.social.mu.Unlock()
	for id, p := range s.social.presence {
		if now-p.at > 3600 {
			delete(s.social.presence, id)
		}
	}
	for key, c := range s.social.cards {
		if c.until <= now {
			delete(s.social.cards, key)
		}
	}
	for to, list := range s.social.invites {
		for from, i := range list {
			if i.until <= now {
				delete(list, from)
			}
		}
		if len(list) == 0 {
			delete(s.social.invites, to)
		}
	}
	for id, at := range s.social.tries {
		if now-at > discordEvery {
			delete(s.social.tries, id)
		}
	}
}

// ------------------------------------------------------------- actions

type socialInput struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	On   bool   `json:"on"`
}

func (s *service) socialAction(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	var in socialInput
	if e = body(w, r, &in); e != nil {
		return e
	}
	if !s.allowAt("social:"+a.ID, 40) {
		return fail(429, "rate_limit", "Please wait a moment before trying again.")
	}
	action := r.PathValue("action")
	link := ""
	switch action {
	case "hidden":
		if _, e = s.db.Exec("INSERT INTO social(account_id,hidden) VALUES(?,?) ON CONFLICT(account_id) DO UPDATE SET hidden=excluded.hidden", a.ID, in.On); e == nil {
			s.social.mu.Lock()
			if p, ok := s.social.presence[a.ID]; ok {
				p.hidden = in.On
				s.social.presence[a.ID] = p
			}
			s.social.mu.Unlock()
		}
	case "discord":
		link, e = s.discordLink(a)
	case "discord-off":
		_, e = s.db.Exec("DELETE FROM discord_links WHERE account_id=?", a.ID)
	default:
		if e = s.findPerson(&in); e != nil {
			return e
		}
		if in.ID == a.ID {
			return fail(400, "self", "That's you.")
		}
		switch action {
		case "invite":
			e = s.inviteFriend(a, channel, in.ID)
		case "dismiss":
			s.dropInvite(a.ID, in.ID)
		default:
			e = s.transact(r.Context(), func(tx *sql.Tx) error { return s.changeFriend(tx, a.ID, in.ID, action) })
			if e == nil && (action == "remove" || action == "block") {
				s.dropInvite(a.ID, in.ID)
				s.dropInvite(in.ID, a.ID)
			}
		}
	}
	if e != nil {
		return e
	}
	out, e := s.socialReply(a, channel, true)
	if e != nil {
		return e
	}
	if link != "" {
		out["url"] = link
	}
	respondZipped(w, r, out)
	return nil
}

// findPerson turns a name into an account, or checks that the id has one.
func (s *service) findPerson(in *socialInput) error {
	var e error
	if in.ID != "" {
		e = s.db.QueryRow("SELECT id FROM accounts WHERE id=?", in.ID).Scan(&in.ID)
	} else {
		name := collapse(in.Name)
		if !validName(name) {
			return fail(400, "invalid_name", "Enter the player's name as it shows in the game.")
		}
		e = s.db.QueryRow("SELECT id FROM accounts WHERE display_name_lower=?", strings.ToLower(name)).Scan(&in.ID)
	}
	if errors.Is(e, sql.ErrNoRows) {
		return fail(404, "unknown_player", "No player has that name. They need to have signed in with Discord once.")
	}
	return e
}

func (s *service) changeFriend(tx *sql.Tx, me, other, action string) error {
	now := s.now().Unix()
	var asked bool
	if e := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM friend_requests WHERE from_id=? AND to_id=?)", other, me).Scan(&asked); e != nil {
		return e
	}
	switch action {
	case "request":
		if done, e := areFriends(tx, me, other); e != nil {
			return e
		} else if done {
			return fail(409, "friends", "You're already friends.")
		}
		var mine, sent bool
		if e := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM friend_blocks WHERE account_id=?1 AND blocked_id=?2),EXISTS(SELECT 1 FROM friend_requests WHERE from_id=?1 AND to_id=?2)", me, other).Scan(&mine, &sent); e != nil {
			return e
		}
		if mine {
			return fail(409, "blocked", "You blocked this player. Unblock them first.")
		}
		if sent {
			return fail(409, "sent", "You already sent them a request.")
		}
		if asked {
			return s.befriend(tx, me, other, "relay")
		}
		out, e := count(tx, "SELECT COUNT(*) FROM friend_requests WHERE from_id=?", me)
		if e != nil {
			return e
		}
		in, e := count(tx, "SELECT COUNT(*) FROM friend_requests r WHERE "+visibleIncoming, other)
		if e != nil {
			return e
		}
		if out >= maxRequests {
			return fail(409, "too_many", "You have too many requests waiting. Cancel one first.")
		}
		if in >= 4*maxRequests {
			return fail(409, "too_many", "That player has too many requests waiting.")
		}
		// Someone who blocked you never sees it, and you aren't told.
		_, e = tx.Exec("INSERT INTO friend_requests VALUES(?,?,?)", me, other, now)
		return e
	case "accept":
		barred, e := blocked(tx, me, other)
		if e != nil {
			return e
		}
		if !asked || barred {
			return fail(404, "no_request", "That request is gone.")
		}
		return s.befriend(tx, me, other, "relay")
	case "decline":
		_, e := tx.Exec("DELETE FROM friend_requests WHERE from_id=? AND to_id=?", other, me)
		return e
	case "cancel":
		_, e := tx.Exec("DELETE FROM friend_requests WHERE from_id=? AND to_id=?", me, other)
		return e
	case "remove", "block":
		if e := dropFriend(tx, me, other); e != nil {
			return e
		}
		// So the next Discord sync doesn't bring them back.
		if _, e := tx.Exec("INSERT INTO friend_removed VALUES(?,?) ON CONFLICT DO NOTHING", me, other); e != nil || action == "remove" {
			return e
		}
		n, e := count(tx, "SELECT COUNT(*) FROM friend_blocks WHERE account_id=?", me)
		if e != nil {
			return e
		}
		if n >= maxBlocks {
			return fail(409, "too_many", "Your block list is full.")
		}
		if _, e = tx.Exec("INSERT INTO friend_blocks VALUES(?,?,?) ON CONFLICT DO NOTHING", me, other, now); e != nil {
			return e
		}
		return dropRequests(tx, me, other)
	case "unblock":
		if _, e := tx.Exec("DELETE FROM friend_blocks WHERE account_id=? AND blocked_id=?", me, other); e != nil {
			return e
		}
		// What they sent while blocked stays unseen.
		_, e := tx.Exec("DELETE FROM friend_requests WHERE from_id=? AND to_id=?", other, me)
		return e
	}
	return fail(404, "unknown_action", "The request is invalid.")
}

func (s *service) inviteFriend(a account, channel, friend string) error {
	ok, e := areFriends(s.db, a.ID, friend)
	if e != nil {
		return e
	}
	if !ok {
		return fail(403, "not_friends", "You can only invite friends.")
	}
	now := s.now().Unix()
	s.social.mu.Lock()
	defer s.social.mu.Unlock()
	me, them := s.social.presence[a.ID], s.social.presence[friend]
	if !me.online(now) || me.Server == "" {
		return fail(409, "no_lobby", "Join a lobby first, then invite friends to it.")
	}
	if !them.online(now) || them.hidden {
		return fail(409, "offline", "They aren't online right now.")
	}
	if them.channel != channel || them.Protocol != me.Protocol {
		return fail(409, "version", "They are on a different version of the game.")
	}
	if them.Server == me.Server {
		return fail(409, "here", "They are already here.")
	}
	if s.social.invites[friend] == nil {
		s.social.invites[friend] = map[string]lobbyInvite{}
	}
	s.social.invites[friend][a.ID] = lobbyInvite{me.Server, now + inviteSeconds}
	return nil
}

func (s *service) dropInvite(to, from string) {
	s.social.mu.Lock()
	defer s.social.mu.Unlock()
	delete(s.social.invites[to], from)
}

// ----------------------------------------------------- Discord friends

// discordLink is the page where the player lets us read their Discord friends.
func (s *service) discordLink(a account) (string, error) {
	if _, secret := s.credentials(); !s.social.discord || secret == "" || s.cfg.clientID == "" {
		return "", fail(503, "setup", "Discord friends aren't available yet.")
	}
	nonce := randomToken(24)
	if _, e := s.db.Exec("INSERT INTO pending_auth(nonce,state,port,challenge,mode,expires_at) VALUES(?,?,0,'','friends',?)", nonce, a.ID, s.now().Unix()+600); e != nil {
		return "", e
	}
	q := url.Values{"response_type": {"code"}, "client_id": {s.cfg.clientID}, "scope": {discordFriends}, "redirect_uri": {s.redirectURI()}, "state": {nonce}}
	return s.cfg.authorize + "?" + q.Encode(), nil
}

func friendsPage(w http.ResponseWriter, status int, message string) error {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	fmt.Fprint(w, friendsPageHead+html.EscapeString(message)+"</p>")
	return nil
}

// discordAllowed is where Discord sends the browser back (see callback).
func (s *service) discordAllowed(w http.ResponseWriter, r *http.Request, id string) error {
	q := r.URL.Query()
	if q.Get("code") == "" {
		return friendsPage(w, 400, "Your Discord friends weren't added. Close this tab and try again from the game whenever you like.")
	}
	const failed = "Discord didn't answer. Close this tab and try again from the game."
	u, e := s.discord(r, q.Get("code"))
	if e != nil || !slices.Contains(strings.Fields(u.grant.Scope), relationships) || u.grant.Refresh == "" {
		return friendsPage(w, 502, failed)
	}
	a, e := s.getAccount(s.db, id)
	if e != nil {
		return friendsPage(w, 500, failed)
	}
	if e = a.check(s.now().Unix()); e != nil {
		return friendsPage(w, 403, "This account can't do that.")
	}
	if u.ID != a.did {
		return friendsPage(w, 403, "Your browser is signed in to a different Discord account than the game. Switch accounts on discord.com, then try again from the game.")
	}
	ids, e := s.discordRelations(r.Context(), u.grant.Access)
	if e != nil {
		return friendsPage(w, 502, failed)
	}
	lock := s.social.syncing.of(id)
	lock.Lock()
	defer lock.Unlock()
	added := 0
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		if _, e := tx.Exec("INSERT INTO discord_links VALUES(?,?,?) ON CONFLICT(account_id) DO UPDATE SET refresh=excluded.refresh,synced_at=excluded.synced_at", id, s.sealFriends(id, u.grant.Refresh), s.now().Unix()); e != nil {
			return e
		}
		added, e = s.applyDiscord(tx, id, ids)
		return e
	})
	if e != nil {
		return friendsPage(w, 500, failed)
	}
	found := "None of your Discord friends play The Relay yet. When one joins, they show up in your friends list on their own."
	if added == 1 {
		found = "1 Discord friend was added to your friends list."
	} else if added > 1 {
		found = fmt.Sprintf("%d Discord friends were added to your friends list.", added)
	}
	return friendsPage(w, 200, found+" You can close this tab and go back to the game.")
}

// accountLocks shares 64 locks among all accounts.
type accountLocks [64]sync.Mutex

func (l *accountLocks) of(id string) *sync.Mutex {
	var shard uint32
	for _, b := range []byte(id) {
		shard = shard*31 + uint32(b)
	}
	return &l[shard%64]
}

func (s *service) sealFriends(id, refresh string) []byte {
	return s.tokenCipher.Seal(nil, nil, []byte(refresh), []byte("friends:"+id))
}

// discordRelations lists the Discord IDs of the player's Discord friends.
func (s *service) discordRelations(ctx context.Context, access string) ([]string, error) {
	req, e := http.NewRequestWithContext(ctx, "GET", s.cfg.discordAPI+"/users/@me/relationships", nil)
	if e != nil {
		return nil, e
	}
	req.Header.Set("Authorization", "Bearer "+access)
	res, e := s.client.Do(req)
	if e != nil {
		return nil, e
	}
	defer res.Body.Close()
	var rows []struct {
		ID   string `json:"id"`
		Type int    `json:"type"`
	}
	if res.StatusCode != 200 || json.NewDecoder(io.LimitReader(res.Body, 4<<20)).Decode(&rows) != nil || rows == nil {
		return nil, fmt.Errorf("Discord friends unavailable: HTTP %d", res.StatusCode)
	}
	ids := []string{}
	for _, row := range rows {
		if row.Type == 1 && digits.MatchString(row.ID) { // 1 is a friend
			ids = append(ids, row.ID)
		}
	}
	return ids, nil
}

// applyDiscord makes friends of every Discord friend who has an account, and
// ends the friendships that came from Discord and ended there. Anyone who was
// removed or blocked by either side stays off the list.
func (s *service) applyDiscord(tx *sql.Tx, id string, discordIDs []string) (added int, e error) {
	raw, e := json.Marshal(discordIDs)
	if e != nil {
		return 0, e
	}
	found := map[string]bool{}
	fresh := []string{}
	e = rowsOf(tx, func(r *sql.Rows) error {
		var other string
		var keep, known bool
		e := r.Scan(&other, &keep, &known)
		found[other] = true
		if !keep && !known {
			fresh = append(fresh, other)
		}
		return e
	}, `SELECT a.id,
EXISTS(SELECT 1 FROM friend_blocks b WHERE (b.account_id=?1 AND b.blocked_id=a.id) OR (b.account_id=a.id AND b.blocked_id=?1)) OR EXISTS(SELECT 1 FROM friend_removed x WHERE (x.account_id=?1 AND x.other_id=a.id) OR (x.account_id=a.id AND x.other_id=?1)),
EXISTS(SELECT 1 FROM friends f WHERE f.account_id=?1 AND f.friend_id=a.id)
FROM json_each(?2) j JOIN accounts a ON a.discord_id=j.value WHERE a.id<>?1`, id, string(raw))
	if e != nil {
		return 0, e
	}
	gone := []string{}
	e = rowsOf(tx, func(r *sql.Rows) error {
		var other string
		e := r.Scan(&other)
		if !found[other] {
			gone = append(gone, other)
		}
		return e
	}, "SELECT friend_id FROM friends WHERE account_id=? AND source='discord'", id)
	if e != nil {
		return 0, e
	}
	for _, other := range gone {
		if e = dropFriend(tx, id, other); e != nil {
			return 0, e
		}
	}
	for _, other := range fresh {
		e = s.befriend(tx, id, other, "discord")
		var p problem
		if errors.As(e, &p) { // a full list
			continue
		}
		if e != nil {
			return 0, e
		}
		added++
	}
	return added, nil
}

// syncLater reads the player's Discord friends again when it's time.
func (s *service) syncLater(id string) {
	now := s.now().Unix()
	s.social.mu.Lock()
	due := s.social.discord && now-s.social.tries[id] >= discordRetry
	if due {
		s.social.tries[id] = now
	}
	s.social.mu.Unlock()
	if !due {
		return
	}
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		defer cancel()
		if e := s.syncDiscord(ctx, id); e != nil {
			log.Print("Discord friends sync failed")
		}
	}()
}

func (s *service) syncDiscord(ctx context.Context, id string) error {
	lock := s.social.syncing.of(id)
	lock.Lock()
	defer lock.Unlock()
	var sealed []byte
	var synced int64
	e := s.db.QueryRowContext(ctx, "SELECT refresh,synced_at FROM discord_links WHERE account_id=?", id).Scan(&sealed, &synced)
	if errors.Is(e, sql.ErrNoRows) || e == nil && s.now().Unix()-synced < discordEvery {
		return nil
	}
	if e != nil {
		return e
	}
	// The player may switch it off while Discord answers: only touch the row
	// this call read.
	unlink := func() error {
		_, e := s.db.ExecContext(ctx, "DELETE FROM discord_links WHERE account_id=? AND refresh=?", id, sealed)
		return e
	}
	plain, e := s.tokenCipher.Open(nil, nil, sealed, []byte("friends:"+id))
	if e != nil {
		return unlink()
	}
	grant, e := s.exchange(ctx, url.Values{"grant_type": {"refresh_token"}, "refresh_token": {string(plain)}})
	if errors.Is(e, invalidGrant) {
		return unlink()
	}
	if e != nil {
		return e
	}
	if grant.Refresh != "" {
		next := s.sealFriends(id, grant.Refresh)
		res, e := s.db.ExecContext(ctx, "UPDATE discord_links SET refresh=? WHERE account_id=? AND refresh=?", next, id, sealed)
		if e != nil {
			return e
		}
		if n, e := res.RowsAffected(); e != nil || n == 0 {
			return e
		}
		sealed = next
	}
	ids, e := s.discordRelations(ctx, grant.Access)
	if e != nil {
		return e
	}
	return s.transact(ctx, func(tx *sql.Tx) error {
		res, e := tx.Exec("UPDATE discord_links SET synced_at=? WHERE account_id=? AND refresh=?", s.now().Unix(), id, sealed)
		if e != nil {
			return e
		}
		if n, e := res.RowsAffected(); e != nil || n == 0 {
			return e
		}
		_, e = s.applyDiscord(tx, id, ids)
		return e
	})
}

func (s *service) socialRoutes(mux *http.ServeMux) {
	mux.HandleFunc("POST /v1/social", handle(s.socialSync))
	mux.HandleFunc("POST /v1/social/{action}", handle(s.socialAction))
}
