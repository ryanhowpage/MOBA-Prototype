package main

import (
	"encoding/binary"
	"errors"
	"io"
	"math"
	"os"
	"regexp"
	"strings"
	"time"
)

// Replay is what a .rrep file says about itself in its header
// (net/replay.gd in the game), which every version writes the same way.
type Replay struct {
	Path      string
	Bytes     int64
	Protocol  int
	Build     string // "Patch 0.18 · ad9a973 · protocol 149"
	Map       string
	TeamSize  int
	TeamCount int
	Teams     []string
	Started   time.Time // UTC
}

var errNotReplay = errors.New("that file isn't a Relay replay")

// maxHeader is far more than a header takes. It stops a file that isn't a
// replay from asking for gigabytes.
const maxHeader = 1 << 20

// maxTeam is more teams, and more players on one, than any match has.
const maxTeam = 32

// ReadReplay reads a replay's header.
func ReadReplay(path string) (Replay, error) {
	f, err := os.Open(path)
	if err != nil {
		return Replay{}, errors.New("that file can't be opened")
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil {
		return Replay{}, errors.New("that file can't be opened")
	}
	magic, _ := readStored(f)
	format, _ := readStored(f)
	header, err := readStored(f)
	h, ok := header.(map[string]any)
	if magic != "RRREPLAY" || err != nil || !ok {
		return Replay{}, errNotReplay
	}
	if n, _ := format.(int64); n < 1 {
		return Replay{}, errNotReplay
	}
	r := Replay{Path: path, Bytes: info.Size(), Protocol: number(h["protocol"]), TeamSize: number(h["team_size"]),
		TeamCount: number(h["team_count"])}
	r.Build, _ = h["build"].(string)
	if r.Map, _ = h["map_name"].(string); r.Map == "" {
		r.Map, _ = h["map"].(string)
	}
	if names, ok := h["team_names"].([]any); ok {
		for _, n := range names {
			if s, _ := n.(string); s != "" {
				r.Teams = append(r.Teams, s)
			}
		}
	}
	if s, _ := h["started_at"].(string); s != "" {
		r.Started, _ = time.Parse("2006-01-02T15:04:05", s)
	}
	if r.Protocol <= 0 || r.TeamSize < 0 || r.TeamSize > maxTeam || r.TeamCount < 0 || r.TeamCount > maxTeam {
		return Replay{}, errNotReplay
	}
	return r, nil
}

var commitInLabel = regexp.MustCompile(`· ([0-9a-f]{7,40})(-dirty)? ·`)

// Commit is the code the match server was built from, or "".
func (r Replay) Commit() string {
	if m := commitInLabel.FindStringSubmatch(r.Build); m != nil {
		return m[1]
	}
	return ""
}

// Patch is "0.18" or "0.16.4", or "" for replays from before patch numbers.
func (r Replay) Patch() string {
	first, _, _ := strings.Cut(r.Build, " · ")
	patch, found := strings.CutPrefix(first, "Patch ")
	if !found {
		return ""
	}
	return patch
}

func number(v any) int {
	switch n := v.(type) {
	case int64:
		return int(n)
	case float64:
		return int(n)
	}
	return 0
}

// readStored reads one value written by Godot's FileAccess.store_var.
func readStored(r io.Reader) (any, error) {
	var size uint32
	if err := binary.Read(r, binary.LittleEndian, &size); err != nil {
		return nil, err
	}
	if size > maxHeader {
		return nil, errNotReplay
	}
	b := make([]byte, size)
	if _, err := io.ReadFull(r, b); err != nil {
		return nil, err
	}
	d := decoder{b: b}
	v := d.value(0)
	return v, d.err
}

// decoder reads the few kinds of Godot value a replay header can hold.
type decoder struct {
	b   []byte
	err error
}

func (d *decoder) take(n int) []byte {
	if d.err != nil || n < 0 || n > len(d.b) {
		d.err = errNotReplay
		return make([]byte, 8)
	}
	out := d.b[:n]
	d.b = d.b[n:]
	return out
}

func (d *decoder) u32() uint32 { return binary.LittleEndian.Uint32(d.take(4)) }

func (d *decoder) text() string {
	n := int(d.u32())
	s := string(d.take(n))
	d.take((4 - n%4) % 4)
	if d.err != nil {
		return ""
	}
	return s
}

// element skips what a typed array or dictionary says about its elements.
func (d *decoder) element(kind uint32) {
	switch kind & 3 {
	case 1:
		d.u32()
	case 2, 3:
		d.text()
	}
}

func (d *decoder) value(depth int) any {
	if depth > 8 {
		d.err = errNotReplay
	}
	kind := d.u32()
	if d.err != nil {
		return nil
	}
	wide := kind&(1<<16) != 0
	switch kind & 0xFF {
	case 0:
		return nil
	case 1:
		return d.u32() != 0
	case 2:
		if wide {
			return int64(binary.LittleEndian.Uint64(d.take(8)))
		}
		return int64(int32(d.u32()))
	case 3:
		if wide {
			return math.Float64frombits(binary.LittleEndian.Uint64(d.take(8)))
		}
		return float64(math.Float32frombits(d.u32()))
	case 4, 21: // String, StringName
		return d.text()
	case 27: // Dictionary
		d.element(kind >> 16)
		d.element(kind >> 18)
		out := map[string]any{}
		for n := d.u32() & 0x7FFFFFFF; n > 0 && d.err == nil; n-- {
			key, _ := d.value(depth + 1).(string)
			out[key] = d.value(depth + 1)
		}
		return out
	case 28: // Array
		d.element(kind >> 16)
		out := []any{}
		for n := d.u32() & 0x7FFFFFFF; n > 0 && d.err == nil; n-- {
			out = append(out, d.value(depth+1))
		}
		return out
	case 34: // PackedStringArray
		out := []any{}
		for n := d.u32(); n > 0 && d.err == nil; n-- {
			out = append(out, d.text())
		}
		return out
	}
	d.err = errNotReplay
	return nil
}
