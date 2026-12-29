package main

import (
	"compress/gzip"
	"context"
	"database/sql"
	"errors"
	"flag"
	"fmt"
	"golang.org/x/crypto/acme/autocert"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"os/signal"
	"path/filepath"
	"slices"
	"sort"
	"strings"
	"syscall"
	"time"
)

// backup writes one compressed copy of the database a day and keeps the newest 14.
func (s *service) backup(day string) error {
	dir := filepath.Join(s.cfg.dir, "backups")
	if e := os.MkdirAll(dir, 0700); e != nil {
		return e
	}
	base := filepath.Join(dir, "accounts-"+day+".db")
	// A plain .db is a backup from before they were compressed.
	have, e := filepath.Glob(base + "*")
	if e != nil {
		return e
	}
	if !slices.Contains(have, base) && !slices.Contains(have, base+".gz") {
		if e = s.writeBackup(base); e != nil {
			return e
		}
	}
	files, e := filepath.Glob(filepath.Join(dir, "accounts-????????.db"))
	if e != nil {
		return e
	}
	packed, e := filepath.Glob(filepath.Join(dir, "accounts-????????.db.gz"))
	if e != nil {
		return e
	}
	files = append(files, packed...)
	sort.Strings(files)
	for len(files) > 14 {
		if e = os.Remove(files[0]); e != nil {
			return e
		}
		files = files[1:]
	}
	return nil
}

// writeBackup copies the database to base+".gz". The name only appears once the
// whole file is written.
func (s *service) writeBackup(base string) error {
	plain, packed := base+".partial", base+".gz.partial"
	// SQLite only copies into a file that doesn't exist yet.
	if e := os.Remove(plain); e != nil && !os.IsNotExist(e) {
		return e
	}
	defer os.Remove(plain)
	// Requests share the one connection in s.db and would wait for the copy.
	db, e := openDB(s.cfg.dir)
	if e != nil {
		return e
	}
	defer db.Close()
	if _, e = db.Exec("VACUUM INTO ?", plain); e != nil {
		return e
	}
	in, e := os.Open(plain)
	if e != nil {
		return e
	}
	defer in.Close()
	out, e := os.OpenFile(packed, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0600)
	if e != nil {
		return e
	}
	z := gzip.NewWriter(out)
	_, e = io.Copy(z, in)
	if e = errors.Join(e, z.Close(), out.Sync(), out.Close()); e != nil {
		return e
	}
	return os.Rename(packed, base+".gz")
}
func (s *service) cleanup(ctx context.Context, now int64) error {
	return s.transact(ctx, func(tx *sql.Tx) error {
		for _, stmt := range []string{"DELETE FROM pending_auth WHERE expires_at<=?", "DELETE FROM handoffs WHERE expires_at<=?"} {
			if _, err := tx.Exec(stmt, now); err != nil {
				return err
			}
		}
		if _, err := tx.Exec("DELETE FROM crashes WHERE received_at<=?", now-crashDays*86400); err != nil {
			return err
		}
		_, err := tx.Exec("DELETE FROM refresh_tokens WHERE expires_at<=?", now-7*86400)
		return err
	})
}

