package main

import (
	"bytes"
	"cmp"
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"math"
	"math/bits"
	"net"
	"net/http"
	"net/url"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"
)

// The queues, ranked and unranked. A client asks for its status every few seconds, and that
// answer carries everything it shows: standing, queue, pair, match and last
// result. Waiting players live in memory, so a restart of this service only
// empties the queue. Matches, ratings and penalties are in the database.
//
// A ranked match gets a new server from the lobby service. An unranked one is
// played on a server that is already running and has nobody in its lobby: those
// ask here for work every few seconds (queueServer).
//
// Lock order: ranked.mu first, then the database. Code inside a transaction
// must never take ranked.mu, because the database has one connection.

// The two queues. An unranked match is stored with season normalSeason.
const (
	modeRanked   = "ranked"
	modeUnranked = "unranked"
)

type rankedEntry struct {
	channel  string
	mode     string
	accounts []string // one player, or a party, leader first
	rating   float64  // their average
	since    int64
	offer    *rankedOffer
}

// rankedOffer is a full match waiting for everyone to accept.
type rankedOffer struct {
	channel  string
	mode     string
	teams    [2][]*rankedEntry
	until    int64
	shown    map[string]bool // players sent this offer in a queue reply
	accepted map[string]bool
	starting bool
}

func (o *rankedOffer) entries() []*rankedEntry { return slices.Concat(o.teams[0], o.teams[1]) }

// players counts the people in the offer. Bots take the other seats.
func (o *rankedOffer) players() (n int) {
	for _, entry := range o.entries() {
		n += len(entry.accounts)
	}
	return
}

// queueServer is a running game server that takes unranked matches.
type queueServer struct {
	channel, address string
	idle             bool // nobody is in its lobby
	seen             int64
	protocol         int
	match            string    // given to it
	handoff          chan bool // pending until the server takes the seats or changes protocol
	held             bool      // kept for the offer that is out now
	extra            bool      // rented by the hour (extra_servers.go)
}

// queueParty holds two to five friends who queue together, leader first.
type queueParty struct{ members []string }
type rankedInvite struct {
	from, to string
	until    int64
}

// Keys in these maps are "channel account".
type rankedQueue struct {
	mu      sync.Mutex
	waiting map[string]*rankedEntry
	seen    map[string]int64
	client  map[string]int // protocol from queue requests and party members' status polls
	parties map[string]*queueParty
	invites map[string]rankedInvite // by who was invited
	notes   map[string]string       // why someone left the queue, shown once
	hold    map[string]int64        // no new offers until then, by "channel mode"
	servers map[string]*queueServer // by address
	sweep   int64
	start   func(ctx context.Context, channel, match string) (string, error)
}

func (s *service) openRanked() error {
	rules, e := loadRanked(rankedJSON)
	if e != nil {
		return e
	}
	s.rules = rules
	s.ranked = &rankedQueue{waiting: map[string]*rankedEntry{}, seen: map[string]int64{}, client: map[string]int{}, parties: map[string]*queueParty{}, servers: map[string]*queueServer{}, invites: map[string]rankedInvite{}, notes: map[string]string{}, hold: map[string]int64{}}
	s.ranked.start = s.startRankedMatch
	// Match servers get a minute to show up again after this service restarts.
	s.ranked.sweep = s.now().Unix() + 60
	if _, e = s.db.Exec(rankedSchema); e != nil {
		return e
	}
	return s.transact(context.Background(), func(tx *sql.Tx) error {
		// A match that was still starting when the service stopped never got
		// its players.
		if _, e := tx.Exec("UPDATE ranked_matches SET state='cancelled',ended_at=?,note='restart' WHERE state='starting'", s.now().Unix()); e != nil {
			return e
		}
		return s.payRankedSeasons(tx)
	})
}

// lobbyKey lets this service start matches on the ranked match servers.
func (s *service) lobbyKey() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.rankedLobbyKey
}

func rankedKey(channel, account string) string { return channel + " " + account }

// queueOpen says whether a queue takes players now. why is empty then.
func (s *service) queueOpen(channel, mode string) (why, message string, change int64) {
	if mode == modeRanked {
		return s.rankedOpen(channel)
	}
	if !s.rules.Channels[channel].Unranked {
		return "off", "The unranked queue isn't open yet.", 0
	}
	return "", "", 0
}

// rankedOpen says whether a channel takes players now. why is empty then.
func (s *service) rankedOpen(channel string) (why, message string, change int64) {
	c := s.rules.Channels[channel]
	key := s.lobbyKey()
	if !c.Open || c.Lobby == "" || key == "" {
		return "off", "Ranked isn't open yet.", 0
	}
	open, change := s.rules.hours(c, s.now())
	if !open {
		return "hours", "Ranked is closed right now.", change
	}
	return "", "", change
}

// startRankedMatch asks the channel's match servers for a new match and
// returns the address players join.
func (s *service) startRankedMatch(ctx context.Context, channel, match string) (string, error) {
	c := s.rules.Channels[channel]
	key := s.lobbyKey()
	u, e := url.Parse(c.Lobby)
	if e != nil || u.Hostname() == "" || key == "" {
		return "", errors.New("no ranked match server")
	}
	ctx, done := context.WithTimeout(ctx, 40*time.Second) // a match takes up to 25 s to start
	defer done()
	data, e := json.Marshal(map[string]any{"map": s.rules.Map, "team_size": c.TeamSize, "ranked_match": match})
	if e != nil {
		return "", e
	}
	r, e := http.NewRequestWithContext(ctx, "POST", strings.TrimRight(c.Lobby, "/")+"/v1/matches", bytes.NewReader(data))
	if e != nil {
		return "", e
	}
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("Authorization", "Bearer "+key)
	res, e := (&http.Client{CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}).Do(r)
	if e != nil {
		return "", errors.New("ranked match server unreachable")
	}
	defer res.Body.Close()
	var reply struct{ Port int }
	if res.StatusCode != 200 || json.NewDecoder(io.LimitReader(res.Body, 4096)).Decode(&reply) != nil || reply.Port < 1 || reply.Port > 65535 {
		return "", fmt.Errorf("ranked match server refused (%d)", res.StatusCode)
	}
	return net.JoinHostPort(u.Hostname(), strconv.Itoa(reply.Port)), nil
}

// serverGoneSeconds is how long a server may stay silent before the queue
// stops counting on it. They ask every three seconds.
const serverGoneSeconds = 12

// During a rollout, offer matches on the newest active server version.
func (q *rankedQueue) protocol(channel string, now int64) int {
	version := 0
	for _, server := range q.servers {
		if server.channel == channel && now-server.seen <= serverGoneSeconds {
			version = max(version, server.protocol)
		}
	}
	return version
}

func (q *rankedQueue) compatible(entry *rankedEntry, version int) bool {
	if entry.mode == modeUnranked && version > 0 {
		for _, id := range entry.accounts {
			client := q.client[rankedKey(entry.channel, id)]
			if client != version && (client != 0 || version >= 147) {
				return false
			}
		}
	}
	return true
}

// freeServer finds a running server with an empty lobby, nil if there is none.
// The always-on servers go first, so rented ones can be given back.
func (q *rankedQueue) freeServer(channel string, now int64) *queueServer {
	version := q.protocol(channel, now)
	var best *queueServer
	for _, server := range q.servers {
		if server.channel == channel && server.protocol == version && server.idle && server.match == "" && now-server.seen <= serverGoneSeconds && (best == nil || !server.extra && best.extra || server.extra == best.extra && server.address < best.address) {
			best = server
		}
	}
	return best
}

