package main

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"time"

	"relaylauncher/updater"
)

// Build is one published build in the replay archive (tools/replay_archive.py).
type Build struct {
	Channel   string         `json:"channel"`
	Version   string         `json:"version"`
	Commit    string         `json:"commit"`
	Protocol  int            `json:"protocol"`
	Published string         `json:"published"`
	Exe       string         `json:"exe"`
	Args      []string       `json:"args"`
	Files     []updater.File `json:"files"`
}

func (b Build) manifest() *updater.Manifest {
	return &updater.Manifest{Format: 1, Channel: b.Channel, Version: b.Version, Published: b.Published,
		Exe: b.Exe, Args: b.Args, Files: b.Files}
}

func (b Build) size() (n int64) {
	for _, f := range b.Files {
		n += f.Size
	}
	return n
}

func (b Build) when() time.Time {
	t, _ := time.Parse(time.RFC3339, b.Published)
	return t
}

// folder is the build's own install folder. The commit tells two LIVE builds
// of one patch apart.
func (b Build) folder() string {
	clean := func(r rune) rune {
		if r >= 'a' && r <= 'z' || r >= 'A' && r <= 'Z' || r >= '0' && r <= '9' || r == '-' || r == '.' && b.Version != ".." {
			return r
		}
		return '_'
	}
	return strings.Map(clean, b.Channel+"-"+b.Version+"-"+b.Commit)
}

// indexPaths are the lists this person can read: LIVE for everyone, DEV and
// Voyager Test with the tester code.
func indexPaths(code string) map[string]string {
	paths := map[string]string{"main": "channels/archive/index.json"}
	if updater.ValidCode(code) {
		paths["beta"] = "channels/archive-" + updater.BetaPath(code) + "/index.json"
		paths["vtest"] = "channels/archive-" + updater.VoyagerTestPath(code) + "/index.json"
	}
	return paths
}

// fetchBuilds downloads the lists. Each is saved in cache, and the saved copy
// stands in for one that can't be reached; with cache "" only the server counts. The error is the first list that
// is neither. codeWrong means the server has no DEV list for this code.
func fetchBuilds(base, code, cache string) (builds []Build, codeWrong bool, err error) {
	c := &updater.Channel{BaseURL: base, Client: updater.TimedClient(15 * time.Second)}
	for channel, path := range indexPaths(code) {
		var index struct {
			Format int     `json:"format"`
			Builds []Build `json:"builds"`
		}
		saved := filepath.Join(cache, "archive-"+channel+".json")
		ferr := c.FetchJSON(path, &index)
		if errors.Is(ferr, updater.ErrNotPublished) {
			codeWrong = codeWrong || channel == "beta"
			continue
		}
		if ferr != nil {
			b, rerr := os.ReadFile(saved)
			if cache == "" || rerr != nil || json.Unmarshal(b, &index) != nil {
				if err == nil {
					err = ferr
				}
				continue
			}
		} else if b, merr := json.Marshal(index); merr == nil && cache != "" {
			_ = os.MkdirAll(cache, 0o755)
			_ = os.WriteFile(saved, b, 0o644)
		}
		for _, b := range index.Builds {
			if b.Channel == channel && updater.Validate(b.manifest()) == nil {
				builds = append(builds, b)
			}
		}
	}
	return builds, codeWrong, err
}

// pick finds the build to open a replay with, or nil. Only one with the same
// protocol can. Of those it takes the very code the match ran on, else the
// newest one from before the match, else the first one after it. Voyager Test
// comes last: its Voyagers are not the ones DEV and LIVE have.
func pick(builds []Build, r Replay) *Build {
	var best *Build
	commit := r.Commit()
	exact := func(b *Build) bool {
		c := strings.TrimSuffix(b.Commit, "-dirty")
		return len(c) >= 7 && commit != "" && (strings.HasPrefix(commit, c) || strings.HasPrefix(c, commit))
	}
	better := func(a, b *Build) bool {
		if exact(a) != exact(b) {
			return exact(a)
		}
		if (a.Channel == "vtest") != (b.Channel == "vtest") {
			return b.Channel == "vtest"
		}
		before, other := !a.when().After(r.Started), !b.when().After(r.Started)
		if before != other {
			return before
		}
		return a.when().After(b.when()) == before
	}
	for i := range builds {
		if b := &builds[i]; b.Protocol == r.Protocol && (best == nil || better(b, best)) {
			best = b
		}
	}
	return best
}
