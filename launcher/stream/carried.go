package stream

import (
	"archive/zip"
	"errors"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"time"
)

const engineFolder = "RelayEngine"

// A copy of this app can carry The Relay's own engine: the engine's zip at the
// end of the exe. carriedEngine is its version, nil when there is none.
func carriedEngine(exe string) []int {
	z, err := zip.OpenReader(exe)
	if err != nil {
		return nil
	}
	defer z.Close()
	var version []int
	there := false
	for _, f := range z.File {
		switch f.Name {
		case engineFolder + "/bin/64bit/" + engineExe:
			there = true
		case engineFolder + "/" + engineAbout:
			if in, err := f.Open(); err == nil {
				raw, _ := io.ReadAll(io.LimitReader(in, 1<<16))
				version = engineVersion(raw)
				in.Close()
			}
		}
	}
	if !there {
		return nil
	}
	return append([]int{}, version...)
}

// engineAbout begins with "The Relay Streaming Engine 0.1.0".
const engineAbout = "ABOUT.txt"

var versionNumber = regexp.MustCompile(`\d+(\.\d+)+`)

func engineVersion(about []byte) (v []int) {
	line, _, _ := strings.Cut(string(about), "\n")
	for _, n := range strings.Split(versionNumber.FindString(line), ".") {
		if i, err := strconv.Atoi(n); err == nil {
			v = append(v, i)
		}
	}
	return v
}

// carriesNewer says whether an exe carries a newer engine than the one in home.
func carriesNewer(exe, home string) bool {
	carried := carriedEngine(exe)
	if carried == nil {
		return false
	}
	if findEngine(filepath.Join(home, "bin", "64bit")) == "" {
		return true
	}
	about, _ := os.ReadFile(filepath.Join(home, engineAbout))
	return slices.Compare(carried, engineVersion(about)) > 0
}

// unpackEngine puts the engine an exe carries into a folder. It gets its name
// there once it is whole, so one that was cut short is never started.
func unpackEngine(exe, into string) error {
	z, err := zip.OpenReader(exe)
	if err != nil {
		return err
	}
	defer z.Close()
	half := filepath.Join(into, engineFolder+".new")
	if err := os.RemoveAll(half); err != nil {
		return err
	}
	defer os.RemoveAll(half)
	for _, f := range z.File {
		name, ours := strings.CutPrefix(f.Name, engineFolder+"/")
		if !ours || strings.HasSuffix(f.Name, "/") {
			continue
		}
		if !filepath.IsLocal(filepath.FromSlash(name)) {
			return errors.New("a file has a bad name: " + f.Name)
		}
		if err := unpackFile(f, filepath.Join(half, filepath.FromSlash(name))); err != nil {
			return err
		}
	}
	home, old := filepath.Join(into, engineFolder), filepath.Join(into, engineFolder+".old")
	if _, err := os.Stat(home); err == nil {
		// A folder without the engine in it is left from something else.
		if findEngine(filepath.Join(home, "bin", "64bit")) == "" {
			return errors.New("the folder " + home + " is in the way. Move it and open the app again")
		}
		if err := os.RemoveAll(old); err != nil {
			return err
		}
		if err := moveFolder(home, old); err != nil {
			return err // it is running
		}
	}
	if err := moveFolder(half, home); err != nil {
		moveFolder(old, home) // the older one still works
		return err
	}
	os.RemoveAll(old) // only now: until here it may be the only one
	return nil
}

// moveFolder tries for three seconds. The engine's web page helpers close a
// moment after it, and a virus scanner may hold new files.
func moveFolder(from, to string) error {
	err := os.Rename(from, to)
	for try := 0; err != nil && !errors.Is(err, fs.ErrNotExist) && try < 12; try++ {
		time.Sleep(250 * time.Millisecond)
		err = os.Rename(from, to)
	}
	return err
}

func unpackFile(f *zip.File, to string) error {
	in, err := f.Open()
	if err != nil {
		return err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(to), 0o755); err != nil {
		return err
	}
	out, err := os.Create(to)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		return err
	}
	return out.Close()
}

// setUpEngine unpacks the engine this app carries, before the first link.
func (e *engine) setUpEngine() {
	e.mu.Lock()
	exe, into := e.carrier, e.engineHome
	e.mu.Unlock()
	if exe == "" {
		return
	}
	e.mu.Lock()
	had := e.engineExe
	e.mu.Unlock()
	var err error
	if had == "" || e.closeEngine() { // it may still be live from before
		err = unpackEngine(exe, into)
	}
	e.mu.Lock()
	defer e.mu.Unlock()
	e.carrier = ""
	if had != "" && err != nil {
		return // the older one stays, until the next start
	}
	if err != nil {
		e.engineProblem = "The Relay engine could not be set up: " + err.Error()
		return
	}
	e.engineExe = findEngine(filepath.Join(into, engineFolder, "bin", "64bit"))
	e.preferEngine()
}

// closeEngine ends an engine left running by an earlier copy of the app, which
// an open game keeps awake. It refuses while live or recording. Says whether
// none is running.
func (e *engine) closeEngine() bool {
	if !programRunning(engineExe) {
		return true
	}
	at := readRemote(e.engineRemote())
	if !at.enabled {
		return false
	}
	c, err := dialOBS(at.port, at.password)
	if err != nil {
		return false
	}
	defer c.close()
	if _, err := c.once("Shutdown", nil); err != nil {
		return false
	}
	for range 40 {
		if !programRunning(engineExe) {
			return true
		}
		time.Sleep(250 * time.Millisecond)
	}
	return false
}

// preferEngine streams with the engine wherever there is one, unless OBS was
// picked in Setup. Hold mu.
func (e *engine) preferEngine() {
	if e.engineExe != "" && !e.set.UsesPicked {
		e.set.Uses = usesRelay
	} else if e.engineExe == "" {
		e.set.Uses = usesOBS
	}
}
