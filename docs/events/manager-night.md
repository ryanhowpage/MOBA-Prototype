# Manager Night: how the parts fit together

Bots play every seat. A manager sets up each team with a **team sheet**, and
can't touch the match once its draft starts. A night is four teams on Relay
Prime 5v5: a round robin (three rounds of two matches at once), then a
best-of-three final between the top two.

| Part | Files |
| --- | --- |
| Bots follow a sheet | `core/bot_sheet.gd`, `core/bot_ai.gd`, `core/jungle_ai.gd`, `core/bot_team_plan.gd` |
| Match server plays two sheets by itself | `net/draft.gd`, `net/dedicated_server.gd`, `net/server_main.gd`, `deploy/server/moba-lobby.py`, `deploy/server/moba-match.sh` |
| Match log for the report | `core/manager_match_log.gd` |
| Night service (codes, hidden sheets, league) | `deploy/events/relay-managers.py`, `deploy/events/manager_night.py` |
| After-match report text | `deploy/events/manager_report.py` |
| Pages | `deploy/events/static/managers/` |

The Delta Cup's bracket service (`relay-bracket.py`) is not touched.

## Team sheet

```json
{
  "version": 1,
  "players": [
    {"name": "Halyard", "lane": "top",
     "skills": {"farming": 3, "reactions": 2, "fight_sense": 4, "map_sense": 2},
     "style": 3, "pool": ["dozer", "rivet", "bastion"]}
  ],
  "plan": {"group_up": 4, "objectives": 5, "towers": 2},
  "bans": ["quasar", "glass"]
}
```

- `players`: exactly five, seat 0 to 4. `lane` is fixed by the seat in this
  first version: `top`, `jungle`, `mid`, `bottom`, `bottom`.
- `name`: 1 to 16 characters from `[A-Za-z0-9 ._'&-]`, unique in the team.
- `skills`: whole numbers 1 to 5; 3 is average. Cost 1→0, 2→1, 3→2, 4→4, 5→6.
  The team's total may not pass **40** points (all 3s cost exactly 40).
- `style`: 1 (Cautious) to 5 (Bold), free.
- `pool`: 0 to 3 Voyagers, best first, by data file name (`data/<id>.tres`,
  `[a-z0-9_]{1,40}`), no repeats inside one pool. Two players may share one.
- `plan`: each 1 to 5, free. `group_up` 1 Late, 5 Early. `objectives` 1 Give
  Up, 5 Contest. `towers` 1 Farm First, 5 Push First.
- `bans`: 0 to 5 Voyagers in order, no repeats.
- Unknown keys are refused by the service and ignored by the game.

A manager who never saves gets the default sheet: all 3s, no pools, no bans.

## Match file (service to server)

The service writes one private file per game to `SHEETS_DIR` (default
`/var/lib/moba/sheets`), then starts the match through the lobby service:

```json
{"version": 1, "teams": {"Nova Nine": { ...sheet... }, "Iron Comets": { ...sheet... }}}
```

Teams are keyed by name, never by side. Lobby options: `map` prime,
`team_size` 5, `series` 1, `tournament` true, `fearless` true, `team_names`
[blue, red], `first_team`, `password`, `admin_password`, `event_match`
`<event>:<match id>`, `used_voyagers` (two lists in side order, when any), and
the new option **`team_sheets`**: the file name only, `[A-Za-z0-9_-]{1,60}`,
no path and no extension. It needs `event_match` and `tournament`, so it also
needs the event key. The lobby refuses it (400) for anything but one game
(`series` 1 or left out) of Relay Prime 5v5 between two teams with different
names. `moba-match.sh` turns it into
`--team-sheets=$SHEETS_DIR/<name>.json`.

With `--team-sheets` the server:

- exits with an error before opening its port when the file can't be read, a
  sheet is invalid or a team name has no sheet, or when the match isn't a
  tournament 5v5 with a series of 1. The message never says what is in a sheet;
- seats no players: only spectators and referees may join. Referees can pause,
  remake and set a winner, but can't change the match's rules or start it early;
- starts the tournament draft by itself after `--bot-start-delay` seconds
  (default 60, so viewers can join), plays one game, writes the result and
  exits when idle, as event matches do;
- picks from each player's pool and bans in the sheet's order. A bot leaves
  its pool only when every Voyager in it is taken, banned or used before. A
  pool Voyager its own team banned isn't an error;
