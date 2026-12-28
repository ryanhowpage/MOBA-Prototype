package updater

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

// cutWriter drops the connection once left bytes of the body are sent.
type cutWriter struct {
	http.ResponseWriter
	left int
}

func (w *cutWriter) Write(p []byte) (int, error) {
	if len(p) > w.left {
		w.ResponseWriter.Write(p[:w.left])
		w.ResponseWriter.(http.Flusher).Flush()
		panic(http.ErrAbortHandler)
	}
	w.left -= len(p)
	return w.ResponseWriter.Write(p)
}

// A download that is cut off continues where it stopped, and starts over when
// the server can't continue it or no longer has the same file.
func TestCutOffDownload(t *testing.T) {
	good := make([]byte, 100_000)
	for i := range good {
		good[i] = byte(i * i >> 3)
	}
	bad := bytes.Repeat([]byte("x"), len(good))
	const cut = 60_000
	serve := func(w http.ResponseWriter, r *http.Request, data []byte, etag string) {
		w.Header().Set("ETag", etag)
		http.ServeContent(w, r, "", time.Time{}, bytes.NewReader(data))
	}
	first := func(w http.ResponseWriter, r *http.Request) { serve(&cutWriter{w, cut}, r, good, `"a"`) }
	whole := func(w http.ResponseWriter, r *http.Request) { serve(w, r, good, `"a"`) }
	ignoresRange := func(w http.ResponseWriter, r *http.Request) {
		r.Header.Del("Range")
		serve(w, r, good, `"a"`)
	}
	status := func(code int) http.HandlerFunc {
		return func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(code) }
	}
	const rest = "bytes=60000-"
	for _, tc := range []struct {
		name   string
		tries  []http.HandlerFunc
		ranges []string // the Range each try must ask for
		want   string   // the error, "" when the file arrives
	}{
		{"continues", []http.HandlerFunc{first, whole}, []string{"", rest}, ""},
		{"cut twice", []http.HandlerFunc{first, func(w http.ResponseWriter, r *http.Request) {
			serve(&cutWriter{w, 30_000}, r, good, `"a"`)
		}, whole}, []string{"", rest, "bytes=90000-"}, ""},
		{"server ignores Range", []http.HandlerFunc{first, ignoresRange}, []string{"", rest}, ""},
		{"file changed", []http.HandlerFunc{func(w http.ResponseWriter, r *http.Request) {
			serve(&cutWriter{w, cut}, r, bad, `"old"`)
		}, whole}, []string{"", rest}, ""},
		{"file changed and If-Range ignored", []http.HandlerFunc{func(w http.ResponseWriter, r *http.Request) {
			serve(&cutWriter{w, cut}, r, bad, `"old"`)
		}, func(w http.ResponseWriter, r *http.Request) {
			r.Header.Del("If-Range")
			whole(w, r)
		}, whole}, []string{"", rest, ""}, ""},
		{"wrong part sent", []http.HandlerFunc{first, func(w http.ResponseWriter, r *http.Request) {
			r.Header.Set("Range", "bytes=5-")
			whole(w, r)
		}, whole}, []string{"", rest, ""}, ""},
		{"no ETag", []http.HandlerFunc{func(w http.ResponseWriter, r *http.Request) {
			serve(&cutWriter{w, cut}, r, good, "")
		}, whole}, []string{"", ""}, ""},
		{"weak ETag", []http.HandlerFunc{func(w http.ResponseWriter, r *http.Request) {
			serve(&cutWriter{w, cut}, r, good, `W/"a"`)
		}, whole}, []string{"", ""}, ""},
		{"busy server keeps the part", []http.HandlerFunc{first, status(503), whole}, []string{"", rest, rest}, ""},
		{"Range refused", []http.HandlerFunc{first, status(416), whole}, []string{"", rest, ""}, ""},
		{"never finishes", []http.HandlerFunc{first, status(503), status(503)}, []string{"", rest, rest}, "HTTP 503"},
		{"always damaged", []http.HandlerFunc{func(w http.ResponseWriter, r *http.Request) {
			serve(w, r, bad, `"old"`)
		}, func(w http.ResponseWriter, r *http.Request) {
			serve(w, r, bad, `"old"`)
		}, func(w http.ResponseWriter, r *http.Request) {
			serve(w, r, bad, `"old"`)
		}}, []string{"", "", ""}, "damaged"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			var ranges []string
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				ranges = append(ranges, r.Header.Get("Range"))
				if len(ranges) > len(tc.tries) {
					t.Error("too many tries")
					return
				}
				tc.tries[len(ranges)-1](w, r)
			}))
			defer srv.Close()
			sum := sha256.Sum256(good)
			c := &Channel{BaseURL: srv.URL + "/"}
			dest := filepath.Join(t.TempDir(), "file")
			var done atomic.Int64
			err := c.fetchObject(File{Path: "game", Size: int64(len(good)), SHA256: hex.EncodeToString(sum[:])}, dest, &done)
			srv.Close()
			if !slices.Equal(ranges, tc.ranges) {
				t.Errorf("asked for %q, want %q", ranges, tc.ranges)
			}
			got, readErr := os.ReadFile(dest)
			if tc.want != "" {
				if err == nil || !strings.Contains(err.Error(), tc.want) || done.Load() != 0 || !os.IsNotExist(readErr) {
					t.Fatalf("error %v, progress %d, file left behind: %v", err, done.Load(), readErr)
				}
			} else if err != nil || !bytes.Equal(got, good) || done.Load() != int64(len(good)) {
				t.Fatalf("error %v, file right: %v, progress %d", err, bytes.Equal(got, good), done.Load())
			}
		})
	}
}
