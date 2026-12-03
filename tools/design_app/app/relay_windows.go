package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"golang.org/x/sys/windows"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"syscall"
	"time"
)

type relay struct {
	root string
	mu   sync.Mutex
}
type config struct {
	Mailbox string `json:"relay_mailbox"`
}

var subjects = map[string]string{"new-item": "New Item", "new-voyager": "New Voyager", "rework": "Voyager Rework", "item-rework": "Item Rework", "planned-voyager": "Planned Voyager"}
var timing = regexp.MustCompile(`(?m)^Release timing: (Within The Week|Two Weeks|More Than Two Weeks|Not set)\r?$`)
var restricted = regexp.MustCompile(`(?i)\b\d{1,3}(\.\d{1,3}){3}\b|gh[pousr]_[a-z0-9]{20,}|github_pat_[a-z0-9_]{20,}|\bsk-[a-z0-9_-]{20,}|AIza[0-9a-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|\b(password|passwd|secret|api[_-]?key|token)\s*[:=]\s*\S+|@(everyone|here)\b|<@!?\d+>`)

func validMailbox(dir string) bool {
	if !filepath.IsAbs(dir) {
		return false
	}
	st, err := os.Stat(filepath.Join(dir, "agents", "inbox", "claude"))
	return err == nil && st.IsDir()
}
func (b *relay) mailbox() (string, error) {
	path := filepath.Join(b.root, "config.json")
	data, err := os.ReadFile(path)
	if err == nil {
		var cfg config
		if err = json.Unmarshal(data, &cfg); err != nil {
			return "", err
		}
		if cfg.Mailbox != "" {
			if validMailbox(cfg.Mailbox) {
				return cfg.Mailbox, nil
			}
			return "", fmt.Errorf("check relay_mailbox in config.json")
		}
	} else if !os.IsNotExist(err) {
		return "", err
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return "", err
	}
	for _, folder := range []string{"", "Documents", "Desktop"} {
		p := filepath.Join(home, folder, "relay-mailbox")
		if validMailbox(p) {
			return p, nil
		}
	}
	cmd := exec.Command("powershell.exe", "-NoProfile", "-STA", "-Command", `Add-Type -AssemblyName System.Windows.Forms
$d = New-Object Windows.Forms.FolderBrowserDialog
$d.Description = 'Choose the relay-mailbox folder'
if ($d.ShowDialog() -eq 'OK') { [Console]::OutputEncoding = [Text.Encoding]::UTF8; [Console]::Write($d.SelectedPath) }`)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true}
	picked, err := cmd.Output()
	if err != nil {
		return "", err
	}
	dir := strings.TrimSpace(string(picked))
	if !validMailbox(dir) {
		return "", fmt.Errorf("choose a relay-mailbox folder containing agents/inbox/claude")
	}
	data, err = json.Marshal(config{dir})
	if err == nil {
		err = atomicWrite(path, data)
	}
	return dir, err
}

func publishNew(path string, data []byte) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".pending-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	_, err = f.Write(data)
	closeErr := f.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	src, err := windows.UTF16PtrFromString(f.Name())
	if err != nil {
		return err
	}
	dest, err := windows.UTF16PtrFromString(path)
	if err != nil {
		return err
	}
	return windows.MoveFile(src, dest)
}
func (b *relay) send(w http.ResponseWriter, r *http.Request) {
	var req struct{ Kind, Subject, Body string }
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<20)).Decode(&req); err != nil {
		http.Error(w, "Invalid request", 400)
		return
	}
	label, ok := subjects[req.Kind]
	match := timing.FindStringSubmatch(req.Body)
	if !ok || len(match) == 0 || restricted.MatchString(req.Body) {
		http.Error(w, "Check the release timing and remove restricted relay content.", 400)
		return
	}
	if req.Kind == "planned-voyager" {
		name := strings.TrimSpace(req.Subject)
		if name == "" || strings.ContainsAny(name, "\r\n") || restricted.MatchString(name) || len([]rune(name)) > 80 {
			http.Error(w, "Check the planned Voyager name.", 400)
			return
		}
		label += " " + name
	}
	b.mu.Lock()
	defer b.mu.Unlock()
	mailbox, err := b.mailbox()
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	history := filepath.Join(b.root, "sent")
	if err = os.MkdirAll(history, 0700); err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	now := time.Now().UTC()
	prefix := now.Format("20060102-150405") + "-ryan-" + req.Kind
	for n := 1; ; n++ {
		id := prefix
		if n > 1 {
			id = fmt.Sprintf("%s-%d", prefix, n)
		}
		filename := id + ".md"
		text := fmt.Sprintf("id: %s\nfrom: ryan\nto: claude\ntype: task\nsubject: Design request (%s): %s\nreply-to:\nrefs:\nsent-at: %s\n---\n%s\n", id, match[1], label, now.Format(time.RFC3339), strings.TrimSpace(req.Body))
		saved := filepath.Join(history, filename)
		err = publishNew(saved, []byte(text))
		if errors.Is(err, os.ErrExist) {
			continue
		}
		if err == nil {
			err = publishNew(filepath.Join(mailbox, "agents", "inbox", "claude", filename), []byte(text))
			if err != nil {
				os.Remove(saved)
				if errors.Is(err, os.ErrExist) {
					continue
				}
			}
		}
		if err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		break
	}
	info, err := os.Stat(filepath.Join(mailbox, ".relay-local"))
	if err != nil || time.Since(info.ModTime()) > 2*time.Minute {
		fmt.Fprint(w, "Saved; it goes out when the relay sync helper is running.")
		return
	}
	fmt.Fprint(w, "Sent to Claude. A design thread will pick it up.")
}
