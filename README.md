# Ryan's Relay: Phase 2 (in progress)

**Voyagers** are the playable characters you pick and control. The code still
uses `champion` in file, class and data names (`entities/champion.gd`,
`ChampionData`), so player-facing text says Voyager while code says champion.

The [gameplay design reference](docs/gameplay.md) covers the latest kit, build and objective changes.

> **Maps and modes.** One client plays every mode. The main menu's **Single
> Player** button, centered with the others, opens a map dropdown when you
> click it: **Relay Prime (5v5)**, **The Delta (3v3v3)**, three teams of three
> on a triangle map, and **The Spire (1v1 to 4v4)**, the small single-lane
> modes. Picking one opens Voyager select. Voyager select can still switch
> team size and The Delta. Host game and the lobby pick any of the three maps
> online (`--map=prime|delta|spire` on the dedicated server). The Delta's
> build steps all passed their tests:
>
> 1. Three teams in the core (`tests/three_teams_core_smoke.tscn`)
> 2. Triangle map (`map/triangle_map.gd`, `data/map/triangle.tres`, `tests/triangle_map_smoke.tscn`)
> 3. Spawning and waves (`tests/three_team_waves_smoke.tscn`, `tests/screenshot_3v3v3.tscn`)
> 4. Objectives (`tests/three_team_objectives_smoke.tscn`)
> 5. Bots (`tests/three_team_bots_soak.tscn`: a bots-only match reaches a winner)
> 6. UI (`tests/three_team_ui_smoke.tscn`)
> 7. Online: the dedicated server plays The Delta with three teams
>    (`tests/delta_online_smoke.tscn`)
>
> **How The Delta is won: last team standing.** When a core falls, its team
> is out: its Voyagers stay dead (they can watch), its towers, gates and
> minions leave the map, no more waves go down the lanes toward it, and nobody
> counts it as an enemy. Each Voyager on the team that destroyed the core
> gets 250 gold. The other two teams play on, and the last team left wins.
> Bots group on the lane toward the remaining enemy as soon as a team is out,
> and from then on every wave comes out as super minions, towers, gates
> and cores take 1.5x damage. Both core towers must fall before their core can be hit,
> including the tower facing the eliminated team.
> **Per-mode numbers** live in `data/modes/delta.tres` (`ModeRules`):
> `elimination_gold` (250) and `ally_heal_shield_mult` (1.2: heals and
> shields you give other Voyagers, from abilities and passives, are 20%
> stronger on The Delta; heals on yourself are not). Other modes use the
> defaults in `data/mode_rules.gd` (1.0x, no elimination gold, no final-duel
> boosts). Test:
> `godot --headless --path . res://tests/delta_elimination_smoke.tscn`.
>
> **The Delta's map and objective.** The triangle is about 20% larger than
> it was (96 m lanes, outer towers 32 m from each base) and has terrain like
> Relay Prime: solid hull blocks shape each jungle, brush clouds hide you,
> and a rim plus a walkable outline (`Game.map_bounds`) keeps everyone on the
> deck. Terrain is laid out once in `data/map/triangle.tres` for one sixth of
> the map and mirrored and turned, so all three jungles match. There are no
> Salvage drones, Relay gate or relics on The Delta (`salvage_drones`,
> `relay_gate` in `delta.tres`); base teleport opens at 11:00 and pool items
> unlock at 18:00. Lane minions pay 30% more (`minion_gold_mult`) and camps
> read `data/map/delta_*_camp.tres`. Its objective is the **Reactor** at the
> center (`entities/capture_reactor.gd`, numbers in `data/reactor_rules.tres`):
> it opens at 8:00 (every team is warned 45 s before); stand in its ring with no enemy Voyager there for 20 s to
> capture it (each extra allied Voyager in the ring charges it 25% faster; two teams in it freeze the charge, leaving drains yours) for
> 150 gold each, 150 pool gold and 4 empowered waves (+50%). Each allied Voyager also earns
> 1 gold per second, and the team deals 15% more damage to structures, until the Reactor reforms 3 minutes later. Tests: `res://tests/triangle_map_smoke.tscn`,
> `res://tests/reactor_smoke.tscn`, `res://tests/three_team_objectives_smoke.tscn`.


One lane, played offline with and against bots. Phase 1 asked whether laning
feels good: auto-attacks, last-hitting, trading and wave control. Phase 2 asks
whether **sharing a lane** works: 2v2 or 3v3 in one lane, utility Voyagers,
wards and fog of war. Gate: playtesters split up in more than one way and
both can win.

## Run it

1. Install **Godot 4.7 or newer** (the standard build, not .NET): https://godotengine.org/download
2. Open Godot, click **Import**, and select `project.godot` in this folder.
3. Press **F5** (or the Play button, top right).

The first import takes a few seconds while Godot indexes the scripts.

**Main menu:** the game opens on a menu with a centered **Single Player** button: click it and a map dropdown opens under it with **Relay Prime (5v5)**, **The Delta (3v3v3)** and **The Spire (1v1 to 4v4)**; pick one for the offline match below, with Voyager select set to that map (the team size buttons and The Delta toggle still switch it, and the dropdown checks your last pick). The maps are named **The Spire** (one lane, 1v1 to 4v4), **Relay Prime** (three lanes, 5v5) and **The Delta** (the 3v3v3 triangle); Voyager select, the Tab scoreboard and the match's first feed line show which one you are on. Each Voyager plays at most once per match, across every team (no mirror picks), **Multiplayer** (see [Online play](#online-play)), **Voyagers** (browse every Voyager: its 3D model, title, class, faction, base stats, lore, how it plays, and its passive and Q / W / E / R with every rank's numbers; Up / Down change Voyager, Left / Right or Shift + mouse wheel step through abilities, a class filter narrows the list, Esc goes back), **Items and builds** (see below), **Patch notes** (see below), **Settings** (windowed or fullscreen, volume and **Key bindings**; also F10) and **Quit**. F11 or Alt+Enter switches fullscreen on any screen. Esc in a match asks, then goes back to the menu.

**Key bindings:** Settings (F10, on the menu or in a match) > Key bindings lists every hotkey by group (abilities, learning ranks, talents and stats, spells and items, movement, team buffs, camera, interface) with a primary and a secondary key. Click one and press a key, a Ctrl / Shift / Alt combo or a spare mouse button (middle, back, forward); Esc cancels; right-click clears. A key that's already used moves over and the other action gets your old key (or goes unbound, shown in red), with a note saying what moved. The arrow on a row restores that action's default, and Reset All To Defaults (click twice) restores everything. Bindings save to `user://keybinds.cfg` straight away and load at startup, on both maps; the HUD's controls reminder, ability, spell and item badges show your keys. Esc is fixed. Test: `godot --headless --path . res://tests/keybinds_smoke.tscn`.

