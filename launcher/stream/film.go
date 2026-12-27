package stream

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/jpeg"
	"net/http"
	"time"

	"github.com/gorilla/websocket"
)

// film sends the page a moving picture: of=air is what viewers see, 0 and 1 the
// casters' cameras, me the player's webcam. Only The Relay's own engine makes
// one. It goes on until the page stops asking, over breaks in the engine's link.
func (e *engine) film(rw http.ResponseWriter, r *http.Request) {
	e.showFilm(rw, r, func() remote { return e.host().remote() })
}

func (e *engine) showFilm(rw http.ResponseWriter, r *http.Request, at func() remote) {
	ask := obj{"imageWidth": 960, "fps": 30, "imageCompressionQuality": 75}
	source := func() string { return "" } // "" is what viewers see
	switch of := r.URL.Query().Get("of"); of {
	case "air":
	case "0", "1":
		source = func() string { return e.faceOf(int(of[0] - '0')) }
	case "me":
		source = func() string { return srcCamera }
	default:
		http.Error(rw, "No such picture", http.StatusNotFound)
		return
	}
	if r.URL.Query().Get("of") != "air" {
		ask["imageWidth"] = 320
	}
	const edge = "relay-picture"
	rw.Header().Set("Content-Type", "multipart/x-mixed-replace; boundary="+edge)
	rw.Header().Set("Cache-Control", "no-store")
	out := http.NewResponseController(rw)
	fmt.Fprintf(rw, "--%s\r\n", edge)
	if out.Flush() != nil {
		return
	}
	// The next edge goes along with each picture, so that its end is known.
	show := func(picture []byte) error {
		fmt.Fprintf(rw, "Content-Type: image/jpeg\r\nContent-Length: %d\r\n\r\n", len(picture))
		rw.Write(picture)
		fmt.Fprintf(rw, "\r\n--%s\r\n", edge)
		return out.Flush()
	}
	for r.Context().Err() == nil {
		if e.connected() != nil {
			ask["sourceName"] = source()
			watchFilm(r.Context(), at(), ask, show)
			// Never an old picture. Twice, as Chromium shows one when the next begins.
			show(blank)
			show(blank)
		}
		select {
		case <-r.Context().Done():
		case <-time.After(time.Second):
		}
	}
}

// blank is a black pixel, which fills the picture's place.
var blank = func() []byte {
	var b bytes.Buffer
	jpeg.Encode(&b, image.NewGray(image.Rect(0, 0, 1, 1)), nil)
	return b.Bytes()
}()

// filmPause is how long the engine may send nothing. It sends every picture,
// changed or not, unless the source has none.
var filmPause = 5 * time.Second

// watchFilm opens a link of its own to the engine and hands on its pictures,
// until either side ends it or the pictures stop coming.
func watchFilm(ctx context.Context, at remote, ask obj, show func([]byte) error) error {
	ws, err := greetOBS(at.port, at.password, 0)
	if err != nil {
		return err
	}
	defer ws.Close()
	defer context.AfterFunc(ctx, func() { ws.Close() })()
	if err := ws.WriteJSON(obj{"op": 6, "d": obj{"requestType": "StartPreview", "requestId": "film", "requestData": ask}}); err != nil {
		return err
	}
	for {
		ws.SetReadDeadline(time.Now().Add(filmPause))
		kind, raw, err := ws.ReadMessage()
		if err != nil {
			return err
		}
		if kind == websocket.BinaryMessage {
			if err := show(raw); err != nil {
				return err
			}
			continue
		}
		var m struct {
			D struct {
				RequestStatus *struct{ Result bool }
			}
		}
		if json.Unmarshal(raw, &m) == nil && m.D.RequestStatus != nil && !m.D.RequestStatus.Result {
			return errors.New("The engine has no such picture")
		}
	}
}