// heldServer finds the server that was kept for the offer that is out, nil if
// it is gone.
func (q *rankedQueue) heldServer(channel string, now int64) *queueServer {
	version := q.protocol(channel, now)
	for _, server := range q.servers {
		if server.channel == channel && server.protocol == version && server.held && server.match == "" && now-server.seen <= serverGoneSeconds {
			return server
		}
	}
	return nil
}

// startUnrankedMatch gives the match to the server kept for it, or to another
// free one, and waits until that server has asked for the seats.
func (s *service) startUnrankedMatch(o *rankedOffer, match string) (string, error) {
	channel := o.channel
	q := s.ranked
	q.mu.Lock()
	handoff := make(chan bool, 1)
	server := q.heldServer(channel, s.now().Unix())
	if server == nil {
		server = q.freeServer(channel, s.now().Unix())
	}
	if server != nil {
		for _, entry := range o.entries() {
			if !q.compatible(entry, server.protocol) {
				q.mu.Unlock()
				return "", errors.New("queue protocol changed during handoff")
			}
		}
		server.match, server.handoff = match, handoff
	}
	q.mu.Unlock()
	if server == nil {
		return "", errors.New("no free server for an unranked match")
	}
	select {
	case taken := <-handoff:
		if taken {
			return server.address, nil
		}
		return "", errors.New("queue server changed during handoff")
	case <-time.After(15 * time.Second):
		q.mu.Lock()
		defer q.mu.Unlock()
		// The roster request may have won while we waited for the lock.
		select {
		case taken := <-handoff:
			if taken {
				return server.address, nil
			}
		default:
			if server.handoff == handoff {
				server.match, server.handoff, server.idle = "", nil, false // until it asks again
			}
		}
		return "", errors.New("the server never took its unranked match")
	}
}

// queueServerAsk is how a running server offers itself. The answer names the
// match it should play, whether players are waiting for a server, and whether
// this one is held: a match was found and its players are accepting, so nobody
// else may come in. A rented server is always held, because it is only there
// for the queue.
func (s *service) queueServerAsk(w http.ResponseWriter, r *http.Request) error {
	if !s.gameServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	var input struct {
		Address, Instance string
		Idle              bool
		Protocol          int
	}
	if e := body(w, r, &input); e != nil {
		return e
	}
	host, port, e := net.SplitHostPort(input.Address)
	if n, bad := strconv.Atoi(port); e != nil || bad != nil || host == "" || n < 1 || n > 65535 || len(input.Address) > 80 {
		return fail(400, "invalid", "A server address is required.")
	}
	q, now, channel := s.ranked, s.now().Unix(), instanceChannel(input.Instance)
	why, _, _ := s.queueOpen(channel, modeUnranked)
	q.mu.Lock()
	defer q.mu.Unlock()
	extra, state := s.extraAt(remote(r))
	if why != "" || state == extraRemoving {
		delete(q.servers, input.Address)
		respond(w, 200, map[string]any{"open": false, "match": "", "wanted": false})
		return nil
	}
	server := q.servers[input.Address]
	if server == nil {
		server = &queueServer{address: input.Address}
		q.servers[input.Address] = server
	}
	// A replacement server at the same address must never inherit an
	// assignment made for a different build.
	if server.handoff == nil || server.protocol != input.Protocol {
		if server.handoff != nil {
			server.handoff <- false
		}
		server.match, server.handoff = "", nil
	}
	server.protocol = input.Protocol
	server.channel, server.idle, server.seen, server.extra = channel, input.Idle, now, extra != ""
	wanted := false
	if !input.Idle && q.freeServer(channel, now) == nil {
		_, wanted = s.pickMatch(channel, modeUnranked, s.rules.Channels[channel].TeamSize, now)
	}
	respond(w, 200, map[string]any{"open": true, "match": server.match, "wanted": wanted, "held": server.extra || server.held && q.offering(channel), "map": s.rules.Map, "team_size": s.rules.Channels[channel].TeamSize})
	return nil
}

func newUUID() string {
	var b [16]byte
	rand.Read(b[:])
	b[6], b[8] = b[6]&15|64, b[8]&63|128
	return fmt.Sprintf("%x-%x-%x-%x-%x", b[:4], b[4:6], b[6:8], b[8:10], b[10:])
}

// ------------------------------------------------------------ penalties

func penalize(tx *sql.Tx, id, channel, kind string, now, until int64, match string) error {
	_, e := tx.Exec("INSERT INTO ranked_penalties(account_id,channel,kind,at,until,match_id) VALUES(?,?,?,?,?,?)", id, channel, kind, now, until, match)
	return e
}

func penaltiesSince(q queryOne, id, channel, kind string, since int64) (n int, e error) {
	e = q.QueryRow("SELECT COUNT(*) FROM ranked_penalties WHERE account_id=? AND channel=? AND kind=? AND at>?", id, channel, kind, since).Scan(&n)
	return
}

// waitingPenalty finds the wait that keeps a player out of a queue. Leaving
// unranked matches keeps them out of both; ranked waits are for ranked only.
func waitingPenalty(q queryOne, id, channel, mode string, now int64) (kind string, until int64, e error) {
	e = q.QueryRow("SELECT kind,until FROM ranked_penalties WHERE account_id=? AND channel=? AND until>? AND (? OR kind IN('skip','quit')) ORDER BY until DESC LIMIT 1", id, channel, now, mode == modeRanked).Scan(&kind, &until)
	if errors.Is(e, sql.ErrNoRows) {
		e = nil
	}
	return
}

// missedAccept makes someone who didn't accept wait: 5 minutes, then twice as
// long each time within a day. Unranked starts at one minute.
func (s *service) missedAccept(tx *sql.Tx, id, channel, mode string) error {
	now, kind, rule := s.now().Unix(), "accept", s.rules.MissedAccept
	if mode == modeUnranked {
		kind, rule = "skip", s.rules.Unranked.MissedAccept
	}
	n, e := penaltiesSince(tx, id, channel, kind, now-rule.ForgetHours*3600)
	if e != nil {
		return e
	}
	return penalize(tx, id, channel, kind, now, now+rule.WaitMinutes*60<<min(n, 8), "")
}

// quitUnranked makes someone who left an unranked match wait. It costs no
// points.
func (s *service) quitUnranked(tx *sql.Tx, id, channel, match string) error {
	now, rule := s.now().Unix(), s.rules.Unranked.Leaver
	n, e := penaltiesSince(tx, id, channel, "quit", now-rule.ForgetDays*86400)
	if e != nil {
		return e
	}
	return penalize(tx, id, channel, "quit", now, now+60*rule.WaitsMinutes[min(n, len(rule.WaitsMinutes)-1)], match)
}

// banLeaver makes someone who left a ranked match wait, longer each time.
func (s *service) banLeaver(tx *sql.Tx, id, channel, match string) error {
	now, rule := s.now().Unix(), s.rules.Leaver
	n, e := penaltiesSince(tx, id, channel, "left", now-rule.ForgetDays*86400)
	if e != nil {
		return e
	}
	return penalize(tx, id, channel, "left", now, now+60*rule.BansMinutes[min(n, len(rule.BansMinutes)-1)], match)
}

// losePoints takes points outside of a match result, such as for leaving.
func (s *service) losePoints(tx *sql.Tx, id, channel string, season int, points float64, match, outcome string) error {
	p, e := s.rankedPlayer(tx, id, channel, season)
	if e != nil {
		return e
	}
	before := p
	p.Rating -= points
	s.rules.settle(&p)
	if e = writeRanked(tx, id, channel, season, p); e != nil {
		return e
	}
	return s.keepResult(tx, id, channel, season, match, outcome, before, p)
}

