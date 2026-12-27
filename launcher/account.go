package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"

	"relaylauncher/updater"
)

type Player struct {
	Dev          bool   `json:"dev"`
	ReauthForDev bool   `json:"reauth_for_dev"`
	ID           string `json:"id"`
	Name         string `json:"display_name"`
	Avatar       string `json:"avatar_url"`
	CanRename    int64  `json:"can_change_name_at"`
}
type Match struct {
	Date    int64  `json:"finished_at"`
	Map     string `json:"map"`
	Voyager string `json:"voyager"`
	Won     bool   `json:"won"`
	Kills   int    `json:"kills"`
	Deaths  int    `json:"deaths"`
	Assists int    `json:"assists"`
}
type savedAccount struct {
	DevCode string `json:"dev_channel_code,omitempty"`
	Refresh string `json:"refresh_token"`
	Player  Player `json:"account"`
}
type session struct {
	ReauthForDev bool `json:"reauth_for_dev,omitempty"`
	savedAccount
	Token    string `json:"session_token"`
	Lifetime int    `json:"expires_in"`
}
type accountClient struct {
	mu           sync.Mutex
	base, path   string
	grantMessage string
	savedAccount
	spent   string // token still on disk after a failed rotation write
	token   string
	expires time.Time
}
type apiError struct {
	Status  int
	Message string `json:"message"`
	Code    string `json:"error"`
	Next    int64  `json:"can_change_name_at"`
}

func (e *apiError) Error() string {
	if e.Code == "too_soon" && e.Next > 0 {
		return "You can change your name after " + time.Unix(e.Next, 0).Local().Format("Jan 2, 2006 3:04 PM MST") + "."
	}
	if e.Message != "" {
		return e.Message
	}
	return "Account request failed."
}
func newAccountClient(dir string) *accountClient {
	base := strings.TrimRight(os.Getenv("RELAY_ACCOUNTS_URL"), "/")
	if base == "" {
		base = "https://accounts.relaymoba.com"
	}
	c := &accountClient{base: base, path: filepath.Join(dir, "games", "account.dat")}
	_ = c.load()
	return c
}

func (c *accountClient) load() error {
	encrypted, err := os.ReadFile(c.path)
	if err != nil {
		return err
	}
	data, err := unprotect(encrypted)
	if err != nil {
		return err
	}
	var saved savedAccount
	if err = json.Unmarshal(data, &saved); err != nil {
		return err
	}
	if saved.Refresh == "" || saved.Player.ID == "" {
		return errors.New("Incomplete sign-in.")
	}
	c.savedAccount = saved
	return nil
}

var accountHTTP = &http.Client{Timeout: 5 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}

