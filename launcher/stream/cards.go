package stream

import (
	"bytes"
	"compress/flate"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"net/http"
	"regexp"
	"strings"
	"time"
)

// Viewer cards: the Twitch extension (tools/twitch_extension) shows what an
// item or ability does when a viewer hovers it. The game says where its icons
// are and what they do; this file moves the boxes to where the game sits in
// the stream's picture and sends them through Twitch.

type card struct {
	Slot string     `json:"slot"`
	Text string     `json:"text"`
	Box  [4]float64 `json:"box"` // left, top, width, height as parts of the picture
}

const (
	cardsURL    = "https://api.twitch.tv/helix/extensions/pubsub"
	cardsFormat = 1
	// Twitch takes 1 message a second and 5 KB a message.
	cardsPart  = 4600
	cardsEvery = 2 * time.Second
	// For viewers who just arrived.
	cardsAgain = 10 * time.Second
)

// area is where the game shows in the stream's picture, as parts of it.
type area struct{ x, y, w, h float64 }

// placeCards moves boxes from the game's window to the stream's picture.
func placeCards(tips []card, a area) []card {
	out := []card{}
	round := func(v float64) float64 { return math.Round(v*10000) / 10000 }
	for _, t := range tips {
		b := [4]float64{round(a.x + t.Box[0]*a.w), round(a.y + t.Box[1]*a.h), round(t.Box[2] * a.w), round(t.Box[3] * a.h)}
		if b[0] < 0 || b[1] < 0 || b[2] <= 0 || b[3] <= 0 || b[0]+b[2] > 1 || b[1]+b[3] > 1 {
			continue
		}
		out = append(out, card{t.Slot, t.Text, b})
	}
	return out
}

// fitted is the part of the canvas a source covers when OBS fits it inside
// its bounds, centered. Everything the app places is placed that way.
func fitted(t obj, canvasW, canvasH float64) (area, bool) {
	sw, sh, bw, bh := num(t, "sourceWidth"), num(t, "sourceHeight"), num(t, "boundsWidth"), num(t, "boundsHeight")
	if sw <= 0 || sh <= 0 || bw <= 0 || bh <= 0 || canvasW <= 0 || canvasH <= 0 || str(t, "boundsType") != "OBS_BOUNDS_SCALE_INNER" {
		return area{}, false
	}
	k := min(bw/sw, bh/sh)
	w, h := sw*k, sh*k
	return area{(num(t, "positionX") + (bw-w)/2) / canvasW, (num(t, "positionY") + (bh-h)/2) / canvasH, w / canvasW, h / canvasH}, true
}

// gameArea finds the game in the scene viewers see now. ok is false when it
// isn't on screen.
func (e *engine) gameArea(c *obsClient) (area, bool) {
	e.mu.Lock()
	scene, set := e.scene, e.set
	e.mu.Unlock()
	source := ""
	switch set.from(scene) {
	case sceneGame:
		if set.windowFor(srcGame) != "" {
			source = srcGame
		}
	case sceneBoth, sceneDemo:
		if set.windowFor(srcDemo) != "" && sameWindow(set.Demo, set.Game) {
			source = srcDemo
		}
	}
	if source == "" {
		return area{}, false
	}
	id, err := c.call("GetSceneItemId", obj{"sceneName": scene, "sourceName": source})
	if err != nil {
		return area{}, false
	}
	on, err := c.call("GetSceneItemEnabled", obj{"sceneName": scene, "sceneItemId": id["sceneItemId"]})
	if err != nil || on["sceneItemEnabled"] != true {
		return area{}, false
	}
	got, err := c.call("GetSceneItemTransform", obj{"sceneName": scene, "sceneItemId": id["sceneItemId"]})
	if err != nil {
		return area{}, false
	}
	video, err := c.call("GetVideoSettings", nil)
	if err != nil {
		return area{}, false
	}
	t, _ := got["sceneItemTransform"].(map[string]any)
	return fitted(t, num(video, "baseWidth"), num(video, "baseHeight"))
}

// cards is what viewers should be able to hover right now: nothing unless the
// game is open, in a match and on screen.
func (e *engine) cards(c *obsClient) []card {
	e.mu.Lock()
	raw, open := e.tips, e.game.open(time.Now()) && e.game.last.Match != nil
	e.mu.Unlock()
	var tips []card
	if !open || json.Unmarshal(raw, &tips) != nil || len(tips) == 0 {
		return []card{}
	}
	a, ok := e.gameArea(c)
	if !ok {
		return []card{}
	}
	return placeCards(tips, a)
}

// packCards squeezes the cards into as few messages as Twitch needs.
func packCards(cards []card, n int) ([]string, error) {
	raw, err := json.Marshal(cards)
	if err != nil {
		return nil, err
	}
	var small bytes.Buffer
	z, _ := flate.NewWriter(&small, flate.BestCompression)
	z.Write(raw)
	z.Close()
	text := base64.StdEncoding.EncodeToString(small.Bytes())
	of := (len(text) + cardsPart - 1) / cardsPart
	var out []string
	for i := range of {
		m, _ := json.Marshal(obj{"v": cardsFormat, "n": n, "i": i, "of": of, "d": text[i*cardsPart : min(len(text), (i+1)*cardsPart)]})
		out = append(out, string(m))
	}
	return out, nil
}

type cardKeys struct{ client, secret, channel string }

var (
	clientID  = regexp.MustCompile(`^[a-z0-9]{20,40}$`)
	channelID = regexp.MustCompile(`^[0-9]{1,20}$`)
)