func (s *service) keepResult(tx *sql.Tx, id, channel string, season int, match, outcome string, before, after rankedPlayer) error {
	_, e := tx.Exec("INSERT INTO ranked_results(match_id,account_id,channel,season,at,outcome,before,after,rank_before,rank_after,placements_left) VALUES(?,?,?,?,?,?,?,?,?,?,?)", match, id, channel, season, s.now().Unix(), outcome, before.Rating, after.Rating, before.Rank, after.Rank, max(0, after.Placements-after.Matches))
	return e
}

// ------------------------------------------------------------ queue

// leaveQueue takes an entry out. An offer it was in must be broken up first.
func (q *rankedQueue) leaveQueue(entry *rankedEntry) {
	for _, id := range entry.accounts {
		if k := rankedKey(entry.channel, id); q.waiting[k] == entry {
			delete(q.waiting, k)
		}
	}
}

// breakOffer ends an offer that not everyone accepted. The players who missed
// it leave the queue with a wait; everyone else keeps their place.
func (s *service) breakOffer(ctx context.Context, o *rankedOffer, missed []string) error {
	q := s.ranked
	for _, entry := range o.entries() {
		entry.offer = nil
		for _, id := range entry.accounts {
			if slices.Contains(missed, id) {
				q.leaveQueue(entry)
				for _, other := range entry.accounts {
					note := "missed"
					if !slices.Contains(missed, other) {
						note = "pair_missed"
					}
					q.notes[rankedKey(o.channel, other)] = note
				}
				break
			}
		}
		if q.waiting[rankedKey(o.channel, entry.accounts[0])] == entry {
			for _, id := range entry.accounts {
				q.notes[rankedKey(o.channel, id)] = "kept"
			}
		}
	}
	if len(missed) == 0 {
		return nil
	}
	return s.transact(ctx, func(tx *sql.Tx) error {
		for _, id := range missed {
			if e := s.missedAccept(tx, id, o.channel, o.mode); e != nil {
				return e
			}
		}
		return nil
	})
}

// rankedTick runs the queue once: drops players who closed the game, ends
// offers that ran out, makes new ones and gives up on lost matches.
func (s *service) rankedTick(ctx context.Context) error {
	q, now := s.ranked, s.now().Unix()
	open := map[string]bool{}
	for channel := range s.rules.Channels {
		for _, mode := range []string{modeRanked, modeUnranked} {
			why, _, _ := s.queueOpen(channel, mode)
			open[channel+" "+mode] = why == ""
		}
	}
	q.mu.Lock()
	defer q.mu.Unlock()
	var failed error
	for _, entry := range q.waiting {
		if (entry.offer == nil || !entry.offer.starting) && !q.compatible(entry, q.protocol(entry.channel, now)) {
			if entry.offer != nil {
				if e := s.breakOffer(ctx, entry.offer, nil); e != nil {
					return e
				}
			}
			q.leaveQueue(entry)
			for _, id := range entry.accounts {
				q.notes[rankedKey(entry.channel, id)] = "update"
			}
			continue
		}
		if entry.offer != nil {
			continue
		}
		for _, id := range entry.accounts {
			if now-q.seen[rankedKey(entry.channel, id)] > s.rules.Queue.GoneSeconds {
				q.leaveQueue(entry)
				for _, other := range entry.accounts {
					q.notes[rankedKey(entry.channel, other)] = "gone"
				}
				break
			}
		}
		if !open[entry.channel+" "+entry.mode] {
			q.leaveQueue(entry)
			for _, id := range entry.accounts {
				q.notes[rankedKey(entry.channel, id)] = "closed"
			}
		}
	}
	for _, entry := range q.waiting {
		o := entry.offer
		if o == nil || o.starting || now < o.until {
			continue
		}
		missed := []string{}
		for _, e := range o.entries() {
			for _, id := range e.accounts {
				if !o.accepted[id] {
					missed = append(missed, id)
				}
			}
		}
		if e := s.breakOffer(ctx, o, missed); e != nil {
			failed = e
		}
	}
	for channel, c := range s.rules.Channels {
		if k := channel + " " + modeRanked; open[k] && now >= q.hold[k] {
			for s.offerMatch(channel, modeRanked, c.TeamSize, now) {
			}
		}
		// One at a time: the offer below needs the free server.
		if k := channel + " " + modeUnranked; open[k] && now >= q.hold[k] && !q.offering(channel) {
			if free := q.freeServer(channel, now); free != nil && s.offerMatch(channel, modeUnranked, c.TeamSize, now) {
				for _, server := range q.servers {
					if server.channel == channel {
						server.held = server == free
					}
				}
			}
		}
	}
	for k, at := range q.seen {
		if now-at > 600 && q.waiting[k] == nil {
			delete(q.seen, k)
			delete(q.client, k)
			delete(q.notes, k)
			q.leaveParty(k)
		}
	}
	for address, server := range q.servers {
		if now-server.seen > 3600 {
			delete(q.servers, address)
		}
	}
	for k, invite := range q.invites {
		if now >= invite.until {
			delete(q.invites, k)
		}
	}
	if now < q.sweep {
		return failed
	}
	q.sweep = now + 60
	// Too long without a result, or without a word from its server: the match
	// is gone, so its players may queue again. A late report still counts.
	_, e := s.db.ExecContext(ctx, "UPDATE ranked_matches SET state='expired',ended_at=? WHERE state='live' AND (created_at<? OR seen_at<?)", now, now-s.rules.Queue.ResultMinutes*60, now-s.rules.Queue.SilentSeconds)
	return errors.Join(failed, e)
}

// offering says whether an unranked match is waiting for its players.
func (q *rankedQueue) offering(channel string) bool {
	for _, entry := range q.waiting {
		if entry.channel == channel && entry.mode == modeUnranked && entry.offer != nil {
			return true
		}
	}
	return false
}

// leaveParty takes one player out of their party. The next one leads if it was
// the leader, and a party of one is no party.
func (q *rankedQueue) leaveParty(key string) {
	party := q.parties[key]
	if party == nil {
		return
	}
	channel, account, _ := strings.Cut(key, " ")
	delete(q.parties, key)
	party.members = slices.DeleteFunc(party.members, func(id string) bool { return id == account })
	if len(party.members) == 1 {
		delete(q.parties, rankedKey(channel, party.members[0]))
	}
}

// offerMatch makes one match from the queue, if it can.
func (s *service) offerMatch(channel, mode string, size int, now int64) bool {
	teams, ok := s.pickMatch(channel, mode, size, now)
	if !ok {
		return false
	}
	if now%2 == 1 { // neither color goes to the stronger side every time
		teams[0], teams[1] = teams[1], teams[0]
	}
	offer := &rankedOffer{channel: channel, mode: mode, teams: teams, until: now + s.rules.Queue.AcceptSeconds, shown: map[string]bool{}, accepted: map[string]bool{}}
	for _, entry := range offer.entries() {
		entry.offer = offer
	}
	return true
}

