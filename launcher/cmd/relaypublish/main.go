// relaypublish publishes a game build (or the launcher) to the launcher's
// update bucket. It is the same tool as tools/launcher_publish.py, as a
// single exe for PCs without Python. Bucket layout and rules are in
// launcher/README.md.
//
//	RelayPublish.exe [-env FILE] build -channel beta -dir DIR -exe MOBA-BETA.exe [-notes patch_notes_beta.json] [-version V] [-dry-run]
//	RelayPublish.exe [-env FILE] build -channel main ... -live-approved     (only on Ryan's go-ahead)
//	RelayPublish.exe [-env FILE] launcher -file RelayLauncher.exe -version V [-rollback] [-skip-if-same]
//	RelayPublish.exe [-env FILE] rollback -channel beta -version V
//	RelayPublish.exe [-env FILE] status
//	RelayPublish.exe [-env FILE] remove channels/beta/manifest.json ...
//
// BETA is private: it is published to channels/beta-<RELAY_BETA_CODE>/ and
// the launcher shows it only after a tester enters that code.
//
// Keys come from the env file (RELAY_S3_ENDPOINT, RELAY_S3_BUCKET,
// RELAY_S3_ACCESS_KEY, RELAY_S3_SECRET_KEY, optional RELAY_S3_REGION) or
// the environment, and are never printed.
package main

import (
	"bufio"
	"bytes"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"

	"relaylauncher/updater"
)

const forbiddenExe = "5v5-3v3v3"

var excludes = []string{"*.zip", "*.zip.part*", "join-parts.bat", ".relay-install.json", "*.log",
	"Thumbs.db", ".DS_Store", "desktop.ini"}

type config struct {
	endpoint, bucket, access, secret, region string
	betaCode                                 string // RELAY_BETA_CODE: BETA lives at channels/beta-<code>/
}

// channelPath is the channel's folder under channels/. BETA needs the tester code.
func (c config) channelPath(channel string) string {
	if channel != "beta" {
		return channel
	}
	if !updater.ValidCode(c.betaCode) {
		fail("DEV BUILD is private: set RELAY_BETA_CODE (6-40 lowercase letters, digits or dashes) in the env file.")
	}
	return updater.BetaPath(c.betaCode)
}

var httpClient = &http.Client{Timeout: 30 * time.Minute}

func fail(format string, a ...any) {
	fmt.Fprintf(os.Stderr, format+"\n", a...)
	os.Exit(1)
}

func defaultEnvFile() string {
	home, _ := os.UserHomeDir()
	exe, _ := os.Executable()
	for _, p := range []string{
		filepath.Join(home, ".moba-secrets", "launcher-storage.env"),
		filepath.Join(home, "MOBA-prototype", ".moba-secrets", "launcher-storage.env"),
		filepath.Join(filepath.Dir(exe), "..", "..", ".moba-secrets", "launcher-storage.env"),
		"/mnt/project-files/.secrets/launcher-storage.env",
	} {
		if _, err := os.Stat(p); err == nil {
			return p
		}
	}
	return filepath.Join(home, ".moba-secrets", "launcher-storage.env")
}

func loadConfig(file string) config {
	v := map[string]string{}
	if f, err := os.Open(file); err == nil {
		s := bufio.NewScanner(f)
		for s.Scan() {
			line := strings.TrimSpace(s.Text())
			if line == "" || strings.HasPrefix(line, "#") {
				continue
			}
			if k, val, ok := strings.Cut(line, "="); ok {
				v[strings.TrimSpace(k)] = strings.Trim(strings.TrimSpace(val), `"'`)
			}
		}
		f.Close()
	}
	for _, k := range []string{"RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET", "RELAY_S3_ACCESS_KEY", "RELAY_S3_SECRET_KEY", "RELAY_S3_REGION", "RELAY_BETA_CODE"} {
		if e := os.Getenv(k); e != "" {
			v[k] = e
		}
	}
	var missing []string
	for _, k := range []string{"RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET", "RELAY_S3_ACCESS_KEY", "RELAY_S3_SECRET_KEY"} {
		if v[k] == "" {
			missing = append(missing, k)
		}
	}
	if len(missing) > 0 {
		fail("Missing settings: %s (set them in %s or the environment).", strings.Join(missing, ", "), file)
	}
	ep := v["RELAY_S3_ENDPOINT"]
	if !strings.Contains(ep, "://") {
		ep = "https://" + ep
	}
	region := v["RELAY_S3_REGION"]
	if region == "" {
		region = "us-east-1"
	}
	return config{strings.TrimRight(ep, "/"), v["RELAY_S3_BUCKET"], v["RELAY_S3_ACCESS_KEY"], v["RELAY_S3_SECRET_KEY"], region,
		strings.ToLower(v["RELAY_BETA_CODE"])}
}