**Voyager select:** Single player opens a pick screen. Click a Voyager (or use the arrow keys) in the Voyager window, which shows two rows at a time (scroll with the mouse wheel; hover a Voyager for its model and abilities, Shift + wheel steps through them), choose 1v1 to 5v5 (5v5 plays the three-lane map, see [5v5 mode](#5v5-mode-map-and-team-systems)), and press Enter or Start. Bots fill every other slot from the rosters in `data/match_setup.tres`; if you pick one of your usual teammates, the roster's first Voyager takes their place. The **Bots** rows under the team size let you pick each bot's Voyager ("Auto" keeps the roster's), and in 5v5 the lane each bot plays: Top, Mid, Bottom or Jungle ("Auto" uses `bot_lanes` in `data/map/three_lane.tres`, which sends one bot per team to the jungle). Picking a Voyager already on that team swaps the two. Under the bots, **Spells** picks your two utility spells (D and F; see [Utility spells](#utility-spells)): click D or F, then a spell. They follow your Voyager's class pair until you change them. The line under the cards shows both teams before you start. R after a match replays with the same pick; F1 at any time goes back to the pick screen (the match restarts).

**Combat text:** your hits show damage numbers over the target (Kinetic orange, Energy violet, true damage white; crits are bigger and end in "!"), damage you take shows in red, and heals and shields you give or get show in green and pale blue. Every last hit you land pops "+N gold" with a coin sound. Only numbers that involve you are shown, quick hits on one target add up into one number, and at most 24 are on screen. Settings (F10) > Combat text turns damage numbers or gold popups off. Online, the server sends each player only their own numbers. Test: `godot --headless --path . res://tests/combat_text_smoke.tscn` (and `tests/combat_text_online_smoke.tscn -- --port=N` against a `--quick-draft` server).

**Smoke test (optional):** `godot --headless --path . res://tests/champion_smoke.tscn` plays a short match as each Voyager, learns every ability rank, casts Q, W, E and R, checks they hit, dash, shield or heal, triggers the passive, checks talents and that bots spend skill points, and checks the HUD follows your Voyager. It prints PASS/FAIL lines and exits with code 1 on any failure. `tests/talents_smoke.tscn` checks every Voyager's talents (levels, two options, real ability changes) and plays out charges, cooldown refunds, empowered stuns, drain, burns, healing cuts, cleanses, buffs and takedown resets.

**Minimap test (optional):** `godot --headless --path . res://tests/minimap_smoke.tscn` clicks and drags on the minimap in a 1v1 and a 5v5 and checks the camera follows, snaps back when locked, and that right-click walks your Voyager there. Add `-- --port=N` with a server running (`res://net/server.tscn -- --port=N --quick-draft`) to check the same online.

**Kill feed test (optional):** `godot --headless --path . res://tests/kill_feed_fit_smoke.tscn` fills the kill feed with long lines on Relay Prime, The Spire and The Delta at window sizes from 800x600 to 2560x1080 and checks it stays inside the window and above the minimap. Long names are cut to 16 letters and long lines end in "…"; in a short window the feed shows fewer lines.

**Bot soak test (optional):** `godot --headless --path . res://tests/bot_roster_smoke.tscn` plays 3v3 bot matches at 4x speed until every Voyager has been a bot, and checks each bot uses its abilities and stays on the map.

**Benchmarks (optional):** `godot --headless --path . --fixed-fps 30 res://tests/bench_match.tscn -- --minutes=20` plays a 5v5 with ten bots as fast as the machine allows and prints frame time (average, p95, p99, max), memory, node and unit counts per game minute, load time and leftovers after the match is freed. Leave out `--headless` (and `--fixed-fps`) to include rendering and see draw calls. `tests/bench_server.tscn` runs the real dedicated server (same options as `net/server.tscn`, plus `--bench-seconds=N`) and prints simulation and networking time per tick, memory and bandwidth once a match starts; connect `client_smoke` clients with `--stay=SECONDS` to fill seats. Both print a `BENCH_JSON` line and take `--out=file.json`.

**Latency test (optional):** `tests/lag_proxy.tscn` relays UDP between clients and a server and adds delay, jitter and loss (`-- --listen=7778 --target-port=7777 --delay-ms=50 --jitter-ms=10 --loss=0.02`; the delay is one way, so 50 adds 100 ms to the round trip). Point a client, or `godot --headless --path . res://tests/latency_probe.tscn -- --port=7778`, at the proxy port: the probe times a right-click until the server answers and until your Voyager moves on screen, a cast until its cooldown arrives, snapshot and private-state rates, and how far the drawn Voyager drifts from the server while steering. It prints a `LATENCY_JSON` line; `--max-screen-ms=N` fails it when the median on-screen move is slower. Your own Voyager's movement is predicted (it starts walking the frame you click) and eased toward the server's position, so online movement feels the same at 100 ms ping as offline.

**Select screen check (optional):** `godot --path . res://tests/select_screenshot.tscn -- /tmp/shots` screenshots single player select at 1v1 and 5v5 and checks the Voyager window, bot pickers and Start fit the window. It needs a window too.

**Display check (optional):** `godot --path . res://tests/display_fit_screenshot.tscn -- /tmp/shots` switches fullscreen with F11 / Alt+Enter and the Settings panel, checks the choice is saved, then screenshots Voyager select at 1280x720 and 1600x900. It needs a window.

**Antialiasing and map smoothing (optional):** Settings (F10) > Antialiasing picks Off, Low (FXAA), Medium (MSAA 2x + SMAA) or High (MSAA 4x + SMAA, the default); it is saved with the display settings. The map shaders also soften their own seams, trims and fine patterns to about one pixel (`visuals/shader_aa.gd`). `godot --headless --path . res://tests/map_smoothness_smoke.tscn` checks the setting and that every map's shaders use the smoothing; `godot --path . res://tests/map_smoothness_capture.tscn -- /tmp/shots aa=3` saves zoomed-out and default-zoom shots of each map (it needs a window).

**Hover card check (optional):** `godot --path . res://tests/hover_preview_screenshot.tscn -- /tmp/shots` hovers Voyagers in single player select and in a hosted draft, scrolls through their abilities, checks the hover card (3D model, passive, Q/W/E/R) and saves screenshots to the folder given. It needs a window, so it doesn't run with `--headless`.

**Voyager browser check (optional):** `godot --headless --path . res://tests/champion_browser_smoke.tscn` opens the main menu's Voyagers screen, checks every Voyager is listed with its name, class, lore, stats, model and abilities, steps through abilities and Voyagers with the keys and Shift + wheel, tries the class filter, checks it fills and fits 1280x720 and 1920x1080, and closes it with Esc. `godot --path . res://tests/champion_browser_screenshot.tscn -- /tmp/shots` saves screenshots of the menu and the browser at both sizes (it needs a window).

**Voyager sounds test (optional):** `godot --headless --path . res://tests/voyager_sfx_smoke.tscn` casts every Voyager's Q, W, E and R and makes a basic attack, and checks each plays that Voyager's own sound, offline and through the online path (the server's effect event, decoded on the client). Add `-- names=astronaut` to check only some. `tests/client_smoke.tscn` takes `--sound` to check the same against a real server.

**Readability check (optional):** `godot --path . res://tests/readability_screenshot.tscn -- /tmp/shots` saves `xray.png` (your Voyager behind your own tower shows as a team-colored silhouette), `crowd.png` (Voyager name plates draw above minion health bars) and `zoomed_out.png` (plates keep a readable size at the farthest zoom). It needs a window.

**Voyager colors test (optional):** `godot --headless --path . res://tests/voyager_colors_smoke.tscn` checks every Voyager can be told apart on cards: each has a color and a pattern mark (solid, stripes, chevrons, dots, checks, waves or peaks), two Voyagers with the same mark need clearly different colors, and the card color matches the Voyager's spell colors. About twelve hue families times seven marks leaves room for more than 66 Voyagers.

**Model showcase (optional):** `godot --path . res://tests/model_showcase.tscn -- out=/tmp/models names=beepis,regolith,lumen` renders Voyager models (leave out `names=` for all of them) on both teams and in every animation state, writes `lineup.png` and `poses.png` to `out`, and quits. It needs a window, so it doesn't run with `--headless`.

## Online play

Matches can also run on a dedicated server that friends join. The server runs
the whole simulation; each game only draws what the server says its team can
see, and sends orders. Empty seats are bots, and a bot takes over from anyone
who leaves. Each match starts with a lobby and a Voyager draft; after a match
everyone goes back to the lobby (same seats) for the next draft.

- **Join:** Multiplayer, type the server's address and port, press Join.
  The live server is **149.28.122.181**, port **7777**; it runs main only.
  The DEV server is hosted locally on Ryan's PC (port **7778**). For another
  server, use its LAN IP or Tailscale address. You get a seat on the team with fewer players; click any
  bot seat to move there.
- **Lobby:** press Ready (Enter). When everyone is ready, or the lobby leader
  (whoever joined first) presses Start now, the draft starts 5 seconds later.
- **The Delta online:** pick The Delta in Host game or in the lobby (or start
  a server with `--map=delta`) for three teams of up to three. Newcomers
  join the team with the fewest players, so three friends land on three
  different teams; anyone can move to a free seat on any team.
- **Changing the map:** the lobby leader picks the next match's map and team
  size at the top of the lobby (or presses M, or Next map, to step to the
  next map). Everyone's Ready clears when they change, and players keep their
  team. This works on a dedicated server too, so nobody has to restart it to
  play a different map. A team size too small for the players in the lobby
  can't be picked.
- **Draft:** both teams ban at the same time (1 ban each up to 3v3, 2 in
  4v4 and 5v5), hidden until all bans are in. Then teams pick in snake order
  (1, 2 2, 1 1, 2 2 ... so the second team gets two in a row). Click a
  Voyager to show your team what you want, and Lock in (Enter or
  double-click) on your turn. Every Voyager can be in a match once. Bots draft
  for empty seats; when your timer runs out you get the Voyager you were
  hovering, or a random one. Timers and ban counts are in
  `data/draft_rules.tres`.
- **Your name:** the top of the Multiplayer screen holds your in-game name
  (3 to 16 letters, digits, spaces, `-`, `_` or `.`), checked as you type and
  saved to `user://profile.cfg`. It shows in the lobby and draft and floats over
  your Voyager instead of the Voyager's name (offline too); bots show their
  Voyager's name marked "(Bot)". The server cleans names up and numbers
  duplicates ("Ryan 2"). Test: `godot --headless --path . res://tests/player_names_smoke.tscn`.
- **Tournaments and scrims (DEV):** a server started with competition
  options runs organized matches. `--tournament` turns on the tournament
  draft (one ban at a time, seen by everyone, in two phases around the
  picks: in 5v5 bans A B A B A B, picks A, B B, A A, B, bans B A B A, picks
  B, A A, B; ban counts in `data/draft_rules.tres`) and team pauses.
  `--series=3` (or 5) plays a best-of series and counts wins in the lobby;
  `--team-names=Comets,Void Eaters` names the teams (shown everywhere instead
  of Blue / Red / Green); `--password=X` keeps strangers out (type it in the
  Multiplayer screen's Password field); `--admin-password=Y` makes whoever
  joins with it a **referee**, who can change every lobby setting, start, and
  pause or resume at any time (with no referee online the lobby leader holds
  lobby settings rights). In the lobby the competition row sets the draft (Standard
  or Tournament), the series length and team names, and resets the series.
  Tournament matches require a player in every seat. All players can ready up,
  or a referee can start a full lobby. In two-team tournaments, First Selection
  lets one team choose side or draft order and the other choose the remaining
  category. The previous game's loser has First Selection in the next game.
  A preset first-pick team skips this step. On The Delta, Red picks once before the
  visible bans. Blue, Red and Green ban in that order and then in reverse.
  Picks continue Blue, Green twice, Red, Blue, Red, Blue, Green.
  Every tournament pick turn lasts 65 seconds, with 60 seconds of reserve
  per team each draft. An expired pick locks a legal hover. With no legal
  hover, the draft pauses until the player locks or a referee selects Resume
  Draft to restart the pick timer. Fearless teams must use different Voyagers
  across finished games.
  Fearless defaults on in tournament best-of-three and best-of-five series.
  Use `--fearless` or `--no-fearless` to override it.
  A disconnect holds the seat under the player's name and pauses an active
  match. Rejoin with that name and the match password. A referee can resume,
  remake with the same picks, spells and sides before three minutes and the
  first Voyager kill, or declare a winner. At any time, a referee can remake
  for a game-breaking bug with reason `bug`. The server writes a separate
  result and a `remakes.jsonl` audit entry. A remake earns no series credit.
  Delta results include placement, reactor captures and cores credited by
  total damage to the eliminated team's towers, gates and core.
  Referees can set Spectator Delay between matches or live (0 to 600 seconds).
  Set it to zero to flush queued updates and use the broadcast stream's own
  delay. Spectating referees always receive a live view.
  **Pause:** F9 pauses a match for your team. Tournament games are official
  by default. Each team has three pauses with unlimited time. Only that team
  or a referee can resume. Use `--official` to enable these rules explicitly
  or `--no-official` to use the five-minute team budget. In unofficial games,
  `--pauses` enables pauses in standard draft and `--pause-seconds=N` sets
  the team budget. The world and
  the clock freeze and orders are refused; the pausing team resumes at any
  time, the other team after 30 s in unofficial matches, and play restarts after a 3 s count. A
  referee's pause only a referee can lift. **Results:** every finished match
  is written as JSON (map, team names, draft picks and bans, winner, series
  score, pauses and every player's stats) to `--results-dir` (default the
  game's `user://results` folder), for brackets and stats sites. Tests:
  `res://tests/competition_smoke.tscn` (offline) and
  `res://tests/tournament_online_smoke.tscn` (see its header for the server
  line).
- **Spectate (DEV):** Multiplayer, type the address and port, press
  **Spectate** instead of Join. Spectators take no seat, don't count toward
  Ready, the lobby leader or the draft, and can't give orders. In the lobby a
  player can press **Spectate** to hand their seat to a bot, and a spectator
  can press **Play** (or click a free seat) to take one again. The draft
  shows as no team sees it: no hovers, and bans stay hidden until the ban
  turn ends. In the match a spectator gets every unit on Relay Prime, The
  Delta and The Spire with no fog: **1-9, 0** or a click on a name in the
  left list follows that Voyager, **Space**, the arrow keys, WASD or the
  screen edge free the camera, **V** steps the fog through all teams and then
  each team's own vision (worked out on the spectator's machine from unit
  positions, so it can differ from the server's for a moment), **Tab** shows
  the scoreboard, and the followed Voyager's health, mana, score, gold and
  items sit at the bottom. Spectators stay on from match to match. Servers
  take up to 4 (`--max-spectators=N`, 0 to 16). Test: start a server, a
  `client_smoke` with `--stay=45` and `res://tests/spectator_smoke.tscn`
  (see the network smoke tests below).
- **Broadcast tools (DEV):** a spectator also has **O**, the auto
  director, which follows the Voyager in the biggest fight (enemy Voyagers
  close by count most, then allies and missing health) and only cuts to
  another fight once the shot has run 4 s and the new fight is clearly
  bigger; picking a Voyager or panning takes the camera back. **I** shows the
  gold graph (the net worth lead over the match: one line in 5v5, each team
  against the average in 3v3v3). **U** hides the whole HUD for a clean shot.
  `--spectator-delay=SECONDS` (up to 600) makes spectators see the match that
  many seconds late, so a stream can't be used to cheat; the lobby and draft
  aren't delayed.
- **Replays (DEV):** a server started with `--record` saves every match as a
  replay file (`--replay-dir`, default the server's `user://replays`; files
  end in `.rrep`). Copy them into your own game's replays folder and open
  Multiplayer > **Replays**: the list shows the newest first, and a click
  plays one in the spectator view with every spectator tool. **K** pauses,
  **[** and **]** change the speed (0.25x to 8x), Esc leaves. There's no
  rewind yet: speed up to skip ahead. A replay plays only on a build with
  the same network protocol it was recorded on. **Record Replays Of Hosted Games**
  (a checkbox under Host game, remembered) records the games you host
  straight into your replays folder. **Get Replays From The DEV Server**
  on the Replays screen downloads the cloud DEV server's newest 20 matches
  (it runs with `--record --replay-share`). A server started with
  `--replay-share` serves its replays folder, read-only, over TCP on its game
  port number (only replay files, never the match being recorded), and
  `--replay-keep=N` (default 200, 0 keeps all) deletes the oldest. Test:
  `res://tests/replay_share_smoke.tscn` (see its header). Test: record one (see
  `res://tests/replay_smoke.tscn`'s header), then run that test.
- **Joining mid-match:** you skip the draft and take over a bot's seat as it
  is: its Voyager, level, gold and items.
- **Host game:** Multiplayer > Host game starts a server in the background on
  that port with the map and team size picked above the button, and joins it. Friends join
  your address. Leaving the match or closing the game stops the server.
  Windows asks to allow the game through the firewall the first time.
- **Dedicated server:** from the project folder
  `godot --headless --path . res://net/server.tscn -- --port=7777 --map=spire --team-size=2`,
  or from an exported game `MOBA.console.exe --headless -- --server --port=7777 --map=prime --team-size=5`.
  Options: `--port`, `--max-spectators` (default 4), `--map` (`prime` for Relay Prime, `spire` for The
  Spire or `delta` for The Delta; without it 5v5 plays Relay Prime and
  smaller matches The Spire), `--team-size` (1 to 5 Voyagers per team on
  Relay Prime and The Spire, 1 to 3 on The Delta, which defaults to 3), `--max-players`, `--tick-rate`,
  `--quick-draft` (short countdowns and instant bot picks, for testing). UDP port
  forwarding or Tailscale is needed for friends outside your network.

**Windows executable:** `export_presets.cfg` has Windows and Linux presets.
Install the export templates once (Editor > Manage Export Templates), then
Project > Export > Windows Desktop, or from a terminal:
`godot --headless --path . --export-release "Windows Desktop" build/windows/MOBA.exe`.
That writes a single `MOBA.exe` (game) and `MOBA.console.exe` (same game with a
console window, handy for running a server). `build/` is not committed.

> **DEV branch (`beta/nebula-touched`).** This branch builds both clients. The "Windows Desktop" and "Linux" presets export the main client (Ryan's Relay, `build/windows/MOBA.exe`, Join starts on the LIVE server). The "Windows Desktop DEV" and "Linux DEV" presets add the custom feature `dev` and export the DEV BUILD (`build/windows-beta/MOBA-BETA.exe`, Join starts on the DEV server and uses a separate settings folder): `godot --headless --path . --export-release "Windows Desktop DEV" build/windows-beta/MOBA-BETA.exe`. From a checkout, add `-- --channel=dev` to run as the DEV client. See `core/build_channel.gd`.

**Network smoke tests (optional):** start a server, then run as many clients
as you like:

```
godot --headless --path . res://net/server.tscn -- --port=7777 --team-size=2 --quick-draft &
godot --headless --path . res://tests/server_smoke.tscn -- --port=7777
godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --champion=res://data/beepis.tres
```

Spectate: with a server and a player running, run
`res://tests/spectator_smoke.tscn -- --port=7777`. It joins as a spectator
and checks the seat swap in the lobby, the neutral draft view, the welcome
with no Voyager, every team's units with no fog, one team's vision hiding an
enemy, following and freeing the camera, and the server clock. It passes on
Relay Prime 5v5, The Delta and The Spire, and when it joins mid-match:

```
godot --headless --path . res://net/server.tscn -- --port=7777 --map=prime --team-size=5 --quick-draft &
godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=45 &
godot --headless --path . res://tests/spectator_smoke.tscn -- --port=7777
```

Map choice: start a server with `--map=spire --team-size=5 --quick-draft`
and run `res://tests/map_choice_smoke.tscn -- --port=7777 --expect-map=spire
--expect-size=5`. It checks the lobby leader can switch map and team size,
bad choices are ignored, and the match is built on the chosen map.
The Delta: start a server with `--map=delta --quick-draft` and run
`res://tests/delta_online_smoke.tscn -- --port=7777`: three teams of three
in the lobby, switching to Relay Prime and back, and a match with all three
teams. `server_smoke`, `client_smoke` and `restart_smoke` also pass against a
Delta server.

The test clients ready up and draft on their own (`tests/draft_autopilot.gd`).
`tests/draft_smoke.tscn` tests the draft rules with no network at all.
`tests/unique_champions_smoke.tscn` checks that each Voyager plays at most
once per match, in single player (your pick, bot picks, Auto bots) and online.
`server_smoke` checks the protocol and fog of war (add `--address=` to test a
server on another computer). `client_smoke` opens the real client scene and
buys, levels, casts and walks through the same calls the mouse and shop use.
`tests/menu_smoke.tscn` presses Host game in the real menu and joins;
`tests/restart_smoke.tscn` with `tests/quick_end_server.tscn` checks the end of
a match (the post-game screen gets the server's stats), the return to the
lobby and the next draft.

## Controls

| Input | Action |
| --- | --- |
| Right-click ground | Move (hold to keep steering) |
| Right-click enemy | Attack it |
| A, then left-click | Attack-move: attacks the enemy under the cursor (or the nearest one within 4 m of the click); on open ground, walks there and attacks enemies that come into range on the way |
| S | Stop |
| Q / W / E / R | Cast at the cursor (R is your ultimate) |
| Ctrl + Q / W / E / R | Spend a skill point on that ability (or click its gold +) |
| Ctrl + 1 / Ctrl + 2 | Take the left or right talent when one is open |
| Ctrl + 1-4 | Buy a stat with a leftover skill point |
| B | Recall (8 s, canceled by moving, casting, taking damage or being stunned; enemies who can see you see it charge) |
| 1 to 6 | Use the item in that slot: drink a consumable, or fire an item's active at the cursor |
| Drag an item | Move it to another item slot (swaps with what's there; the number key follows the item) |
| 7 (hold, let go) | Preview a ward's sight at the cursor, then place it (uses a charge of your ward-slot item) |
| D / F | Use your first / second utility spell at the cursor (Revive works while dead) |
| C | Show your attack range |
| H | Last-hit helper on/off (off by default) |
| Space (hold) | Center camera on your Voyager |
| Y | Lock / unlock camera (unlocked: pan at screen edges) |
| Mouse wheel | Zoom |
| Left-click / drag on the minimap | Move the camera there (locked: it goes back to your Voyager when you let go; unlocked: it stays) |
| Right-click on the minimap | Move your Voyager there (hold and drag to steer) |
| Alt + 1-4 (hold) or hold left-click on an ally portrait | Look at that ally (portraits sit above the minimap or on a screen edge: Settings > Camera > Portrait Position; let go to look back) |
| Backspace (hold) | Look at the newest alert: a team ping or an ally in trouble (Jump To Alert, off by default) |
| Settings (F10) > Camera | Switch each camera extra on or off: Ally Camera Keys, Ally Portraits, Jump To Alert (off), Smooth Camera Return (off: the camera glides back after a teleport, respawn or look elsewhere), Off-Screen Ally Arrows (edge arrows to allies under 35% health taking damage) and Teleport Landing Preview (the camera shows where your base teleport or Relay Transit lands). Test: `godot --headless --path . res://tests/camera_controls_smoke.tscn` |
| V (tap) or Alt + left-click | Quick ping "Look here" at the cursor, on the ground or the minimap |
| V (hold) or Alt + left-click and drag | Ping wheel: move toward Need help, On my way, Objective, Danger or Enemy missing and let go (right-click or Esc cancels) |
| R | Play again after the match ends |
| P | Open / close the shop (Esc also closes it) |
| Tab (hold) | Scoreboard |
| G / T (5v5) | Interact (ruins, salvage and relay cells) / base teleport from your fountain |
| F5 to F8 (5v5) | Team buffs: Overcharge, Shield Lattice, Relay Sweep, Reinforced Wave |
| 8 (5v5) | Use your relic's active (Gravity Anchor) |
| F1 | Back to Voyager select (restarts the match) |
| F10 | Settings: windowed or fullscreen, volume per bus, mute, Key bindings (remap every key above) |
| F11 or Alt+Enter | Switch between windowed and fullscreen (saved for next time) |
| F2 | Show or hide the controls reminder (top right). It's open in your first match, then remembers your choice (`user://hud.cfg`) |
| (mouse) | During a match the cursor stays inside the game window, windowed or fullscreen, so edge panning and clicks near the edge never land on another window. Alt+Tab (or the game losing focus) frees it; coming back confines it again; leaving the match frees it |
| F3 | Playtest note: type a line about what just happened and press Enter; it's sent with a screenshot (see [Playtest notes](#playtest-notes-f3)) |

**Shop:** type in the search box to find items by name or stat ("NRG", "kinetic", "lifesteal"; several words must all match), and click the stat chips under it (KIN, NRG, Crit, Tenacity and so on, one per stat any item gives) to see only items with those stats; several chips need all of them, and **Clear filters** resets. Enter, Esc or a click anywhere else hands the keys back to the game. Left-click an item for its stats and its **build path**: what it builds into on top, the item, and its recipe tree down to base components, with each part's cost and the parts you own framed green; click any part to see its details (the build path stays on the item you're building, with a Back button), right-click to buy it. Right-clicking a part of the item you're building, in the tree or the item list, buys it without leaving that item. Clicking an item you own offers Sell. Right-click an item (or press Buy) to buy. Test: `godot --headless --path . res://tests/shop_search_smoke.tscn` (add `-- /tmp/shots` without `--headless` for screenshots). Buying, selling and undo work inside your fountain or anywhere while you're dead and waiting to respawn; you can browse anywhere. (Tests: `godot --headless --path . res://tests/shop_while_dead_smoke.tscn` offline; online, start `res://tests/shop_dead_server.tscn -- --port=7777 --quick-draft` and run `res://tests/shop_dead_client.tscn -- --port=7777`.) Prices show what you'd pay now, after components you own. At the top, "Recommended for <Voyager>" shows that Voyager's build paths (buttons 1 to 3): starter, boots, three core items in buy order, flex picks for the last slots and a relic, with the reason for each pick in its tooltip. Left-click a pick for details, right-click to buy. "Suggested next" points at the next item you don't own on the path shown; it's only a suggestion.

**Item bar** (bottom center): your six item slots plus the ward slot, each showing the item's icon. Hover a slot for its name and stats. Left-click opens it in the shop, where you can sell it; right-click sells it straight away while the shop is open. Each slot shows its number key (1 to 6, and 7 for the ward slot); press it to use that item. Drag an item onto another slot to swap them, online too. Salvager's Kit shows its quest progress as a gold strip. The ward slot shows its charges, with a green strip filling toward the next one. A consumable shows how many are in its stack, its cooldown, and a strip that drains while it restores.

**HUD:** the bottom panel shows your level (the purple ring is XP; a gold +N badge means unspent skill points), your passive (P, with its cooldown or attack counter), Q/W/E/R with cooldowns and rank pips underneath (a gold + means you can learn a rank now) (blue means not enough mana, gold means an empowered attack such as Charged Slug is primed; hover for numbers), your utility spells on D and F with their cooldowns, health with any shield in white, mana, gold, CS, K/D/A and stats. The minimap (bottom right) shows the lane, structures, minions, Voyagers, wards you can see and the camera's view. The top bar shows the clock, each team's kills and towers left. Kills and fallen towers appear on the right. Hold Tab for the scoreboard. When the match ends, the post-game screen takes over (see [Post-game stats and MVP](#post-game-stats-and-mvp)).

Every Voyager has a thin mana bar under its health bar (Voyagers without mana have none); online, other Voyagers' mana arrives as a share of their maximum in each snapshot.
The last-hit helper (H) turns a minion's health bar **white** when your next auto-attack will kill it. It's off by default; use it only for practice.
Enemy cooldowns don't show over their heads. In 1v1 single player you can turn on **Show enemy cooldowns** on Voyager select (off by default) to practice cooldown trading: an enemy's ability and spell cooldowns then appear under its health bar once you've seen them used. Test: `godot --headless --path . res://tests/enemy_cooldowns_smoke.tscn`.

## 5v5 mode: map and team systems

Pick **5v5** on Voyager select to play the three-lane map. 1v1 to 3v3 stay on the single lane.

**Map.** A mirrored square about 139 m across: blue bottom-left, red top-right. Three lanes (top, middle, bottom), each with three towers and a gate per team, then two core towers and the core. Each tower is shielded until the one in front of it falls, and a gate opens once the last tower in front of it falls; destroying it makes the other team's minions on that lane spawn as super minions, and opens the core towers (any one gate is enough). Towers take half damage for the first 6 minutes. Tower shots ramp up on Voyagers (DEV): 150, 210, then 270 from the third shot in a row, kept when the tower switches Voyagers; at full ramp each bolt also splashes half its damage on enemies within 2.5 m. The ramp drops after 2 shots in a row at minions or 5 s without a Voyager shot (`data/tower_rules.tres`; test: `tests/tower_ramp_smoke.tscn`). A river runs corner to corner, with the **Salvage drone** pit on one side and the **Relay gate** pit on the other. On Relay Prime the land camps first appear at 0:30. Each river half has a Prism Koi at 3:15, returning 150 seconds after capture. The killing team gains 30% movement speed inside that half for 30 seconds and a 75-second Wake Beacon. Four jungle quadrants each hold three minor camps and one major camp. The jungle is solid hull blocks cut by corridors 4.5 m wide (half a lane) that open into a clearing around each camp, with entrances from both lanes beside it, the river and the objective pit; anyone can clear them, monsters fight back and walk home if you pull them too far. Bots spread across the lanes, and a bot set to Jungle plays the jungle instead (see below).

**Team gold pool** (team buffs panel on the left, top right corner): whenever a Voyager earns gold, they keep all of it and their team's pool gains an extra 10% on top. It pays for ruin recaptures, team buffs, and for items once your team has unlocked that with Salvage drones.

**G** interacts with what's next to you: recapture a ruin, pick up salvage, pick up a relay cell, or use the cell you carry. **T** in your fountain starts a base teleport.

- **Recapturable ruins.** A destroyed tower leaves a ruin. Stand next to it and press G to bring it back for your team (pool gold first, then your own; damage cancels the channel). Each flip costs more and comes back stronger: 300 / 450 / 675 gold at 40 / 50 / 60% strength, then x1.5 cost and +10% strength each time, no cap. Truss's Dug In reduces the gold price and paid channel time by 25% (225 / 338 / 506 gold and a 3-second channel). Destroying a recaptured tower pays a third of what it cost. A recaptured tower never re-gates what's behind it.
- **Salvage drones.** At 6:00 four drones spawn in their pit and fight back as a pack (1600 health, 35 Kinetic and Energy Resist, 60 damage shots). Only the last drone drops salvage; either team can pick it up (G, 1.5 s, damage cancels) for 250 gold each and 400 to the pool. The next pack comes 5 minutes after one is taken. The first team to take three can buy items with pool gold right away, the other team 2:30 later, and both at 30:00.
- **Relay cells.** Each side has a major camp that drops a **Power Cell** and one that drops a **Signal Cell** (3-minute respawn). Pick one up with G. Carriers are 10% slower, show on the enemy minimap and can't recall or base-teleport; the cell drops if they die and fades 60 s after it first dropped. Power Cell: G at an empty ruin recaptures it free, G at an allied tower overloads it (+50% damage and range for 120 s), G in your fountain cashes it in for 150 pool gold. Signal Cell: G plants a 90 s beacon that reveals a wide area and is a base-teleport destination; enemies can destroy it.
- **Base teleport.** Press T in your fountain, then left-click near a lit destination on the map or minimap: your furthest standing tower in each lane, any ruin your team holds, or a beacon. 3 s channel on a chevron relay pad; both teams see a marker charge where you'll land (with a lock-on sound), then a column of light where you left and a beam slamming down where you arrive. Open for the first 90 s, then off until the second Salvage drone pack spawns, then on for good. Works the same online: the server sends your destinations and checks the teleport, and says why if it can't start.
- **Team buffs.** F5 to F8, or click one in the strip on the left. Each costs 400 (pool gold first, then your own), only one runs per team at a time, and each has its own 3-minute cooldown after it ends. **Overcharge** (F5): +10% attack speed and +10 ability haste for every ally, 60 s. **Shield Lattice** (F6): every ally gets a 150 + 15 per level shield, and your towers and ruins take 25% less damage, 60 s. **Relay Sweep** (F7): the whole map is revealed for 8 s and enemy wards for 60 s. **Reinforced Wave** (F8): your next 3 waves in every lane get +30% health and damage. The strip also shows the enemy's running buff. Bots use them too, from pool gold only.
- **Relay Leviathan.** At 18:00 the creature appears in the river gate pit. Attack it to start a 90-second fight. Winning participants receive relics, and every allied Voyager receives 100 gold plus 50 for each previous win. From the third win onward, the winner gains 150 seconds of stronger waves and structure damage. The creature reforms after three minutes.
- **Salvage Hauler.** A team's second drone pack kill unlocks the Hauler. From then on it docks at the Salvage drone pit in place of each new drone pack, on the same five-minute timer. Defeat it for 150 gold and 300 XP per allied Voyager and an allied ship that pushes the lane with the most enemy towers for up to two minutes.
- **Relics.** Each Voyager brings three relics: by default their own class's relic and the next two, or pick three yourself in the "Relics (pick 3)" row on Voyager select (5v5 offline). Winning a gate fight lets you pick one of them (20 s, the first is chosen if time runs out); winning again with the same relic upgrades it, up to tier 3. The relic shows under the team buff strip. **Gravity Anchor** (Engage, active on 8): pull nearby enemies toward you. **Bastion Field** (Warden): when you shield anyone, allies near you get bonus Kinetic Resist. **Resonance Prism** (Enchanter): your heals and shields also give move speed. **Singularity Lens** (Mage): your area abilities slow. **Railcharge** (Marksman): every fifth attack pierces to an enemy behind the target. **Momentum Core** (Fighter): damage taken builds Kinetic. **Hull Plating** (Tank): part of the damage you take comes back as a shield. **Phase Drive** (Assassin): a takedown hides you for a moment. Tier numbers are in each relic's tooltip.
- **Pair synergies.** Some Voyager pairs on the same team are bonded (shown under the teams on Voyager select, and over your ability bar in a match, lit while active). Sanctuary (Cordon + Lumen): +10 Kinetic Resist while within 6 m. Tailwind (Beepis + Lumen): a little extra move speed all match. Aftershock (Regolith + Flashpoint): Flashpoint's abilities deal 60 + 8 per level extra to a target Regolith stunned, every 8 s. Bonds work in every team size.


**Tuning:** `data/map/three_lane.tres` (layout, structures, super minions, which major camp drops which cell), `data/map/minor_camp.tres` and `major_camp.tres` (monsters), `data/team_rules.tres` (pool, ruins, drones, relay cells, teleport, team buff cost and cooldown, Leviathan timers, rewards and combat), `data/team_buffs/*.tres` (one file per buff), `data/relics/*.tres` (one file per relic, numbers per tier), `data/synergies/*.tres` (one file per bond).

**Jungle bots.** A bot on Jungle routes between camps by how soon it can start each one: the walk, or the wait for the camp to respawn if that is longer, so it heads for a camp that will be up when it gets there. Camps on the enemy's side cost a little extra and open from level 5, or from level 3 when the enemy's top monster farmer is seen elsewhere or dead (counter-jungling). It takes the major camps from level 4 once it reckons it can win the fight alone, and uses their relay cell: it plants a Signal Cell where it is, and takes a Power Cell to the nearest allied tower to overload it (or to the fountain to cash in). It takes the Salvage drones from level 9, or level 6 with an ally at the pit, and picks up the salvage. From level 3 it ganks an enemy Voyager it can see near it when that enemy is hurt or already fighting one of its allies and the fight odds there are good, and gives up after 10 s or at an enemy tower. While it's still too weak for a camp, or nothing respawns soon, it helps the nearest lane. Its thresholds are exports on `core/jungle_ai.gd` and in `data/bot_tuning.tres`.

**Bots as a team.** Bots weigh every fight by *fight odds*: the health and damage of both sides near the spot, towers included (1.0 is even). They trade in lane when the odds are good, go all in on an enemy they expect to kill in a few seconds, stay in a winning fight down to 18% health instead of 30%, and back off when the odds turn. Each bot rolls its own temperament, a little braver or more careful. Each team also makes one call on the neutral objectives (`core/bot_team_plan.gd`): it gathers at the Salvage pit just before the drones spawn (three bots early, the whole team from 14:00; the jungle bot keeps farming until it is time to walk over), gathers for the Relay Leviathan at 18:00, contests the Hauler and escorts or defends its push, and comes to defend a major camp an enemy is taking. When the enemy team shows up at the objective, healthy allies nearby come to help and they fight it out while the odds allow (on The Delta, fight odds count only the team they are fighting, since the third team is as likely to hit either side, and the drone call follows each pack to its pocket); when they are clearly losing there, the team backs off for a moment. All of these numbers live in `data/bot_tuning.tres`.

**Bots pushing and picking fights.** Bots hit enemy towers while two or more of their minions stand in the tower's reach and the tower isn't shooting them (or when they can finish it off), and hit gates and the core whenever the enemy Voyagers there don't outweigh them. They step back out when a tower turns on them. When a team has two more Voyagers alive than the enemy (after a won fight), or from 20:00 whenever the numbers are even, it calls a group push down the lane whose enemy structure is closest, most hurt and has its own wave furthest up; the push ends when the enemy respawns or the team loses the fight there. When two or more enemy Voyagers gather at one of their structures, the nearest bots come to defend it. In fights a bot focuses the enemy Voyager it can kill fastest, favoring one its allies are already hitting and avoiding one under its own tower, steps in for a free hit when an enemy goes for a last hit, and walks out of a fight its side is losing before it gets low. The numbers are under Targeting and Pushing in `data/bot_tuning.tres`.

**The Spire's rules:** The Spire has its own tuning file, `data/modes/spire.tres` (see `data/mode_rules.gd`): shorter respawns (3 s + 1 s per level), a 6 s recall, 100 extra starting gold, bigger minion waves as teams grow (`wave_extra_minions`, `cannon_every_by_size`) and overtime (`overtime_seconds`): from then on every wave is super minions and structures take 50% more damage, plus 25% more each minute (`overtime_ramp_per_minute`), and the kill feed announces it. Test: `godot --headless --path . res://tests/spire_rules_smoke.tscn`.

**The Spire Beacon:** The Spire's capture objective at mid-lane (`data/spire_beacon.tres`, a `ReactorRules` with the "beacon" look; `ModeRules.reactor` in `data/modes/spire.tres`). It opens at 5:00. Hold its ring alone for 15 s to capture it: 100 gold for each Voyager, 2 empowered waves (+30%), and enemies within 14 m are revealed while you hold it. It recharges 2:30 later. Main ticks it, because The Spire has no team systems. `Game.reactor()` returns it, or The Delta's Reactor. Bots group for it through `BotTeamPlan`. Tests: `res://tests/spire_beacon_smoke.tscn`, and online `res://tests/spire_beacon_online_client.tscn` against a `--map=spire` server. Screenshots: `res://tests/spire_beacon_capture.tscn -- <folder>` (needs a display).

**Spire cover and flank camps:** eight cover blocks (`LaneMap.COVER_BLOCKS`, blue's north quarter as `Rect2`s, mirrored by `LaneMap.cover_blocks()`) join the base walls in the map's one `LaneWalls`, so they block walking and sight and units path round their corners. Two flank camps (`data/map/spire_camp.tres`) sit at mid, 13 m either side of the lane. At 3v3 and up, the last bot of each team is a `JungleAI` that farms them (`Main.SPIRE_CAMP_BOT_SIZE`). Test: `res://tests/spire_flanks_smoke.tscn`.

**Bot sim (optional):** `godot --headless --path . --fixed-fps 30 res://tests/bot_sim.tscn -- --minutes=30` plays a 5v5 with ten bots (add `--delta` for a 3v3v3 on The Delta, or `--spire --team-size=N` for The Spire at 1v1 to 4v4, which also reports each team's average level, gold earned and CS) as fast as the machine allows and prints team fights, fights and contests at neutral objectives, jungle CS, objectives taken and match length, structures lost per team, won team fights and how many led to a structure within 90 s, and deaths under enemy towers, plus a `SIM_JSON` line. `--items=path.json` also writes every Voyager's item buys and sells with match time, level and gold. `--tune=name=value` tries another `data/bot_tuning.tres` value and `--verbose` prints a line a minute. Bots roll dice, so run it a few times and average.

**Tests:** `tests/jungle_bot_smoke.tscn` (bot picks, lanes, jungle bots), `tests/map_5v5_smoke.tscn` (map, waves, bots, jungle, gating), `tests/team_systems_smoke.tscn` (pool, ruins, drones, teleport, relay cells), `tests/team_buffs_smoke.tscn` (team buffs), `tests/relay_gate_smoke.tscn` (on-map Leviathan, relics), `tests/relay_gate_bots.tscn` (bots take the gate), `tests/synergy_smoke.tscn` (bonds), `tests/minion_lane_smoke.tscn` (minions stay in their lanes), `tests/relay_prime_bounds_smoke.tscn` (movement stays on Relay Prime: walks, dashes, blinks, leaps, knockbacks, every Voyager's abilities, bots; rim wall and Relay floor nodes). Screenshots of the edge and the Relay floor: `godot --path . res://tests/relay_prime_walls_capture.tscn -- <folder>`.

## Leveling, ultimates and passives

Leveling echoes Dota 2, with numbers that suit a shorter, one-lane match:

- **Level cap 25.** XP needed per level rises from 200 (level 1 to 2) to 2550 (24 to 25); the table is in `data/leveling.tres`. XP comes from minions dying near you (shared between nearby enemies, with a small bonus for sharing) and from Voyager kills (150 + 25 per victim level).
- **Skill points.** Every level, including level 1, gives one skill point. You start with nothing learned: press Ctrl + the ability's key (or click its gold +) to learn a rank. Q, W and E have 4 ranks, learnable at levels 1, 3, 5 and 7; your ultimate R has 3, at levels 6, 12 and 18. Each rank raises damage, healing or shielding and can shorten cooldowns or lengthen stuns. Abilities no longer grow with Voyager level, only with rank.
- **Talents.** At levels 10, 15, 20 and 25 a talent choice opens (bottom left): spend a skill point to take one of two talents. Every Voyager has its own, and each one changes how an ability works: Heave also stuns, Thruster Burst holds 2 charges, Supernova lands at the cursor, Shockwave pulls instead of pushing, a heal also cleanses, a hit gives back half the cooldown, a takedown resets the ultimate, and so on. The picker shows what each option does; the choice lasts the match. Hover your level badge to see the talents you've taken, and an ability to see the talents that changed it. An ability with charges shows how many are ready in its top right corner. The Voyagers screen lists every Voyager's talents.
- **Stat points.** By level 25 you have 6 more skill points than ranks and talents to spend them on. Once nothing else can take a point, a picker opens (bottom left): each point buys +2% Kinetic and Energy, +2% health, +4 ability haste or +2% move speed. Hover your level badge to see what you've bought.
- **Passives** work on their own, with no button. Hover the P box for what it does.
- **Bots** learn R whenever they can, then a talent, then one rank of each basic ability, then their Voyager's skill order. They pick the talent their Voyager's data favors (`bot_weight`), with a coin flip between equal ones, and spread leftover points over stats (damage first, or health first for engage, warden and tank Voyagers).

| Voyager | Ultimate (R) | Passive |
| --- | --- | --- |
| Beepis | Long Haul: homing shot that slows one enemy Voyager within 26 m and can score a kinetic crit | Courier's Rhythm: casting arms the next attack to fire a second round for 50% KIN |
| Flashpoint | Core Meltdown: big delayed circle that stuns | Residual Heat: hitting an enemy Voyager with an ability deals bonus damage (3 s cooldown) |
| Regolith | Core Drill: long dash, stuns everyone in a wide circle where you land | Ore Reserves: below 35% health, gain a shield for 4 s (45 s cooldown) |
| Cordon | Bastion Protocol: shield an ally, yourself and every ally near them | Sworn Guard: hitting an enemy Voyager with an ability shields you and nearby allies (8 s cooldown) |
| Lumen | Mass Reboot: heal yourself and every ally within 12 m over 3 s | Triage Protocol: every ability you cast heals you and allies within 6 m |
| Roche | Roche Limit: 7 m zone that hits, pulls 2 m and breaks shields on cast, then steals 50% of enemy healing and shielding inside and cleanses allies who enter | Tidal Tithe: enemy Voyagers within 6 m lose 25% of their healing and shielding to your lowest-health ally and your Tidal Mass bank |
| Vela | Solar Sail: for 6 s, attacks reach 1.5 m farther, deal bonus energy damage, and each hit on a Voyager or monster gives 5% move speed (up to 5 stacks) | Trade Wind: bonus attack speed gives move speed (1% per 10%, up to 10%); after 3 s of moving, Full Sail's next attack reaches 1 m farther and hits harder |

The other 18 Voyagers get their ultimates and passives next, in the same format.

## What's in the match

Default is **2v2**: you (Beepis unless you pick someone else) and a Lumen bot against a Flashpoint bot and a Regolith bot. The default rosters go up to 5v5. Pick your Voyager and team size on the Voyager select screen; the default rosters live in `data/match_setup.tres` (see Tuning).

| Voyager | Class | Home | Q | W | E |
| --- | --- | --- | --- | --- | --- |
| Astronaut | Warden | Home | Safety Tether: hook that pulls and leashes; stuns if they stray past 6 m | Lifeline: reel an ally toward you and shield them | Momentum Shot: skillshot that stuns, longer if it pins them into a second enemy or a wall |
| Ballast | Tank (melee) | Drifter | Heave: dash in, hits where you land; slows | Ballast Plating: shield yourself, root enemies nearby | Dead Weight: lingering zone around you that slows |
| Bloom | Enchanter | Kestrel | Graft: heal an ally | Spore Cloud: lingering zone that slows | Bark Weave: shield an ally |
| Breach | Engage (melee) | Kestrel | Breaching Charge: dash in, hits where you land; stuns | Shockwave: knock nearby enemies away | Assault Plating: shield yourself |
| Summit | Engage (melee) | Home | Rockfall (stun the core, slow the outer ring) | Axe Drop (frontal slam) | Bound (leap and stun) |
| Bivouac | Tank (melee) | Home | Burst Seal: foam line that hits every enemy in it; slows | Patch: shield an ally (or yourself) | Bounce: leap in, knocks up enemies where you land |
| Bulkhead | Warden (melee) | Halcyon | Blast Door: knock nearby enemies away | Seal Off: shield an ally | Pressure Leak: lingering zone that slows |
| Chorus | Enchanter | Halcyon | Uplink: speed up an ally | Patch Note: heal an ally | Feedback: skillshot that slows |
| Coil | Fighter (melee) | Drifter | Magnet Spin: spin that hits and slows every enemy within 2.5 m | Polar Slam: slam that stuns enemies within 2.5 m and shields you | Charged Fist: dash up to 4 m toward the cursor, reset your attack timer and empower your next attack |
| Truss | Mage | Halcyon | Arc Turret: build a turret that pulses, then zaps nearby enemies until destroyed (up to 2) | Blast Wall: a wall that blocks walking, dashes and blinks for everyone and stops the first skillshot | Tripwire: throw a hidden mine (2 charges) that slows. R Keystone: a pylon whose field slows enemies and powers up his constructs; passive Dug In: bonus health and NRG near his constructs, and 25% cheaper and faster paid ruin rebuilds |
| Epoch | Mage | Home | Second Hand: sets a clock on the first hit | Wind Up: adds time and a chime | Leap Second: blinks clear. Midnight strikes nearby clocks |
| Coupler | Engage / Tank (melee) | Halcyon | Hitch Chain links nearby enemies. | Buffer shields him for each linked enemy in reach. | Drawbar pulls linked partners. Runaway Train drags a chain of Voyagers behind him. |
| Geyser | Engage / Warden (melee) | Drifter | Crackline erupts after a delay. | Steam Mantle shields him and scalds nearby enemies. | Blowhole leaps into a group. Cryovolcano erupts in three rings. |
| Hawser | Fighter / Warden (melee cable) | Halcyon | Whipcrack slows at the tip. | Snag lets her Yank or Reel. | Belay anchors her and sweeps. Hard Over flings nearby Voyagers. |
| Klaxon | Engage (melee) | Kestrel | Siren Pulse sends a slowing wave. | Red Light absorbs damage and releases a pulse. | All Hands charges and taunts. Red Alert taunts nearby Voyagers and grants resists. |
| Payload | Marksman | Kestrel | Paint: up to three delayed ground strikes (every 3rd attack also paints a target) | Overwatch: attack speed, and every strike lands sooner | Evac: dash away behind a slow zone. Danger Close drops a beam from orbit after a 1.5 s warning |
| Torque | Fighter (melee) | Kestrel | Spanner Swing releases spin in a cone. | Clutch resists damage and crowd control. | Lug Wrench pulls an enemy behind him. Redline releases spin with each attack. |
| The Drone Druid | Enchanter / Mage | Drifter | Spawn a melee, caster or cannon minion anywhere | Strengthen nearby minions or claim allied cannons | Focus a Voyager with nearby minions. Brood Shift cycles the three broods. |
| Drogue | Assassin (melee) | Drifter | Pod Spike: short line strike that hits again from behind | Radar Blackout: unseen, next attack slows | Ripcord: shake off slows and dash. Drop lands on one enemy Voyager from out of sight |
| Stowaway | Assassin (melee) | Drifter | Gut Hook: two stabs, the second harder on slowed targets | Stow: hide inside a lane minion and ride it | Jump Ship: leap out onto an enemy and silence it. Breakout marks an enemy Voyager, then bursts from a minion near it |
| Corona | Mage | Kestrel | Sunspot: lingering zone that slows | Coronal Drop: delayed circle that stuns | Flux Shield: shield yourself |
| Beepis | Marksman | Drifter | Rail Spike: skillshot that can score a kinetic crit | Thruster Burst: dash | Charged Slug: empowered next attack with 25% more reach, resets your attack timer |
| Flashpoint | Mage | Kestrel | Vent Flare: delayed circle | Plasma Bolt: skillshot | Heat Shield: shield yourself |
| Glass | Assassin (melee) | Drifter | Phase Knife: skillshot that deals more damage to wounded targets | Slipstream: dash | Shatter: circle around you that deals more damage to wounded targets |
| Regolith | Engage (melee) | Kestrel | Ram Boost: dash in, slow everyone where you land, shield per Voyager hit | Seismic Charge: stun everyone around you | Ore Plating: shield yourself and speed up |
| Ion | Mage | Drifter | Arc Pulse: wide, slow skillshot that stuns, then slows | Static Field: lingering zone that slows | Static Fan: 60-degree cone blast in front of you |
| Cordon | Warden (melee) | Halcyon | Drag Line: skillshot that slows 50% | Hard-Light Barrier: shield an ally and yourself | Stand Firm: after a short yellow telegraph, stun everyone around you |
| Keel | Warden (melee) | Halcyon | Tow Cable: pull an ally toward you; they take less damage | Brace: shield an ally and yourself | Anchor Drop: delayed knock-up with a slowing shockwave |
| Kite | Marksman | Drifter | Drone Volley: skillshot that slows | Boost Pack: speed boost | Recoil Blast: knock nearby enemies away |
| Lumen | Enchanter | Halcyon | Glint: skillshot that slows | Nanite Mend: heal an ally | Halo Field: shield an ally |
| Monolith | Tank (melee) | Kestrel | Grav Well: pull and slow nearby enemies, then refresh the slow inside the well as it follows Monolith for 1.5 s | Mass Shell: shield yourself and gain 35% move speed that fades over 2.5 s; the remaining shield bursts | Gravity Hook: fire a 6.5 m line through minions, pulling the first enemy Voyager up to 3 m as you lunge up to 2.5 m toward them |
| Null | Assassin (melee) | Drifter | Blink: instant teleport that strikes where you land and shields you | Void Edge: empowered next attack that deals more damage to wounded targets | Void Cut: narrow cone strike with a true-damage center line |
| Rime | Tank (melee) | Drifter | Ice Lance: skillshot that slows | Cryo Field: lingering zone that slows | Frost Shell: shield yourself |
| Rivet | Fighter (melee) | Kestrel | Rivet Slam: empowered next attack | Shoulder Check: dash in, hits where you land; slows | Overtime: speed boost |
| Salvor | Engage (melee) | Drifter | Tow Line: hook that pulls the first enemy hit, or pulls you to a wall it hits first | Hull Patch: shield yourself, reset your attack, and your next attack roots | Magclamp: circle around you that stuns |
| Shear | Fighter (melee) | Kestrel | Spin Cut: circle around you that slows | Finishing Cut: empowered next attack that stuns | Cutting Torch Dash: dash |
| Vesper | Marksman | Halcyon | Longshot: skillshot | Proximity Mine: delayed circle that slows | Hair Trigger: speed boost |
| Wane | Mage | Halcyon | Lightless Bolt: skillshot | Shade Pool: lingering zone that slows | Starfall Step: instant teleport that bursts where you left |
| Vigil | Fighter (melee) | Halcyon | Close the Gap: dash in, hits where you land; half cooldown back on a hit | Breakwater: empowered next attack | Shard Lash: skillshot that slows |
| Hush | Assassin (melee) | Halcyon | Feedback Spike: skillshot | Dead Air: circle around you that silences | Signal Jump: blink and strike the nearest enemy within 3 m. A Voyager takedown within 3 s restores one use. Long Feedback (level 20) extends Q to 10 m. |
| Spall | Marksman | Kestrel | Crystal Shot: skillshot through every enemy in the line that shreds Kinetic Resist | Kickback: dash, then faster attacks | Hot Seam: faster attacks and a little speed |
| Crucible | Warden (melee) | Kestrel | Ladle Sweep: knock nearby enemies away | Forge Ward: shield an ally | Quench: skillshot that slows, or stuns a target that just dashed |
| Roche | Enchanter | Halcyon | Fracture Line: skillshot that wounds; double damage into shields | Turn the Tide: cleanse an ally and shield them with your Tidal Mass | Tidebind: tether an enemy Voyager and drain its shield into yours |
| Vela | Marksman | Halcyon | Sail Shot: skillshot through every enemy in the line, 15% less per extra enemy (down to 55%) | Unfurl: fading speed boost that readies Full Sail | Tack: short dash that cuts Sail Shot's cooldown by 2 s |


On DEV, Wane’s Lightless Bolt reaches 13.5 m and flies at 22.5 m/s.

On DEV, Monolith’s Event Horizon slows enemies within 2.5 m by 10%, gaining 5 percentage points each second up to 25%. Leaving the aura resets it. Gravity Hook keeps its 30% slow for 1 s and has a 16 s base cooldown. At level 20, Deep Hook extends its range to 8 m, or Tidal Lock stuns the Voyager it catches for 0.5 s.

**Nebula-Touched (update package).** Wane, Vigil, Hush, Spall and Crucible are touched by the nebula itself, and each brings a new kind of effect:
- **Sight caps.** Wane's Nightfall (R) shrinks every enemy Voyager's sight to 4 m for 5/6/7 s; Hush's Dropout (R) does it to one target for 3 s. Fog of war follows the cap, so they really can't see past it. Wane's passive, Dark Adaptation, deals bonus damage and reveals a target that can't see her.
- **Grounded.** Crucible's Crucible (R) is a zone that slows and grounds: no dashes, blinks or engage dashes inside it (the HUD says "Grounded"). Her Quench (E) stuns a target that dashed in the last 2 s, and her passive, Heat Sink, shields her when an enemy dashes within 6 m.
- **Kinetic Resist shred.** Spall's attacks, Crystal Shot and Mother Lode (R) strip 5% Kinetic Resist per stack, up to 4 stacks, so kinetic damage hits harder. Energy Resist is untouched.
- **Spellblade.** Vigil's passive, Fixation, charges her next attack after every ability cast: it deals 5% of the target's max health as true damage (2.5% against towers) and heals her for half. Let It Take Me (R) adds attack speed and 20% lifesteal, then costs 15% of her current health when it ends.
- **Isolation.** Hush's passive, Dead Signal, deals bonus damage to an enemy with no ally within 5 m.

The package lives on the `release/nebula-touched` branch.

**Nebula-Touched items (Starless).** Five completed items share one mechanic: after 2 s unseen by every enemy team, your next hit on an enemy Voyager (while still unseen, or within 3 s of being seen) is a Starless hit, at most once every 12 s. It caps the target's sight to 6 m for 1.5 s, and then:
- Umbral Lens (1650, Focus Matrix + Flux Cell; 60 NRG, 15 haste): 20% of that hit again.
- Fixation Brand (1600, Autoloader + Vibro Knife; 30 KIN, 20% attack speed): brands the target for 4 s; your hits on it deal 3% of its max health.
- Shardglass Repeater (1650, Autoloader + Tungsten Slug; 25 KIN, 15% attack speed, 8 kinetic pen): 2 Kinetic Resist shred stacks.
- Quench Anchor (1700, Hull Mesh + Ion Mesh; 250 health, 25 Kinetic Resist, 25 Energy Resist): grounds enemies within 5 m of the target for 1.5 s and shields you for 120 (+10 per level).
- Hollow Signal (1600, Breach Knife + Tempo Chip; 25 KIN, 150 health, 15 haste): 25% of that hit again if the target has no ally within 5 m.

You can carry one (`unique_group = "starless"`). The champion panel shows STARLESS when one is ready (offline; online it isn't shown yet). Tune them in `data/items/<id>.tres` (`effect = "starless"`). Test: `godot --headless --path . res://tests/starless_items_smoke.tscn`. Merging it adds all five at once: the roster is read from `data/`, so nothing else needs switching on. `tests/nebula_touched_smoke.tscn` checks the new effects in a match, including Dead Air and Dead Signal. For the online mark smoke, run `tests/hush_online_server.tscn` with `-- --port=7787 --quick-draft --map=prime`, then `tests/hush_online_client.tscn` with `-- --port=7787`.

**Astronaut** (from home) has the most unusual kit. His passive, **Field Samples**, drops a sample every 30 s from 1:30 at a random spot within 25 m of him; only his team sees it, and only he can collect it (allies can't) by walking over it, for good. Each sample grants 40 XP and a Sample Rush stack (+5% move speed per stack, up to 3, for 4 s; collecting another before it wears off adds a stack and 3 s more, up to 10 s). Every 8 s his next attack is a Charged Glove (20 + 6 per sample bonus energy damage and a 20% slow); each sample adds 0.15 m to Safety Tether (up to +3 m), 10 samples make Lifeline heal too, and 20 take 20 s off his ultimate. His R, **Slingshot Corridor**, opens a one-way corridor (20 / 28 / 36 m) for 10 s that crosses walls; any Voyager who steps into its mouth, ally or enemy, rides it at 3x speed and can't act until the far end, where allies get 25% move speed for 3 s. Talents can make the corridor allies-only (level 20) or add a Zero-G pulse at the exit that freezes enemies for 1 s (level 25). Tests: `godot --headless --path . res://tests/astronaut_smoke.tscn`, and on The Delta (three teams) `res://tests/astronaut_delta_smoke.tscn`.

**Goobler** (DEV only, the first pet Voyager) fights alongside **the Pickler**, a four-legged star-probe that follows him, guards him (it attacks a Voyager who hits him), assists (it attacks what he attacks) and warps back if he gets more than 20 m away. The Pickler copies Goobler's level and stats, takes 50% damage from towers, pays 60 gold (no XP) to whoever kills it, and reboots after 24 s (2 s less per Docking Burn rank). Its rams count as Goobler's hits for on-hit items, ability-hit effects and Relics, and its kills are his. **Binary Lock**: when Goobler and the Pickler both hit a target within 2 s it is Hunted, and Goobler's next attack on it deals bonus damage. Q **Intercept Course** sends the Pickler leaping at the enemy nearest the cursor; W **Solar Flare** frenzies it (attack and move speed, slowing rams); E **Docking Burn** recalls and shields both, or rebuilds a downed the Pickler at half health for twice the cooldown; R **Red Giant** makes it huge, slow-immune, and its rams stun and splash. Q and R say "The Pickler offline" while it's down. Goobler's death powers the Pickler down and his respawn rebuilds it. Test: `godot --headless --path . res://tests/pet_smoke.tscn`.

**Lodestar, Corvid and Drydock** (DEV only) bring built things and new tricks. **Lodestar** (Enchanter): **True North** speeds allies who move toward her; Q **Starline** shields the first ally it passes through, then hits an enemy; W **Guiding Link** tethers an ally for damage reduction (recast to reel them in); E **Polaris Ward** shields an ally and clears slows; R **North Star** plants a beacon that rushes allies toward it, shields them on arrival, and stuns enemies near it when it ends. **Corvid** (Assassin): **Flock Mark** stacks drones on enemies she hits and pops at three for missing-health damage and a reveal; Q **Peck Swarm** fires a fan of three drones; W **Scatter** breaks her into an untargetable drone cloud; E **Reform** blinks onto a marked enemy; R **Flock Strike** makes three passes through a marked enemy Voyager. **Drydock** (Tank): **Running Repairs** regenerates him and nearby allies after 4 s out of damage; Q **Bolt Gun** adds 4% of his max health as damage; W **Scaffold Wall** builds a wall that stops enemy shots (not tower shots) and heals allies behind it; E **Tow Clamp** dashes in and shields him; R **Dry Dock** raises a ring that pushes enemies out and heals allies inside. Walls, rings and beacons show online for both teams (protocol 31).

**Comet, Magnetar and Meridian** (DEV only) draw lines on the map. **Comet** (Engage): **Coma** builds frost while he moves 3 s in a straight line, so his next ability slows 25% more; Q **Ice Shard** chills a line; W **Coma Shell** shields him and pulses a chill when it ends; E **Tail Spin** throws nearby enemies back; R **Long Burn** charges across the fight, stuns the first enemy Voyager and freezes the path behind him. **Magnetar** (Mage): **Flux** stacks on enemy Voyager hits and at four yanks the next target toward her for bonus damage; Q **Field Line** leaves a slowing line; W **Repulse** pushes divers off; E **Attract** drags a group together; R **Neutron Core** pulls a fight inward before it detonates. **Meridian** (Warden, scales with **Pace**, his bonus move speed): **Mapped** speeds allies on Meridian's routes, and its Toll damages enemy Voyagers standing on any of his lines once a second; Q **Draw Route** cuts damage taken by allies on it; W **Waypoint** drops a marker to jump back to, and the jump leaves a marker behind, shockwaves both ends and joins them with a route; E **Fence** stops enemy dashes; R **Prime Meridian** cleanses and shields allies who cross it, slows enemies on it and hits them with a burst. **Mirage** (Enchanter): Double's decoys, and the one Shimmer leaves behind, taunt nearby enemy Voyagers, attack enemies in range and deal Feedback to anything that hits them. Lines, fences and markers show online for both teams.

**Oort, Gyre and Cinder** (DEV only) guard and burn. **Oort** (Warden): **Belt** keeps three ice shards circling Oort, and each one stops an enemy skillshot before regrowing; Q **Fling Shard** is a slowing shot; W **Lend Belt** moves the belt onto an ally for 4 s; E **Glide** leaves a frost trail that slows; R **Heliopause** swells the belt to eight shards in a wide ring around the team. **Gyre** (Warden): **Pressure Front** slows enemies who dash near an ally Gyre has buffed; Q **Squall** knocks enemies back in a cone; W **Storm Wall** wraps an ally in a storm that shoves enemies out; E **Eye of the Storm** dashes to an ally and shields both; R **Great Red Spot** puts a big storm on an ally that hits and shoves enemies inside every second. **Cinder** (Assassin, scales with bonus Kinetic): **Afterburn** turns every dash into a burning trail, and Re-entry recharges faster while Cinder stands in it; Q **Ember Slash** burns a cone; W **Flashover** ignites every trail at once; E **Re-entry** is a two-charge dash; R **Burnout** dashes through up to three enemy Voyagers and leaves a long trail. Belts, storms and trails show online for both teams.

**Tachyon, Quasar and Solstice** (DEV only) play with time and light. **Tachyon** (Marksman, Kestrel): **Pre-fire** makes every 4th attack land instantly; Q **Echo Round** empowers her next attack, which hits again for 50% a second later; W **Lead Shot** marks a spot that is struck after a delay and reveals who it hits; E **Step Back** dashes away from the cursor and readies an instant shot; R **Causality Loop** replays each of her attacks a second later for 60/80/100%. **Quasar** (Mage, Drifter): **Feed** charges her core when her abilities hit Voyagers, and a full core makes the next damaging spell 30% stronger; Q **Pulse** strikes a line after 0.3 s; W **Lensing** places a lens that bends the next Pulse; E **Recoil** blinks backward and bursts where she stood; R **Quasar** channels a 20 m beam for 3 s that follows the mouse (bots steer it too). **Solstice** (Mage, Halcyon): **Season** puts her in Day (damage) or Night (control); Q **Sunbolt** and W **Noon** change with the stance (Night Sunbolt slows, Night Noon roots); E **Twilight** blinks, bursts where she lands and swaps stance; R **Solstice** puts her in both stances for 6 s. Delayed strikes, beams, lenses, the stance and the core charge show online (protocol 53).

**Ansible, Cadence and Orrery** (DEV only) are signal and orbit enchanters. **Ansible** (Enchanter): **Paired** Links the last ally her abilities buffed (both see 2 m farther, and 25% of her heals and shields echo to them); Q **Ping** damages, reveals and heals her Linked ally for part of the damage; W **Split Shield** shields an ally (her Linked one first) and herself; E **Swap** trades places with an ally; R **Quantum Pair** entangles her with an ally for 5 s: both move faster and every hit on either is split between them. **Cadence** (Enchanter): **Harmony** gives an ally hit by two different Cadence abilities within 4 s attack and move speed; Q **Carrier** hops between enemies and allies, damaging and healing; W **Uptempo** hastes allies in a zone; E **Static** silences in a line; R **Open Channel** makes Uptempo and Carrier's heal reach every ally within 10 m. **Orrery** (Enchanter): **Model** puts a planet around each ally she buffs; Q **Set Orbit** shields an ally; W **Align** fires every planet at the nearest enemy; E **Spin** whirls the planets so they hit what they touch; R **Grand Orrery** gives every ally 3 planets. Beams, hops and planets show online (protocol 53). (Test: `godot --headless --path . res://tests/signal_orbit_smoke.tscn`.)

Ally abilities go to the allied Voyager nearest your cursor (within range), or to you if no ally is in range. Stunned Voyagers show **STUNNED** next to their name; silenced ones (can move and attack, but not cast) show **SILENCED**; slowed ones show *slowed*. Yellow circles stun, orange circles only damage or slow. Violet zones stay for a few seconds, damaging and slowing every enemy inside them each half second. Hooks and knockbacks slide the enemy they hit, who can't act until they stop.

**Voyager models.** Every Voyager has its own low-poly body in the Ryan's Relay style, built in code in `entities/models/<name>.gd` from the Voyager dossier: a dark hull with a glowing team-colored edge and the Voyager's signature color on its key features. They animate idle, walking, the auto-attack wind-up (a weapon or eye charges up, so you can see the hit coming) and release, and casting. A Voyager without a model file falls back to the plain capsule.

**Setting: Ryan's Relay.** Two stranded stations, Halcyon and Kestrel, fight over the relay corridor through a dark nebula. Each Voyager has a home (Halcyon, Kestrel, Drifter for corridor freelancers, or Home for Astronaut, who came through the relay from the home side), a title and a line of lore, shown on the Voyager select screen. Home is story only: clone printing lets any Voyager play for either team. The story is told by Astronaut (the narrator, through his field log) and follows five main characters: Cordon, Flashpoint, Beepis, Lumen and Null. The main menu's Voyagers screen shows each Voyager's full backstory under its talents, and Narrator or Main character next to its faction (`backstory` and `story_role` in `data/<voyager>.tres`, written from `docs/lore/src/` with `python3 -I docs/lore/src/build.py . --sync-data`). The full setting (world bible, a backstory for every Voyager, a lore consistency review and a glossary) lives in `docs/lore/`; `python3 -I docs/lore/src/build.py . world-bible.pdf` rebuilds the PDF.

**Bots** play on both teams. They focus the closest, most hurt enemy Voyager they can see, trade when the fight odds around that enemy look good for their side (their allies and towers count, see [Bots as a team](#5v5-mode-map-and-team-systems)), go all in on a kill they expect to land, heal and shield hurt allies, and back off when the odds turn. A bot holding Salvager's Kit leaves last hits to a nearby ally (the pouch pays it for those), unless that ally holds a Kit too, so a shared lane still gets farmed.

**Pings:** tap V (or Alt + left-click) to ping "Look here" under the cursor, on the ground or on the minimap. Hold V (or hold Alt + left-click) and a wheel opens: move toward Need help, On my way, Objective, Danger or Enemy missing and let go. Only your team sees and hears your pings: a beam with the ping's word on the ground, a pulsing mark on the minimap, a line in the feed ("Beepis  Danger: Regolith" when it lands on a unit) and a sound for each kind. You get 4 quick pings, then one more every 1.6 s (data/ping_rules.tres). Bots listen: the two nearest healthy bots answer Need help and Objective with On my way and go fight there, bots near a Danger ping back off unless they are clearly winning, and Enemy missing makes nearby bots play safe for a few seconds. Online the server checks the spam limit too and passes pings to your team only. (Test: `godot --headless --path . res://tests/ping_smoke.tscn`; online add `-- --port=N` with a 2v2 server running.)

**Fog of war:** your team sees what its Voyagers, minions, towers and wards see. Everything else is darkened, and enemies in it disappear and can't be clicked. Skillshots and circles still hit what you can't see. Towers and cores are always visible.

**Sight follows terrain:** jungle blocks, lane walls and rocks block line of sight, so the fog takes the shape of the corridors around you instead of a circle, and an enemy around a corner is hidden until the line to them is clear (a unit half round the corner is seen). Towers and cores still see a full circle. Shots, dashes and blinks pass over walls as before; only sight stops. The same rules run on the server, which only sends each team what it sees.

**Static clouds (brush):** the teal patches of haze at lane entryways, river mouths and corridor pockets (12 on Relay Prime, `MapLayout.clouds`). Anyone standing in one is hidden from enemies outside it, unless they come within touching distance (2.5 m), stand in the same cloud, or have true sight. From inside you see out normally. Attacking or casting from a cloud gives you away for 1 s.

**Wards:** everyone starts with a free Sensor Buoy in the ward slot. Hold 7 to see what a ward would see at the cursor (its sight cut by walls and blocks, at the spot it would land up to 6 m away), and let go to place it; right-click cancels. It reveals the fog around it, following the terrain like any sight, and a ward inside a static cloud sees that cloud. Your ward's ring traces exactly what it sees. Enemies only spot it when one of their units comes within 5 m. Three hits break it (15 gold to whoever breaks it, and the ward's team sees the breaker for 1.5 s); minions, towers and abilities ignore wards. Bots ward the side of the lane ahead that sees the most ground, or a static cloud close by.

**Null Buoy (75 gold, consumable):** press its item key to plant a visible counter-ward at the cursor. It reveals enemy wards and anyone hiding in a static cloud within 8 m (walls and blocks still block it), and enemy wards it can see go blind until it falls. It stands until destroyed (4 hits, 25 gold). One of yours stands at a time; carry up to 2. Bots pick one up after 6 minutes and plant it on enemy wards they spot.

**Last seen:** an enemy Voyager who drops out of sight leaves a fading ring for 3 s where they were, with an arrow pointing the way they were heading, on the ground and on the minimap.

Null rework tests: `godot --headless --path . res://tests/null_rework_smoke.tscn`. For online prediction and Void Cut visuals, run `charge_online_server.tscn` with `--quick-draft`, then `charge_online_client.tscn` with `--voyager=null` on the same port.

Tests: `godot --headless --path . res://tests/vision_perf_smoke.tscn` (line of sight, clouds, and how long a vision update takes) and `res://tests/null_buoy_smoke.tscn` (Null Buoy, ward preview, ward rings, last-seen ghosts). Screenshot the fog with `res://tests/fog_screenshot.tscn` (needs a display; see the file).
- Waves every 30 s (first at 0:05): 3 melee, 3 casters, plus a cannon every third wave.
- Two towers and a core per side. Inner tower and core can't be hit until the structure in front falls.
- Towers and minions switch to you if you hit the enemy Voyager near them.
- Gold only for last hits. XP is shared between enemy Voyagers within range of a dying minion.
- **Passive gold:** Every Voyager earns passive gold while alive or dead, including bots. Base income accrues at 5 gold per 10 seconds. It combines with item income, and each whole coin becomes spendable as soon as it accrues. The server pays it online. The team pool receives no share.
- **Kills and assists:** a Voyager kill pays the killer 300 gold. Enemies of the victim who damaged, stunned or slowed them in the last 10 seconds, or healed or shielded the killer or one of those Voyagers in that time, split 150 (half the kill gold) and earn an assist, also when a tower or minion landed the last hit. The scoreboard and your panel show K/D/A. All of these numbers are in `data/items/shop_rules.tres` (Income group). Test: `godot --headless --path . res://tests/gold_income_smoke.tscn`.
- **Kill streak bounties:** two kills in a row without dying put a 100 gold bounty on a Voyager, +75 for each kill after that, up to 500. Whoever ends the streak collects it on top of the kill gold, and the assisters split half of it on top of their assist gold (also when a tower or minion lands the last hit). Hold Tab to see bounties as gold badges next to Voyager names; the kill feed reads "Beepis shut down Kite (+325 bounty)". Bots go a little out of their way, and take slightly riskier fights, to end a big streak.
- **Comeback XP:** a Voyager 2 or more levels below the enemy they kill or assist on, on a team whose average level is lower, earns 15% of the victim's kill XP per level of difference as a bonus (up to 60%). The killer gets it on top of the kill XP; each assister gets the bonus. Bounty and comeback numbers are in `data/bounty_rules.tres`; the bots' bounty weights are in `data/bot_tuning.tres` (Bounties group). Test: `godot --headless --path . res://tests/bounty_smoke.tscn`.
- Both Voyagers start with 500 gold. You can only shop inside your own fountain or while dead. The bot buys its suggested build whenever it is there or dead, and recalls to shop once it can afford its next item.

## Post-game stats and MVP

When a match ends, single player or online, the post-game screen shows the
result, the map and match length, the MVP and a table of every Voyager
grouped by team. Hold Tab to swap to the classic scoreboard (items and
spells); hover a row for its full breakdown. In single player, R plays again,
F1 goes back to Voyager select and Esc to the main menu. Online, the screen
stays up for `results_time` (30 s, in `data/draft_rules.tres`) before
everyone goes back to the lobby.

**Columns:** level, K/D/A, KDA ((kills + assists) / deaths, deaths counted as
at least 1), CS (minions and jungle monsters), gold earned (during the match,
not what's left), damage to Voyagers with a bar split by type (orange
kinetic, violet energy, white true), damage taken, damage mitigated (what
Kinetic Resist and Energy Resist stopped), healing, shielding, crowd control (seconds
of stun and slow on enemy Voyagers), tower and gate takedowns, objective
takedowns (Relay creature, the salvage drone that drops the reward), wards
(placed plus enemy wards destroyed) and MVP score. The best value in each
column is gold. The hover breakdown adds kinetic, energy and true damage
taken, total damage and damage to structures, healing and shielding on allies,
largest killing spree, largest multi-kill (kills less than 10 s apart), time
dead and first blood.

**How stats count:** damage is what landed, overkill left out, and a hit a
shield soaks up still counts. Healing counts health actually restored by your
abilities, spells, items (potions too) and lifesteal, on anyone; regeneration
and the fountain don't count. Shielding counts how much a shield went up by,
so a small shield over a bigger one adds nothing. A takedown goes to the
Voyager who landed the last hit and to every Voyager whose damage landed on
the tower or objective in the last 10 seconds, so a minion's last hit still
credits the Voyagers who were pushing.

**MVP formula** (weights in `data/mvp_rules.tres`): for each metric, a
player's value is divided by the best value anyone reached that match, so the
leader gets 1.0 and everyone else a share. Each share is multiplied by its
weight and the results are added. Kill participation is already a share
((kills + assists) / the team's kills, capped at 1), so it isn't divided
again. Winners get +10% on top. The MVP is the winning team's highest score;
the highest score on a losing team gets the silver **ACE** badge (named on
the MVP card and in the table). Ties go to the better KDA, then more damage
to Voyagers.

| Metric | Weight | What it measures |
| --- | --- | --- |
| KDA | 25 | (kills + assists) / max(1, deaths) |
| Kill participation | 10 | (kills + assists) / team kills |
| Damage | 15 | damage to enemy Voyagers, all types |
| Frontline | 10 | damage taken from enemies + damage mitigated |
| Support | 10 | healing and shielding on allied Voyagers (not yourself) |
| Objectives | 10 | tower and gate takedowns + 2 x objective takedowns |
| Gold | 8 | gold earned |
| Farm | 5 | minions + jungle monsters |
| Crowd control | 5 | seconds of stun and slow on enemy Voyagers |
| Vision | 2 | wards placed + enemy wards destroyed |

The weights add up to 100, so leading every metric on the losing team scores
100, and on the winning team 110. KDA carries the most weight, but a player
can't win MVP on KDA alone: a 3/0/0 who did nothing else scores well below a
support who kept the team alive, soaked damage and took the objectives. The
MVP card lists the three metrics that gave the MVP the most points.

**Online:** the server tracks every stat (`core/match_stats.gd`, one
`MatchStats` per Voyager), scores the MVP once, and sends the rows with the
match result (protocol 14), so every client shows the same numbers.

Tests: `godot --headless --path . res://tests/post_game_smoke.tscn` (stats,
the formula and the screen, on The Spire and Relay Prime);
`tests/restart_smoke.tscn` with `tests/quick_end_server.tscn` checks the
online screen gets the server's stats. `godot --path . --resolution 1280x720
res://tests/post_game_screenshot.tscn -- /tmp/shots 5 90` screenshots it
after a 90-second bot match (needs a window).

## Utility spells

Every player takes two utility spells, on **D** and **F**, from a pool of ten open to every Voyager. Pick them on Voyager select (single player) or in the online draft, any time until the match starts; teammates see your picks in the draft, and everyone sees them on the scoreboard. If you don't choose, you get your class's pair, which is also what bots take and what the pick screen suggests. Positionless: a class pair is only a default.

| Spell | What it does | Cooldown |
| --- | --- | --- |
| Jump Drive | Instant 5 m teleport toward the cursor | 300 s |
| Sprint Jets | +45% move speed, fading over 3 s (units never block you) | 180 s |
| Field Medkit | Heals you and the most hurt allied Voyager within 8 m for 90 + 15 per level after 1; both get +25% move speed for 2 s | 210 s |
| Barrier Pulse | Shields you and every allied Voyager within 8 m for 70 + 10 per level after 1, for 2.5 s | 210 s |
| Thermite Tag | The enemy Voyager nearest the cursor within 6 m burns for 70 + 14 per level after 1 energy damage over 5 s, is revealed and heals 40% less | 180 s |
| Jammer | The enemy Voyager nearest the cursor within 6 m is slowed 30%, deals 20% less damage and takes 12% more for 2.5 s | 210 s |
| System Purge | Removes stuns, slows and silences on you, then 1 s of immunity to new ones. Works while stunned | 210 s |
| Salvage Claw | 400 + 30 per level after 1 kinetic damage to the monster, Salvage drone or enemy minion nearest the cursor within 5 m (never a Voyager); heals you 10% of max health. Passive while equipped: +3 health and +2 mana regen a second in the jungle (off the lanes, outside the bases) | 70 s |
| Relay Transit | 4 s channel, then you arrive at the allied tower (recaptured ruins too) or allied ward nearest the cursor. Damage cancels it at no cost; the cooldown starts when you land. Usable from 6:00. Channels on a sigil relay pad with a marker at the landing (your team, and enemies who can see the spot) | 300 s |
| Revive | Only while dead: respawn at once in your fountain | 360 s |

**Rules.** Cooldowns are fixed (ability haste doesn't touch them) and start ready, except Relay Transit, which unlocks at 6:00. Spells aren't abilities: they cost no mana and work while silenced, but not while stunned (except System Purge). A spell that finds no target (Thermite Tag, Jammer, Salvage Claw, Relay Transit) does nothing and costs nothing; the HUD says why. The bottom panel shows D and F beside R with their cooldowns (hover for numbers). Once an enemy uses a spell, its cooldown shows on the scoreboard (and under its health bar if the 1v1 practice option is on).

**Bots** use theirs on simple triggers: heal, shield or escape when low with an enemy close, Field Medkit or Barrier Pulse for a hurt teammate, Thermite Tag on a hurt enemy, Jammer on an enemy hitting their team, System Purge out of a stun, Jump Drive or Sprint Jets to finish a kill, Salvage Claw to finish a monster or big minion, Relay Transit from the fountain toward a far lane, and Revive when the respawn wait is over 12 s.

**Tuning:** `data/spells/<id>.tres` (one file per spell; a `SpellData`, which is an `AbilityData` with a few spell fields) and `data/spell_rules.tres` (which spells are in the pool, in what order, and each class's pair). Test: `godot --headless --path . res://tests/utility_spells_smoke.tscn`.

## Items

Items use the Ryan's Relay theme. Each has an icon in `art/items/<id>.png`, drawn in code by `tools/item_icons/` (neon nebula style, colored by class theme: Marksman lime, Fighter mint, Assassin violet, Mage magenta, Enchanter pink, Tank green, Engage yellow, Warden silver; Mag Boots, used by everyone, is cream). Dashed frames are starters, thin frames components, glowing corners completed items. Item ids (file names) kept their old names so builds and saves don't change.

Abilities and utility spells have icons too, in `art/abilities/` (`<champion file>_<q|w|e|r|passive>.png`, `spell_<id>.png`), drawn by `tools/ability_icons/` in the same style. Each Voyager's icons glow in that Voyager's color (spells in their own color); the passive has a dotted octagon frame, Q/W/E a plain rim and R a bright rim with white corners. A badge in the corner shows the damage type: an orange star for Kinetic, a violet bolt for Energy, none for shields, heals and buffs. They show on the HUD ability bar and spell boxes (and their tooltips), the Voyager select hover card, the spell picker and the Voyagers screen. `godot --headless --path . res://tests/ability_icons_smoke.tscn` checks every ability and spell has one and the UI shows it. To redraw: `python3 tools/ability_icons/gen.py . /tmp/svg`, then `node tools/ability_icons/render.js /tmp/svg art/abilities`.

The main menu's background plays looping clips of real bot teamfights (`art/menu/loops/*.ogv`, Theora video) that crossfade from one fight to the next (`ui/menu_key_art.gd`); a caption in the corner names the map and the Voyagers in the fight. The clips are recorded from the game itself: `godot --path . --fixed-fps 30 --resolution 1600x900 res://tests/teamfight_capture.tscn -- out=/tmp/fights map=prime clips=4 cine=1 min=4` plays a bot match fast with drawing off, then films each fight that breaks out with a low camera that drifts around it, keeps it to one side of the menu column and hides the HUD and health bars (needs a window; `map=delta` films The Delta, leave out `cine=1` for the normal match camera). Pick who fights with `blue=lagrange,sable,...` (and `red=`, `green=`; file names in `data/`), and lower `dmg=` (default 1800) to keep fights with no takedown but less damage. The cinematic camera glides after the fight with a small dead zone instead of snapping to it, and hides the labels over objectives and decoys. It saves PNG frames per fight plus an info.txt with the Voyagers and an ffmpeg line; encode with `ffmpeg -framerate 30 -i frame_%05d.png -c:v libtheora -b:v 3500k clip.ogv` and list the file in `MenuKeyArt.CLIPS`. A dark band behind the menu column keeps the text readable: `godot --path . res://tests/menu_art_screenshot.tscn -- /tmp/shots` checks it at 1280x720, 1600x900 and 1920x1080 at the start, middle and end of every clip and saves a screenshot of each.

Six item slots plus one ward slot. You can carry one pair of boots (Mag Boots or any Thrusters); upgrading Mag Boots into Thrusters is fine. Recipes use the components you own, so you pay only the difference. Selling returns 70% of the total cost. Nothing is locked to a class: the suggested builds in `data/items/shop_rules.tres` are just what the bot follows and what the shop's "Suggested next" button points at. Every class has its own suggested build of a starter, boots and four completed items, which fills all six slots.

| Item | Tier | Cost | Built from | Stats | What it's for |
| --- | --- | --- | --- | --- | --- |
| Nanogel Injector | Consumable (stacks to 5 in one slot) | 50 | | Restores 120 health over 10 s (10 s cooldown) | Heal over time |
| Plasma Ampoule | Consumable (stacks to 5 in one slot) | 50 | | Restores 100 mana over 10 s (10 s cooldown) | Mana over time |
| Arc Cutter | Starter | 450 | | +8 KIN, +60 health, +3% lifesteal | Win early auto-attack trades |
| Cadet Datapad | Starter | 450 | | +15 NRG, +60 health, +0.8 mana/s | Early spell poke and mana |
| Deflector Disc | Starter | 450 | | +100 health, +6 Kinetic Resist, +6 Energy Resist, +1.2 health/s | Survive the early lane |
| Salvager's Kit | Starter (quest) | 400 | | +50 health, +0.5 health/s, +4 passive gold per 10 s | Share a lane, still earn |
| Sensor Buoy | Starter (ward slot) | 0 | | 2 charges (start with 1, one back every 90 s), 75 s wards, 2 standing at once | Place wards for vision |
| Vibro Knife | Component | 350 | | +10 KIN | Kinetic |
| Tungsten Slug | Component | 450 | | +10 KIN, +8 kinetic pen | Kinetic and flat pen |
| Servo Gloves | Component | 300 | | +12% attack speed | Attack speed |
| Flux Cell | Component | 400 | | +20 NRG | Energy |
| Phase Lens | Component | 450 | | +15 NRG, +8 energy pen | Energy and energy pen |
| Tempo Chip | Component | 300 | | +10 ability haste | Ability haste |
| Flak Vest | Component | 300 | | +15 Kinetic Resist | Kinetic Resist |
| Faraday Weave | Component | 300 | | +15 Energy Resist | Energy Resist |
| Vital Cell | Component | 400 | | +150 health | Health |
| Mag Boots | Component (boots) | 300 | | +0.4 move speed | Move faster |
| Charge Cell | Component | 350 | | +250 mana | Mana |
| Coolant Loop | Component | 300 | | +1.0 mana/s | Mana regen |
| Siphon Needle | Component | 400 | | +7% lifesteal | Heal from attacks |
| Targeting Lens | Component | 400 | | +12% crit chance | Attack crit chance |
| Overload Coil | Component | 450 | | +10% spell crit chance | Spell crit chance |
| Hull Mesh | Advanced | 800 | Flak Vest, Vital Cell | +175 health, +18 Kinetic Resist | Kinetic Resist and health |
| Ion Mesh | Advanced | 800 | Faraday Weave, Vital Cell | +175 health, +18 Energy Resist | Energy Resist and health |
| Breach Knife | Advanced | 850 | Vibro Knife, Vital Cell | +12 KIN, +175 health | Kinetic and health |
| Tempo Knife | Advanced | 750 | Vibro Knife, Tempo Chip | +12 KIN, +12 ability haste | Kinetic and ability haste |
| Autoloader | Advanced | 750 | Vibro Knife, Servo Gloves | +12 KIN, +15% attack speed | Kinetic and attack speed |
| Focus Matrix | Advanced | 800 | Flux Cell, Tempo Chip | +22 NRG, +12 ability haste | Energy and ability haste |
| Flux Battery | Advanced | 850 | Flux Cell, Charge Cell | +22 NRG, +300 mana | Energy and mana |
| Charged Edge | Advanced | 800 | Vibro Knife, Charge Cell | +15 KIN, +250 mana | Kinetic and mana |
| Reactor Loop | Advanced | 800 | Flux Cell, Coolant Loop | +20 NRG, +1.2 mana/s | Energy and mana regen |
| Pulse Repeater | Completed | 1450 | Autoloader, Servo Gloves | +50% attack speed, +15 KIN | Attack much faster |
| Hull Piercer | Completed | 1450 | Vibro Knife, Tungsten Slug | +35 KIN, 35% kinetic pen | Pierce through enemy Kinetic Resist |
| Quantum Shiv | Completed | 1600 | Tempo Knife, Tungsten Slug | +30 KIN, +18 kinetic pen, +10 ability haste | Cut through light Kinetic Resist |
| Scrambler Blade | Completed | 1300 | Breach Knife | +25 KIN, +150 health; your damage to Voyagers cuts their healing 40% for 3 s | Cut enemy healing |
| Singularity Core | Completed | 1400 | Flux Cell x2 | +75 NRG | Make spells hit harder |
| Chrono Spindle | Completed | 1250 | Focus Matrix | +25 ability haste, +30 NRG, +1.0 mana/s | Cast spells more often |
| Hullplate Armor | Completed | 1500 | Hull Mesh, Flak Vest | +55 Kinetic Resist, +200 health; critical hits deal 30% less damage to you | Shrug off incoming damage |
| Faraday Shroud | Completed | 1500 | Ion Mesh, Faraday Weave | +55 Energy Resist, +200 health | Shrug off energy damage |
| Failsafe Barrier | Completed | 1450 | Hull Mesh, Vital Cell | +300 health, +10 Kinetic Resist, +10 Energy Resist; below 30% health gain a 150 (+15/level) shield for 3 s, 60 s cooldown | Shield when nearly dead |
| Strafe Thrusters | Completed (boots) | 800 | Mag Boots, Servo Gloves | +0.7 move speed, +25% attack speed | Fast feet, fast attacks |
| Armored Thrusters | Completed (boots) | 800 | Mag Boots, Flak Vest | +0.7 move speed, +20 Kinetic Resist, +15% tenacity | Fast feet, hard to hurt |
| Insulated Thrusters | Completed (boots) | 800 | Mag Boots, Faraday Weave | +0.7 move speed, +20 Energy Resist, +15% tenacity | Fast feet, shrug off spells |
| Vector Thrusters | Completed (boots) | 800 | Mag Boots, Tempo Chip | +0.7 move speed, +15 ability haste | Fast feet, faster spells |
| Sabot Thrusters | Completed (boots) | 850 | Mag Boots, Tungsten Slug | +0.7 move speed, +5 KIN, +12 kinetic pen | Fast feet, piercing hits |
| Overcharge Thrusters | Completed (boots) | 850 | Mag Boots, Phase Lens | +0.7 move speed, +10 NRG, +12 energy pen | Fast feet, piercing spells |
| Drift Thrusters | Completed (boots) | 900 | Mag Boots, Vital Cell | +0.6 move speed, +100 health; after 5 s without dealing or taking damage, +0.8 more move speed until you fight | Roam fast out of combat |
| Nanite Reaver | Completed | 1700 | Siphon Needle, Vibro Knife | +25 KIN, +16% lifesteal | Heal big from attacks |
| Fusion Lattice | Completed | 1250 | Flux Battery | +450 mana, +2.0 mana/s, +35 NRG | Never run out of mana |
| Coolant Halo | Completed | 1350 | Reactor Loop, Coolant Loop | +45 NRG, +3.0 mana/s | Spell power, steady mana |
| Arc Driver | Completed | 1450 | Charged Edge, Tempo Chip | +30 KIN, +350 mana, +15 ability haste | Kinetic casters with deep tanks |
| Thermal Cutter | Completed | 1400 | Breach Knife, Coolant Loop | +20 KIN, +200 health, +2.0 mana/s | Brawl without running dry |
| Reservoir Plating | Completed | 1350 | Vital Cell, Charge Cell, Flak Vest | +250 health, +20 Kinetic Resist, +300 mana | Tanky with mana to spare |
| Cycle Edge | Completed | 1350 | Tempo Knife, Tempo Chip | +30 KIN, +20 ability haste, +1.0 mana/s | Hit hard, cast often |
| Riot Gauntlet | Completed | 1500 | Breach Knife, Flak Vest | +20 KIN, +30 Kinetic Resist, +150 health | Hit back and hold ground |
| Polarity Edge | Completed | 1500 | Breach Knife, Faraday Weave | +20 KIN, +30 Energy Resist, +150 health | Hit back against spells |
| Fracture Emitter | Completed | 1500 | Flux Cell, Phase Lens | +55 NRG, 35% energy pen | Spells pierce Energy Resist |
| Pulsar Focus | Completed | 1600 | Focus Matrix, Phase Lens | +50 NRG, +18 energy pen, +10 ability haste | Spells punch through shields |
| Nebula Veil | Completed | 1500 | Flux Cell, Faraday Weave x2 | +45 NRG, +40 Energy Resist | Spell power that resists spells |
| Signal Jammer | Completed | 1350 | Flux Cell, Vital Cell | +35 NRG, +150 health; your damage to Voyagers cuts their healing 40% for 3 s | Cut healing with spells |
| Lifeline Rig | Completed | 1250 | Tempo Chip, Vital Cell | +20 ability haste, +200 health, +1.5 mana/s | Cast often, stay sturdy |
| Overclock Rail | Completed | 1700 | Targeting Lens, Vibro Knife x2 | +40 KIN, +25% crit chance, +35% crit damage | Attacks crit harder |
| Hairtrigger Carbine | Completed | 1550 | Targeting Lens, Servo Gloves x2 | +30% attack speed, +25% crit chance | Attack faster, crit often |
| Nova Lattice | Completed | 1750 | Overload Coil, Flux Cell x2 | +60 NRG, +20% spell crit chance, +30% spell crit damage | Spells crit harder |
| Zenith Orb | Completed | 1550 | Overload Coil, Focus Matrix | +40 NRG, +15 ability haste, +20% spell crit chance | Spells crit, cast faster |
| Relay Beacon | Quest reward (ward slot) | not sold | Salvager's Kit | +75 health, +1.0 health/s; 3 charges (one back every 60 s), 90 s wards that see farther, 3 standing at once; earns 4 passive gold per 10 s and 2 gold per nearby enemy minion you do not last-hit | More wards, longer vision |
| Amplifier Array | Completed (active) | 1500 | Focus Matrix, Servo Gloves | +30 NRG, +15 ability haste, +1.0 mana/s, +8% heal and shield power; active: you or an ally within 8 m gets +25% attack speed for 5 s and 20 + 25% of your Energy bonus damage on each attack and ability hit (75 s) | Power up an ally's attacks |
| Ion Lance | Completed (active) | 1550 | Flux Battery, Flux Cell | +60 NRG, +250 mana; active: a 12 m bolt, 100 + 50% NRG damage and a 35% slow for 1.5 s (60 s) | Spell power with a ranged bolt |
| Burst Capacitor | Completed (active) | 1550 | Autoloader, Siphon Needle | +20 KIN, +25% attack speed, +5% lifesteal; active: +40% attack speed and +10% move speed for 4 s (75 s) | Attack speed on demand |
| Survey Drone | Completed (active) | 950 | Vital Cell, Tempo Chip | +150 health, +10 ability haste; active: a probe up to 25 m away reveals an 8 m circle for 4 s after 0.5 s, enemy wards included, and blinds those wards (60 s) | Scout ahead, find wards |
| Interceptor Harness | Completed (active) | 1400 | Hull Mesh, Tempo Chip | +200 health, +15 Kinetic Resist, +15 Energy Resist, +10 ability haste, +8% heal and shield power; active: dash to an ally within 8 m, then take 40% of their damage for 3 s (75 s) | Dash in and take the hits |
| Grapnel Launcher | Completed (active) | 1500 | Breach Knife, Tempo Chip | +25 KIN, +150 health, +10 ability haste; active: an 8 m grapple that flies past minions, pulls you to the enemy Voyager it hits and slows them 25% for 1 s; a miss refunds half (80 s) | Grapple onto a target |
| Hardlight Cocoon | Completed (active) | 1550 | Flux Cell, Flak Vest, Faraday Weave | +45 NRG, +20 Kinetic Resist, +20 Energy Resist; active: stasis on yourself for 2 s (100 s) | Freeze yourself to survive |
| Stasis Projector | Completed (active) | 1650 | Focus Matrix, Vital Cell | +30 NRG, +15 ability haste, +150 health, +8% heal and shield power; active: stasis on an ally within 7 m for 1.5 s (120 s) | Freeze an ally out of danger |

**Critical hits:** two separate systems, both from items. *Attack crit* is for basic attacks: crit chance, and a crit deals 150% plus your crit damage. *Spell crit* is for ability damage, item actives included: spell crit chance, and a crit deals 130% plus your spell crit damage. Every Voyager starts at 0% for both (a Voyager's data file has optional starting crit fields, all 0 on the current roster). Attack crit chance caps at 100% and spell crit chance at 50%. The whole attack crits, empowered bonus included; a ranged attack rolls when it fires and the shot keeps its roll. Spells roll per target; a damage zone rolls once when cast and crits for its whole duration or not at all. Crits apply before Kinetic Resist and Energy Resist. Hullplate Armor makes crits deal 30% less damage to its holder (the crit multiplier is scaled by 0.7 and never drops below a normal hit). Heals, shields, utility spells and bonus damage from talents, relics, bonds and Amplifier Array never crit, and spells don't crit structures. A crit pops a floating number with "!" (gold for attacks, cyan for spells, bigger when it's yours), a spark ring and its own sound; only crits get numbers so fights stay readable. The stat panel shows Crit (chance) in the grid and SCrit, Crit xN and SCrit xN below once you have them. Post-game rows count crits landed. Rolls happen only in the simulation (the server online) with one match-seeded generator; clients draw the server's crit events. Bots buy the crit items in the Marksman, Fighter, Assassin and Mage builds and count crits at their average when judging trades and kills. Numbers: `data/crit_rules.tres`. Tests: `godot --headless --path . res://tests/crit_smoke.tscn`, and `res://tests/crit_delta_smoke.tscn` for crits between all three teams in The Delta.

**Patch notes:** the main menu shows one combined list per day in each section, newest day first. Write each note so it reads on its own without its entry title. Back or Esc closes it. The notes are data in `data/patch_notes.json` (one entry per player-facing PR merged to main); after merges, rebuild it with `python3 tools/patch_notes_from_git.py` (it keeps any hand-written `notes`, skips test, tool and README PRs, and writes Voyager, never champion). A DEV client also ships `data/patch_notes_beta.json` (one entry per DEV build), shown first under a DEV heading. Test: `godot --headless --path . res://tests/patch_notes_smoke.tscn`.

**Items and builds:** a main menu screen with an item browser and a build creator. The browser lists every item with a search box and tier and stat filters; left-click an item for its stats, active, recipe and what it builds into. The build creator picks a Voyager, starts empty or from one of its recommended paths or your saved builds, and lets you add any number of different items (right-click an item or press **Add to build**), assign each to Starting Buy, Core, Flex or Consumable, reorder within each group, and pick an optional relic. The shop rules for starters, unique groups and active items still apply. Saved builds live in `user://item_builds.cfg` on your computer (`items/saved_builds.gd`); in a match the shop lists them before the recommended paths, numbered in gold, and **Suggested next** follows the one shown. They are suggestions only. Test: `godot --headless --path . res://tests/items_screen_smoke.tscn` (add `-- /tmp/shots` without `--headless` to check it fits 1280x720 and 1600x900 and save screenshots).

**Consumables:** Nanogel Injector (health) and Plasma Ampoule (mana) cost 50 gold each. Each takes one item slot as a stack of up to 5; buying more adds to the stack. Press the slot's number key to drink one: it restores its health or mana over 10 s and starts a 10 s cooldown. Heals from them are cut by wounds; dying ends them. They work while silenced, not while stunned, and won't drink at full health or mana. Selling a stack sells one at a time (35 gold), and undo at the fountain gives back one you just bought. Custom builds can list consumables, and Suggested next follows the saved groups. Bots buy them with their starter (`starting_consumables` per class in `shop_rules.tres`: Mages and Enchanters a Plasma Ampoule, everyone else Nanogel Injectors), restock until they own two completed items (`bot_restock_until_completed`), sell them when they need the slot, and drink them when hurt or low on mana. A new consumable is a `.tres` with tier `consumable` and effect `restore` (params `hp`, `mana`, `duration`, `cooldown`), no code. Test: `godot --headless --path . res://tests/consumables_smoke.tscn`.

**Item actives:** press the item's slot key (1-6 by default) to fire its active at the cursor. The item bar shows the bound key and the cooldown. There's no practical limit on how many you hold (`max_active_items` in `shop_rules.tres` is 6, one per slot). Active cooldowns are fixed (ability haste doesn't shorten them), start ready when you buy the item, and keep running if you sell and rebuy it. Actives work while silenced, not while stunned. Bots use them too. An active is an `AbilityData` on the item (`active`), so a new one needs no code if its kind already exists. **Stasis** (Stasis Projector on an ally, Hardlight Cocoon on yourself; you can carry only one of the two) freezes a Voyager in a gold shell: it can't be targeted, damaged or crowd-controlled, and can't move, attack or cast. **Heal and shield power** makes the heals and shields you give other Voyagers stronger (not those on yourself). **Relay Beacon** earns 4 passive gold per 10 seconds and 2 gold when an enemy minion dies near you without your last hit. Tests: `godot --headless --path . res://tests/active_items_smoke.tscn` and `res://tests/active_items_2_smoke.tscn`.

**Salvager's Kit quest:** earn 12 gold when you damage an enemy Voyager (at most once every 8 s), and 4 gold when an enemy minion dies within 12 m of you without your last hit. After 500 quest gold the pouch pays a 150 gold reward, leaves its slot and becomes Relay Beacon in your ward slot, which earns 4 passive gold per 10 s and 2 gold per nearby enemy minion you do not last-hit until you sell it. Before the upgrade, the Kit grants the same passive income while alive or dead. Passive income adds no quest progress. Your gold readout shows your total passive income ("+9 / 10 s" while holding it), the item tooltip shows the passive and the reward, and the kill feed announces the reward. Tune it in `data/items/pathfinders_pouch.tres`: `passive_gold`, `passive_gold_interval` and `completion_gold` (Relay Beacon's own `passive_gold` is in `data/items/scouts_lantern.tres`). Test: `godot --headless --path . res://tests/quest_gold_smoke.tscn`.

Stat notes: Energy adds to abilities, heals and shields through each ability's `ap_ratio` (Beepis's abilities don't use it). Healing reduction from Scrambler Blade also cuts Lumen's heals. Ability haste 25 means cooldowns are divided by 1.25. Kinetic Resist reduces kinetic damage and Energy Resist reduces energy damage (see Damage types below).

**Item tiers:** components (300 to 450) combine into **Advanced** items (750 to 850: two components plus a 100 gold fee), and most completed items build from an Advanced item plus a component, so every purchase moves you along. Combine fees are kept low (100 to 200 on boots, 250 to 650 on completed items). The shop lists Advanced items as their own section; the bot buys them on the way to its next completed item. Nanite Reaver kept its old price.

**Tenacity:** Armored Thrusters and Insulated Thrusters give 15% tenacity: stuns, slows and silences on you last 15% shorter (a slow keeps its strength). Knockbacks and pulls are not shortened, and tenacity is capped at 40% (`Champion.MAX_TENACITY`). No other item has it for now. Test: `godot --headless --path . res://tests/tenacity_smoke.tscn`.

**Damage types:** every hit is kinetic, energy or true. Kinetic damage (Voyager auto-attacks, melee and cannon minions, jungle monsters, Kinetic-scaling abilities, Salvage Claw) is reduced by **Kinetic Resist**; energy damage (Energy-scaling abilities, towers, caster minions, the Relay Beast's slam, bond combos, Thermite Tag) by **Energy Resist**; true damage by neither (for example, Strafe's Tally). Both work the same way: with R resist you take 100 / (100 + R) of the damage, after the attacker's penetration. **Pen** comes in two kinds for each resist: percent pen ignores a share of it (Hull Piercer 30% kinetic pen, Fracture Emitter 25% energy pen; best against targets that stack resist) and flat pen then ignores a number of points (Tungsten Slug, Quantum Shiv and Sabot Thrusters for Kinetic Resist; Phase Lens, Pulsar Focus and Overcharge Thrusters for Energy Resist; best against squishy targets). Pen never takes a resist below 0, kinetic pen only helps kinetic damage and energy pen only energy damage. Test: `godot --headless --path . res://tests/penetration_smoke.tscn`. Each ability names its type (`damage_type` in its `AbilityData`; "auto" picks energy when `ap_ratio` is above `ad_ratio`), and tooltips, the Voyagers screen and the hover card say which it is. Voyagers start with Energy Resist by class (Tank 32 +2.0 per level, Engage 32 +1.75, Fighter 32 +1.5, Warden 30 +1.75, Assassin 30 +1.25, Mage and Enchanter 30 +1.0, Marksman 28 +1.0). Towers, cores, gates, cannon minions, camps, drones and the Relay Beast have Energy Resist too. Bots swap Kinetic Resist items for their Energy Resist twins (Hullplate Armor to Faraday Shroud, Armored to Insulated Thrusters, Riot Gauntlet to Polarity Edge) when the enemy team deals mostly energy damage, and back when it deals mostly kinetic (`energy_swaps` / `kinetic_swaps` in `shop_rules.tres`). Test: `godot --headless --path . res://tests/damage_types_smoke.tscn`.

## Audio

Every sound is synthesized from scratch by scripts in `tools/sfx_gen/` (numpy only, no samples), in a neon space style: clean sine and FM tones, filtered-noise plasma, a little digital crunch and a dark echo.

- **Effects** (`audio/sfx/`, made by `gen.py`): one cast sound per ability kind, an ultimate layer, hits, deaths, towers, minions, gold, level-up, items, recall, wards, Salvage drones, ruins, the Relay gate (waiting for that objective), kill alerts, win and lose, and UI clicks.
- **Voyagers** (`audio/sfx/champions/<id>_<slot>.wav`, made by `champions.py`): every Voyager has its own Q, W, E and R casts, auto-attack and death. Each has a profile (pitch, timbre, noise color, grit) and a signature motif: Ballast's cargo chains, Rime's ice, Kite's drone rotors, Lumen's medical beeps, Salvor's tug engine and so on. Ability kinds are read from `data/<id>.tres`, so after a kit change run `python3 tools/sfx_gen/champions.py .` again. The per-kind sounds are the fallback.
- **Display** (`core/display.gd`, autoload `Display`): windowed or borderless fullscreen, switched with F11, Alt+Enter or the Settings panel and saved in `user://display_settings.cfg`.
- **Audio manager** (`core/audio.gd`, autoload `Audio`): buses Master, SFX, UI, Music and Voice; volumes saved in `user://audio_settings.cfg` and edited with F10 or the main menu's Settings button. World sounds play in 3D from where they happen, heard from the ground under the middle of the screen. Enemy sounds hidden in the fog of war are silent. Each sound's volume, pitch spread and how many copies can overlap is in `Audio.MIX`.
- **Events:** the simulation reports what happened through `Game.fx` (`Game.emit_fx("cast", champ, ...)`) and never waits on sound; the audio manager listens. A dedicated server runs without sound.
- **Music:** original 8-bit tracks made by `tools/music_gen/tracks.py`: Relay Drift on the main menu, Clone Bay on Voyager select, Corridor Run in a match, and short victory and defeat stingers. They loop seamlessly and cross-fade (see `audio/music/README.md`).
- **Voice** is a hook: drop files in `audio/voice/` (see its README) and they play.

To retune a sound, edit its recipe and run `python3 tools/sfx_gen/gen.py . <name>` (or `champions.py . <id>`). Test: `godot --headless --path . res://tests/audio_smoke.tscn`.

## Visual effects

Every Voyager ability (passive, Q, W, E and R), item active and utility spell has its own effect, built from Godot particles (`CPUParticles3D`) and four small shaders in `visuals/shaders/`: ground patterns, shockwave rings, fresnel shells and beams.

- **Recipes** (`visuals/fx_catalog.gd`): one line per ability, item active and spell: two colors, a particle motif (Flashpoint's embers, Rime's snowflakes, Bloom's petals, Ion's arcs, Chorus's sound rings...), a ground pattern (rings, hex lattice, cracks, spokes, vortex, reticle...), a cast flash (ring, pillar, nova, spiral, sigil, implode, wings, crown, burst) and, for shots, a projectile head (orb, lance, knife, claw, swarm, disc...). A Voyager keeps one motif across its kit so it reads as one character; the rest tells its abilities apart. No two recipes are the same. Something without a recipe (a new Voyager) gets a stable made-up one until it has its own.
- **What you see:** a flash at the caster on every cast; shots with their own head, a trail and a halo in the caster's team color (hooks and grapples draw their line back to the caster); circles that fill with their pattern before they land and burst when they do (the rim stays yellow for stuns and orange for damage, whoever cast it); lasting zones rimmed in the caster's team color; a burst on every enemy an ability hits; dash trails; blink arrivals; beams from the caster to allies it heals, shields or speeds up, and to the enemy a targeted spell marks; and a small burst when a passive fires (stat passives such as Keel's shimmer all the time).
- **Statuses** (`visuals/status_fx.gd`): every status shows for as long as it lasts, each with its own look: stun (stars over the head), slow (teal drips and a dragging ring), silence (struck-out circle), stasis (gold hexes around the shell), shield (hex-lined shell), burn (flames and smoke), wounds (red crosses sinking), jammed, which deals less and takes more damage (magenta glitch pixels and static), haste (chevrons at the feet), revealed (an eye over the head), empowered attack (sparks circling the hands), amplified (pink rings rising), guarded (blue hexes), crowd-control immunity after System Purge (white ring and rising glints), healing over time (green crosses) and blinded wards (dark smoke).
- **Recall** (`visuals/recall_fx.gd`): while a Voyager recalls, a relay pad glows under it and fills from the center, a segmented progress ring in its team color lights up clockwise, its own particles (its passive's colors and motif, so Flashpoint recalls in embers and Bloom in petals) rise in rings, and a relay beam comes down from above, brightening and pulsing as it charges. Canceling it makes the pad fizzle out. Finishing leaves a column of light and a flash where the Voyager stood (sound: `recall_depart`) and a beam slamming down at the fountain with a flash of the pad pattern (`recall_done`). Enemies see it only when they can see the Voyager (or that spot).
- **Teleports** (`visuals/recall_fx.gd`, `visuals/teleport_marker.gd`): the base teleport and Relay Transit use the same channel, departure and arrival in the Voyager's style, on a chevron pad (base) or a sigil pad (Relay Transit), plus a marker charging where they will land, with a lock-on sound (`teleport_lock`). A base teleport's marker shows to both teams (counterplay); a Relay Transit's to your team and to enemies who can see the spot.
- **Online:** clients draw exactly what an offline game draws. The server sends each shot, circle and zone with its recipe, sends casts, hits, buffs, passives, teleport starts and cancels, and recall and teleport departures and arrivals as effect events (`FxDirector.encode` / `decode`), and packs the statuses into its unit flags (`StatusFx.extra_flags`). A dedicated server builds no effects at all.
- **Code:** `visuals/fx_director.gd` turns `Game.fx` events into effects and gives every unit its statuses; `visuals/ability_fx.gd` builds them. Skillshots, circles and zones (`abilities/`) call it to draw themselves.

Tests: `godot --headless --path . res://tests/ability_fx_smoke.tscn` checks every ability, passive, item active and spell has its own recipe and draws it, every status shows and hides, and the online round trip. `godot --headless --path . res://tests/recall_fx_smoke.tscn` checks the recall animation: per-champion styles, the pad, ring and beam charging, cancel, departure and arrival with their sounds, fog of war, bots, and the online events and countdown. `godot --headless --path . res://tests/teleport_fx_smoke.tscn` does the same for the base teleport and Relay Transit on the 5v5 map, including the landing markers and who sees them. `client_smoke` (with `--fx`) also recalls online and checks the animation and the arrival flash, and against a 5v5 server checks bots' base teleports are drawn. `godot --path . res://tests/ability_fx_capture.tscn -- out=/tmp/fx names=flashpoint,rime` saves contact sheets of every Voyager's effects (leave out `names=` for all of them, plus `items.png`, `spells.png` and `statuses.png`). It needs a window.

## Feedback and bug reports

The main menu's **Feedback / Report bug** button opens a form: Bug or Feedback, a message (up to 1,500 characters), an optional name, and an "Attach system info and recent log" box (on by default: game version, OS, CPU, graphics card, screen and window size, and the last 50 lines of the game's log, with the player's home folder replaced by `~`). "See what's attached" shows exactly what will be sent. Send posts it to a Discord channel through a webhook, as an embed with the log attached as `log.txt`. Mentions are switched off, so `@everyone` in a report can't ping anyone. One report every 30 seconds; a failed send keeps the text.

**Set up (once):**

1. In Discord, open the channel for reports: **Edit Channel > Integrations > Webhooks > New Webhook > Copy Webhook URL**.
2. Copy `feedback.example.cfg` to `feedback.cfg` in the project folder and paste the URL into `webhook_url`. `feedback.cfg` is in `.gitignore`, so the URL never goes to GitHub.
3. Export as usual. Both export presets bundle `feedback.cfg`, so players' copies can send reports.

Without a `feedback.cfg` the form still opens but says reports aren't set up and Send stays off. A `user://feedback.cfg` overrides the project one, and the `RELAY_FEEDBACK_WEBHOOK` environment variable overrides both. Anyone who digs the URL out of the game files could post to that channel; if that happens, delete the webhook in Discord, make a new one and re-export. Test: `godot --headless --path . res://tests/feedback_smoke.tscn` (uses a fake webhook on 127.0.0.1).

## Playtest notes (F3)

During a match (or on the post-game screen), **F3** takes a screenshot and opens a small box in the lower middle of the screen. Type one line (up to 500 characters) and press **Enter** to send it; **Esc**, or F3 again on an empty box, cancels. The match keeps running and the mouse still plays; only the keyboard goes to the box, so typing never casts, buys or restarts anything. One note every 15 seconds. F3 can be remapped in Key bindings ("Playtest note").

- **Online**, the note goes to the server, which adds the player's name, Voyager, team, map, match clock, its own build and the client's build, saves it, prints one line to its log and answers "Playtest note sent. Thanks!" in the kill feed. On the live VPS notes land in `/opt/moba/main/playtest_reports` (see [deploy/server/README.md](deploy/server/README.md#reading-playtest-notes)).
- **Offline**, the game saves the note itself and the feed says where: a `playtest_reports` folder next to the game's exe, or the user data folder (`%APPDATA%\Godot\app_userdata\Ryan's Relay\playtest_reports` on Windows) if that isn't writable or the game runs from the editor.

Each note is `<date>_<time>_<player>.txt` (details, then the note) plus `<same name>.jpg` (the screenshot, at most 1024 px wide). `notes.jsonl` has every note one per line, and `index.html` lists them all, newest first, with their screenshots: copy the folder and open `index.html`. Code: `ui/playtest_note.gd` (the box), `core/playtest_reports.gd` (saving), `DedicatedServer.rpc_playtest_note` (protocol 30). Tests: `godot --headless --path . res://tests/playtest_note_smoke.tscn` offline, and `tests/server_smoke.tscn` against a local server checks the server saves one.

## Tuning

Everything balance-related lives in data, not code:

- `data/match_setup.tres`: `team_size` (1 to 5; 1 is the old 1v1, 3 is 3v3) and a roster per team. The first blue Voyager is you unless you pick another on the select screen; everyone else is a bot. The select screen's team sizes go up to the shorter roster's length, and any `ChampionData` `.tres` in `data/` appears there automatically.
- `data/<champion>.tres`: Voyager stats, sight radius, abilities (damage, cooldowns, stun and slow durations, and the `*_per_rank` values each rank adds), the ultimate (the ability with key R), the passive (`passive`: a trigger, an effect and its numbers; see `abilities/passive_data.gd`), the bot's `skill_priority` and the Voyager's `talents` (four TalentTier resources, two TalentOption each: a name, a description, `ability_mods` such as `{"Q": {"slow_pct": 0.3, "slow_duration": 1.5}}` or `{"E": {"charges": 1}}`, and a `bot_weight`; see `data/talent_option.gd`, and the "Talent effects" fields in `abilities/ability_data.gd` for charges, drain, burn, healing cut, cooldown refunds, buffs, self shields and cleanses). Open in Godot's inspector or any text editor. Each file is named after its Voyager (`beepis.tres` is Beepis).
- `data/mvp_rules.tres`: MVP score weights and the winners' bonus (see [Post-game stats and MVP](#post-game-stats-and-mvp)).
- `data/leveling.tres`: level cap, XP per level, the levels at which ranks unlock, kill XP and the default stat talents (used only by a Voyager with no talents of its own).
- `data/stat_points.tres`: what a leftover skill point buys (each option's flat `stats` and percent `stats_pct` per point) and an optional cap per option.
- `data/spells/*.tres` and `data/spell_rules.tres`: utility spells and each class's default pair (see [Utility spells](#utility-spells)).
- `data/items/*.tres`: one file per item (cost, recipe, stats, effect numbers, ward charges and durations). Drop a new `.tres` there to add an item.
- `data/items/shop_rules.tres`: starting gold, sell-back share, suggested builds per class.
- `data/items/champion_builds.tres`: recommended build paths per Voyager, shown in the shop (bots use the class builds above).
- `entities/minion.gd` (`configure`): minion stats.
- `entities/tower.gd` (`configure`): tower stats.
- `core/main.gd`: wave timing. `core/bot_ai.gd`: `miss_last_hit_chance` makes the bot easier or harder.

To swap who you play, put a different Voyager first in `blue_team` in `data/match_setup.tres`. To make the fog lighter or darker, change `fog_alpha` in `core/fog_overlay.gd`.

## UI style

**Buttons use Title Case.** Every word on every button label starts with a capital letter, short words included: Quit To Desktop, Open The Replays Folder, Add To Build. That covers buttons, checkboxes and dropdown entries, whether set in code, scenes or data (talent and stat choices, build names). Body text, tooltips and status lines stay in sentence case, except on the main menu, where everything is Title Case: captions, tooltips, text box hints, status and error lines, key art captions and the version line. Test: `godot --headless --path . res://tests/button_title_case_smoke.tscn` scans the UI code for button labels and opens the menus, Voyager select, the HUD, shop and Esc menu to read every button on screen.

## Project layout

| Folder | Holds |
| --- | --- |
| `core/` | Game rules and registry (`game.gd`), match setup, bot AI, camera, player input, vision (`vision.gd`) and fog drawing (`fog_overlay.gd`) |
| `entities/` | Unit base class, Voyager, minion, tower, core, projectile, ward |
| `abilities/` | Ability data, the runner that executes abilities, skillshot and area effects, utility spells (`spells.gd`, `spell_runner.gd`) |
| `data/` | Voyager and match setup resource files; `data/items/` holds item and shop resource files |
| `items/` | Item data class, inventory, shop rules |
| `map/` | Lane, towers and fountains |
| `ui/` | Main menu, Voyager browser, feedback form (`feedback_form.gd`, `feedback_report.gd`), HUD pieces (Voyager panel, minimap, scoreboard, post-game screen, top bar, kill feed), item bar, shop window, leave prompt |
| `visuals/` | Effects: ability, item and spell effects (`ability_fx.gd`, recipes in `fx_catalog.gd`), status effects (`status_fx.gd`), the director that plays them (`fx_director.gd`), shaders, NPC models and particles |
| `audio/` | Sound effects (`sfx/`, `sfx/champions/`), music and voice hooks; the audio manager is `core/audio.gd` and the generators are in `tools/sfx_gen/` |
| `net/` | Dedicated server and protocol (`dedicated_server.gd`, `server_main.gd`), online client scene (`client_world.gd`), the player's networked Voyager (`net_champion.gd`) |

## Phase 2: what to try and tell me

- Does 2v2 feel like a shared lane, or like two 1v1s? Try `team_size = 3` too.
- Do Regolith's Seismic Charge stun and Cordon's Stand Firm read clearly before they hit?
- Is Lumen's healing and shielding noticeable on you? Too strong?
- Leveling: does reaching level 6 (your ultimate) take about the right time? Is putting points in with Ctrl + key comfortable? Are ultimates strong enough to feel like a turning point, but not so strong one decides the match?
- Does the fog make the lane feel tense? Is it too dark or too light?
- Do wards help? Is 5 m too close or too far for enemies to spot them?
- Any errors in Godot's Output panel.

## Phase 1 gate: what to tell me after playing

- Does the auto-attack wind-up feel right? Too slow or too snappy?
- Is last-hitting readable without the helper?
- Do trades feel fair? Do tower and minion aggro punish you the way you expect?
- Is the bot too easy or too hard?
- Is movement speed, attack range or the camera angle off?

Specific numbers help most ("wind-up feels about half as long as it should").
