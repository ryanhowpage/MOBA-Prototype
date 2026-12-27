# Running And Testing

_How to open, run and test the project, and every optional check._

## Sound

Any scene or script started from `tests/` or `tools/` is silent, even with a window (`core/audio.gd`). The game itself plays sound as usual. For any other automated run, add `--audio-driver Dummy`.

## Lane self-play checks

Run `tests/rl_lane_farming_smoke.tscn` headlessly to check last-hit decisions. The [lane evaluator guide](../../tools/rl/README.md) explains the farming report. Run `python -m unittest test_eval_lane` from `tools/rl` for the report calculations.

## Reactor page checks

Run the headless scenes in `tests/` for `reactor_page_smoke`, `reactor_page_nodes_smoke`, `reactor_page_modules_a_smoke`, `reactor_page_modules_b_smoke`, `reactor_page_modules_c_smoke`, `reactor_page_wiring_smoke`, `reactor_panel_smoke`, `reactor_fx_smoke` and `reactor_sync_smoke`. Use the paired `reactor_page_online` check in the CI runner for draft and network coverage.

## Scheduled bot matches

The [Sim loop workflow](../../.github/workflows/sim-loop.yml) runs every three hours on the latest DEV build when it is enabled in GitHub Actions. It is switched off while the sims run on Ryan's second PC. Each batch plays random-roster 5v5 matches twice per seed, switching sides. Look on the `sim-results` branch under `results/` for a JSON file named with the UTC run time and DEV commit. Runs on another ref or with featured Voyagers go under `custom-results/` on the same branch. Each file records the ref, commit and featured Voyagers. All chunks use the commit selected at the start of the run. The collector skips canceled runs and empty batches and rejects chunks from different commits.

## Run it

1. Install **Godot 4.7 or newer** (the standard build, not .NET): https://godotengine.org/download
2. Open Godot, click **Import**, and select `project.godot` in this folder.
3. Press **F5** (or the Play button, top right).

The first import takes a few seconds while Godot indexes the scripts.

**Smoke test (optional):** `godot --headless --path . res://tests/champion_smoke.tscn` plays a short match as each Voyager, learns every ability rank, casts Q, W, E and R, checks they hit, dash, shield or heal, triggers the passive, checks talents and that bots spend skill points, and checks the HUD follows your Voyager. It prints PASS/FAIL lines and exits with code 1 on any failure. `tests/talents_smoke.tscn` checks every Voyager's talents (levels, two options, real ability changes) and plays out charges, cooldown refunds, empowered stuns, drain, burns, healing cuts, cleanses, buffs and takedown resets.

**Minimap test (optional):** `godot --headless --path . res://tests/minimap_smoke.tscn` clicks and drags on the minimap in a 1v1 and a 5v5 and checks the camera follows, snaps back when locked, and that right-click walks your Voyager there. Add `-- --port=N` with a server running (`res://net/server.tscn -- --port=N --quick-draft`) to check the same online.

**Kill feed test (optional):** `godot --headless --path . res://tests/kill_feed_fit_smoke.tscn` fills the kill feed with long lines on Relay Prime, The Spire and The Delta at window sizes from 800x600 to 2560x1080 and checks it stays inside the window and above the minimap. Long names are cut to 16 letters and long lines end in "…"; in a short window the feed shows fewer lines.

**Practice and lane checks.** Run each scene with `godot --headless --path . res://tests/<name>.tscn`. Use `practice_tool_ui_smoke` for repeated level clicks, `practice_voyager_tools_smoke` for retained ranks and picks, `practice_range_smoke` for range continuity and `bot_lane_presence_smoke` for objective departures, shopping recalls and side waves.

**Bot soak test (optional):** `godot --headless --path . res://tests/bot_roster_smoke.tscn` plays 3v3 bot matches at 4x speed until every Voyager has been a bot, and checks each bot uses its abilities and stays on the map.

**Benchmarks (optional):** `godot --headless --path . --fixed-fps 30 res://tests/bench_match.tscn -- --minutes=20` plays a 5v5 with ten bots as fast as the machine allows and prints frame time (average, p95, p99, max), memory, node and unit counts per game minute, load time and leftovers after the match is freed. Leave out `--headless` (and `--fixed-fps`) to include rendering and see draw calls. `tests/bench_server.tscn` runs the real dedicated server (same options as `net/server.tscn`, plus `--bench-seconds=N`) and prints simulation and networking time per tick, memory and bandwidth once a match starts; connect `client_smoke` clients with `--stay=SECONDS` to fill seats. Both print a `BENCH_JSON` line and take `--out=file.json`.