// pickMatch starts from the player who has waited longest and takes the
// closest ratings around them. How far apart they may be grows with the wait.
// An unranked match may leave seats to bots after a long wait.
func (s *service) pickMatch(channel, mode string, size int, now int64) (teams [2][]*rankedEntry, ok bool) {
	ready := []*rankedEntry{}
	for _, entry := range s.ranked.waiting {
		if entry.channel == channel && entry.mode == mode && entry.offer == nil && !slices.Contains(ready, entry) {
			ready = append(ready, entry)
		}
	}
	slices.SortFunc(ready, func(a, b *rankedEntry) int {
		return cmp.Or(cmp.Compare(a.since, b.since), strings.Compare(a.accounts[0], b.accounts[0]))
	})
	spread, perMinute := s.rules.Queue.Spread, s.rules.Queue.SpreadPerMinute
	if mode == modeUnranked {
		spread, perMinute = s.rules.Unranked.Spread, s.rules.Unranked.SpreadPerMinute
	}
	for _, anchor := range ready {
		wait := max(int64(0), now-anchor.since)
		limit := spread + perMinute*float64(wait)/60
		near := []*rankedEntry{}
		for _, entry := range ready {
			if math.Abs(entry.rating-anchor.rating) <= limit {
				near = append(near, entry)
			}
		}
		slices.SortStableFunc(near, func(a, b *rankedEntry) int {
			if a == anchor || b == anchor {
				return map[bool]int{true: -1, false: 1}[a == anchor]
			}
			return cmp.Compare(math.Abs(a.rating-anchor.rating), math.Abs(b.rating-anchor.rating))
		})
		if picked := fullMatch(near, size, limit); picked != nil {
			return splitTeams(picked, size, true)
		}
		if mode != modeUnranked || wait < s.rules.Unranked.BotsAfterSeconds {
			continue
		}
		picked, players := []*rankedEntry{}, 0
		for _, entry := range near {
			if _, fits := splitTeams(append(slices.Clone(picked), entry), size, false); fits {
				picked, players = append(picked, entry), players+len(entry.accounts)
			}
		}
		if players >= min(s.rules.Unranked.MinPlayers, 2*size) {
			return splitTeams(picked, size, false)
		}
	}
	return teams, false
}

// fullMatch picks entries that fill both teams exactly, the first of near
// included. Parties can't be split, so it goes through the ways to build a team
// from party sizes and keeps the one with the closest ratings.
func fullMatch(near []*rankedEntry, size int, limit float64) []*rankedEntry {
	bySize := map[int][]*rankedEntry{}
	for _, entry := range near {
		bySize[len(entry.accounts)] = append(bySize[len(entry.accounts)], entry)
	}
	ways := teamShapes(size, size)
	best, closest := []*rankedEntry(nil), limit
	for i, a := range ways {
		for _, b := range ways[i:] {
			need := map[int]int{}
			for _, n := range slices.Concat(a, b) {
				need[n]++
			}
			if need[len(near[0].accounts)] == 0 {
				continue
			}
			picked, low, high := []*rankedEntry{}, near[0].rating, near[0].rating
			for n, count := range need {
				if len(bySize[n]) < count {
					picked = nil
					break
				}
				for _, entry := range bySize[n][:count] {
					picked = append(picked, entry)
					low, high = min(low, entry.rating), max(high, entry.rating)
				}
			}
			if picked != nil && high-low > limit && best == nil {
				// Any fitting group has a lowest rating at or below the
				// anchor. Try each such window before rejecting the shape.
				for _, floor := range near {
					if floor.rating > near[0].rating {
						continue
					}
					group := []*rankedEntry{}
					lo, hi := near[0].rating, near[0].rating
					for n, count := range need {
						for _, entry := range bySize[n] {
							if entry.rating < floor.rating || entry.rating-floor.rating > limit {
								continue
							}
							group = append(group, entry)
							lo, hi = min(lo, entry.rating), max(hi, entry.rating)
							count--
							if count == 0 {
								break
							}
						}
						if count > 0 {
							break
						}
					}
					if len(group) == len(picked) {
						picked, low, high = group, lo, hi
						break
					}
				}
			}
			if picked != nil && (high-low < closest || best == nil && high-low <= closest) {
				best, closest = picked, high-low
			}
		}
	}
	return best
}

// teamShapes lists the ways to fill seats with parties of at most largest.
func teamShapes(seats, largest int) (out [][]int) {
	if seats == 0 {
		return [][]int{{}}
	}
	for n := min(seats, largest); n > 0; n-- {
		for _, rest := range teamShapes(seats-n, n) {
			out = append(out, append([]int{n}, rest...))
		}
	}
	return
}

// splitTeams finds the most even teams that keep every party together. A full
// match needs every seat taken; otherwise bots get what is left, and an equal
// number of players on both sides comes first.
func splitTeams(entries []*rankedEntry, size int, full bool) (teams [2][]*rankedEntry, ok bool) {
	total, players := 0., 0
	for _, entry := range entries {
		total += entry.rating * float64(len(entry.accounts))
		players += len(entry.accounts)
	}
	best, pick := math.Inf(1), uint(0)
	if full && players != 2*size {
		return
	}
	for mask := uint(0); mask < 1<<len(entries); mask++ {
		if bits.OnesCount(mask) > size || mask&1 == 0 { // the first entry is always on team 0
			continue
		}
		seats, sum := 0, 0.
		for i, entry := range entries {
			if mask>>i&1 == 1 {
				seats += len(entry.accounts)
				sum += entry.rating * float64(len(entry.accounts))
			}
		}
		if seats > size || players-seats > size {
			continue
		}
		uneven := math.Abs(float64(2*seats - players))
		// With uneven sides the sums say little, so compare their averages.
		gap := math.Abs(2*sum - total)
		if uneven > 0 {
			gap = math.Abs(sum/float64(seats) - (total-sum)/float64(max(1, players-seats)))
		}
		if gap += uneven * 1e6; gap < best {
			best, pick, ok = gap, mask, true
		}
	}
	for i, entry := range entries {
		teams[1-int(pick>>i&1)] = append(teams[1-int(pick>>i&1)], entry)
	}
	return
}

// beginMatch stores the match and starts a server for it. Everyone accepted.
func (s *service) beginMatch(o *rankedOffer) error {
	id, now, season := newUUID(), s.now().Unix(), s.rules.Season.Number
	if o.mode == modeUnranked {
		season = normalSeason
	}
	e := s.transact(context.Background(), func(tx *sql.Tx) error {
		if _, e := tx.Exec("INSERT INTO ranked_matches(id,channel,season,state,created_at) VALUES(?,?,?,'starting',?)", id, o.channel, season, now); e != nil {
			return e
		}
		for t, team := range o.teams {
			seat := 0
			for i, entry := range team {
				for _, account := range entry.accounts {
					pair := 0
					if len(entry.accounts) > 1 {
						pair = 1 + i
					}
					if _, e := tx.Exec("INSERT INTO ranked_seats VALUES(?,?,?,?,?)", id, account, t, seat, pair); e != nil {
						return e
					}
					seat++
				}
			}
		}
		return nil
	})
	if e != nil {
		return e
	}
	go s.finishStart(o, id)
	return nil
}

// finishStart waits for the match server. If none starts, everyone goes back
// to the queue with the time they already waited.
func (s *service) finishStart(o *rankedOffer, id string) {
	var address string
	var e error
	if o.mode == modeUnranked {
		address, e = s.startUnrankedMatch(o, id)
	} else {
		address, e = s.ranked.start(context.Background(), o.channel, id)
	}
	now := s.now().Unix()
	s.ranked.mu.Lock()
	defer s.ranked.mu.Unlock()
	if e == nil {
		_, e = s.db.Exec("UPDATE ranked_matches SET state='live',created_at=?,seen_at=?,address=? WHERE id=?", now, now, address, id)
	}
	if e == nil {
		for _, entry := range o.entries() {
			s.ranked.leaveQueue(entry)
		}
		return
	}
	log.Print(o.mode, " match did not start: ", e)
	if _, e = s.db.Exec("UPDATE ranked_matches SET state='cancelled',ended_at=?,note='no_server' WHERE id=?", now, id); e != nil {
		log.Print("ranked match could not be cancelled")
	}
	s.ranked.hold[o.channel+" "+o.mode] = now + 30
	for _, entry := range o.entries() {
		entry.offer = nil
		for _, account := range entry.accounts {
			s.ranked.seen[rankedKey(o.channel, account)] = now
			s.ranked.notes[rankedKey(o.channel, account)] = "no_server"
		}
	}
}

