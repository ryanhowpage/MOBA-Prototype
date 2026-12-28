package stream

import (
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"strconv"
	"sync"
	"time"

	"github.com/gorilla/websocket"
)

type obj = map[string]any

// obsClient speaks obs-websocket 5 to the OBS Studio on this computer.
type obsClient struct {
	ws      *websocket.Conn
	writeMu sync.Mutex
	mu      sync.Mutex
	next    int
	waiting map[string]chan obsReply
	events  chan obsEvent
	closed  chan struct{}
}

type obsEvent struct {
	Type string
	Data obj
}

type obsReply struct {
	data obj
	err  error
}

// obsError is a request OBS answered with "no".
type obsError struct {
	Request string
	Code    int
	Comment string
}

func (e *obsError) Error() string {
	return fmt.Sprintf("OBS refused %s: %s (%d)", e.Request, e.Comment, e.Code)
}

const (
	obsNotReady = 207
	obsNotFound = 600
)

var errPassword = errors.New("OBS did not accept the remote control password")

func obsCode(err error) int {
	var e *obsError
	if errors.As(err, &e) {
		return e.Code
	}
	return 0
}

type obsMessage struct {
	Op int             `json:"op"`
	D  json.RawMessage `json:"d"`
}

func dialOBS(port int, password string) (*obsClient, error) {
	// General, Scenes, Outputs, Config, SceneItems (visibility) and sound levels.
	ws, err := greetOBS(port, password, 1|2|4|64|1<<16)
	if err != nil {
		return nil, err
	}
	c := &obsClient{ws: ws, waiting: map[string]chan obsReply{}, events: make(chan obsEvent, 256), closed: make(chan struct{})}
	go c.read()
	return c, nil
}

// greetOBS opens a link that hears the given groups of events.
func greetOBS(port int, password string, events int) (*websocket.Conn, error) {
	d := websocket.Dialer{HandshakeTimeout: 3 * time.Second}
	ws, _, err := d.Dial(fmt.Sprintf("ws://127.0.0.1:%d", port), nil)
	if err != nil {
		return nil, err
	}
	ws.SetReadDeadline(time.Now().Add(5 * time.Second))
	var m obsMessage
	var hello struct {
		Authentication *struct{ Challenge, Salt string }
	}
	if err = ws.ReadJSON(&m); err == nil {
		err = json.Unmarshal(m.D, &hello)
	}
	if err != nil {
		ws.Close()
		return nil, err
	}
	identify := obj{"rpcVersion": 1, "eventSubscriptions": events}
	if a := hello.Authentication; a != nil {
		identify["authentication"] = obsAuth(password, a.Salt, a.Challenge)
	}
	if err = ws.WriteJSON(obj{"op": 1, "d": identify}); err == nil {
		err = ws.ReadJSON(&m)
	}
	if err != nil {
		ws.Close()
		if websocket.IsCloseError(err, 4009) {
			return nil, errPassword
		}
		return nil, err
	}
	ws.SetReadDeadline(time.Time{})
	return ws, nil
}

func obsAuth(password, salt, challenge string) string {
	hash := func(s string) string {
		h := sha256.Sum256([]byte(s))
		return base64.StdEncoding.EncodeToString(h[:])
	}
	return hash(hash(password+salt) + challenge)
}

func (c *obsClient) read() {
	defer close(c.closed)
	for {
		var m obsMessage
		if err := c.ws.ReadJSON(&m); err != nil {
			c.ws.Close()
			return
		}
		switch m.Op {
		case 5:
			var e struct {
				EventType string
				EventData obj
			}
			if json.Unmarshal(m.D, &e) == nil {
				select {
				case c.events <- obsEvent{e.EventType, e.EventData}:
				default: // nobody is reading: state is polled anyway
				}
			}
		case 7:
			var r struct {
				RequestType, RequestID string
				RequestStatus          struct {
					Result  bool
					Code    int
					Comment string
				}
				ResponseData obj
			}
			if json.Unmarshal(m.D, &r) != nil {
				continue
			}
			c.mu.Lock()
			ch := c.waiting[r.RequestID]
			delete(c.waiting, r.RequestID)
			c.mu.Unlock()
			if ch == nil {
				continue
			}
			if r.RequestStatus.Result {
				ch <- obsReply{data: r.ResponseData}
			} else {
				ch <- obsReply{err: &obsError{r.RequestType, r.RequestStatus.Code, r.RequestStatus.Comment}}
			}
		}
	}
}

func (c *obsClient) close() { c.ws.Close() }

// call sends one request and waits for the answer. OBS answers "not ready"
// while it switches scene collections, so that one is tried again.
func (c *obsClient) call(request string, data obj) (obj, error) {
	for try := 0; ; try++ {
		out, err := c.once(request, data)
		if obsCode(err) != obsNotReady || try >= 40 {
			return out, err
		}
		time.Sleep(250 * time.Millisecond)
	}
}

func (c *obsClient) once(request string, data obj) (obj, error) {
	ch := make(chan obsReply, 1)
	c.mu.Lock()
	c.next++
	id := strconv.Itoa(c.next)
	c.waiting[id] = ch
	c.mu.Unlock()
	d := obj{"requestType": request, "requestId": id}
	if data != nil {
		d["requestData"] = data
	}
	c.writeMu.Lock()
	c.ws.SetWriteDeadline(time.Now().Add(5 * time.Second))
	err := c.ws.WriteJSON(obj{"op": 6, "d": d})
	c.writeMu.Unlock()
	if err != nil {
		return nil, err
	}
	select {
	case r := <-ch:
		return r.data, r.err
	case <-c.closed:
		return nil, errors.New("OBS closed")
	case <-time.After(15 * time.Second):
		c.mu.Lock()
		delete(c.waiting, id)
		c.mu.Unlock()
		return nil, fmt.Errorf("OBS did not answer %s", request)
	}
}

// names reads one text field from a list in an OBS answer.
func names(o obj, list, field string) []string {
	var out []string
	rows, _ := o[list].([]any)
	for _, r := range rows {
		switch v := r.(type) {
		case string:
			out = append(out, v)
		case map[string]any:
			if s, ok := v[field].(string); ok {
				out = append(out, s)
			}
		}
	}
	return out
}

func str(o obj, k string) string  { s, _ := o[k].(string); return s }
func num(o obj, k string) float64 { n, _ := o[k].(float64); return n }
func yes(o obj, k string) bool    { b, _ := o[k].(bool); return b }