func (c *accountClient) request(ctx context.Context, path string, body any, bearer string, out any) error {
	method := "GET"
	var reader io.Reader
	if body != nil {
		method = "POST"
		data, e := json.Marshal(body)
		if e != nil {
			return e
		}
		reader = bytes.NewReader(data)
	}
	req, e := http.NewRequestWithContext(ctx, method, c.base+path, reader)
	if e != nil {
		return errors.New("Invalid account service URL.")
	}
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	if bearer != "" {
		req.Header.Set("Authorization", "Bearer "+bearer)
	}
	res, e := accountHTTP.Do(req)
	if e != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		return errors.New("Account server unreachable: online servers may refuse you.")
	}
	defer res.Body.Close()
	dec := json.NewDecoder(io.LimitReader(res.Body, 1<<20))
	if res.StatusCode/100 != 2 {
		failure := &apiError{}
		_ = dec.Decode(failure)
		failure.Status = res.StatusCode
		return failure
	}
	if out != nil {
		return dec.Decode(out)
	}
	return nil
}
func (c *accountClient) save(s session) error {
	if s.Refresh == "" || s.Token == "" || s.Player.ID == "" {
		return errors.New("Incomplete account response.")
	}
	// The account grant belongs in account.dat and disappears on sign-out.
	s.Player.ReauthForDev = s.Player.ReauthForDev || s.ReauthForDev
	s.DevCode = ""
	c.grantMessage = ""
	if s.Player.Dev {
		var grant struct {
			Code string `json:"code"`
		}
		err := c.request(context.Background(), "/v1/dev-channel", nil, s.Token, &grant)
		var failure *apiError
		switch {
		case err == nil && updater.ValidCode(grant.Code):
			s.DevCode = grant.Code
		case errors.As(err, &failure) && (failure.Status == 401 || failure.Status == 403):
			c.grantMessage = "DEV access was declined by the account service."
		default:
			if c.Player.ID == s.Player.ID && updater.ValidCode(c.DevCode) {
				s.DevCode = c.DevCode
			}
			if s.DevCode == "" {
				c.grantMessage = "DEV access could not be checked. Restart the launcher to try again."
			}
		}
	}
	previous := c.Refresh
	c.savedAccount = s.savedAccount
	c.token = s.Token
	c.expires = time.Now().Add(time.Duration(s.Lifetime) * time.Second)
	if err := c.writeAccount(); err != nil {
		// Keep the original disk token across consecutive write failures.
		if c.spent == "" {
			c.spent = previous
		}
		return errors.New("Could not save your sign-in. Please try again before closing the launcher.")
	}
	c.spent = ""
	return nil
}
func (c *accountClient) writeAccount() error {
	data, e := json.Marshal(c.savedAccount)
	if e != nil {
		return e
	}
	data, e = protect(data)
	if e != nil {
		return e
	}
	dir := filepath.Dir(c.path)
	if e = os.MkdirAll(dir, 0700); e != nil {
		return e
	}
	f, e := os.CreateTemp(dir, "account-*.tmp")
	if e != nil {
		return e
	}
	defer os.Remove(f.Name())
	_, e = f.Write(data)
	closeErr := f.Close()
	if e != nil {
		return e
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), c.path)
}
func (c *accountClient) clear() error {
	c.spent = ""
	c.grantMessage = ""
	c.savedAccount = savedAccount{}
	c.token = ""
	e := os.Remove(c.path)
	if os.IsNotExist(e) {
		return nil
	}
	return e
}
func (c *accountClient) refresh(ctx context.Context) error {
	// Spectator may have rotated the shared token since this app opened.
	// Never replay a cached token if the file disappeared or cannot be read.
	memory := c.savedAccount
	if err := c.load(); err != nil {
		if os.IsNotExist(err) {
			c.spent = ""
			c.savedAccount = savedAccount{}
			c.token = ""
			c.grantMessage = ""
		}
		return errors.New("Could not read your saved sign-in. Please sign in again.")
	}
	if c.Refresh == c.spent {
		c.savedAccount = memory
	} else {
		c.spent = ""
	}
	var s session
	e := c.request(ctx, "/v1/session", map[string]string{"refresh_token": c.Refresh}, "", &s)
	var ae *apiError
	if errors.As(e, &ae) && ae.Status == 401 {
		if err := c.clear(); err != nil {
			return err
		}
		return errors.New("Please sign in again.")
	}
	if e != nil {
		return e
	}
	return c.save(s)
}
func (c *accountClient) play() ([]string, string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	env := []string{"RELAY_SESSION_TOKEN=", "RELAY_ACCOUNTS_URL=" + c.base}
	if c.Refresh != "" {
		if e := c.refresh(context.Background()); e != nil {
			return env, e.Error()
		}
		env[0] += c.token
	}
	return env, ""
}
func randomText(n int) string {
	b := make([]byte, n)
	rand.Read(b)
	return base64.RawURLEncoding.EncodeToString(b)
}
func (c *accountClient) login(ctx context.Context, open func(string)) error {
	listener, e := net.Listen("tcp4", "127.0.0.1:0")
	if e != nil {
		return e
	}
	defer listener.Close()
	state, verifier := randomText(16), randomText(32)
	hash := sha256.Sum256([]byte(verifier))
	query := url.Values{"port": {strconv.Itoa(listener.Addr().(*net.TCPAddr).Port)}, "state": {state}, "challenge": {base64.RawURLEncoding.EncodeToString(hash[:])}}
	done := make(chan error, 1)
	var once sync.Once
	srv := &http.Server{ReadHeaderTimeout: 4 * time.Second, Handler: http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("Referrer-Policy", "no-referrer")
		if r.Method != "GET" || r.Host != listener.Addr().String() || r.URL.Path != "/relay-auth" || r.URL.Query().Get("state") != state {
			http.Error(w, "Invalid sign-in callback.", 400)
			return
		}
		handled := false
		once.Do(func() {
			handled = true
			err := errors.New("Discord sign-in was declined.")
			code := r.URL.Query().Get("code")
			if code != "" && r.URL.Query().Get("error") == "" {
				var s session
				err = c.request(ctx, "/v1/auth/redeem", map[string]string{"code": code, "verifier": verifier}, "", &s)
				if err == nil {
					c.mu.Lock()
					if ctx.Err() == nil {
						err = c.save(s)
					} else {
						err = ctx.Err()
					}
					c.mu.Unlock()
				}
			}
			if err != nil {
				http.Error(w, "Sign-in failed. Close this tab and try again.", 400)
			} else {
				fmt.Fprint(w, "You're signed in. You can close this tab and go back to the launcher.")
			}
			done <- err
		})
		if !handled {
			http.Error(w, "Sign-in already finished.", 410)
		}
	})}
	go srv.Serve(listener)
	defer func() {
		stop, cancel := context.WithTimeout(context.Background(), time.Second)
		defer cancel()
		srv.Shutdown(stop)
	}()
	open(c.base + "/auth/discord/start?" + query.Encode())
	select {
	case e := <-done:
		return e
	case <-ctx.Done():
		return ctx.Err()
	}
}
func (a *App) accountView(msg string) {
	a.showAccount(msg, false)
	a.applyGrants()
}

// Publishing the player must never wait behind an install. Only changes
// to channel paths and selection need to serialize with Press.
func (a *App) showAccount(msg string, finished bool) {
	c := a.accounts
	c.mu.Lock()
	defer c.mu.Unlock()
	if msg == "" {
		msg = c.grantMessage
	}
	a.update(func(v *View) {
		v.Player = c.Player
		v.AccountMessage = msg
		if c.Player.ID == "" {
			v.Matches = nil
		}
		if finished {
			v.Waiting = false
		}
	})
}