// ------------------------------------------------------------ player routes

type liveMatch struct{ id, address, mode string }

func currentMatch(q queryOne, id, channel string) (liveMatch, error) {
	var m liveMatch
	var season int
	e := q.QueryRow("SELECT m.id,m.address,m.season FROM ranked_seats p JOIN ranked_matches m ON m.id=p.match_id WHERE p.account_id=? AND m.channel=? AND m.state='live' ORDER BY m.created_at DESC LIMIT 1", id, channel).Scan(&m.id, &m.address, &season)
	if errors.Is(e, sql.ErrNoRows) {
		e = nil
	}
	m.mode = modeRanked
	if season == normalSeason {
		m.mode = modeUnranked
	}
	return m, e
}

func (s *service) standing(p rankedPlayer) map[string]any {
	out := map[string]any{"placed": p.placed(), "matches": p.Matches, "wins": p.Wins, "placements": p.Placements, "placements_left": max(0, p.Placements-p.Matches), "rank": -1, "step": 0, "rating": 0, "best": -1}
	if p.placed() {
		out["rank"], out["step"], out["best"] = p.Rank, s.rules.step(p.Rank, p.Rating), p.Peak
		out["rating"] = int(math.Round(p.Rating))
	}
	return out
}

// lastRanked is the player's newest result, for the post-game screen. Points
// stay hidden during placements.
func (s *service) lastRanked(q queryOne, id, channel string) (any, error) {
	var match, outcome string
	var before, after float64
	var from, to, left int
	e := q.QueryRow("SELECT match_id,outcome,before,after,rank_before,rank_after,placements_left FROM ranked_results WHERE account_id=? AND channel=? AND season=? ORDER BY id DESC LIMIT 1", id, channel, s.rules.Season.Number).Scan(&match, &outcome, &before, &after, &from, &to, &left)
	if errors.Is(e, sql.ErrNoRows) {
		return nil, nil
	}
	if e != nil {
		return nil, e
	}
	out := map[string]any{"match": match, "outcome": outcome, "placements_left": left, "rank_before": from, "rank": to, "step_before": s.rules.step(from, before), "step": s.rules.step(to, after)}
	if from >= 0 {
		out["points"] = int(math.Round(after)) - int(math.Round(before))
	}
	if to >= 0 {
		out["rating"] = int(math.Round(after))
	}
	return out, nil
}

func (s *service) rankedReply(a account, channel string) (map[string]any, error) {
	now := s.now().Unix()
	c := s.rules.Channels[channel]
	why, message, change := s.rankedOpen(channel)
	player, e := s.rankedPlayer(s.db, a.ID, channel, s.rules.Season.Number)
	if e != nil {
		return nil, e
	}
	level, e := s.accountLevel(s.db, a.ID, channel)
	if e != nil {
		return nil, e
	}
	kind, until, e := waitingPenalty(s.db, a.ID, channel, modeRanked, now)
	if e != nil {
		return nil, e
	}
	quit, quitUntil, e := waitingPenalty(s.db, a.ID, channel, modeUnranked, now)
	if e != nil {
		return nil, e
	}
	last, e := s.lastRanked(s.db, a.ID, channel)
	if e != nil {
		return nil, e
	}
	hours := s.rules.Hours
	out := map[string]any{
		"open": why == "", "closed": why, "message": message, "change_at": change, "now": now,
		"hours":  map[string]any{"any": c.AnyHour, "days": hours.Days, "from": hours.From, "to": hours.To},
		"season": s.rules.Season, "ranks": s.rules.Ranks, "you": s.standing(player),
		"level": level, "entry_level": c.EntryLevel, "penalty": kind, "penalty_until": until, "last": last,
	}
	q, k := s.ranked, rankedKey(channel, a.ID)
	q.mu.Lock()
	defer q.mu.Unlock()
	// finishStart moves a player from waiting to live under this same lock.
	match, e := currentMatch(s.db, a.ID, channel)
	if e != nil {
		return nil, e
	}
	q.seen[k] = now
	searching := map[string]int{} // every player has their own key
	for _, entry := range q.waiting {
		if entry.channel == channel && entry.offer == nil {
			searching[entry.mode]++
		}
	}
	why, message, _ = s.queueOpen(channel, modeUnranked)
	out["unranked"] = map[string]any{
		"open": why == "", "message": message, "searching": searching[modeUnranked], "penalty": quit, "penalty_until": quitUntil,
		"party": s.rules.Unranked.Party, "bots_after": s.rules.Unranked.BotsAfterSeconds, "server_free": q.freeServer(channel, now) != nil, "server_starting": s.extraStartingOn(channel),
	}
	queue := map[string]any{"state": "idle", "mode": modeRanked, "searching": searching[modeRanked]}
	if entry := q.waiting[k]; entry != nil {
		queue["state"], queue["mode"], queue["searching"], queue["since"] = "queued", entry.mode, searching[entry.mode], entry.since
		if o := entry.offer; o != nil {
			o.shown[a.ID] = true
			queue["state"], queue["until"], queue["accepted"], queue["count"], queue["needed"] = "found", o.until, o.accepted[a.ID], len(o.accepted), o.players()
			queue["bots"] = 2*c.TeamSize - o.players()
			if o.starting {
				queue["state"] = "starting"
			}
		}
	} else if match.id != "" {
		queue["state"], queue["mode"], queue["match"], queue["address"] = "ready", match.mode, match.id, match.address
	}
	if note := q.notes[k]; note != "" {
		queue["note"] = note
		delete(q.notes, k)
	}
	out["queue"] = queue
	pair := map[string]any{"friend": "", "leader": true, "invite": "", "members": []string{}}
	name := func(id string) string {
		other, e := s.getAccount(s.db, id)
		if e != nil {
			return "a friend"
		}
		return other.Name
	}
	if p := q.parties[k]; p != nil {
		members := []string{}
		for _, id := range p.members {
			members = append(members, name(id))
			if id != a.ID && pair["friend"] == "" {
				pair["friend"] = members[len(members)-1]
			}
		}
		pair["members"], pair["leader"] = members, a.ID == p.members[0]
	} else if invite, ok := q.invites[k]; ok && now < invite.until && now-q.seen[rankedKey(channel, invite.from)] <= s.rules.Queue.GoneSeconds {
		pair["invite"] = name(invite.from)
	}
	out["pair"] = pair
	return out, nil
}

func (s *service) rankedStatus(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	protocol, _ := strconv.Atoi(r.URL.Query().Get("protocol"))
	s.ranked.mu.Lock()
	s.ranked.client[rankedKey(channel, a.ID)] = protocol
	s.ranked.mu.Unlock()
	out, e := s.rankedReply(a, channel)
	if e == nil {
		respond(w, 200, out)
	}
	return e
}

// rankedAct runs one player action and answers with the new status.
func (s *service) rankedAct(fn func(context.Context, account, string, *http.Request, http.ResponseWriter) error) endpoint {
	return func(w http.ResponseWriter, r *http.Request) error {
		a, channel, e := s.player(s.db, r)
		if e != nil {
			return e
		}
		if e = fn(r.Context(), a, channel, r, w); e != nil {
			return e
		}
		out, e := s.rankedReply(a, channel)
		if e == nil {
			respond(w, 200, out)
		}
		return e
	}
}

