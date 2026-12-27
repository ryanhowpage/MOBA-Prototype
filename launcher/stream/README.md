# The streaming half of The Relay Spectator

Package `stream` runs OBS Studio for the app and serves its page. It was the Relay Stream app. OBS Studio 31 or newer has to be on the PC (30.2 works, but a 4:3 camera then sticks out of its box on Gameplay).

Two modes (`modes.go`), one scene collection each, so the stream has to end to change mode:

- **Play**, collection "The Relay Stream": this app builds the scenes (`scenes.go`) and switches them. Raise `layoutVersion` when a source moves.
- **Cast**, collection "The Relay Broadcast": the game makes the scenes and switches them (`core/obs_link.gd`). Here the app goes live, records, hides the screen (it adds the scene Screen Hidden) and hands over the mic and webcam picked in Setup, once for each change. The Casters box on the Cast screen sets both casters' names and webcams, shows each camera and turns it on and off. OBS holds the webcams, so a pick made in the game shows here too; the names go both ways in an OBS custom event, `relay_casters`.

The files:

- `stream.go`: what the window uses. `settings.go` moves Relay Stream's settings over the first time and leaves its file as it is.
- `streamer.go`: which program streams. OBS Studio, or The Relay's own engine when `%LOCALAPPDATA%\RelayEngine\bin\64bit\RelayEngine.exe` exists (or a `RelayEngine` folder next to the app); it has no window, so the app starts it by itself. Both answer the same obs-websocket requests, so nothing else in here knows which one it is. Where the engine is found, the app uses it unless OBS was picked in Setup. `carried.go`: an exe with the engine's zip at its end (`cat app.exe RelayEngine.zip`) unpacks it there on its first start, and again when it carries a newer version (first line of ABOUT.txt). An older engine that still runs is closed for that, unless it is live or recording: then the newer one waits for the next start.
- `obs.go`, `remote.go`: talks to OBS, and turns its remote control on, with a password, before starting it.
- `engine.go`: live, record, hide, sound, scene switching, clips through the replay buffer (Play only).
- `game.go`: listens to the game's `StreamFeed` (`core/stream_feed.gd`, UDP 127.0.0.1:47833), for Play.
- `overlay/`: the pages OBS shows, 1920 x 1080. They read `/settings.js` every 1.5 s. The openings in `overlay.js` and the places in `scenes.go` must match.
- `server.go`, `ui.html`, `page/`: the app's page, and the local address (127.0.0.1:47841) that OBS and the Stream Deck plugin use. Widget links, the extension secret and the stream key never leave through it.

The windows Play finds by itself are Claude, Relay Design Tools and the game, never the Spectator's own. To keep a window off the stream, pick "Keep off stream". A source hidden in OBS itself can come back when the app connects again.

Settings are in `%LOCALAPPDATA%\RelaySpectator\stream-settings.json`.

`assets.sh` copies the portraits and joins the music for the overlay (needs ffmpeg); `../build.sh` runs it. Test with `go test .`; `obs_test.go` says how to run against a real OBS. `go run -tags studio .. DIR -play` serves the page on Linux.

`../../tools/stream_deck` is the Stream Deck plugin: `build.py` packs it, `test.js` tests it. Its caster keys talk to the game (`core/caster_deck.gd`).

## Casters somewhere else

`calls.go`: a caster's camera can be a Discord call popped out into its own window. The app makes "Caster 1 Call" / "Caster 2 Call" (window capture) over their webcam's place and "Caster Call Sound" (Discord's sound) in every broadcast scene. The capture matches the window's title alone, so another window with the same title could take a closed call's place, Discord's main window included. The app asks before it shows a window, refuses a title that two windows have, checks every second that the call's window is still open, and turns that camera off when it isn't. A webcam picked anywhere ends that caster's call, and Discord's sound is muted once no caster is on a call. Turning the camera off leaves the voice on. The frames and names are the game's (`core/obs_link.gd`); with one camera on, its frame has both casters' names.

## Edit Scenes

`edit.go`: parts of a Play scene can be moved, resized and switched per scene, and a scene can be copied under a new name. The settings hold only the changes (`own_scenes`, `parts`); `layout` in `scenes.go` has where everything starts, and `layoutOf` puts the two together. A part that was moved goes over the scene's page, which can be solid at that spot, and the page (`overlay/overlay.js`) draws a frame under it. A copied scene uses the page of the scene it came from, with `?scene=` in its address. Put Every Source Back In Place undoes the changes and keeps the copied scenes.

## Webcam size

`film.go`: the preview and the webcams' pictures are moving ones, 30 a second, when The Relay's own engine mixes. The page's `<img>` asks for `/api/film`; the app opens one link to the engine for each, sends StartPreview and hands the JPEGs on. A minimized app or a screen without the picture closes them. OBS Studio has no such request, so there the page asks for one screenshot after the other (`/api/preview.jpg`), up to 30 a second and 10 while the game runs.

`tuneCamera` in `cameras.go` asks a webcam for 1920x1080, or 1280x720, because many send 640x480 when left alone. It goes back when no picture comes, leaves a size picked in OBS alone, and waits while live.