**Latency test (optional):** `tests/lag_proxy.tscn` relays UDP between clients and a server and adds delay, jitter and loss (`-- --listen=7778 --target-port=7777 --delay-ms=50 --jitter-ms=10 --loss=0.02`; the delay is one way, so 50 adds 100 ms to the round trip). Point a client, or `godot --headless --path . res://tests/latency_probe.tscn -- --port=7778`, at the proxy port: the probe times a right-click until the server answers and until your Voyager moves on screen, a cast until its cooldown arrives, snapshot and private-state rates, and how far the drawn Voyager drifts from the server while steering. It prints a `LATENCY_JSON` line; `--max-screen-ms=N` fails it when the median on-screen move is slower. Your own Voyager's movement is predicted (it starts walking the frame you click) and eased toward the server's position, so online movement feels the same at 100 ms ping as offline.

**Select screen check (optional):** `godot --path . res://tests/select_screenshot.tscn -- /tmp/shots` screenshots single player select at 1v1 and 5v5 and checks the Voyager window, bot pickers and Start fit the window. It needs a window too.

**Display check (optional):** `godot --path . res://tests/display_fit_screenshot.tscn -- /tmp/shots` switches fullscreen with F11 / Alt+Enter and the Settings panel, checks the choice is saved, then screenshots Voyager select at 1280x720 and 1600x900. It needs a window.

**Effect shader retention (optional).** Run `godot --headless --path . res://tests/shader_keep_smoke.tscn` to check that recolored effects reuse a shader feature set and that the cache picks up particle materials, additional material passes and materials assigned after a mesh enters the scene. A successful run prints `ALL PASSED`.

**Antialiasing and map smoothing (optional):** Settings (F10) > Video > Antialiasing picks Off, Low (FXAA), Medium (MSAA 2x + SMAA) or High (MSAA 4x + SMAA, the default); it is saved with the display settings. The map shaders also soften their own seams, trims and fine patterns to about one pixel (`visuals/shader_aa.gd`). `godot --headless --path . res://tests/map_smoothness_smoke.tscn` checks the setting and that every map's shaders use the smoothing; `godot --path . res://tests/map_smoothness_capture.tscn -- /tmp/shots aa=3` saves zoomed-out and default-zoom shots of each map (it needs a window).

**Hover card check (optional):** `godot --path . res://tests/hover_preview_screenshot.tscn -- /tmp/shots` hovers Voyagers in single player select and in a hosted draft, scrolls through their abilities, checks the hover card (3D model, passive, Q/W/E/R) and saves screenshots to the folder given. It needs a window, so it doesn't run with `--headless`.

**Voyager browser check (optional):** `godot --headless --path . res://tests/champion_browser_smoke.tscn` opens the Collection, checks the card wall and every Voyager's own page (name, class, stats, model and abilities), steps through cards, Voyagers and abilities with the keys and Shift + wheel, tries the filters, checks both views fit 1280x720 and 1920x1080, and closes it with Esc. `godot --path . res://tests/champion_browser_screenshot.tscn -- /tmp/shots` saves screenshots of the menu and the browser at both sizes (it needs a window).

**Voyager sounds test (optional):** `godot --headless --path . res://tests/voyager_sfx_smoke.tscn` casts every Voyager's Q, W, E and R and makes a basic attack, and checks each plays that Voyager's own sound, offline and through the online path (the server's effect event, decoded on the client). Add `-- names=astronaut` to check only some. `tests/client_smoke.tscn` takes `--sound` to check the same against a real server.

**Readability check (optional):** `godot --path . res://tests/readability_screenshot.tscn -- /tmp/shots` saves `xray.png` (your Voyager behind your own tower shows as a team-colored silhouette), `crowd.png` (Voyager name plates draw above minion health bars) and `zoomed_out.png` (plates keep a readable size at the farthest zoom). It needs a window.

**Voyager colors test (optional):** `godot --headless --path . res://tests/voyager_colors_smoke.tscn` checks every Voyager can be told apart on cards: each has a color and a pattern mark (solid, stripes, chevrons, dots, checks, waves or peaks), two Voyagers with the same mark need clearly different colors, and the card color matches the Voyager's spell colors. About twelve hue families times seven marks leaves room for more than 80 Voyagers.

**Model showcase (optional):** `godot --path . res://tests/model_showcase.tscn -- out=/tmp/models names=beepis,regolith,lumen` renders Voyager models (leave out `names=` for all of them) on both teams and in every animation state, writes `lineup.png` and `poses.png` to `out`, and quits. It needs a window, so it doesn't run with `--headless`.

**Leave Match smoke test.** Run `godot --headless --path . res://tests/leave_match_smoke.tscn` to check the return to the main menu. The game frees the old match over several frames. On the first menu frame, the test checks that old units have left the match registries, the old environment has released its lighting, and match UI can no longer draw or process input.

**Kit and item reference docs:** after changing Voyager, item or relic data, rebuild `docs/design/kit-reference.md` and `docs/design/item-reference.md`: `godot --headless --path . res://docs/design/src/dump_kits.tscn -- /tmp/kits.json`, then `python3 docs/design/src/build_kit_reference.py /tmp/kits.json`.