// mayQueue says why a player can't queue. other is true when it is about
// someone in their party.
func (s *service) mayQueue(id, channel, mode string, other bool) (rankedPlayer, error) {
	who, has := "You", "have"
	if other {
		who, has = "Your friend", "has"
	}
	now, season := s.now().Unix(), s.rules.Season.Number
	if mode == modeUnranked {
		season = normalSeason
	}
	p, e := s.rankedPlayer(s.db, id, channel, season)
	if e != nil {
		return p, e
	}
	account, e := s.getAccount(s.db, id)
	if e != nil {
		return p, e
	}
	if e = account.check(now); e != nil {
		return p, e
	}
	if channel == "dev" && !account.Dev {
		return p, fail(403, "forbidden", "The queues on DEV are for DEV Testers.")
	}
	level, e := s.accountLevel(s.db, id, channel)
	if e != nil {
		return p, e
	}
	if need := s.rules.Channels[channel].EntryLevel; mode == modeRanked && level < need {
		return p, fail(403, "level", fmt.Sprintf("Ranked opens at account level %d. %s %s level %d.", need, who, map[bool]string{true: "is", false: "are"}[other], level))
	}
	_, until, e := waitingPenalty(s.db, id, channel, mode, now)
	if e != nil {
		return p, e
	}
	if until > 0 {
		return p, fail(403, "penalty", fmt.Sprintf("%s %s to wait %s before the next match.", who, has, waitText(until-now)))
	}
	match, e := currentMatch(s.db, id, channel)
	if e == nil && match.id != "" {
		e = fail(409, "in_match", fmt.Sprintf("%s still %s a match running.", who, has))
	}
	return p, e
}

func waitText(seconds int64) string {
	minutes := (seconds + 59) / 60
	switch {
	case minutes == 1:
		return "1 minute"
	case minutes < 120:
		return fmt.Sprintf("%d minutes", minutes)
	case minutes < 2880:
		return fmt.Sprintf("%d hours", (minutes+59)/60)
	}
	return fmt.Sprintf("%d days", (minutes+1439)/1440)
}

// rankedJoin queues a player and their party. The body names the queue; without
// one it is ranked.
func (s *service) rankedJoin(_ context.Context, a account, channel string, r *http.Request, w http.ResponseWriter) error {
	input := struct {
		Mode     string
		Protocol int
	}{Mode: modeRanked}
	if r.ContentLength != 0 {
		if e := body(w, r, &input); e != nil {
			return e
		}
	}
	mode := cmp.Or(input.Mode, modeRanked)
	if mode != modeRanked && mode != modeUnranked {
		return bad()
	}
	if why, message, _ := s.queueOpen(channel, mode); why != "" {
		return fail(403, why, message)
	}
	q, k, now := s.ranked, rankedKey(channel, a.ID), s.now().Unix()
	q.mu.Lock()
	defer q.mu.Unlock()
	if q.waiting[k] != nil {
		return nil
	}
	accounts := []string{a.ID}
	if party := q.parties[k]; party != nil {
		if party.members[0] != a.ID {
			return fail(409, "not_leader", "The party leader starts the queue.")
		}
		if mode == modeRanked && len(party.members) > 2 {
			return fail(409, "party_size", "Ranked is for one or two players. Bigger parties can play unranked.")
		}
		if len(party.members) > s.rules.Channels[channel].TeamSize {
			return fail(409, "party_size", "Your party doesn't fit in one team.")
		}
		for _, id := range party.members[1:] {
			if now-q.seen[rankedKey(channel, id)] > s.rules.Queue.GoneSeconds {
				return fail(409, "friend_away", "Someone in your party isn't in the main menu.")
			}
		}
		accounts = slices.Clone(party.members)
	}
	entry := &rankedEntry{channel: channel, mode: mode, accounts: accounts, since: now}
	q.client[k] = input.Protocol
	if !q.compatible(entry, q.protocol(channel, now)) {
		return fail(409, "update", "Update the game in the launcher to queue.")
	}
	players := []rankedPlayer{}
	for i, id := range accounts {
		p, e := s.mayQueue(id, channel, mode, i > 0)
		if e != nil {
			return e
		}
		players = append(players, p)
		entry.rating += p.Rating / float64(len(accounts))
	}
	if mode == modeRanked && len(players) == 2 {
		apart := s.rules.rankAt(players[0].Rating) - s.rules.rankAt(players[1].Rating)
		if max(apart, -apart) > s.rules.Queue.PairRanksApart {
			return fail(409, "ranks_apart", "You and your friend are too far apart in rank to queue together.")
		}
	}
	for _, id := range accounts {
		q.waiting[rankedKey(channel, id)] = entry
		delete(q.notes, rankedKey(channel, id))
	}
	q.seen[k] = now
	return nil
}

func (s *service) rankedLeave(ctx context.Context, a account, channel string, r *http.Request, w http.ResponseWriter) error {
	var input struct{ Reason string }
	if r.ContentLength != 0 {
		if e := body(w, r, &input); e != nil {
			return e
		}
	}
	q := s.ranked
	q.mu.Lock()
	defer q.mu.Unlock()
	entry := q.waiting[rankedKey(channel, a.ID)]
	if entry == nil {
		return nil
	}
	if o := entry.offer; o != nil {
		if o.starting || o.accepted[a.ID] {
			return fail(409, "starting", "Your match is already starting.")
		}
		if input.Reason != "cancel" || o.shown[a.ID] {
			return s.breakOffer(ctx, o, []string{a.ID})
		}
		// The offer crossed a Leave Queue request. Preserve everyone else's
		// original queue time, then remove the cancelling party as usual.
		if e := s.breakOffer(ctx, o, nil); e != nil {
			return e
		}
		delete(q.notes, rankedKey(channel, a.ID))
	}
	q.leaveQueue(entry)
	for _, id := range entry.accounts {
		if id != a.ID {
			q.notes[rankedKey(channel, id)] = "pair_left"
		}
	}
	return nil
}

func (s *service) rankedAccept(ctx context.Context, a account, channel string, _ *http.Request, _ http.ResponseWriter) error {
	q := s.ranked
	q.mu.Lock()
	defer q.mu.Unlock()
	entry := q.waiting[rankedKey(channel, a.ID)]
	if entry == nil || entry.offer == nil || s.now().Unix() >= entry.offer.until && !entry.offer.starting {
		return fail(409, "no_offer", "That match is no longer waiting.")
	}
	o := entry.offer
	if !o.starting && o.mode == modeUnranked {
		version := q.protocol(channel, s.now().Unix())
		for _, member := range o.entries() {
			if !q.compatible(member, version) {
				if e := s.breakOffer(ctx, o, nil); e != nil {
					return e
				}
				return fail(409, "update", "Update the game in the launcher to queue.")
			}
		}
	}
	o.accepted[a.ID] = true
	if o.starting || len(o.accepted) < o.players() {
		return nil
	}
	o.starting = true
	if e := s.beginMatch(o); e != nil {
		o.starting = false
		return e
	}
	return nil
}