// wantsTips says whether Viewer Cards are on and set up.
func (e *engine) wantsTips() bool { return e.settings().wantsTips() }

func (s settings) wantsTips() bool {
	return s.Mode == modePlay && s.Cards && s.CardsClient != "" && s.CardsSecret != "" && s.CardsChannel != ""
}

func (e *engine) cardKeys() (cardKeys, string) {
	s := e.settings()
	if !s.wantsTips() {
		return cardKeys{}, ""
	}
	secret, err := unprotect(s.CardsSecret)
	if err != nil {
		return cardKeys{}, "The saved extension secret can't be read. Enter it again in Setup."
	}
	return cardKeys{s.CardsClient, secret, s.CardsChannel}, ""
}

// token is the signed pass Twitch asks an extension's own service for.
func (k cardKeys) token(now time.Time) (string, error) {
	key, err := base64.StdEncoding.DecodeString(k.secret)
	if err != nil || len(key) == 0 {
		return "", errors.New("That is not an extension secret")
	}
	enc := func(v any) string {
		raw, _ := json.Marshal(v)
		return base64.RawURLEncoding.EncodeToString(raw)
	}
	body := enc(obj{"alg": "HS256", "typ": "JWT"}) + "." + enc(obj{
		"exp": now.Add(3 * time.Minute).Unix(), "user_id": k.channel, "channel_id": k.channel, "role": "external",
		"pubsub_perms": obj{"send": []string{"broadcast"}},
	})
	mac := hmac.New(sha256.New, key)
	mac.Write([]byte(body))
	return body + "." + base64.RawURLEncoding.EncodeToString(mac.Sum(nil)), nil
}

func (k cardKeys) send(client *http.Client, url, message string) error {
	token, err := k.token(time.Now())
	if err != nil {
		return err
	}
	raw, _ := json.Marshal(obj{"target": []string{"broadcast"}, "broadcaster_id": k.channel, "is_global_broadcast": false, "message": message})
	r, err := http.NewRequest(http.MethodPost, url, bytes.NewReader(raw))
	if err != nil {
		return err
	}
	r.Header.Set("Authorization", "Bearer "+token)
	r.Header.Set("Client-Id", k.client)
	r.Header.Set("Content-Type", "application/json")
	got, err := client.Do(r)
	if err != nil {
		return errors.New("Twitch can't be reached")
	}
	defer got.Body.Close()
	answer, _ := io.ReadAll(io.LimitReader(got.Body, 2048))
	if got.StatusCode/100 == 2 {
		return nil
	}
	var o obj
	json.Unmarshal(answer, &o)
	return refusal(got.StatusCode, strings.TrimSpace(str(o, "message")))
}

// refusal says which of the three values to look at, and Twitch's own words.
func refusal(code int, said string) error {
	words := ""
	if said != "" {
		words = fmt.Sprintf(" (Twitch says: %.120s)", said)
	}
	low := strings.ToLower(said)
	switch {
	case code != http.StatusUnauthorized && code != http.StatusForbidden:
		return fmt.Errorf("Twitch answered %d%s", code, words)
	case strings.Contains(low, "client-id") || strings.Contains(low, "client id"):
		return errors.New("Twitch doesn't know this client ID. Copy it from the extension's page in the console: it comes after /extensions/ in the address" + words)
	case strings.Contains(low, "channel") || strings.Contains(low, "broadcaster"):
		return errors.New("Twitch refused the channel number. Copy it again from the extension's setup page" + words)
	case strings.Contains(low, "jwt") || strings.Contains(low, "signature") || strings.Contains(low, "secret"):
		return errors.New("Twitch refused the secret. Copy the newest one from the extension's Secret Keys page, and check the client ID" + words)
	}
	return errors.New("Twitch refused the extension's keys. Check the client ID, the secret and the channel number" + words)
}

// runCards sends the cards while the stream is live. Before that it sends an
// empty set once, so wrong keys show up before a stream and not during it.
func (e *engine) runCards(url string) {
	client := &http.Client{Timeout: 8 * time.Second}
	n, last, sent, wait := 0, "", time.Time{}, cardsEvery
	var good, tried cardKeys
	for range time.Tick(time.Second) {
		k, problem := e.cardKeys()
		on := k != (cardKeys{})
		e.mu.Lock()
		if k != tried || !on {
			tried, last, wait = k, "", cardsEvery
			e.cardsNote = problem
		}
		c, live := e.obs, e.live && e.obsState == obsReady
		if !on || !live {
			e.cardsLive = false
		}
		e.cardsGood = on && k == good
		e.mu.Unlock()
		if !on || !live && k == good {
			last = ""
			continue
		}
		since := time.Since(sent)
		if since < wait {
			continue
		}
		cards := []card{}
		if live {
			cards = e.cards(c)
		}
		raw, _ := json.Marshal(cards)
		if string(raw) == last && since < cardsAgain {
			continue
		}
		n++
		messages, err := packCards(cards, n)
		for i, m := range messages {
			if i > 0 {
				time.Sleep(1100 * time.Millisecond)
			}
			if err = k.send(client, url, m); err != nil {
				break
			}
		}
		sent, last, wait = time.Now(), string(raw), cardsEvery
		note := ""
		if good = k; err != nil {
			good = cardKeys{}
			// Keep trying, but don't hammer Twitch with what it refuses.
			note, last, wait = err.Error(), "", 30*time.Second
		}
		e.mu.Lock()
		e.cardsNote, e.cardsLive, e.cardsGood = note, err == nil && len(cards) > 0, err == nil
		e.mu.Unlock()
	}
}