func (s *service) maintenance(ctx context.Context) {
	tick := time.NewTicker(30 * time.Second)
	defer tick.Stop()
	var lastHour, lastDay string
	for {
		now := s.now().UTC()
		hour := now.Format("2006010215")
		if hour != lastHour {
			s.tidySocial()
			e := s.cleanup(ctx, now.Unix())
			if e == nil {
				e = s.dropOldChat(ctx)
			}
			if e == nil {
				e = s.dropOldMessages(ctx)
			}
			if e == nil {
				e = s.tidyDrafts(ctx)
			}
			if e == nil {
				e = s.dropUnpaid(ctx)
			}
			if e == nil {
				lastHour = hour
			} else {
				log.Print("account cleanup failed")
			}
		}
		day := now.Format("20060102")
		if now.Hour() >= 9 && day != lastDay {
			if e := s.backup(day); e == nil {
				lastDay = day
			} else {
				log.Print("account backup failed")
			}
		}
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			s.reloadSecrets()
			s.reloadSigning()
		}
	}
}
func (s *service) reloadSigning() {
	active, e := os.ReadFile(filepath.Join(s.cfg.dir, "active-kid"))
	if e != nil {
		return
	}
	old, _ := s.credentials()
	if string(active) == old.active {
		return
	}
	k, e := loadKeys(s.cfg.dir)
	if e != nil {
		log.Print("signing key reload failed")
		return
	}
	s.mu.Lock()
	s.keys = k
	s.mu.Unlock()
}
func run() error {
	addr := flag.String("http", "", "serve local HTTP at this address instead of ACME HTTPS")
	flag.Parse()
	dir := os.Getenv("ACCOUNTS_STATE_DIR")
	if dir == "" {
		dir = "/var/lib/relay-accounts"
	}
	public := strings.TrimRight(os.Getenv("ACCOUNTS_PUBLIC_URL"), "/")
	if public == "" {
		public = "https://accounts.relaymoba.com"
	}
	u, e := url.Parse(public)
	if e != nil || u.Hostname() == "" || u.User != nil || u.Path != "" || u.RawQuery != "" || u.Fragment != "" || !(u.Scheme == "https" || (*addr != "" && u.Scheme == "http")) {
		return errors.New("invalid ACCOUNTS_PUBLIC_URL")
	}
	cfg := config{guildID: envOr("DISCORD_GUILD_ID", defaultGuildID), roleID: envOr("DEV_TESTER_ROLE_ID", defaultRoleID), dir: dir, publicURL: public, clientID: os.Getenv("DISCORD_CLIENT_ID"), admins: list(os.Getenv("ACCOUNTS_ADMIN_DISCORD_IDS")), servers: list(os.Getenv("ACCOUNTS_SERVER_IPS")), discordAPI: "https://discord.com/api", authorize: "https://discord.com/oauth2/authorize"}
	first, _, _ := strings.Cut(os.Getenv("ACCOUNTS_ADMIN_DISCORD_IDS"), ",")
	cfg.creator = strings.TrimSpace(first)
	s, e := openService(cfg)
	if e != nil {
		return e
	}
	defer s.db.Close()
	if args := flag.Args(); len(args) > 0 {
		if args[0] != "admin" {
			return errors.New("unknown command")
		}
		return s.cli(args[1:])
	}
	_, secret := s.credentials()
	if secret == "" {
		log.Print("setup: discord_client_secret missing or unreadable")
	} else if cfg.clientID == "" {
		log.Print("setup: DISCORD_CLIENT_ID missing")
	}
	ctx, cancel := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer cancel()
	go s.maintenance(ctx)
	go func() { // signup messages to the private Discord channel
		tick := time.NewTicker(10 * time.Second)
		defer tick.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-tick.C:
				s.cupNotices(s.postWebhook)
			}
		}
	}()
	go s.runRanked(ctx)
	go s.runExtra(ctx)
	go s.runDrafts(ctx)
	hup := make(chan os.Signal, 1)
	signal.Notify(hup, syscall.Signal(1))
	defer signal.Stop(hup)
	go func() {
		for {
			select {
			case <-ctx.Done():
				return
			case <-hup:
				s.reloadSecrets()
				s.reloadSigning()
			}
		}
	}()
	server := &http.Server{Addr: *addr, Handler: s.routes(), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 15 * time.Second, WriteTimeout: 60 * time.Second, IdleTimeout: 60 * time.Second, MaxHeaderBytes: 32 << 10}
	errs := make(chan error, 2)
	var challengeServer *http.Server
	if *addr != "" {
		go func() { errs <- server.ListenAndServe() }()
	} else {
		manager := &autocert.Manager{Prompt: autocert.AcceptTOS, Cache: autocert.DirCache(filepath.Join(dir, "certs")), HostPolicy: autocert.HostWhitelist(u.Hostname())}
		server.Addr = ":443"
		server.TLSConfig = manager.TLSConfig()
		redirect := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			// Let the local updater check startup before DNS and ACME are ready.
			if r.Method == "GET" && r.URL.Path == "/healthz" && remote(r) == "127.0.0.1" {
				server.Handler.ServeHTTP(w, r)
				return
			}
			http.Redirect(w, r, public+r.URL.RequestURI(), http.StatusPermanentRedirect)
		})
		challengeServer = &http.Server{Addr: ":80", Handler: manager.HTTPHandler(redirect), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 15 * time.Second, WriteTimeout: 20 * time.Second}
		go func() { errs <- challengeServer.ListenAndServe() }()
		go func() { errs <- server.ListenAndServeTLS("", "") }()
	}
	select {
	case e = <-errs:
	case <-ctx.Done():
	}
	cancel()
	stop, done := context.WithTimeout(context.Background(), 10*time.Second)
	defer done()
	if challengeServer != nil {
		_ = challengeServer.Shutdown(stop)
	}
	_ = server.Shutdown(stop)
	if errors.Is(e, http.ErrServerClosed) {
		return nil
	}
	return e
}
func main() {
	if e := run(); e != nil {
		fmt.Fprintln(os.Stderr, e)
		os.Exit(1)
	}
}

// Relay's Discord server and its DEV Tester role (public ids). Built in so a
// box whose installed updater predates these env keys still gets them; the
// env file can override both.
const (
	defaultGuildID = "1576311094090141737"
	defaultRoleID  = "1577408817237336084"
)

func envOr(key, fallback string) string {
	if v := strings.TrimSpace(os.Getenv(key)); v != "" {
		return v
	}
	return fallback
}