func (c config) publicBase() string { return c.endpoint + "/" + c.bucket + "/" }

func hmacSHA(key []byte, msg string) []byte {
	h := hmac.New(sha256.New, key)
	h.Write([]byte(msg))
	return h.Sum(nil)
}

// escapeKey encodes an object key like the Python tool (safe: /-_.~ and alphanumerics).
func escapeKey(k string) string {
	var b strings.Builder
	for _, r := range []byte(k) {
		if (r >= 'A' && r <= 'Z') || (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || strings.IndexByte("/-_.~", r) >= 0 {
			b.WriteByte(r)
		} else {
			fmt.Fprintf(&b, "%%%02X", r)
		}
	}
	return b.String()
}

// request sends one SigV4-signed request. body is nil, []byte, or a file path (string).
func (c config) request(method, key string, body any, bodySHA string, headers map[string]string, now time.Time) (int, []byte, error) {
	u, err := url.Parse(c.endpoint)
	if err != nil {
		return 0, nil, err
	}
	p := "/" + c.bucket + "/" + escapeKey(key)
	amzDate := now.UTC().Format("20060102T150405Z")
	day := now.UTC().Format("20060102")
	var reader io.Reader
	var length int64
	switch b := body.(type) {
	case []byte:
		reader, length = bytes.NewReader(b), int64(len(b))
		s := sha256.Sum256(b)
		bodySHA = hex.EncodeToString(s[:])
	case string:
		f, err := os.Open(b)
		if err != nil {
			return 0, nil, err
		}
		defer f.Close()
		st, _ := f.Stat()
		reader, length = f, st.Size()
		if bodySHA == "" {
			bodySHA, _, _ = updater.HashFile(b)
		}
	default:
		s := sha256.Sum256(nil)
		bodySHA = hex.EncodeToString(s[:])
	}
	h := map[string]string{"host": u.Host, "x-amz-date": amzDate, "x-amz-content-sha256": bodySHA}
	for k, v := range headers {
		h[strings.ToLower(k)] = v
	}
	names := make([]string, 0, len(h))
	for k := range h {
		names = append(names, k)
	}
	sort.Strings(names)
	var canonHeaders strings.Builder
	for _, k := range names {
		canonHeaders.WriteString(k + ":" + strings.TrimSpace(h[k]) + "\n")
	}
	signed := strings.Join(names, ";")
	canonical := strings.Join([]string{method, p, "", canonHeaders.String(), signed, bodySHA}, "\n")
	scope := day + "/" + c.region + "/s3/aws4_request"
	cs := sha256.Sum256([]byte(canonical))
	toSign := strings.Join([]string{"AWS4-HMAC-SHA256", amzDate, scope, hex.EncodeToString(cs[:])}, "\n")
	k := hmacSHA([]byte("AWS4"+c.secret), day)
	k = hmacSHA(k, c.region)
	k = hmacSHA(k, "s3")
	k = hmacSHA(k, "aws4_request")
	sig := hex.EncodeToString(hmacSHA(k, toSign))
	req, err := http.NewRequest(method, c.endpoint+p, reader)
	if err != nil {
		return 0, nil, err
	}
	req.ContentLength = length
	for k, v := range h {
		if k != "host" {
			req.Header.Set(k, v)
		}
	}
	req.Header.Set("Authorization", fmt.Sprintf("AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, Signature=%s", c.access, scope, signed, sig))
	resp, err := httpClient.Do(req)
	if err != nil {
		return 0, nil, err
	}
	defer resp.Body.Close()
	out, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	return resp.StatusCode, out, nil
}

func (c config) put(key string, body any, contentType, bodySHA string, noCache bool) {
	h := map[string]string{"content-type": contentType, "x-amz-acl": "public-read"}
	if noCache {
		h["cache-control"] = "no-cache, max-age=0"
	}
	st, out, err := c.request("PUT", key, body, bodySHA, h, time.Now())
	if err != nil {
		fail("Upload of %s failed: %v", key, err)
	}
	if st != 200 && st != 201 {
		fail("Upload of %s failed: HTTP %d %s", key, st, truncate(string(out), 300))
	}
}

func (c config) exists(key string) bool {
	st, _, err := c.request("HEAD", key, nil, "", nil, time.Now())
	return err == nil && st == 200
}

func (c config) getJSON(key string, v any) bool {
	st, out, err := c.request("GET", key, nil, "", nil, time.Now())
	if err != nil || st != 200 {
		return false
	}
	return json.Unmarshal(out, v) == nil
}

func truncate(s string, n int) string {
	if len(s) > n {
		return s[:n]
	}
	return s
}

func objectKey(sha string) string { return "objects/" + sha[:2] + "/" + sha }

type localFile struct {
	updater.File
	full string
}

func scan(root string, extra []string) []localFile {
	var files []localFile
	filepath.Walk(root, func(full string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() {
			return nil
		}
		rel, _ := filepath.Rel(root, full)
		rel = filepath.ToSlash(rel)
		for _, pat := range append(excludes, extra...) {
			if m, _ := path.Match(pat, rel); m {
				return nil
			}
			if m, _ := path.Match(pat, info.Name()); m {
				return nil
			}
		}
		sum, size, err := updater.HashFile(full)
		if err != nil {
			fail("Could not read %s: %v", full, err)
		}
		files = append(files, localFile{updater.File{Path: rel, Size: size, SHA256: sum}, full})
		return nil
	})
	sort.Slice(files, func(i, j int) bool { return files[i].Path < files[j].Path })
	return files
}

func (c config) uploadObjects(files []localFile) (sent, skipped int) {
	seen := map[string]bool{}
	for _, f := range files {
		if seen[f.SHA256] {
			continue
		}
		seen[f.SHA256] = true
		key := objectKey(f.SHA256)
		if c.exists(key) {
			skipped++
			continue
		}
		fmt.Printf("  uploading %s (%.1f MB)\n", f.Path, float64(f.Size)/1048576)
		c.put(key, f.full, "application/octet-stream", f.SHA256, false)
		sent++
	}
	return
}

func readNotes(file string, count int) []updater.Note {
	if file == "" {
		return nil
	}
	b, err := os.ReadFile(file)
	if err != nil {
		fail("Could not read %s: %v", file, err)
	}
	var wrapped struct {
		Entries []updater.Note `json:"entries"`
	}
	if json.Unmarshal(b, &wrapped) != nil || wrapped.Entries == nil {
		_ = json.Unmarshal(b, &wrapped.Entries)
	}
	if len(wrapped.Entries) > count {
		wrapped.Entries = wrapped.Entries[:count]
	}
	return wrapped.Entries
}

type multi []string

func (m *multi) String() string     { return strings.Join(*m, ",") }
func (m *multi) Set(v string) error { *m = append(*m, v); return nil }

func main() {
	envFile := flag.String("env", defaultEnvFile(), "storage settings file")
	flag.Parse()
	if flag.NArg() == 0 {
		fail("usage: RelayPublish [-env FILE] build|launcher|rollback|status ...")
	}
	cmd, args := flag.Arg(0), flag.Args()[1:]
	switch cmd {
	case "build":
		fs := flag.NewFlagSet("build", flag.ExitOnError)
		channel := fs.String("channel", "", "main or beta")
		dir := fs.String("dir", "", "exported build folder")
		exe := fs.String("exe", "", "exe to launch, relative to -dir")
		version := fs.String("version", "", "version name (default <channel>-<UTC time>)")
		notes := fs.String("notes", "", "patch notes JSON")
		notesCount := fs.Int("notes-count", 3, "newest entries to show")
		live := fs.Bool("live-approved", false, "Ryan approved publishing to Main (LIVE)")
		dry := fs.Bool("dry-run", false, "show the manifest, upload nothing")
		var gameArgs, extra multi
		fs.Var(&gameArgs, "arg", "argument passed to the game (repeatable)")
		fs.Var(&extra, "exclude", "extra glob to leave out (repeatable)")
		fs.Parse(args)
		build(*envFile, *channel, *dir, *exe, *version, *notes, *notesCount, *live, *dry, gameArgs, extra)
	case "launcher":
		fs := flag.NewFlagSet("launcher", flag.ExitOnError)
		file := fs.String("file", "", "RelayLauncher.exe")
		version := fs.String("version", "", "required launcher version, for example 1.1.0")
		rollback := fs.Bool("rollback", false, "allow an older launcher version")
		skip := fs.Bool("skip-if-same", false, "skip an already published version")
		fs.Parse(args)
		if !appVersion.MatchString(*version) {
			fail("-version must be a dotted number, for example 1.1.0.")
		}
		publishLauncher(loadConfig(*envFile), *file, *version, *rollback, *skip)
	case "rollback":
		fs := flag.NewFlagSet("rollback", flag.ExitOnError)
		channel := fs.String("channel", "", "main or beta")
		version := fs.String("version", "", "published version to serve again")
		live := fs.Bool("live-approved", false, "Ryan approved changing Main (LIVE)")
		fs.Parse(args)
		if *channel == "main" && !*live {
			fail("The Main channel is LIVE and frozen. Roll it back only on Ryan's go-ahead, with -live-approved.")
		}
		c := loadConfig(*envFile)
		var m updater.Manifest
		cp := c.channelPath(*channel)
		if !c.getJSON("channels/"+cp+"/history/"+*version+".json", &m) {
			fail("No published %s build called %s.", *channel, *version)
		}
		b, _ := json.MarshalIndent(m, "", " ")
		c.put("channels/"+cp+"/manifest.json", b, "application/json", "", true)
		fmt.Printf("%s now serves %s.\n", *channel, *version)
	case "remove":
		// Deletes single keys, e.g. an old public manifest. Objects and
		// launcher files can't be removed this way.
		c := loadConfig(*envFile)
		for _, key := range args {
			if !strings.HasPrefix(key, "channels/") {
				fail("Only keys under channels/ can be removed: %s", key)
			}
			st, out, err := c.request("DELETE", key, nil, "", nil, time.Now())
			if err != nil || (st != 204 && st != 200 && st != 404) {
				fail("Could not remove %s: %v HTTP %d %s", key, err, st, truncate(string(out), 200))
			}
			fmt.Println("removed", key)
		}
	case "status":
		c := loadConfig(*envFile)
		for _, ch := range []string{"main", "beta"} {
			var m updater.Manifest
			cp := ch
			if ch == "beta" {
				if !updater.ValidCode(c.betaCode) {
					fmt.Println("beta  (DEV BUILD; no RELAY_BETA_CODE set)")
					continue
				}
				cp = updater.BetaPath(c.betaCode)
			}
			if !c.getJSON("channels/"+cp+"/manifest.json", &m) {
				fmt.Printf("%-5s not published\n", ch)
				continue
			}
			var total int64
			for _, f := range m.Files {
				total += f.Size
			}
			fmt.Printf("%-5s %s (%s, %d files, %.1f MB)\n", ch, m.Version, m.Published, len(m.Files), float64(total)/1048576)
		}
		var rel updater.LauncherRelease
		if c.getJSON("launcher/latest.json", &rel) {
			fmt.Println("launcher", rel.Version)
		} else {
			fmt.Println("launcher not published")
		}
		fmt.Println("Launcher address:", c.publicBase())
	default:
		fail("unknown command %q", cmd)
	}
}

// Match tools/launcher_publish.py build_features. The documented command
// runs from the repo root; the installed tool also lives in builds/Launcher.
func buildFeatures(channel string) []string {
	if channel == "main" {
		return nil
	}
	exe, _ := os.Executable()
	for _, repo := range []string{".", filepath.Join(filepath.Dir(exe), "..", "..")} {
		if st, err := os.Stat(filepath.Join(repo, "core", "spectator_app.gd")); err == nil && st.Mode().IsRegular() {
			return []string{"spectator"}
		}
	}
	return nil
}

func build(envFile, channel, dir, exe, version, notes string, notesCount int, live, dry bool, gameArgs, extra []string) {
	if channel != "main" && channel != "beta" {
		fail("-channel must be main or beta")
	}
	if channel == "main" && !live {
		fail("The Main channel is LIVE and frozen. Publish to it only on Ryan's go-ahead, with -live-approved.")
	}
	exe = filepath.ToSlash(exe)
	if strings.Contains(exe, forbiddenExe) {
		fail("Exe names must not include %q.", forbiddenExe)
	}
	root, _ := filepath.Abs(dir)
	if st, err := os.Stat(root); err != nil || !st.IsDir() {
		fail("No build folder at %s", root)
	}
	files := scan(root, extra)
	found := false
	for _, f := range files {
		if f.Path == exe {
			found = true
		}
		if strings.Contains(f.Path, forbiddenExe) && strings.HasSuffix(strings.ToLower(f.Path), ".exe") {
			fail("Exe names must not include %q: %s", forbiddenExe, f.Path)
		}
	}
	if !found {
		fail("%s is not in %s", exe, root)
	}
	now := time.Now().UTC()
	if version == "" {
		version = channel + "-" + now.Format("20060102-1504")
	}
	m := updater.Manifest{Format: 1, Channel: channel, Version: version, Published: now.Format("2006-01-02T15:04:05Z"),
		Exe: exe, Args: gameArgs, Features: buildFeatures(channel), Notes: readNotes(notes, notesCount)}
	if m.Args == nil {
		m.Args = []string{}
	}
	var total int64
	for _, f := range files {
		m.Files = append(m.Files, f.File)
		total += f.Size
	}
	if err := updater.Validate(&m); err != nil {
		fail("The manifest would be refused by the launcher: %v", err)
	}
	fmt.Printf("%s build %s: %d files, %.1f MB\n", channel, version, len(files), float64(total)/1048576)
	if dry {
		b, _ := json.MarshalIndent(m, "", "  ")
		fmt.Println(truncate(string(b), 4000))
		return
	}
	c := loadConfig(envFile)
	cp := c.channelPath(channel)
	sent, skipped := c.uploadObjects(files)
	b, _ := json.MarshalIndent(m, "", " ")
	c.put("channels/"+cp+"/history/"+version+".json", b, "application/json", "", false)
	c.put("channels/"+cp+"/manifest.json", b, "application/json", "", true)
	fmt.Printf("Published %s: %d new files uploaded, %d already there.\n", version, sent, skipped)
	fmt.Println("Launcher address:", c.publicBase())
}

var appVersion = regexp.MustCompile(`^[0-9]+(\.[0-9]+)+$`)

// Compare numeric components like the Python publisher, without integer overflow.
func olderVersion(version, current string) bool {
	a, b := strings.Split(version, "."), strings.Split(current, ".")
	for i := 0; i < len(a) && i < len(b); i++ {
		x, y := strings.TrimLeft(a[i], "0"), strings.TrimLeft(b[i], "0")
		if len(x) != len(y) {
			return len(x) < len(y)
		}
		if x != y {
			return x < y
		}
	}
	return len(a) < len(b)
}

// Only a missing manifest means this is the first publication.
func (c config) shouldPublish(version, sum string, rollback, skip bool) (bool, error) {
	if !appVersion.MatchString(version) {
		return false, fmt.Errorf("invalid launcher version %q", version)
	}
	status, body, err := c.request("GET", "launcher/latest.json", nil, "", nil, time.Now())
	if err != nil {
		return false, err
	}
	if status == http.StatusNotFound {
		return true, nil
	}
	var current updater.LauncherRelease
	if status != http.StatusOK || json.Unmarshal(body, &current) != nil || !appVersion.MatchString(current.Version) {
		return false, fmt.Errorf("cannot read published launcher version (HTTP %d)", status)
	}
	if version == current.Version {
		if !skip && current.SHA256 != sum {
			return false, fmt.Errorf("a different launcher file is already published as %s", version)
		}
		return false, nil
	}
	if !rollback && olderVersion(version, current.Version) {
		return false, fmt.Errorf("refusing to downgrade from %s to %s without -rollback", current.Version, version)
	}
	return true, nil
}

func publishLauncher(c config, file, version string, rollback, skip bool) {
	full, _ := filepath.Abs(file)
	name := filepath.Base(full)
	if strings.Contains(name, forbiddenExe) {
		fail("Exe names must not include %q.", forbiddenExe)
	}
	sum, size, err := updater.HashFile(full)
	if err != nil {
		fail("Could not read %s: %v", full, err)
	}
	publish, err := c.shouldPublish(version, sum, rollback, skip)
	if err != nil {
		fail("%v", err)
	}
	if !publish {
		fmt.Printf("Launcher %s is already published, nothing to do.\n", version)
		return
	}
	c.uploadObjects([]localFile{{updater.File{Path: name, Size: size, SHA256: sum}, full}})
	now := time.Now().UTC().Format("2006-01-02T15:04:05Z")
	rel := map[string]any{"version": version, "published": now, "size": size, "sha256": sum, "file": name}
	b, _ := json.MarshalIndent(rel, "", " ")
	c.put("launcher/latest.json", b, "application/json", "", true)
	c.put("launcher/"+name, full, "application/octet-stream", sum, true)
	fmt.Printf("Published launcher %s. Download link: %slauncher/%s\n", sum[:12], c.publicBase(), name)
}
