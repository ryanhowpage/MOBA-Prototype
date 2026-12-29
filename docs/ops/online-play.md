# Online Play

_Hosting, joining, the dedicated server, lobbies and online-only rules._

## Online play

The client and the server must have the same network protocol, so use the same channel (main or DEV) for both. The number is `PROTOCOL_VERSION` in `net/dedicated_server.gd`.

Matches can also run on a dedicated server that friends join. The server runs
the whole simulation; each game only draws what the server says its team can
see, and sends orders. Empty seats are bots, and a bot takes over from anyone
who leaves. Each match starts with a lobby and a Voyager draft; after a match
everyone goes back to the lobby (same seats) for the next draft.

The online loading card shows the spells and relics chosen in the current draft. When spectating, the overall progress bar also waits for the spectator client to finish building the map. During play, a Homing Beacon crate following a Voyager obeys the viewer’s fog of war.

- **Join:** Play > Online, type the server's address and port, press Join.
  The live server is **64.177.8.184**, port **7777**; it runs main only.
  The DEV server is a separate cloud box (port **7778**) that updates
  after every merge that changes the game. It takes the DEV client only, signed in with Discord through the
  launcher by someone with the DEV Tester role. For another server, use its LAN IP or Tailscale address. You get a seat on the team with fewer players; click any
  bot seat to move there.
- **Lobby:** press Ready (Enter). When everyone is ready, or the lobby leader
  (whoever joined first) presses Start now, the draft starts 5 seconds later.