- never sends sheets to anyone: not to spectators, not in replays, not in
  logs.

## BotSheet (`core/bot_sheet.gd`)

`class_name BotSheet extends RefCounted`

```gdscript
static func parse(data) -> BotSheet      # null if invalid (check BotSheet.error)
static var error: String                 # why the last parse failed
static func load_match_file(path: String) -> Dictionary  # team name -> BotSheet, {} on failure
static func set_team(team: int, sheet: BotSheet) -> void # before the match is built
static func for_team(team: int) -> BotSheet              # or null
static func clear() -> void
var players: Array[Dictionary]   # as in the file: name, lane, skills, style, pool
var plan: Dictionary
var bans: PackedStringArray
func lanes() -> Array            # MatchSetup.LANE_* per seat
func pool_for(seat: int) -> PackedStringArray
```

A bot reads its seat's settings when it is created (`champ` meta `bot_slot`).

## Match log (server to service)

The normal result JSON gets a `managers` key:

```json
"managers": {
  "version": 1,
  "gold": [[0, 0, 0], [30, 610, 595]],
  "kills": [{"t": 1090.5, "killer": [1, 2], "victim": [0, 3], "alone": true}],
  "fights": [{"start": 1088.0, "end": 1101.5, "teams": [[3, 1, 2], [0, 2, 3, 4]],
              "deaths": [4, 1], "odds": [0.7, 1.4], "objective": "drones"}],
  "objectives": [{"t": 900.0, "kind": "drones", "winner": 0, "present": [true, true]}],
  "structures": [{"t": 485.0, "owner": 0, "kind": "tower", "lane": "bottom"}],
  "players": [
    [{"seat": 0, "name": "Halyard", "voyager": "dozer", "lane": "top", "cs": 88,
      "kills": 2, "deaths": 3, "assists": 7, "gold": 9800, "damage": 14200,
      "wards": 6, "deaths_alone": 1, "fights": 9, "fights_behind": 3,
      "fights_behind_lost": 2, "from_pool": true}],
    []
  ]
}
```

- Side order is always 0 blue, 1 red; match a side to a team by the result's
  `teams[].name`.
- `gold`: `[seconds, blue, red]`, gold earned so far, every 30 s and at the end.
- `killer`: `[side, seat]`, or null when no Voyager gets the kill.
- `alone`: no living ally within 16 m of the victim.
- `fights`: two or more Voyagers a side within 12 m, three or more in it
  fighting. One where nobody died counts only with three or more a side.
  `odds[s]` is side s's true fight odds at the start (1 is even).
  `objective` is a kind from the list below, or "".
- `kind` for objectives: `drones`, `gate`, `koi`, `reactor`, `beacon`,
  `major_camp`. `winner` is null when nobody took it. `present`: a living
  Voyager of that side was within 16 m while it was up.
  The Salvage Hauler takes a drone pack's place and counts as `drones`.
  Objectives still up when the match ends aren't listed.
- `structures.owner` is the side that lost it; `kind` is `tower`, `gate` or
  `core`. `lane` is `top`, `mid` or `bottom`, or "" for the core and the
  towers guarding it.
- `cs` counts minions and jungle monsters, `damage` only damage to Voyagers.
- `fights_behind`: fights joined with odds under 0.9. `lost`: more deaths on
  its side than on the other.

Settings never appear here; the service joins the log with the sheets it
locked.

## Night service

`relay-managers.py`, TCP 7797, its own state in `MANAGERS_DATA` (default
`/var/lib/moba/managers`, private). Admin auth is `Authorization: Bearer
<MANAGERS_ADMIN_KEY>`; a manager's is `Bearer <their code>`. Failed tries are
rate limited per address like the bracket service. Codes are 12 characters.

| Call | Who | What |
| --- | --- | --- |
| `GET /v1/health` | all | `{"ok": true}` |
| `GET /v1/night` | all | Public view: name, phase, teams, schedule, standings, results. Never sheets or codes |
| `GET /v1/manager` | manager | Public view plus `me` (below) |
| `POST /v1/manager/sheet` | manager | `{"sheet": {...}, "ready": bool}` saves it. 409 while locked |
| `POST /v1/manager/ready` | manager | `{"ready": bool}` |
| `GET /v1/manager/report/<match id>` | manager | The report of a finished match they played |
| `GET /v1/admin/night` | admin | Everything the desk needs, codes included, sheets **not** included |
| `POST /v1/admin/create` | admin | `{"event", "name", "teams": [{"name", "manager"} x4]}` |
| `POST /v1/admin/start` | admin | `{"match": id}` or `{"round": 1..3}` or `{"final": true}`; locks the sheets |
| `POST /v1/admin/void` | admin | `{"match", "reason"}` throws the game out so it can be started again |
| `POST /v1/admin/award` | admin | `{"match", "winner", "reason"}` |
| `POST /v1/admin/code` | admin | `{"team"}` makes a new code; the old one stops working |

