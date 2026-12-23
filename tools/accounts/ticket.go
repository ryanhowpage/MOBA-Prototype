package main

import (
	"net"
	"net/http"
	"net/netip"
	"regexp"
	"strconv"
	"strings"
)

const ticketSeconds = 120

type ticketClaims struct {
	claims
	Typ string `json:"typ"`
	Aud string `json:"aud"`
	JTI string `json:"jti"`
	// An approved caster (casters.go).
	Caster bool `json:"caster,omitempty"`
	ticketProgress
}

var hostLabel = regexp.MustCompile(`^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$`)

func ticketAudience(value string) (string, bool) {
	if len(value) > 255 {
		return "", false
	}
	host, port, err := net.SplitHostPort(value)
	if err != nil || host == "" || port == "" {
		return "", false
	}
	number, err := strconv.ParseUint(port, 10, 16)
	if err != nil || number == 0 {
		return "", false
	}
	host = strings.ToLower(host)
	if strings.HasPrefix(value, "[") {
		addr, err := netip.ParseAddr(host)
		if err != nil || !addr.Is6() || addr.Zone() != "" {
			return "", false
		}
	} else {
		for _, label := range strings.Split(strings.TrimSuffix(host, "."), ".") {
			if !hostLabel.MatchString(label) {
				return "", false
			}
		}
	}
	return net.JoinHostPort(host, strconv.FormatUint(number, 10)), true
}

func (s *service) ticket(w http.ResponseWriter, r *http.Request) error {
	a, err := s.identity(s.db, bearer(r))
	if err != nil {
		return err
	}
	var input struct{ Aud, Channel string }
	if err := body(w, r, &input); err != nil {
		return err
	}
	aud, ok := ticketAudience(input.Aud)
	if !ok {
		return bad()
	}
	if !s.allow("ticket:"+a.ID, false) {
		return fail(http.StatusTooManyRequests, "rate_limit", "Please wait before trying again.")
	}
	progress, err := s.ticketFor(a, input.Channel)
	if err != nil {
		return err
	}
	caster, err := s.isCaster(a)
	if err != nil {
		return err
	}
	k, _ := s.credentials()
	iat := max(s.now().Unix(), a.validAfter)
	token, err := k.sign(ticketClaims{
		claims: claims{Dev: a.Dev, Iss: "relay-accounts", Sub: a.ID, Name: a.Name, Did: a.did, Iat: iat, Exp: iat + ticketSeconds, Ver: 1},
		Typ:    "join", Aud: aud, JTI: randomToken(16), Caster: caster, ticketProgress: progress,
	})
	if err != nil {
		return err
	}
	respond(w, 200, map[string]any{"ticket": token, "expires_in": ticketSeconds})
	return nil
}
