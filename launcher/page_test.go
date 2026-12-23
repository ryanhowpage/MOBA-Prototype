package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"reflect"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"relaylauncher/updater"
)

// WebView2 refuses a page string of 2 MB or more (counted in UTF-16, so two
// bytes a character).
func TestPageFitsInWebView(t *testing.T) {
	page := pageHTML()
	if 2*len(page) > 1500*1024 {
		t.Fatalf("the page is %d characters, too close to WebView2's limit", len(page))
	}
	if strings.Contains(page, "{{") {
		t.Fatal("an asset was not filled in")
	}
}

func TestVersionListAndNews(t *testing.T) {
	news := &updater.News{Headline: "Visual Overhaul", Voyagers: []updater.NewsVoyager{{Name: "Geyser", Image: strings.Repeat("a", 64)}}}
	manifests := map[string]updater.Manifest{
		"main":          {Format: 1, Channel: "main", Version: "m1", Exe: "Game.exe", News: news, Files: []updater.File{{Path: "Game.exe", Size: 3 << 20, SHA256: strings.Repeat("a", 64)}}},
		"beta-tester42": {Format: 1, Channel: "beta", Version: "b1", Exe: "Game.exe", Files: []updater.File{{Path: "Game.exe", Size: 5 << 20, SHA256: strings.Repeat("b", 64)}}},
	}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		m, ok := manifests[strings.TrimSuffix(strings.TrimPrefix(r.URL.Path, "/channels/"), "/manifest.json")]
		if !ok {
			http.NotFound(w, r)
			return
		}
		json.NewEncoder(w).Encode(m)
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.Refresh()
	if v := a.View(); len(v.Versions) != 1 || v.Versions[0].ID != "main" {
		t.Fatalf("private versions listed without a tester code: %+v", v.Versions)
	} else if !reflect.DeepEqual(v.News, news) || !strings.HasPrefix(v.ArtBase, srv.URL) {
		t.Fatalf("news did not reach the window: %+v from %q", v.News, v.ArtBase)
	}
	a.EnterCode("tester42") // picks DEV, which has no news page
	if v := a.View(); v.Channel != "beta" || v.News != nil {
		t.Fatalf("DEV shows another version's news: %+v", v)
	}
	want := []VersionRow{
		{"main", "Main", "Install · " + updater.SizeText(3<<20)},
		{"beta", "DEV BUILD", "Install · " + updater.SizeText(5<<20)},
		{"vtest", "Voyager Test", "Not Published Yet"},
	}
	var got []VersionRow
	for end := time.Now().Add(5 * time.Second); time.Now().Before(end); time.Sleep(10 * time.Millisecond) {
		if got = a.View().Versions; reflect.DeepEqual(got, want) {
			return
		}
	}
	t.Fatalf("version list: got %+v, want %+v", got, want)
}

// Signing in to an account with DEV access fills in the rows it unlocks, and
// asking many times while the server is slow doesn't pile up requests.
func TestVersionListAfterSignIn(t *testing.T) {
	var asked atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		asked.Add(1)
		time.Sleep(100 * time.Millisecond)
		http.NotFound(w, r)
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.accounts.mu.Lock()
	a.accounts.Player = Player{ID: "1", Dev: true}
	a.accounts.DevCode = "tester42"
	a.accounts.mu.Unlock()
	a.accountView("")
	for range 20 {
		go a.checkOthers()
	}
	for end := time.Now().Add(5 * time.Second); ; time.Sleep(10 * time.Millisecond) {
		v := a.View().Versions
		a.mu.Lock()
		busy := a.othersBusy
		a.mu.Unlock()
		if !busy && len(v) == 3 && v[1].State == "Not Published Yet" && v[2].State == "Not Published Yet" {
			break
		}
		if time.Now().After(end) {
			t.Fatalf("rows not filled in after signing in: %+v", v)
		}
	}
	if n := asked.Load(); n > 4 {
		t.Fatalf("%d requests for two versions", n)
	}
}