Public view:

```json
{"event": "night1", "name": "Manager Night", "phase": "league",
 "round": 2, "updated_at": "...",
 "teams": [{"id": "t1", "name": "Nova Nine", "manager": "Ryan", "ready": true}],
 "matches": [{"id": "R1A", "stage": "league", "round": 1, "teams": ["t1", "t2"],
   "status": "waiting|ready|live|done", "winner": "t2", "kills": [14, 19],
   "duration": 2160.0, "decided_by": null, "replay": "",
   "voyagers": [["dozer"], ["glass"]]}],
 "standings": [{"team": "t2", "place": 1, "played": 1, "wins": 1, "losses": 0, "kill_diff": 5}],
 "champion": null}
```

- `phase`: `setup`, `league`, `final`, `done`. Final games are `F1`, `F2`,
  `F3`; `F3` appears only at 1-1.
- `teams` in a match is `[blue, red]`.
- `me`: `{"team": "t1", "sheet": {...}, "saved_at", "ready", "locked": bool,
  "next": {match row or null}, "used": ["dozer"], "live": {"match", "connect",
  "password"} or null, "budget": 40, "reports": ["R1A"]}`. `used` holds the
  Voyagers the team can't play again in this stage.
- A team can't repeat a Voyager across its three league matches, or within
  the final. The list starts empty again for the final.
- Sheets lock at `start` and the snapshot stays with the match. A manager may
  edit for the next game as soon as their match has ended.
- Standings: wins, then the result between two tied teams, then kill
  difference, then less total time in their wins, then the draw order.

Hidden means hidden: a sheet, a pool, a ban list or "saved a new sheet" never
reaches another manager, the public view, the audit log or the referee desk
before that match is done. After it, the two managers who played see each
other's **locked snapshot** in the report, and nobody else does.

The five player names are the exception: viewers see them over the Voyagers
from the moment the match starts, and so does the replay.

Details the parts rely on:

- The event ID has at most 30 characters. A match's first start is tagged
  `<event>:<match id>`. After a void, or a start the lobby answered with a
  server error, the tag gains `:2`, then `:3`, so a voided server that is still
  running can't score.
- `decided_by` can also be `award`. A match that isn't done has null `winner`,
  `kills` and `duration`. During the final, `round` is the game number.
- The admin view adds `code` to each team; `starting`, `connect`, `password`,
  `started_at`, `server` and `reason` to each match; and the lists `issues`
  and `audit`. `README-managers.md` describes them.
- A start answers once the match servers are up, which can take a minute.
- A Voyager that isn't in `voyagers.json` is refused when a sheet is saved.
- A managers' result also carries `"replay": "<file>.rrep"`. An older server
  doesn't, and then the service finds the replay by port, time and team names.

## What each setting changes

`data/bot_sheet_rules.tres` (`data/bot_sheet_rules.gd`) holds five values for
every setting. Bots without a sheet never read it. To try one setting in bot
matches: `tests/bot_sim.gd` with `--sheet=0:farming=1 --sheet=1:farming=5`.

## Report

`GET /v1/manager/report/<match id>`, from `manager_report.build(result, sheets, side)`:

```json
{"match": "R1A", "title": "Nova Nine Lost To Iron Comets", "won": false,
 "summary": "14 kills to 19, 36 minutes, Relay Prime 5v5",
 "gold": [[0, 0], [30, 15]],
 "turning_point": {"t": 1090, "text": "18:10, Moth caught alone, team fight lost 1 for 4"},
 "settings": [{"label": "Moth, Farming 5", "text": "131 minions and monsters killed, the most in the match."}],
 "opponent": {"name": "Iron Comets", "summary": "Cautious in every lane ...", "sheet": {...}},
 "players": [[...], [...]], "replay": ""}
```

`gold` is our lead. Every sentence states what the log shows; it never claims
a setting caused a win.
