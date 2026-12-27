package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"path/filepath"
	"testing"
	"time"
)

func TestDiscordRoleAndDevChannel(t *testing.T) {
	for _, kind := range []string{"member", "without", "absent"} {
		t.Run(kind, func(t *testing.T) {
			f := setup(t, true)
			f.roleCase.Store(kind)
			session := f.login()
			want := kind == "member"
			c, ok := f.s.keys.verify(session.JWT, f.time.Unix())
			if !ok || c.Dev != want || session.Account.Dev != want || session.Account.Reauth {
				t.Fatal("incorrect login role")
			}
			for _, override := range []string{"auto", "always", "never"} {
				if err := f.s.act(context.Background(), "admin", "dev-access", actionArgs{ID: session.Account.ID, Override: override}); err != nil {
					t.Fatal(err)
				}
				dev := override == "always" || (override == "auto" && want)
				w := f.request("GET", "/v1/dev-channel", session.JWT, nil)
				if dev {
					expect(t, w, 200)
					var reply struct{ Code string }
					if json.Unmarshal(w.Body.Bytes(), &reply) != nil || reply.Code != "fixture-code" {
						t.Fatal("code missing")
					}
				} else {
					expect(t, w, 403)
				}
				w = f.request("POST", "/v1/ticket", session.JWT, map[string]string{"aud": "localhost:9000"})
				expect(t, w, 200)
				var reply struct{ Ticket string }
				if err := json.Unmarshal(w.Body.Bytes(), &reply); err != nil {
					t.Fatal(err)
				}
				ticket, ok := f.s.keys.verifyType(reply.Ticket, f.time.Unix(), "join")
				if !ok || ticket.Dev != dev {
					t.Fatal("ticket ignored effective access")
				}
			}
		})
	}
}

// The Creator keeps DEV access when Discord says no role, or drops the grant.
func TestCreatorAlwaysHasDev(t *testing.T) {
	f := setup(t, true)
	f.s.cfg.creator = "1234"
	f.roleCase.Store("without")
	creator := f.login()
	if !creator.Account.Dev {
		t.Fatal("the Creator needs the Discord role")
	}
	expect(t, f.request("GET", "/v1/dev-channel", creator.JWT, nil), 200)
	if _, err := f.s.mayQueue(creator.Account.ID, "dev", modeUnranked, false); err != nil {
		t.Fatal("the Creator can't queue on DEV:", err)
	}
	f.roleCase.Store("invalid")
	f.time = f.time.Add(7 * time.Hour)
	creator = f.take(f.request("POST", "/v1/session", "", map[string]string{"refresh_token": creator.Refresh}))
	if !creator.Account.Dev {
		t.Fatal("the Creator lost DEV access with the Discord grant")
	}
	if err := f.s.act(context.Background(), "admin", "dev-access", actionArgs{ID: creator.Account.ID, Override: "never"}); err != nil {
		t.Fatal(err)
	}
	expect(t, f.request("GET", "/v1/dev-channel", creator.JWT, nil), 403)
	f.discordID.Store("5678")
	f.roleCase.Store("without")
	if f.login().Account.Dev {
		t.Fatal("someone else got DEV access without the role")
	}
}

func TestDiscordRefresh(t *testing.T) {
	for _, tc := range []struct {
		kind        string
		hours       int
		dev, reauth bool
	}{
		{"without", 5, true, false}, {"without", 7, false, false}, {"invalid", 7, false, true}, {"down", 47, true, false}, {"down", 49, false, false}, {"member-down", 7, true, false}, {"legacy", 1, false, true}, {"corrupt", 7, false, true},
	} {
		t.Run(tc.kind, func(t *testing.T) {
			f := setup(t, true)
			session := f.login()
			if tc.kind == "legacy" {
				if _, err := f.s.db.Exec("UPDATE accounts SET discord_scope='identify'"); err != nil {
					t.Fatal(err)
				}
			}
			if tc.kind == "corrupt" {
				if _, err := f.s.db.Exec("UPDATE accounts SET discord_refresh=X'00010203'"); err != nil {
					t.Fatal(err)
				}
			}
			f.roleCase.Store(tc.kind)
			f.time = f.time.Add(time.Duration(tc.hours) * time.Hour)
			refresh := func() {
				session = f.take(f.request("POST", "/v1/session", "", map[string]string{"refresh_token": session.Refresh}))
			}
			refresh()
			if session.Account.Dev != tc.dev || session.Account.Reauth != tc.reauth {
				t.Fatal("incorrect refreshed role", session.Account)
			}
			if tc.hours < 6 && f.refreshCalls.Load() != 0 {
				t.Fatal("premature refresh")
			}
			if tc.kind == "member-down" {
				f.roleCase.Store("without")
				refresh()
				if session.Account.Dev || f.refreshCalls.Load() != 2 {
					t.Fatal("rotated token lost during member outage")
				}
			}
		})
	}
}

func TestIdentifyOnlyMigration(t *testing.T) {
	cfg := config{dir: t.TempDir()}
	db, err := sql.Open("sqlite", filepath.Join(cfg.dir, "accounts.db"))
	if err != nil {
		t.Fatal(err)
	}
	if _, err = db.Exec(schema); err != nil {
		t.Fatal(err)
	}
	if _, err = db.Exec("INSERT INTO accounts(id,discord_id,discord_username,avatar,display_name,display_name_lower,created_at,last_login_at) VALUES('old','123','old','','Old','old',1,1)"); err != nil {
		t.Fatal(err)
	}
	if err = db.Close(); err != nil {
		t.Fatal(err)
	}
	for range 2 {
		s, err := openService(cfg)
		if err != nil {
			t.Fatal(err)
		}
		a, err := s.getAccount(s.db, "old")
		if err != nil || a.Dev || !a.Reauth {
			t.Fatalf("legacy account after migration: %+v, %v", a, err)
		}
		if err = s.db.Close(); err != nil {
			t.Fatal(err)
		}
	}
}

func TestDevChannelErrors(t *testing.T) {
	f := setup(t, true)
	f.roleCase.Store("member")
	session := f.login()
	expect(t, f.request("GET", "/v1/dev-channel", "", nil), 401)
	f.s.mu.Lock()
	f.s.betaCode = ""
	f.s.mu.Unlock()
	expect(t, f.request("GET", "/v1/dev-channel", session.JWT, nil), 503)
}

type cancelAfterExchange struct{ cancel context.CancelFunc }

func (c cancelAfterExchange) RoundTrip(r *http.Request) (*http.Response, error) {
	if r.URL.Path == "/users/@me/guilds/111/member" {
		c.cancel()
	}
	return http.DefaultTransport.RoundTrip(r)
}
func TestRefreshSurvivesDisconnect(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	f.s.client.Transport = cancelAfterExchange{cancel}
	f.time = f.time.Add(7 * time.Hour)
	if err := f.s.refreshDev(ctx, digest(a.Refresh)); err != nil {
		t.Fatal(err)
	}
	if ctx.Err() == nil {
		t.Fatal("expected disconnect")
	}
	f.time = f.time.Add(7 * time.Hour)
	if err := f.s.refreshDev(context.Background(), digest(a.Refresh)); err != nil || f.refreshCalls.Load() != 2 {
		t.Fatal("second refresh", err)
	}
}