- **A captain draft in the lobby:** the two captains of a live draft can load
  their game from the Draft Tool ([guide](../guides/draft-tool.md#settle-a-drafted-game)).
  The lobby has to be empty and the server needs accounts (`--accounts`).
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
  hovering, or a random one. After the last pick everyone has 30 s to settle
  spells, Reactor page and Jammer spot. On The Spire you get 20 s with your own
  three Voyagers, then 45 s to confirm one from the team pool. Timers and ban counts are in
  `data/draft_rules.tres`.
- **Your name:** the top of the Online screen holds your in-game name
  (3 to 16 letters, digits, spaces, `-`, `_` or `.`), checked as you type and
  saved to `user://profile.cfg`. It shows in the lobby and draft and floats over
  your Voyager instead of the Voyager's name (offline too); bots show their
  Voyager's name marked "(Bot)". The server cleans names up and numbers
  duplicates ("Ryan 2"). Test: `godot --headless --path . res://tests/player_names_smoke.tscn`.
- **Tournaments and scrims:** a server started with competition
  options runs organized matches. `--tournament` turns on the tournament
  draft (one ban at a time, seen by everyone, in two phases around the
  picks: in 5v5 bans A B A B A B, picks A, B B, A A, B, bans B A B A, picks
  B, A A, B; ban counts in `data/draft_rules.tres`) and team pauses.
  `--series=3` (or 5) plays a best-of series and counts wins in the lobby;
  `--team-names=Comets,Void Eaters` names the teams (shown everywhere instead
  of Blue / Red / Green); `--password=X` keeps strangers out (type it in the
  Online screen's Password field); `--admin-password=Y` makes whoever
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
- **Spectate:** Play > Online, type the address and port, press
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
- **The Relay Spectator:** the casters' app starts the game with
  `-- --spectator` (`core/spectator_app.gd`). The main window stays clean for
  OBS, and a second one, the **Control Window** (`ui/control_window.gd`, **C**
  opens it again), has what the viewers see with a team's players on each side,
  the place where a fight is forming, a map to jump on, and tabs for the stats
  graphics, instant replay, full-screen scenes and four saved cameras (**F1** to
  **F4**, `core/shot_finder.gd`). A sign on top says Live, or Replay and how many
  seconds the viewers are behind. Messages for the caster show there, never on the stream. Every
  spectator also sees the followed Voyager's cooldowns and when each objective
  comes back (`net/watch_feed.gd`). Tests: `broadcast_windows_smoke`,
  `instant_replay_smoke`.
- **Instant replay:** the app keeps everything a live match sends it on a tape
  (`net/live_tape.gd`), so the Control Window's Instant Replay tab can put any earlier
  moment on the air in the real 3D match (`net/instant_replay.gd`): Last 10
  Seconds, Last Kill, or a click on the timeline, then Play On Broadcast. Live
  messages wait on the tape meanwhile, and the match catches up when the moment
  ends or on Back To Live. The match result ends a replay at once.
  From the keyboard, **Z** (last 10 seconds) and **X** (last kill) pick, and a
  second press within 4 s plays; **Q** goes back to live. A Stream Deck's keys
  play at once.
- **Bond marks:** the star and the crossed swords next to a name are a squad and
  two rivals. `ui/match_bonds.gd` names them in the Control Window, the followed
  player's panel and the scoreboard's tooltips. The Bonds graphic explains them
  to viewers, by itself in the first minute of a match that has any.
- **Stats graphics and standings:** the caster brings up one graphic at a time
  (`ui/broadcast_graphics.gd`) from the Control Window's Graphics tab, the
  keyboard or a Stream Deck: Team Stats (**T**), Player Card (**P**), Head To
  Head (**H**), Damage (**Y**), Gold Story (**I**), Gold
  Sources (**M**: where each team's gold came from) and, in Stage 1 matches, As
  It Stands (**N**). It takes the scoreboard's place, leaves after 12 s or when
  a fight starts (both can be switched off), and shows the player picked in the
  Control Window; a right-click on a second player picks who they are compared
  with. When a team buys back a tower or uses Ordnance, a button lights up for
  30 s: Tower Bought Back and Team Ordnance explain it over the match. The server counts the damage, objectives and gold since the start
  (`core/match_story.gd`) and sends them with the watch state, so a caster who
  joins late has them too. The full-screen Standings and Player Of The Match
  come up between games. Standings need the tournament's address, typed once on
  the app's Delta Cup page: `core/event_feed.gd` then reads
  `/v1/event` from the event service every 10 s. Tests: `stats_graphics_smoke`,
  `broadcast_windows_smoke` (`--shots=FOLDER` saves pictures); the pages in
  `tests/fixtures/event_pages` come from the real event service (`make.py`).
- **Home screen:** `ui/spectator_home.gd` has tabs for the live matches, the
  Delta Cup and the replays. The right side says whether OBS, the webcams, the
  tournament page and a Stream Deck are ready; Change Setup opens the OBS link,
  its scenes, the casters' names and webcams. Test: `spectator_home_smoke`.
- **Delta Cup page:** the Delta Cup tab on the home screen opens every match
  of the Cup by round (`ui/cup_page.gd`), with planned starts, scores and Watch
  Live. The caster types the Cup page's address and the caster code once.
  `core/event_feed.gd` then reads `/v1/caster/event`, which adds each match's
  address and player password; the public page never has them. The code is
  `CASTER_KEY` on the event box (`deploy/events/README-bracket.md`). Test:
  `cup_page_smoke`.
- **How It Works:** full-screen graphics explain the game to viewers in
  drafts and breaks (`ui/how_it_works.gd`, `ui/how_it_works_board.gd`): buying
  back a tower (**F5**), Team Ordnance (**F6**), the team gold pool (**F7**),
  The Delta (**F8**) and the pick and ban order (**F** shows the one for the
  match that is on, The Delta or 5v5; it is asked from `net/draft.gd`, so it
  can't fall behind the real draft). The How It Works list on the home screen and in the
  Control Window has them too; the same key or Esc puts one away. Prices and
  times come from the rules files under `data/`, so a balance change shows by
  itself, and the pictures are the game's own models (`ui/model_picture.gd`).
- **Voyager Stats:** **G**, or the button in the Control Window and under
  Between Matches on the home screen, shows what the tournament picked and
  banned so far, with win rates, average K/D/A and damage
  (`ui/voyager_stats_board.gd`). The event service adds it up from the match
  servers' result files on `/v1/voyagers`, over scored games only (a voided game
  or a result typed in by hand doesn't count); the app reads it every 30 s and
  after each result. An event service from before this has no such page, and the
  button then says so.
- **Stream Deck:** during a match the app listens on 127.0.0.1:47834
  (`core/caster_deck.gd`) for the caster keys of `tools/stream_deck`. The
  app's streaming half isn't needed for them. `cast_series_smoke` is the full rehearsal:
  a bot series cast from the home screen to the last result with those orders.
- **OBS link:** the app switches the scenes of the OBS Studio on the same
  computer (`core/obs_link.gd`, obs-websocket): Waiting, Draft, Match, Replay,
  Results and Standings. Link OBS and Set Up Scenes are on the app's home screen; the
  scenes go in a collection of their own, "The Relay Broadcast". It switches
  only when the moment changes, and never away from a scene of the caster's
  own. It needs OBS 31 or newer with its WebSocket server on. Test:
  `obs_link_smoke` (`--real-obs` runs it against an open OBS).
- **The app around the game** (`launcher/stream`) has two modes, Play and Cast.
  In Cast it runs the same OBS: Go Live, Record and Hide Screen, which covers
  everything with a scene of its own, "Screen Hidden", in the same collection.
  When the screen comes back, the link catches up with the match. It can start
  the game with `--link-obs` (linked for this run), `--obs-remote=<file>` (the
  settings file of its own streaming engine) and `--caster=<name>` (the first
  caster's name) after `--`.
- **OBS scene looks:** Set Up Scenes also gives each scene its look. Waiting has
  a browser source over the picture (`core/waiting_page.gd` writes the page to
  `user://obs_waiting`: a Voyager, the next match and its planned start). Draft
  and Standings have two webcams and Match has Caster 1's, under
  "Caster 1 Camera" and "Caster 2 Camera"; the boxes are in
  `core/obs_looks.gd`, and the app draws their frames and names and moves its
  own graphics clear of them. No webcam is on until a caster picks one on the
  home screen. A scene from before the looks gets them only if it still holds
  exactly what the app put there; a camera moved or hidden in OBS stays that way
  and gets no frame. Replay is the gold band in `net/instant_replay.gd`. Results
  shows the match's own results screen, then Standings. Pictures:
  `obs_looks_screenshot`.
- **Broadcast tools:** a spectator also has **O**, the auto
  director, which follows the Voyager in the biggest fight (enemy Voyagers
  close by count most, then allies and missing health) and only cuts to
  another fight once the shot has run 4 s and the new fight is clearly
  bigger; picking a Voyager or panning takes the camera back. **I** shows the
  gold graph, Gold Story (the net worth lead over the match: one line in 5v5,
  each team against the average in 3v3v3, where a knocked-out team's line stops
  and the other two are then compared with each other). **U** hides the whole HUD for a clean shot.
  `--spectator-delay=SECONDS` (up to 600) makes spectators see the match that
  many seconds late, so a stream can't be used to cheat; the lobby and draft
  aren't delayed.
- **Replays:** a server started with `--record` saves every match as a
  replay file (`--replay-dir`, default the server's `user://replays`; files
  end in `.rrep`). Copy them into your own game's replays folder and open
  Play > Online > **Replays**: the list shows the newest first, and a click
  plays one in the spectator view with every spectator tool. **Delete** beside a
  replay, or **Delete All**, moves the files on your computer to the Recycle Bin
  after asking; the Relay Spectator's Replays list has both too, and a server's
  own recordings are never touched. **K** pauses,
  **J** and **L** go ten seconds back or ahead, **[** and **]** change the
  speed (0.25x to 8x), Esc leaves. Drag the bar at the bottom to any moment;
  its gold stars are the match's Top Plays (`net/top_plays.gd`). A replay plays only on a build with
  the same network protocol it was recorded on. **Record Replays Of Hosted Games**
  (a checkbox under Host Game On This Port, remembered) records the games you host
  straight into your replays folder. **Get Replays From The DEV Server**
  on the Replays screen downloads the cloud DEV server's newest 20 matches
  (it runs with `--record --replay-share`). A server started with
  `--replay-share` serves its replays folder, read-only, over TCP on its game
  port number (only replay files, never the match being recorded), and
  `--replay-keep=N` (default 200, 0 keeps all) deletes the oldest. Test:
  `res://tests/replay_share_smoke.tscn` (see its header). Test: record one (see
  `res://tests/replay_smoke.tscn`'s header), then run that test;
  `res://tests/top_plays_smoke.tscn` checks jumps and Top Plays without a match.
- **Joining mid-match:** you skip the draft and take over a bot's seat as it
  is: its Voyager, level, gold and items.
- **Host game:** Play > Online > Host Game On This Port starts a server in the background on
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

> **DEV branch (`beta/nebula-touched`).** This branch builds both clients. The "Windows Desktop" and "Linux" presets export the main client (The Relay, `build/windows/MOBA.exe`, Join starts on the LIVE server). The "Windows Desktop DEV" and "Linux DEV" presets add the custom feature `dev` and export the DEV BUILD (`build/windows-beta/MOBA-BETA.exe`, Join starts on the DEV server and uses a separate settings folder): `godot --headless --path . --export-release "Windows Desktop DEV" build/windows-beta/MOBA-BETA.exe`. From a checkout, add `-- --channel=dev` to run as the DEV client. See `core/build_channel.gd`.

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
For the mana ampoule check, the client picks a mana spender it can cast alone,
waits for the server to clear the first cooldown, then aims away from the
fountain so a dash stays outside fountain regeneration range.
`tests/menu_smoke.tscn` presses Host game in the real menu and joins;
`tests/restart_smoke.tscn` with `tests/quick_end_server.tscn` checks the end of
a match (the post-game screen gets the server's stats), the return to the
lobby and the next draft.

## Snapshot visibility

For each server tick, `net/dedicated_server.gd` can reuse a team's visible unit IDs and team-filtered state across recipients. Viewer-specific fields are still calculated for each player. Each connection retains its own earlier snapshots to identify units entering or leaving sight and recover changes to private state.

After changing snapshot packing or visibility, run `godot --headless --path . res://tests/snapshot_pack_smoke.tscn` and `godot --headless --path . res://tests/snapshot_sight_caps.tscn`.

## Match result economy fields

The dedicated server adds these fields to each matched player row in the result JSON. `net/match_economy_log.gd` matches the row to the Voyager by network ID.

| Field | Meaning |
| --- | --- |
| `buys` | Pairs of match seconds and item ID. The server samples inventory once per second, so several additions can share a time. Completed recipes count when the result appears. Sales and consumed components have no separate entries. |
| `gold_by_minute` | Cumulative gold earned at each whole minute, starting at minute one. Subtract adjacent values to get earnings during a minute. |
| `gold_by_source` | Gold earned per source (`minion`, `camp`, `kill`, `passive` and so on), in whole gold. Sources that paid nothing are left out. `MatchStats.GOLD_SOURCES` lists them all. |
| `played_by_person` | True if a person controlled the Voyager during the match, even if a bot later took over. |

Each team's entry also has `pool_gold_by_source`: the same, for the gold its shared pool took in.
