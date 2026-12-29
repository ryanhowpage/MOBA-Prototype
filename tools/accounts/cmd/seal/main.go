// Command seal encrypts the Actions secret for the provisioned account server.
package main

import (
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"golang.org/x/crypto/nacl/box"
	"os"
	"strings"
)

func run() error {
	pubPath := flag.String("pub", "data/accounts/box.pub", "base64 public key")
	out := flag.String("out", "secrets.sealed", "output file")
	flag.Parse()
	secret := os.Getenv("DISCORD_CLIENT_SECRET")
	b, e := os.ReadFile(*pubPath)
	if os.IsNotExist(e) || secret == "" {
		return nil
	}
	if e != nil {
		return e
	}
	raw, e := base64.StdEncoding.DecodeString(strings.TrimSpace(string(b)))
	if e != nil || len(raw) != 32 {
		return errors.New("invalid box public key")
	}
	var key [32]byte
	copy(key[:], raw)
	fields := map[string]any{"discord_client_secret": secret}
	// Optional: the private Discord channel webhook that gets a message per tournament signup.
	if hook := strings.TrimSpace(os.Getenv("SIGNUP_WEBHOOK")); hook != "" {
		fields["signup_webhook"] = hook
	}
	if code := strings.TrimSpace(os.Getenv("RELAY_BETA_CODE")); code != "" {
		fields["relay_beta_code"] = code
	}
	// Lets the account service start matches on the ranked match servers.
	if key := strings.TrimSpace(os.Getenv("RANKED_LOBBY_KEY")); key != "" {
		fields["ranked_lobby_key"] = key
	}
	// Lets the account service rent extra match servers (extra_servers.go).
	if key := strings.TrimSpace(os.Getenv("VULTR_API_KEY")); key != "" {
		fields["vultr_api_key"] = key
	}
	// Where those servers download their setup and builds, once the repository is private.
	if files := strings.TrimSpace(os.Getenv("SERVER_FILES")); files != "" {
		fields["server_files"] = files
	}
	// Lets the account service sell skins on DEV with PayPal's test money (purchases.go).
	app := map[string]string{"client": strings.TrimSpace(os.Getenv("PAYPAL_SANDBOX_CLIENT_ID")), "secret": strings.TrimSpace(os.Getenv("PAYPAL_SANDBOX_SECRET")), "webhook": strings.TrimSpace(os.Getenv("PAYPAL_SANDBOX_WEBHOOK_ID"))}
	if app["client"] != "" && app["secret"] != "" && app["webhook"] != "" {
		fields["paypal"] = map[string]any{"dev": app}
	}
	plain, e := json.Marshal(fields)
	if e != nil {
		return e
	}
	cipher, e := box.SealAnonymous(nil, plain, &key, rand.Reader)
	if e != nil {
		return e
	}
	return os.WriteFile(*out, cipher, 0600)
}
func main() {
	if e := run(); e != nil {
		fmt.Fprintln(os.Stderr, e)
		os.Exit(1)
	}
}
