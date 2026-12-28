# Delta Cup event service

The service starts official tournament lobbies, ingests the game servers’ result files, and publishes standings for the bracket and the broadcast. It runs on the event box with the Part A format engine, Part B lobby service and Part D static pages. It requires Python 3.9 or later and uses the standard library.

## Installation

From the integrated checkout, run `sudo deploy/events/install-bracket.sh` after installing the event lobby service. The installer copies the service and pages to `/opt/moba-events/`, installs and enables the systemd unit, and allows TCP 7798 when ufw is active. On first installation it prints the newly generated keys once. Store them privately. Reinstalling preserves existing keys. Use the referee interface over HTTPS through the event box’s reverse proxy. Keep the lobby event key on the host.

Edit `/etc/moba/bracket.env` and restart `relay-bracket.service` after changes. The lobby service reads its copy of the shared event key from `/etc/moba/lobby.env`. The moba account must be able to read the shared results directory and write the bracket data directory.

| Setting | Default or purpose |
| --- | --- |
| BRACKET_PORT | 7798 |
| BRACKET_DATA | /var/lib/moba/bracket |
| BRACKET_ADMIN_KEY | Required referee bearer key |
| CASTER_KEY | The caster code for the Relay Spectator's Delta Cup page. It opens match addresses and player passwords, never the referee's. Made by the installer; empty turns the caster feed off. Keep it long and random: wrong codes don't lock the right one out |
| EVENT_ZONE | America/New_York. The time zone planned starts are shown in |
| LOBBY_URL | http://127.0.0.1:7780 |
| LOBBY_EVENT_KEY | Shared bearer key used to create official lobbies |
| RESULTS_DIR | /var/lib/moba/results |
| EVENT_HOST | Public game hostname displayed with the lobby port. Defaults to localhost for local testing. |
| SPECTATOR_DELAY | 0 seconds |
| BRACKET_ORIGINS | Comma- or whitespace-separated origins permitted to read the public JSON and JS feeds |
| TEAMS_URL | Optional signup service teams.json URL |
| BROADCAST_SUBTITLE | Optional line under the title on the stream standings page (the current stage is added after it) |

## Event day

1. Open `/admin` and enter the referee key. Import the final signup export with 12 teams and draw slots 1–12. Importing again keeps the planned starts unless the export has `times`. Check the names and seating. An empty import fetches TEAMS_URL. Set `allow_draft` to true explicitly to rehearse with a draft.
2. Start Round creates each ready Stage 1 lobby. Give teams their connect line and player password privately. Reserve the admin password for the referee. If the lobby directory is full, resolve capacity and retry the round. Successful lobbies are already saved.
3. Use the decision list for base picks, tiebreaks, opponent choices and First Selection. Between games, apply the displayed side swap and first pick in the game lobby. Mark the match Live when it goes on stream.
4. The service scans finished game files every five seconds. It matches team names even when sides have swapped. Remakes do not score. Check an unmatched result against the team names, then assign it to the correct match or ignore it. An unreadable file is retried for 60 seconds. Repair it before assigning, or enter the missing game manually.
5. The play-in and the upper semifinals never run at the same time. An upper semifinal can't start until the play-in is finished, and the play-in can't start while an upper semifinal is live. The match card says what it is waiting for. If you have to overlap them, press Start Anyway and give a reason. Voiding a game that would reopen one of them beside the other asks for a reason too. Reasons are kept in Recent Activity.
6. Use Void to undo a game before dependent matches start. Use Set Winner with a reason for a referee decision or forfeit. Recreate Lobby replaces a crashed live lobby’s credentials and preserves bracket results. If the lobby response was lost, retry the same action so the service can reconcile with the directory.
7. The public bracket is at `/`. The broadcast feed is at `/event.js`; the stream standings page (tools/broadcast/standings.html) reads it, so nobody edits standings by hand. Only the referee and caster feeds expose lobby credentials.
8. Give each caster the page's https address and the CASTER_KEY (an address with a port is read over plain http, so the code and passwords would travel unencrypted). They type both once on the Relay Spectator's Delta Cup page and then watch any match with one click. Set Time on a match (or `times` in teams.json, `{"US1": "2027-03-13T15:30:00-05:00"}`) puts its planned start on that page. If the code gets out, change CASTER_KEY, restart the service and recreate the lobbies being played.

Use **Integrity Report** beside a recorded game on the Referee Desk to inspect order counts by category and timestamped examples for each seat. These are leads for review. Network batching and chance predictions can produce them. Manual results and games without a report show an unavailable message.

Keep RESULTS_DIR private. The game server writes an integrity_match_*.json file beside each tagged result. Preserve both files if transferring results between hosts. Never publish this directory or include reports in replay downloads.

Back up BRACKET_DATA privately. Its state.json contains lobby passwords and is replaced atomically. audit.jsonl records actions and ingested filenames. A corrupt state file prevents startup. Stop the service and restore a known-good backup before restarting.

## HTTP API

JSON errors contain an `error` message. Format-engine refusals return 409. Admin requests require `Authorization: Bearer <BRACKET_ADMIN_KEY>`. Ten failed attempts from one IP within ten minutes trigger 429. POST JSON bodies are limited to 4 KiB, or 64 KiB for import.

| Method and path | Request or response |
| --- | --- |
| GET /v1/health | Health status |
| GET /v1/event | Public standings, rounds, bracket, schedule (every match with its teams, score and planned start; no addresses), pending labels and final places |
| GET /v1/voyagers | Public totals per Voyager over every scored game: picks, wins, bans, kills, deaths, assists and damage to Voyagers. Voided games and results entered by hand don't count |
| GET /event.js | Broadcast-compatible window.DELTA_CUP assignment |
| GET /v1/caster/event | Needs `Authorization: Bearer <CASTER_KEY>`. The public event plus `connect`: host, port and player password of each match being played |
| GET /v1/admin/event | Public event plus teams, match connections and credentials, games, pending_steps, results needing attention and latest 100 audit entries |
| GET /v1/admin/integrity/{game} | Private order findings for a scored game key, or 404 when unavailable |
| POST /v1/admin/import | teams.json, optionally with allow_draft, or an empty request for TEAMS_URL |
| POST /v1/admin/times | match ID in match, or round number in round, and time: an ISO start time with its zone, or empty to clear it |
| POST /v1/admin/start | match ID in match, or round number in round. An upper semifinal before the play-in is done, or the play-in during an upper semifinal, answers 409 unless override gives a reason (1–200 characters) |
| POST /v1/admin/step | kind, match, team and choice from the pending step |
| POST /v1/admin/result | match, winner team ID and reason, or match and a parsed game object per the engine API. Manual keys are assigned automatically. |
| POST /v1/admin/void | match and recorded game key. Reopening the play-in or an upper semifinal beside the other answers 409 unless override gives a reason |
| POST /v1/admin/recreate | match |
| POST /v1/admin/live | match and boolean live |
| POST /v1/admin/unmatched | file and action (ignore or assign), plus match for assign |

Run `python3 -m unittest discover -s deploy/events -p test_relay_bracket.py` from the repo root. Tests start loopback servers on ephemeral ports and use temporary data and results directories. Set GODOT to the Godot executable after importing the project to include the server copy test. It runs competition_smoke and checks the resulting report through the authenticated endpoint.
