# The Relay Streaming Engine

A program with no window that captures, mixes, records, clips and streams. It
does what OBS Studio does behind its window, with OBS's own library and plugins
(version 33.0.3), so there is no separate OBS to install. The stream app gives
it scenes and orders over **the same remote control as OBS Studio**
(obs-websocket 5), so anything that drives OBS drives the engine: the app's
Play and Cast scenes, `core/obs_link.gd` in the game, and the Stream Deck keys.

It is for Ryan's own PCs. Casters keep regular OBS, and the engine is in no
download.

## Building and testing

    ./build.sh                      # on Linux, for Windows: build/RelayEngine.zip
    python3 test.py RelayEngine/bin/64bit/RelayEngine.exe
    python3 test.py ... --only long,windows   # a long outage; Windows' own captures

`build.sh` downloads OBS Studio's official Windows zip (checked against a fixed
sum), leaves out its window, and adds `RelayEngine.exe`. `test.py` streams to
ffmpeg on the same computer, never to Twitch. GitHub runs both on every push to
`claude/stream-engine` (`.github/workflows/stream-engine.yml`).

Not covered by any test, because the test machines have none: an Nvidia card,
webcams, microphones, a game in full screen, and Twitch itself.

## Running it

Unpack anywhere, and keep the folders as they are: the library finds its files
from `bin/64bit`. The app looks in `%LOCALAPPDATA%\RelayEngine`.

| Option | Meaning |
| --- | --- |
| `--data <folder>` | Settings, scenes and log. Usually `%LOCALAPPDATA%\RelayEngineData` |
| `--recordings <folder>` | Usually the Videos folder |
| `--remote <file>` | Where to write the address and password |
| `--port <n>` | First port to try, usually 4466 |
| `--parent <pid>` | Close once this program is gone, nobody is linked and nothing is live |
| `--import <folder>`, `--no-import` | On the first start OBS Studio's scene collections are copied in. OBS's own files are only read |
| `--software` | Don't use the Nvidia encoder |
| `--verbose` | Log to the console too |

The remote file has the fields of obs-websocket's own `config.json`. It is
deleted at start and on exit and written last, so once it is there the engine
answers. The password is new at each start, and only this computer can link.

| Exit code | |
| --- | --- |
| 0 | Closed as asked |
| 1 | Wrong options |
| 2 | Can't write to the data folder |
| 3 | Already running on that data folder |
| 4 | The graphics card or sound can't be used |
| 5 | Files are missing |
| 6 | No free port, or the remote file can't be written |

## What differs from OBS Studio

- `GetVersion` adds `relayEngine` and `relayEngineVersion`.
- `StartStream` without a key answers 604. The key is never logged or written to
  disk, so the app gives it after each start; asking for it back gives `saved`.
- `GetStreamStatus` adds `outputEncoder` (`nvidia` or `software`),
  `outputStarting` and, after a failure, `outputError`: a sentence for a person.
  The event that a stream stopped carries `outputError` too.
- After an outage it tries for 30 minutes and still counts as live. A stream that
  never holds is given up after three tries, since the key is probably wrong.
- `StartPreview` (`sourceName`, `imageWidth` 960, `fps` 30,
  `imageCompressionQuality` 75) sends live pictures over the link that asks: each
  binary message is one JPEG. Without a name it is the program, fades included.
  A program that reads slowly gets fewer pictures, never late answers on another
  link. Asking again replaces it; `StopPreview` or hanging up ends it.
- `Shutdown` closes the engine, but is refused while it streams or records.
- Requests during a change of scene collection get 207; ask again.
- `profile.json` in the data folder takes OBS's own names: `Video` (`BaseCX`,
  `BaseCY`, `OutputCX`, `OutputCY`, `FPSNum`, `FPSDen`) and `SimpleOutput`
  (`VBitrate`, `ABitrate`, `RecRBTime`). Unset, it is 1920x1080 at 60, 6000 and
  160 kbps, and 30-second clips.

## How it is put together

| File | Holds |
| --- | --- |
| `src/main.cpp` | Options, log, exit codes |
| `src/engine.cpp` | Start and end, scene collections (OBS's own file format), sound levels |
| `src/outputs.cpp` | Encoders, stream, reconnects, recordings, clips |
| `src/requests.cpp`, `src/requests.inc` | The rest of the remote control |
| `src/preview.cpp` | Live pictures for the app |
| `src/server.cpp` | WebSocket and obs-websocket's handshake |

The main thread belongs to OBS's plugins and Windows' messages. Each linked
program has its own thread, and slow requests (pictures, lists of windows) get
one each, so they never hold up a scene switch. Threads that belong to an output
only leave word for the keeper thread, which does the rest.

## License

OBS Studio is under the GNU General Public License, version 2 or later, and a
program that loads its library has to be too. So everything in this folder is
(`LICENSE`), unlike the rest of the repository. The app and the game only talk to
the engine over a local socket, as they do with OBS Studio itself, so they stay
separate programs under their own terms.

Using it on your own PCs asks nothing more. Giving someone the built engine means
giving them its source under the same license as well; `ABOUT.txt` in the
package says where that is, which holds only while the repository is public.
