package stream

import (
	"encoding/json"
	"fmt"
	"net"
	"strings"
	"time"
)

// The game sends these twice a second (core/stream_feed.gd).
const (
	feedPort   = 47833
	feedFormat = 1
	feedStale  = 4 * time.Second
)

type matchInfo struct {
	Map        string `json:"map"`
	Mode       string `json:"mode"`
	Time       int    `json:"time"`
	Kills      []int  `json:"kills"`
	Over       bool   `json:"over"`
	Spectating bool   `json:"spectating"`
	Won        *bool  `json:"won,omitempty"`
	Me         *struct {
		ID      string `json:"id"`
		Voyager string `json:"voyager"`
		Title   string `json:"title"`
		Team    int    `json:"team"`
		Level   int    `json:"level"`
		Kills   int    `json:"kills"`
		Deaths  int    `json:"deaths"`
		Assists int    `json:"assists"`
		CS      int    `json:"cs"`
		Alive   bool   `json:"alive"`
	} `json:"me,omitempty"`
}

type packet struct {
	V       int             `json:"v"`
	Channel string          `json:"channel"`
	Version string          `json:"version"`
	Phase   string          `json:"phase"`
	Match   *matchInfo      `json:"match,omitempty"`
	Tips    json.RawMessage `json:"tips,omitempty"`
}

// real is a match against people or bots, not practice, the tutorial or a replay.
func (p packet) real() bool { return p.Phase == "match" || p.Phase == "online match" }

// tracker follows the match from packet to packet. Zero value is ready.
type tracker struct {
	from         string // the address of the game it follows
	last         packet
	at           time.Time
	wins, losses int
	counted      bool // this match's result is in the record
	inMatch      bool
	kills        int
	streak       int // kills close enough together to count as one play
	streakAt     time.Time
}

const (
	streakGap = 10 * time.Second
	// The clip is saved a little after the last kill, so it shows the ending.
	clipDelay = 6 * time.Second
)

// news is what one packet changed.
type news struct {
	entered, left bool
	clip          string // name of a play worth saving
}

func (t *tracker) feed(p packet, now time.Time) news {
	var n news
	real := p.real() && p.Match != nil && !p.Match.Spectating
	// The same match can come back after a silence, with its clock further on.
	same := p.Match != nil && t.last.Match != nil && t.last.Match.Map == p.Match.Map && p.Match.Time >= t.last.Match.Time-5
	n.entered = real && !t.inMatch
	if real && !same {
		t.counted, t.streak = false, 0
		t.kills = 0
		if p.Match.Me != nil {
			t.kills = p.Match.Me.Kills
		}
	}
	n.left = t.inMatch && !real
	t.inMatch = real
	if real && p.Match.Me != nil {
		me := p.Match.Me
		if d := me.Kills - t.kills; d > 0 {
			if now.Sub(t.streakAt) > streakGap {
				t.streak = 0
			}
			t.streak += d
			t.streakAt = now
		}
		t.kills = me.Kills
		if p.Match.Won != nil && !t.counted {
			t.counted = true
			if *p.Match.Won {
				t.wins++
				n.clip = me.Voyager + " Win"
			} else {
				t.losses++
			}
		}
	}
	t.last, t.at = p, now
	return n
}

// play returns a finished run of kills once clipDelay has passed.
func (t *tracker) play(now time.Time) string {
	if t.streak < 2 || now.Sub(t.streakAt) < clipDelay || t.last.Match == nil || t.last.Match.Me == nil {
		return ""
	}
	n := t.streak
	t.streak = 0
	label := map[int]string{2: "Double Kill", 3: "Triple Kill", 4: "Quadra Kill", 5: "Penta Kill"}[n]
	if label == "" {
		label = fmt.Sprintf("%d Kills", n)
	}
	return t.last.Match.Me.Voyager + " " + label
}

// lost ends a match whose game went silent: closed or crashed.
func (t *tracker) lost(now time.Time) news {
	if !t.inMatch || t.open(now) {
		return news{}
	}
	t.inMatch, t.streak = false, 0
	return news{left: true}
}

// follows keeps to one game while several are open, as every game sends its
// news here. Another one takes over once this one is silent, or when only the
// other is in a real match.
func (t *tracker) follows(from string, p packet, now time.Time) bool {
	real := p.real() && p.Match != nil && !p.Match.Spectating
	if from != t.from && t.open(now) && (t.inMatch || !real) {
		return false
	}
	t.from = from
	return true
}

func (t *tracker) open(now time.Time) bool { return !t.at.IsZero() && now.Sub(t.at) < feedStale }

// listenFeed hears the game. It answers while tips says somebody wants the
// tooltips, because the game only works them out then.
func listenFeed(tips func() bool, handle func(from string, p packet)) (net.PacketConn, error) {
	conn, err := net.ListenPacket("udp4", fmt.Sprintf("127.0.0.1:%d", feedPort))
	if err != nil {
		return nil, err
	}
	go func() {
		buf := make([]byte, 65536)
		for {
			n, from, err := conn.ReadFrom(buf)
			if err != nil {
				if strings.Contains(err.Error(), "closed") {
					return
				}
				continue
			}
			var p packet
			if json.Unmarshal(buf[:n], &p) == nil && p.V == feedFormat {
				if tips() {
					conn.WriteTo([]byte("ok"), from)
				}
				handle(from.String(), p)
			}
		}
	}()
	return conn, nil
}
