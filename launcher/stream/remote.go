package stream

import (
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"errors"
	"io/fs"
	"os"
	"path/filepath"
)

// OBS keeps its remote control settings in this file. It reads the file when
// it starts and writes it when it closes, so only change it while OBS is closed.
func remoteFile(appData string) string {
	return filepath.Join(appData, "obs-studio", "plugin_config", "obs-websocket", "config.json")
}

type remote struct {
	enabled  bool
	port     int
	password string
}

func readRemote(file string) remote {
	r := remote{port: 4455}
	raw, err := os.ReadFile(file)
	if err != nil {
		return r
	}
	var o obj
	if json.Unmarshal(raw, &o) != nil {
		return r
	}
	r.enabled = yes(o, "server_enabled")
	if p := int(num(o, "server_port")); p > 0 {
		r.port = p
	}
	r.password = str(o, "server_password")
	return r
}

// enableRemote turns OBS's remote control on, keeping every other setting and
// any password that is already there. It always asks for a password.
func enableRemote(file string) error {
	o := obj{}
	raw, err := os.ReadFile(file)
	if err == nil {
		err = json.Unmarshal(raw, &o)
	}
	if (err != nil && !errors.Is(err, fs.ErrNotExist)) || o == nil {
		return errors.New("OBS's remote control settings can't be read. In OBS, open Tools, WebSocket Server Settings, and turn the server on there")
	}
	o["server_enabled"] = true
	o["auth_required"] = true
	o["first_load"] = false
	if num(o, "server_port") == 0 {
		o["server_port"] = 4455
	}
	if str(o, "server_password") == "" {
		b := make([]byte, 18)
		if _, err := rand.Read(b); err != nil {
			return err
		}
		o["server_password"] = base64.RawURLEncoding.EncodeToString(b)
	}
	raw, err = json.MarshalIndent(o, "", "    ")
	if err != nil {
		return err
	}
	if err = os.MkdirAll(filepath.Dir(file), 0o755); err != nil {
		return err
	}
	if err = os.WriteFile(file+".new", raw, 0o600); err != nil {
		return err
	}
	return os.Rename(file+".new", file)
}