func (a *App) applyGrants() {
	a.channelMu.Lock()
	defer a.channelMu.Unlock()
	if a.syncGrants() {
		a.Refresh()
	}
}

func (a *App) syncAccountView(msg string) bool {
	a.showAccount(msg, false)
	return a.syncGrants()
}

func (a *App) syncGrants() bool {
	a.accounts.mu.Lock()
	code, p := a.accounts.DevCode, a.accounts.Player
	a.accounts.mu.Unlock()
	switched, unlocked, replaced := false, false, false
	a.update(func(v *View) {
		if !p.Dev || p.ID == "" || !updater.ValidCode(code) {
			code = ""
		}
		if v.ReplaceCode && a.manualCode != "" && code != "" && code != a.manualCode {
			a.manualCode = ""
			replaced = true
			switched = private(v.Channel)
		} else if a.manualCode != "" {
			code = a.manualCode
		}
		unlocked = code != "" && code != a.betaCode
		a.setBetaCode(code)
		if code == "" && private(v.Channel) {
			v.Channel = "main"
			v.CanPress = false
			switched = true
		}
	})
	if switched || replaced {
		a.savePrefs(a.View().Channel)
	}
	if unlocked {
		go a.checkOthers() // fill in the rows that just appeared
	}
	return switched
}
func (a *App) signIn(open func(string)) {
	a.flowMu.Lock()
	if a.cancelLogin != nil {
		a.flowMu.Unlock()
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Minute)
	a.cancelLogin = cancel
	a.flowMu.Unlock()
	a.update(func(v *View) { v.Waiting = true; v.AccountMessage = "Waiting for Discord in your browser..." })
	e := a.accounts.login(ctx, open)
	cancel()
	msg := ""
	if errors.Is(e, context.DeadlineExceeded) {
		msg = "Sign-in timed out."
	} else if e != nil && !errors.Is(e, context.Canceled) {
		msg = e.Error()
	}
	a.showAccount(msg, true)
	a.flowMu.Lock()
	a.cancelLogin = nil
	a.flowMu.Unlock()
	a.applyGrants()
}
func (a *App) cancelSignIn() {
	a.flowMu.Lock()
	defer a.flowMu.Unlock()
	if a.cancelLogin != nil {
		a.cancelLogin()
	}
}
func (a *App) signOut() {
	a.mu.Lock()
	a.signingOut++
	a.revision++
	a.mu.Unlock()
	defer func() {
		a.mu.Lock()
		a.signingOut--
		a.mu.Unlock()
	}()
	// Cancel before clearing the account. The callback checks its context
	// under c.mu, so any save already in progress is cleared below.
	a.cancelSignIn()
	c := a.accounts
	c.mu.Lock()
	var e error
	if c.Refresh != "" {
		e = c.request(context.Background(), "/v1/logout", map[string]string{"refresh_token": c.Refresh}, "", nil)
	}
	if err := c.clear(); err != nil {
		e = err
	}
	c.mu.Unlock()
	msg := ""
	if e != nil {
		msg = e.Error()
	}
	a.accountView(msg)
}

var namePattern = regexp.MustCompile(`^[A-Za-z0-9 ._-]{3,16}$`)
var nameAlnum = regexp.MustCompile(`[A-Za-z0-9]`)

var nameSpaces = regexp.MustCompile(" +")

// A session can be invalidated while its JWT still has time left.
func (c *accountClient) profileRequest(ctx context.Context, path string, body, out any) error {
	err := c.request(ctx, path, body, c.token, out)
	var problem *apiError
	if !errors.As(err, &problem) || problem.Status != http.StatusUnauthorized {
		return err
	}
	if err = c.refresh(ctx); err != nil {
		return err
	}
	return c.request(ctx, path, body, c.token, out)
}

func (a *App) profile(rename bool, name string) {
	c := a.accounts
	c.mu.Lock()
	ctx := context.Background()
	var matches []Match
	e := func() error {
		if c.Refresh == "" {
			return errors.New("Please sign in again.")
		}
		if time.Until(c.expires) < 5*time.Minute {
			if e := c.refresh(ctx); e != nil {
				return e
			}
		}
		if rename {
			name = nameSpaces.ReplaceAllString(strings.TrimSpace(name), " ")
			if !namePattern.MatchString(name) || !nameAlnum.MatchString(name) {
				return errors.New("Use 3–16 characters and include a letter or digit.")
			}
			var s session
			if e := c.profileRequest(ctx, "/v1/me/name", map[string]string{"display_name": name}, &s); e != nil {
				return e
			}
			if e := c.save(s); e != nil {
				return e
			}
		}
		return c.profileRequest(ctx, "/v1/me/matches?limit=20", nil, &matches)
	}()
	if e == nil {
		a.update(func(v *View) { v.Matches = matches })
	}
	c.mu.Unlock()
	msg := ""
	if e != nil {
		msg = e.Error()
	}
	a.accountView(msg)
}
