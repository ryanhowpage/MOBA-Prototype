package main

import (
	"bytes"
	"compress/flate"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"io"
	"math/rand"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestCardsFollowTheGame(t *testing.T) {
	// A 4:3 game window inside the demo opening: bars left and right.
	a, ok := fitted(obj{"sourceWidth": 1440., "sourceHeight": 1080., "boundsWidth": 1112., "boundsHeight": 626., "positionX": 784., "positionY": 132., "boundsType": "OBS_BOUNDS_SCALE_INNER"}, 1920, 1080)
	if !ok || a.w*1920 < 834 || a.w*1920 > 835 || a.x*1920 < 922 || a.x*1920 > 923 {
		t.Fatalf("%+v", a)
	}
	got := placeCards([]card{{"Q", "x", [4]float64{.5, .5, .1, .1}}, {"W", "off", [4]float64{.95, .5, .1, .1}}}, area{.5, 0, .5, .5})
	if len(got) != 1 || got[0].Box != [4]float64{.75, .25, .05, .05} {
		t.Fatalf("%+v", got)
	}
}

func unpackCards(t *testing.T, messages []string) (cards []card) {
	t.Helper()
	text := ""
	for _, m := range messages {
		if len(m) > 5000 {
			t.Fatalf("%d bytes: Twitch takes 5 KB", len(m))
		}
		var o obj
		json.Unmarshal([]byte(m), &o)
		text += str(o, "d")
	}
	raw, err := base64.StdEncoding.DecodeString(text)
	if err != nil {
		t.Fatal(err)
	}
	plain, _ := io.ReadAll(flate.NewReader(bytes.NewReader(raw)))
	if err := json.Unmarshal(plain, &cards); err != nil {
		t.Fatal(err)
	}
	return
}

func TestCardsPack(t *testing.T) {
	noise := func(n int) string {
		b := make([]byte, n)
		for i := range b {
			b[i] = byte('a' + rand.Intn(26))
		}
		return string(b)
	}
	for _, c := range [][]card{{}, {{"Q", "[Q] Tow Cable\n• +35 KIN", [4]float64{.1, .2, .3, .4}}}, {{"Q", noise(9000), [4]float64{}}}} {
		m, err := packCards(c, 1)
		if err != nil || len(m) == 0 {
			t.Fatal(err)
		}
		if got := unpackCards(t, m); len(got) != len(c) || (len(c) > 0 && got[0] != c[0]) {
			t.Fatal("cards changed on the way")
		}
	}
}

func TestCardsRequest(t *testing.T) {
	k := cardKeys{"abcdefghijklmnopqrstuvwxyz0123", base64.StdEncoding.EncodeToString([]byte("key")), "12345"}
	code := http.StatusNoContent
	twitch := httptest.NewServer(http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		token := strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer ")
		cut := strings.LastIndex(token, ".")
		mac := hmac.New(sha256.New, []byte("key"))
		mac.Write([]byte(token[:cut]))
		if base64.RawURLEncoding.EncodeToString(mac.Sum(nil)) != token[cut+1:] || r.Header.Get("Client-Id") != k.client {
			t.Error("signature or client ID")
		}
		raw, _ := base64.RawURLEncoding.DecodeString(strings.Split(token, ".")[1])
		var claims, body obj
		json.Unmarshal(raw, &claims)
		json.NewDecoder(r.Body).Decode(&body)
		if str(claims, "role") != "external" || str(claims, "user_id") != "12345" || num(claims, "exp") < float64(time.Now().Unix()) || str(body, "message") != "hi" || str(body, "broadcaster_id") != "12345" {
			t.Errorf("%v %v", claims, body)
		}
		rw.WriteHeader(code)
	}))
	defer twitch.Close()
	if err := k.send(twitch.Client(), twitch.URL, "hi"); err != nil {
		t.Fatal(err)
	}
	code = http.StatusUnauthorized
	if err := k.send(twitch.Client(), twitch.URL, "hi"); err == nil || strings.Contains(err.Error(), k.secret) {
		t.Fatal(err)
	}
}
