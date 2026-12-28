package updater

import (
	"bytes"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"time"
)

// fileTransport serves file:/// base URLs from a local folder, so a launcher
// can be tested against a bucket copied to disk (tools/launcher_publish.py
// writes one when RELAY_S3_ENDPOINT is a file:/// address).
type fileTransport struct{}

func (fileTransport) RoundTrip(r *http.Request) (*http.Response, error) {
	p, err := url.PathUnescape(r.URL.Path)
	if err != nil {
		return nil, err
	}
	// file:///C:/x arrives as /C:/x on Windows.
	if runtime.GOOS == "windows" && len(p) > 2 && p[0] == '/' && p[2] == ':' {
		p = p[1:]
	}
	resp := &http.Response{Request: r, Header: http.Header{}, Proto: "HTTP/1.1", ProtoMajor: 1, ProtoMinor: 1}
	f, err := os.Open(filepath.FromSlash(p))
	if err != nil {
		resp.StatusCode = 404
		resp.Body = io.NopCloser(bytes.NewReader(nil))
		return resp, nil
	}
	resp.StatusCode = 200
	resp.Body = f
	return resp, nil
}

var fileAwareClient = newClient()

// newClient has connections of its own, shared with no other client.
func newClient() *http.Client {
	t := http.DefaultTransport.(*http.Transport).Clone()
	t.ResponseHeaderTimeout = 30 * time.Second
	t.RegisterProtocol("file", fileTransport{})
	return &http.Client{Transport: t}
}

// TimedClient is the usual client, giving up on an answer after d.
func TimedClient(d time.Duration) *http.Client {
	return &http.Client{Transport: fileAwareClient.Transport, Timeout: d}
}
