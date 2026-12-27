package stream

import (
	"archive/zip"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
)

const engineFolder = "RelayEngine"

// A copy of this app can carry The Relay's own engine: the engine's zip at the
// end of the exe. carriesEngine says whether this one does.
func carriesEngine(exe string) bool {
	z, err := zip.OpenReader(exe)
	if err != nil {
		return false
	}
	defer z.Close()
	for _, f := range z.File {
		if f.Name == engineFolder+"/bin/64bit/"+engineExe {
			return true
		}
	}
	return false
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
	// A folder without the engine in it is left from something else.
	home := filepath.Join(into, engineFolder)
	if _, err := os.Stat(home); err == nil {
		return errors.New("the folder " + home + " is in the way. Move it and open the app again")
	}
	return os.Rename(half, home)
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
	err := unpackEngine(exe, into)
	e.mu.Lock()
	defer e.mu.Unlock()
	e.carrier = ""
	if err != nil {
		e.engineProblem = "The Relay engine could not be set up: " + err.Error()
		return
	}
	e.engineExe = findEngine(filepath.Join(into, engineFolder, "bin", "64bit"))
	e.preferEngine()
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
