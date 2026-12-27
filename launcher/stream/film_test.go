package stream

import (
	"bytes"
	"encoding/json"
	"io"
	"mime"
	"mime/multipart"
	"net"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"
	"time"

	"github.com/gorilla/websocket"
)

// A film goes on over a break in the engine's link, names the right source, and
// closes that link once the page stops asking.
func TestFilm(t *testing.T) {
	defer func(was time.Duration) { filmPause = was }(filmPause)
	filmPause = 300 * time.Millisecond
	asked, gone := make(chan obj, 9), make(chan bool, 9)
	up := websocket.Upgrader{}
	links := 0
	s := httptest.NewServer(http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		ws, err := up.Upgrade(rw, r, nil)
		if err != nil {
			return
		}
		defer ws.Close()
		links++
		first := links == 1
		ws.WriteJSON(obj{"op": 0, "d": obj{}})
		var m obsMessage
		ws.ReadJSON(&m)
		ws.WriteJSON(obj{"op": 2, "d": obj{}})
		if ws.ReadJSON(&m) != nil {
			return
		}
		var q struct {
			RequestType string
			RequestData obj
		}
		json.Unmarshal(m.D, &q)
		if q.RequestType != "StartPreview" {
			t.Errorf("asked for %s", q.RequestType)
		}
		asked <- q.RequestData
		ws.WriteJSON(obj{"op": 7, "d": obj{"requestStatus": obj{"result": true, "code": 100}}})
		ws.WriteMessage(websocket.BinaryMessage, []byte("one"))
		if first {
			ws.ReadMessage() // sends no more, but stays open
			return
		}
		ws.WriteMessage(websocket.BinaryMessage, []byte("two"))
		ws.ReadMessage()
		gone <- true
	}))
	defer s.Close()

	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	e.obs = &obsClient{}
	port := s.Listener.Addr().(*net.TCPAddr).Port
	page := httptest.NewServer(http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		e.showFilm(rw, r, func() remote { return remote{true, port, ""} })
	}))
	defer page.Close()

	got, err := http.Get(page.URL + "/api/film?of=1")
	if err != nil {
		t.Fatal(err)
	}
	_, with, _ := mime.ParseMediaType(got.Header.Get("Content-Type"))
	parts := multipart.NewReader(got.Body, with["boundary"])
	for _, want := range []string{"one", string(blank), string(blank), "one", "two"} {
		p, err := parts.NextPart()
		if err != nil {
			t.Fatal(err)
		}
		if raw, _ := io.ReadAll(p); !bytes.Equal(raw, []byte(want)) || p.Header.Get("Content-Type") != "image/jpeg" {
			t.Fatalf("%q, not %q", raw, want)
		}
	}
	if d := <-asked; d["sourceName"] != castCameras[1] || d["imageWidth"] != 320.0 {
		t.Errorf("asked for %v", d)
	}
	got.Body.Close()
	select {
	case <-gone:
	case <-time.After(5 * time.Second):
		t.Error("the link to the engine stays open")
	}
	if r, _ := http.Get(page.URL + "/api/film?of=2"); r.StatusCode != 404 {
		t.Error("a film of nothing")
	}
}