// rankedPairing invites a friend by name, answers an invite or leaves the
// party. Only the leader invites.
func (s *service) rankedPairing(_ context.Context, a account, channel string, r *http.Request, w http.ResponseWriter) error {
	var input struct{ Action, Name string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	q, k, now := s.ranked, rankedKey(channel, a.ID), s.now().Unix()
	q.mu.Lock()
	defer q.mu.Unlock()
	if q.waiting[k] != nil {
		return fail(409, "queued", "Leave the queue first.")
	}
	switch input.Action {
	case "invite":
		if party := q.parties[k]; party != nil {
			if party.members[0] != a.ID {
				return fail(409, "not_leader", "Only the party leader invites.")
			}
			if len(party.members) >= s.rules.Unranked.Party {
				return fail(409, "party_full", "Your party is full.")
			}
		}
		var friend string
		e := s.db.QueryRow("SELECT id FROM accounts WHERE display_name_lower=?", strings.ToLower(collapse(input.Name))).Scan(&friend)
		if e != nil && !errors.Is(e, sql.ErrNoRows) {
			return e
		}
		if friend == a.ID {
			return fail(400, "invalid", "You can't invite yourself.")
		}
		apart, e := blocked(s.db, a.ID, friend)
		if e != nil {
			return e
		}
		fk := rankedKey(channel, friend)
		if friend == "" || apart || now-q.seen[fk] > s.rules.Queue.GoneSeconds {
			return fail(404, "not_found", "No player with that name is in the main menu right now.")
		}
		if q.parties[fk] != nil || q.waiting[fk] != nil {
			return fail(409, "busy", "That player already has a party or is in the queue.")
		}
		q.invites[fk] = rankedInvite{from: a.ID, to: friend, until: now + 60}
	case "accept":
		invite, ok := q.invites[k]
		delete(q.invites, k)
		fk := rankedKey(channel, invite.from)
		party := q.parties[fk]
		if !ok || now >= invite.until || now-q.seen[fk] > s.rules.Queue.GoneSeconds || q.waiting[fk] != nil || party != nil && (party.members[0] != invite.from || len(party.members) >= s.rules.Unranked.Party) {
			return fail(409, "no_invite", "That invite has run out.")
		}
		q.leaveParty(k)
		if party == nil {
			party = &queueParty{members: []string{invite.from}}
			q.parties[fk] = party
		}
		party.members = append(party.members, a.ID)
		q.parties[k] = party
	case "decline":
		delete(q.invites, k)
	case "leave":
		q.leaveParty(k)
	default:
		return bad()
	}
	return nil
}

// rankedTop lists the best ten players of the last rank.
func (s *service) rankedTop(w http.ResponseWriter, r *http.Request) error {
	channel := r.URL.Query().Get("channel")
	if !settingsChannels[channel] {
		return bad()
	}
	rows := []map[string]any{}
	e := rowsOf(s.db, func(r *sql.Rows) error {
		var name string
		var rating float64
		var matches, wins int
		e := r.Scan(&name, &rating, &matches, &wins)
		rows = append(rows, map[string]any{"name": name, "rating": int(math.Round(rating)), "matches": matches, "wins": wins})
		return e
	}, "SELECT a.display_name,p.rating,p.matches,p.wins FROM ranked_players p JOIN accounts a ON a.id=p.account_id WHERE p.channel=? AND p.season=? AND p.rank=? AND NOT(COALESCE(a.banned_until,0)=-1 OR COALESCE(a.banned_until,0)>?) ORDER BY p.rating DESC,p.wins DESC,a.id LIMIT 10", channel, s.rules.Season.Number, len(s.rules.Ranks)-1, s.now().Unix())
	if e == nil {
		respond(w, 200, map[string]any{"season": s.rules.Season, "top": rows})
	}
	return e
}

// ------------------------------------------------------------ server routes

func (s *service) takeUnranked(id string) error {
	q := s.ranked
	q.mu.Lock()
	defer q.mu.Unlock()
	for _, server := range q.servers {
		if server.match == id {
			if server.handoff != nil {
				server.handoff <- true
				server.handoff = nil
			}
			return nil
		}
	}
	var live bool
	if e := s.db.QueryRow("SELECT EXISTS(SELECT 1 FROM ranked_matches WHERE id=? AND state='live')", id).Scan(&live); e != nil {
		return e
	}
	if !live {
		return fail(404, "not_found", "That ranked match isn't running.")
	}
	return nil
}

// rankedRoster tells a match server who plays where. The server asks again
// every half minute (data/ranked_rules.tres), which shows it is still running.
func (s *service) rankedRoster(w http.ResponseWriter, r *http.Request) error {
	if !s.matchServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	id := r.PathValue("match")
	var channel, state string
	var season int
	e := s.db.QueryRow("SELECT channel,season,state FROM ranked_matches WHERE id=?", id).Scan(&channel, &season, &state)
	if errors.Is(e, sql.ErrNoRows) || e == nil && state != "starting" && state != "live" {
		return fail(404, "not_found", "That ranked match isn't running.")
	}
	if e != nil {
		return e
	}
	type seat struct {
		Account string `json:"account"`
		Name    string `json:"name"`
		Team    int    `json:"team"`
		Seat    int    `json:"seat"`
		Pair    int    `json:"pair"`
		Rank    int    `json:"rank"`
		Step    int    `json:"step"`
	}
	seats := []seat{}
	e = rowsOf(s.db, func(r *sql.Rows) error {
		var p seat
		e := r.Scan(&p.Account, &p.Name, &p.Team, &p.Seat, &p.Pair)
		seats = append(seats, p)
		return e
	}, "SELECT p.account_id,a.display_name,p.team,p.seat,p.pair FROM ranked_seats p JOIN accounts a ON a.id=p.account_id WHERE p.match_id=? ORDER BY p.team,p.seat", id)
	if e != nil {
		return e
	}
	for i := range seats {
		seats[i].Rank = -1
		if season == normalSeason {
			continue
		}
		p, e := s.rankedPlayer(s.db, seats[i].Account, channel, season)
		if e != nil {
			return e
		}
		if p.placed() {
			seats[i].Rank, seats[i].Step = p.Rank, s.rules.step(p.Rank, p.Rating)
		}
	}
	if _, e = s.db.Exec("UPDATE ranked_matches SET seen_at=? WHERE id=?", s.now().Unix(), id); e != nil {
		return e
	}
	held := []string{}
	if season == normalSeason {
		// Serialize the first roster delivery with the handoff timeout.
		// Later live heartbeats no longer need a pending assignment.
		if state == "starting" {
			if e := s.takeUnranked(id); e != nil {
				return e
			}
		}
	} else {
		held = s.heldVoyagers(channel, s.now().Unix())
	}
	respond(w, 200, map[string]any{"match": id, "seats": seats, "held": held})
	return nil
}

// rankedCancel ends a match without a result. In one that never got going the
// players named lose a few points and wait. When a match emptied out, those
// who were away long enough count as leavers. Nobody else's rating changes.
func (s *service) rankedCancel(w http.ResponseWriter, r *http.Request) error {
	if !s.matchServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	var input struct {
		Reason   string
		Accounts []string
		Away     map[string]float64
	}
	if e := body(w, r, &input); e != nil {
		return e
	}
	id, now := r.PathValue("match"), s.now().Unix()
	e := s.transact(r.Context(), func(tx *sql.Tx) error {
		var channel, state string
		var season int
		e := tx.QueryRow("SELECT channel,season,state FROM ranked_matches WHERE id=?", id).Scan(&channel, &season, &state)
		if errors.Is(e, sql.ErrNoRows) {
			return fail(404, "not_found", "Unknown ranked match.")
		}
		if e != nil || state != "live" && state != "starting" {
			return e // a repeat changes nothing
		}
		if _, e = tx.Exec("UPDATE ranked_matches SET state='cancelled',ended_at=?,note=? WHERE id=?", now, clip(input.Reason, 40), id); e != nil {
			return e
		}
		for account, seconds := range input.Away {
			if seconds > s.rules.Leaver.AwaySeconds && !slices.Contains(input.Accounts, account) {
				input.Accounts = append(input.Accounts, account)
			}
		}
		for _, account := range input.Accounts {
			var seated int
			if e = tx.QueryRow("SELECT COUNT(*) FROM ranked_seats WHERE match_id=? AND account_id=?", id, account).Scan(&seated); e != nil {
				return e
			}
			if seated == 0 {
				continue
			}
			if season == normalSeason {
				if e = s.quitUnranked(tx, account, channel, id); e != nil {
					return e
				}
				continue
			}
			if input.Away[account] > s.rules.Leaver.AwaySeconds {
				if e = s.losePoints(tx, account, channel, season, s.rules.Leaver.Points, id, "left"); e == nil {
					e = s.banLeaver(tx, account, channel, id)
				}
				if e != nil {
					return e
				}
				continue
			}
			if e = s.losePoints(tx, account, channel, season, s.rules.DraftLeaver.Points, id, "left_draft"); e != nil {
				return e
			}
			if e = penalize(tx, account, channel, "draft", now, now+s.rules.DraftLeaver.WaitMinutes*60, id); e != nil {
				return e
			}
		}
		return nil
	})
	if e == nil {
		respond(w, 200, map[string]string{"match": id})
	}
	return e
}

func clip(s string, n int) string { return s[:min(len(s), n)] }

// rankedReport is the part of a match report a ranked server adds.
type rankedReport struct {
	Match string             `json:"match"`
	Away  map[string]float64 `json:"away"` // seconds each account was gone
}

// rateMatch applies a reported match, inside the transaction that stores it.
// Teams come from this service's own roster, never from the report.
func (s *service) rateMatch(tx *sql.Tx, m report) error {
	if m.Ranked.Match == "" {
		return s.rateNormal(tx, m)
	}
	id, now := m.Ranked.Match, s.now().Unix()
	var channel, state string
	var season int
	e := tx.QueryRow("SELECT channel,season,state FROM ranked_matches WHERE id=?", id).Scan(&channel, &season, &state)
	if errors.Is(e, sql.ErrNoRows) {
		return nil
	}
	// A report that arrives late, after the wait for it ran out, still counts.
	if e != nil || state != "live" && state != "expired" {
		return e
	}
	if m.Winner != 0 && m.Winner != 1 {
		_, e = tx.Exec("UPDATE ranked_matches SET state='cancelled',ended_at=?,note='no_winner' WHERE id=?", now, id)
		return e
	}
	if season == normalSeason {
		return s.finishUnranked(tx, m, channel)
	}
	type seat struct {
		id           string
		team, pair   int
		left         bool
		before, then rankedPlayer
	}
	seats := []*seat{}
	e = rowsOf(tx, func(r *sql.Rows) error {
		p := &seat{}
		e := r.Scan(&p.id, &p.team, &p.pair)
		seats = append(seats, p)
		return e
	}, "SELECT account_id,team,pair FROM ranked_seats WHERE match_id=? ORDER BY team,seat", id)
	if e != nil {
		return e
	}
	var teams [2][]*rankedPlayer
	short := [2]bool{} // the team had a leaver
	for _, p := range seats {
		if p.before, e = s.rankedPlayer(tx, p.id, channel, season); e != nil {
			return e
		}
		p.then, p.left = p.before, m.Ranked.Away[p.id] > s.rules.Leaver.AwaySeconds
		short[p.team] = short[p.team] || p.left
		teams[p.team] = append(teams[p.team], &p.then)
	}
	// Account deletion can leave an expired match with a partial roster.
	if len(teams[0]) == 0 || len(teams[0]) != len(teams[1]) || len(teams[0]) != s.rules.Channels[channel].TeamSize {
		_, e = tx.Exec("UPDATE ranked_matches SET state='cancelled',ended_at=?,note='incomplete_roster' WHERE id=?", now, id)
		return e
	}
	s.rules.rate(teams, m.Winner)
	// What losing would have cost, for leavers on the winning team.
	var lost [2][]*rankedPlayer
	costs := map[string]float64{}
	for _, p := range seats {
		copied := p.before
		lost[p.team] = append(lost[p.team], &copied)
	}
	s.rules.rate(lost, 1-m.Winner)
	at := [2]int{}
	for _, p := range seats {
		costs[p.id] = lost[p.team][at[p.team]].Rating
		at[p.team]++
	}
	for _, p := range seats {
		won := p.team == m.Winner && !p.left
		outcome := "loss"
		switch {
		case p.left:
			outcome = "left"
			if p.team == m.Winner {
				p.then.Rating = costs[p.id]
			}
			p.then.Rating -= s.rules.Leaver.Points
			if e = s.banLeaver(tx, p.id, channel, id); e != nil {
				return e
			}
		case won:
			outcome = "win"
			p.then.Wins++
		case short[p.team]:
			outcome = "short_loss"
			partner := p.pair > 0 && slices.ContainsFunc(seats, func(o *seat) bool { return o != p && o.team == p.team && o.pair == p.pair && o.left })
			if !partner {
				p.then.Rating = p.before.Rating + (p.then.Rating-p.before.Rating)*s.rules.Leaver.TeamLossShare
			}
		}
		p.then.Matches++
		s.rules.settle(&p.then)
		if e = writeRanked(tx, p.id, channel, season, p.then); e != nil {
			return e
		}
		if e = s.keepResult(tx, p.id, channel, season, id, outcome, p.before, p.then); e != nil {
			return e
		}
	}
	_, e = tx.Exec("UPDATE ranked_matches SET state='done',ended_at=?,note='' WHERE id=?", now, id)
	if e == nil && season < s.rules.Season.Number {
		return s.payRankedSeasons(tx)
	}
	return e
}

// finishUnranked closes an unranked match. Only the hidden rating behind the
// queue moves, and leavers wait before their next match.
func (s *service) finishUnranked(tx *sql.Tx, m report, channel string) error {
	seated := []string{}
	e := rowsOf(tx, func(r *sql.Rows) error {
		var id string
		e := r.Scan(&id)
		seated = append(seated, id)
		return e
	}, "SELECT account_id FROM ranked_seats WHERE match_id=?", m.Ranked.Match)
	if e != nil {
		return e
	}
	for _, id := range seated {
		if m.Ranked.Away[id] > s.rules.Leaver.AwaySeconds {
			if e = s.quitUnranked(tx, id, channel, m.Ranked.Match); e != nil {
				return e
			}
		}
	}
	if _, e = tx.Exec("UPDATE ranked_matches SET state='done',ended_at=?,note='' WHERE id=?", s.now().Unix(), m.Ranked.Match); e != nil {
		return e
	}
	return s.rateNormal(tx, m)
}

func (s *service) rankedRoutes(mux *http.ServeMux) {
	for route, fn := range map[string]endpoint{
		"GET /v1/ranked/me":                      s.rankedStatus,
		"GET /v1/ranked/top":                     s.rankedTop,
		"POST /v1/ranked/queue":                  s.rankedAct(s.rankedJoin),
		"POST /v1/ranked/leave":                  s.rankedAct(s.rankedLeave),
		"POST /v1/ranked/accept":                 s.rankedAct(s.rankedAccept),
		"POST /v1/ranked/pair":                   s.rankedAct(s.rankedPairing),
		"GET /v1/ranked/matches/{match}":         s.rankedRoster,
		"POST /v1/ranked/matches/{match}/cancel": s.rankedCancel,
		"POST /v1/ranked/servers":                s.queueServerAsk,
		"GET /admin/servers":                     s.extraAdmin,
		"POST /admin/servers/test":               s.extraTest,
	} {
		mux.HandleFunc(route, handle(fn))
	}
}

// runRanked keeps the queue moving. An empty queue costs one small query.
func (s *service) runRanked(ctx context.Context) {
	tick := time.NewTicker(time.Second)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			if e := s.rankedTick(ctx); e != nil && ctx.Err() == nil {
				log.Print("ranked queue tick failed")
			}
		}
	}
}
