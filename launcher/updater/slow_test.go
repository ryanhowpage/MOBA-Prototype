package updater

import (
	"bytes"
	"crypto/sha256"
	"crypto/tls"
	"encoding/hex"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

// A download that crawls or goes silent continues on another connection, and a
// line that is slow on every connection is left to finish.
func TestSlowDownloadSwitchesConnection(t *testing.T) {
	good := make([]byte, 400_000)
	for i := range good {
		good[i] = byte(i * i >> 3)
	}
	// newClient copies the default transport: let it trust the test servers.
	// They all use the same certificate.
	tlsServer := httptest.NewTLSServer(nil)
	tlsServer.Close()
	usual := http.DefaultTransport
	trusting := usual.(*http.Transport).Clone()
	trusting.TLSClientConfig = &tls.Config{RootCAs: tlsServer.Client().Transport.(*http.Transport).TLSClientConfig.RootCAs}
	http.DefaultTransport = trusting
	t.Cleanup(func() { http.DefaultTransport = usual })
	const crawl, dead, fast, drop = 1000, 0, -1, -2 // bytes every 10 ms
	for _, tc := range []struct {
		name   string
		speeds []int // of each connection; the last one repeats
		etag   string
		conns  int
	}{
		{"crawls once", []int{crawl, fast}, `"a"`, 2},
		{"silent without ETag", []int{dead, fast}, "", 2},
		{"goes silent", []int{dead, fast}, `"a"`, 2},
		{"silent more often than it may fail", []int{dead, dead, dead, dead, dead, fast}, `"a"`, 6},
		{"slow line", []int{crawl}, `"a"`, 1 + slowSwitches},
		{"can't continue", []int{crawl}, "", 1},
		{"short drop", []int{drop}, `"a"`, 1},
		{"fast", []int{fast}, `"a"`, 1},
	} {
		for _, h2 := range []bool{false, true} {
			t.Run(tc.name+map[bool]string{false: " HTTP 1", true: " HTTP 2"}[h2], func(t *testing.T) {
				t.Parallel()
				var mu sync.Mutex
				conns := map[string]bool{}
				var starts []string
				handler := func(w http.ResponseWriter, r *http.Request) {
					mu.Lock()
					conns[r.RemoteAddr] = true
					if want := map[bool]int{false: 1, true: 2}[h2]; r.ProtoMajor != want {
						t.Errorf("HTTP %d, want %d", r.ProtoMajor, want)
					}
					starts = append(starts, r.Header.Get("Range"))
					speed := tc.speeds[min(len(starts), len(tc.speeds))-1]
					mu.Unlock()
					w.Header().Set("ETag", tc.etag)
					if tc.etag == "" {
						w.Header().Del("ETag")
					}
					http.ServeContent(&slowWriter{w, r, speed}, r, "", time.Time{}, bytes.NewReader(good))
				}
				srv := httptest.NewUnstartedServer(http.HandlerFunc(handler))
				if h2 {
					srv.EnableHTTP2 = true
					srv.StartTLS()
				} else {
					srv.Start()
				}
				defer srv.Close()
				sum := sha256.Sum256(good)
				c := &Channel{BaseURL: srv.URL + "/", slowWindow: 300 * time.Millisecond}
				if h2 {
					c.Client = newClient()
				}
				dest := filepath.Join(t.TempDir(), "file")
				var done atomic.Int64
				err := c.fetchObject(File{Path: "game", Size: int64(len(good)), SHA256: hex.EncodeToString(sum[:])}, dest, &done)
				if err != nil {
					t.Fatal(err)
				}
				if got, _ := os.ReadFile(dest); !bytes.Equal(got, good) || done.Load() != int64(len(good)) {
					t.Fatalf("file right: %v, progress %d", bytes.Equal(got, good), done.Load())
				}
				mu.Lock()
				defer mu.Unlock()
				if len(starts) != tc.conns || len(conns) != tc.conns {
					t.Fatalf("%d requests on %d connections, want %d: %q", len(starts), len(conns), tc.conns, starts)
				}
				if tc.speeds[0] == crawl && tc.conns > 1 && starts[1] == "" {
					t.Fatal("started over")
				}
				if tc.name == "crawls once" {
					// The next file goes straight to the good connection.
					mu.Unlock()
					err := c.fetchObject(File{Path: "next", Size: int64(len(good)), SHA256: hex.EncodeToString(sum[:])}, dest+"2", &done)
					mu.Lock()
					if err != nil || len(conns) != tc.conns {
						t.Fatalf("next file: %v, %d connections", err, len(conns))
					}
				}
			})
		}
	}
}

// slowWriter sends n bytes every 10 ms, everything at once below 0, and only
// the headers and a first bit for 0. For -2 the line is fast enough but sends
// nothing for more than a slowWindow in the middle of every write.
type slowWriter struct {
	http.ResponseWriter
	r *http.Request
	n int
}

func (w *slowWriter) Write(p []byte) (int, error) {
	if w.n == -1 {
		return w.ResponseWriter.Write(p)
	}
	if w.n == -2 {
		half := len(p) / 2
		w.ResponseWriter.Write(p[:half])
		w.ResponseWriter.(http.Flusher).Flush()
		select {
		case <-w.r.Context().Done():
			return half, w.r.Context().Err()
		case <-time.After(700 * time.Millisecond):
		}
		n, err := w.ResponseWriter.Write(p[half:])
		return half + n, err
	}
	sent := 0
	for sent < len(p) {
		n := min(max(w.n, 100), len(p)-sent)
		if _, err := w.ResponseWriter.Write(p[sent : sent+n]); err != nil {
			return sent, err
		}
		sent += n
		w.ResponseWriter.(http.Flusher).Flush()
		if w.n == 0 {
			<-w.r.Context().Done()
			return sent, w.r.Context().Err()
		}
		select {
		case <-w.r.Context().Done():
			return sent, w.r.Context().Err()
		case <-time.After(10 * time.Millisecond):
		}
	}
	return sent, nil
}

// A server that answers and then never sends anything ends in an error.
func TestSilentServerGivesUp(t *testing.T) {
	var tries atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		tries.Add(1)
		w.Header().Set("ETag", `"a"`)
		w.WriteHeader(200)
		w.(http.Flusher).Flush()
		<-r.Context().Done()
	}))
	defer srv.Close()
	c := &Channel{BaseURL: srv.URL + "/", slowWindow: 50 * time.Millisecond}
	var done atomic.Int64
	err := c.fetchObject(File{Path: "game", Size: 1000, SHA256: strings.Repeat("a", 64)}, filepath.Join(t.TempDir(), "file"), &done)
	if err == nil || tries.Load() != retries || done.Load() != 0 {
		t.Fatalf("error %v after %d tries, progress %d", err, tries.Load(), done.Load())
	}
}

func TestSilentWithoutETagHasBoundedRetries(t *testing.T) {
	var tries atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		n := tries.Add(1)
		if r.Header.Get("Range") != "" {
			t.Error("resumed without a validator")
		}
		w.Write(make([]byte, n))
		w.(http.Flusher).Flush()
		select {
		case <-r.Context().Done():
		case <-time.After(2 * time.Second):
			t.Error("silent connection was not canceled")
		}
	}))
	defer srv.Close()
	c := Channel{BaseURL: srv.URL + "/", slowWindow: 50 * time.Millisecond}
	err := c.DownloadObject(File{Path: "game", Size: 1000, SHA256: strings.Repeat("a", 64)}, filepath.Join(t.TempDir(), "game"))
	if err == nil || tries.Load() != retries {
		t.Fatalf("error %v after %d tries", err, tries.Load())
	}
}
