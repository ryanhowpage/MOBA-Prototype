# Relay Stream

Ryan's stream app: one window that runs OBS Studio for streams of The Relay and of its development. `RelayStream.exe` needs no installer; OBS Studio 31 or newer has to be on the PC (30.2 works, but a 4:3 camera then sticks out of its box on Gameplay).

- `obs.go`, `scenes.go`: talks to OBS over obs-websocket and builds the scene collection "The Relay Stream". Other collections are never changed. Raise `layoutVersion` when a source moves.
- `remote.go`: turns OBS's remote control on in its settings file, with a password, before starting OBS.
- `engine.go`: live, record, hide, sound, scene switching, clips through OBS's replay buffer.
- The windows the app finds by itself are Claude, Relay Design Tools and the game (`findClaude`, `findTools`, `findGame`).
- `game.go`: listens to the game's `StreamFeed` (`core/stream_feed.gd`, UDP 127.0.0.1:47833).
- `overlay/`: the pages OBS shows, 1920 x 1080. They read `/settings.js` from the app every 1.5 s. The openings in `overlay.js` and the places in `scenes.go` must match.
- `server.go`, `ui.html`: the control window, and the local address (127.0.0.1:47841) that OBS and the Stream Deck plugin use. Widget links and the stream key never leave through it.

To keep a window off the stream, pick "Keep off stream" in the app. A source hidden in OBS itself can come back when the app connects again.

Settings and the window's data are in `%LOCALAPPDATA%\RelayStream`.

Build with `./build.sh` (needs ffmpeg: it joins the game's four tracks for the idle scenes). Test with `go test .`; `obs_test.go` says how to run against a real OBS.

`../stream_deck` is the Stream Deck plugin: `build.py` packs it, `test.js` tests it. Its caster keys talk to The Relay Spectator instead of this app (`core/caster_deck.gd`).
