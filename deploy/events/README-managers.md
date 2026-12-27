# Manager Night

Four managers each set up a team of five bots on a team sheet. The bots play a round robin (three rounds of two matches at once), then the top two teams play a best of three. This service holds the codes and the hidden sheets, starts the matches, reads their results and writes each manager's report. The way the parts fit together is in [docs/events/manager-night.md](../../docs/events/manager-night.md).

It runs on the event box beside the lobby service, needs Python 3.9 or later and uses only the standard library. It doesn't touch the Delta Cup's bracket service, and both can run on one box.

## Installation

1. The box needs the event setup from [deploy/server/README.md](../server/README.md), with a game build that knows Manager Night. `MAX_MATCHES` must be 3 or more, because two matches run beside the default one. LIVE and DEV run a single match, so they can't host a night.
2. From the checkout on the box, run `sudo EVENT_HOST=<the box's public address> deploy/events/install-managers.sh`. It copies the service and the pages to `/opt/moba-events/`, starts `relay-managers.service` and opens TCP 7797 when ufw is active.
3. The first run prints `MANAGERS_ADMIN_KEY` once. That is the desk key. Store it privately. Running the installer again updates the files and keeps the keys and the night.

Settings are in `/etc/moba/managers.env`. Restart `relay-managers.service` after a change.

| Setting | Default or purpose |
| --- | --- |
| MANAGERS_PORT | 7797 |
| MANAGERS_ADMIN_KEY | Required desk key |
| MANAGERS_DATA | /var/lib/moba/managers |
| SHEETS_DIR | /var/lib/moba/sheets, the match files. Must match the setting in `/etc/moba/lobby.env`, if that has one |
| RESULTS_DIR | /var/lib/moba/results. Must match `/etc/moba/lobby.env` |
| LOBBY_URL | http://127.0.0.1:7780 |
| LOBBY_EVENT_KEY | Shared key for starting matches |
| EVENT_HOST | The public address shown to managers for watching. localhost if unset |
| REPLAY_URL | `http://<EVENT_HOST>:7777`, where managers download replays. Set it to nothing for no replay links |
| REPLAY_SOURCE | http://127.0.0.1:7777, where the service looks for replay names |

## Running a night

1. **Open the desk.** Go to `http://<event box>:7797/desk` and enter the desk key.
2. **Create the night.** Enter an event ID (a new one each time, such as `night-2`), the night's name, and four teams with their managers. The order is the draw order, which is the last tie-break. Until the first match starts, you can create it again to fix a typo. A team that keeps its name keeps its code and sheet.
3. **Send the codes.** The desk shows one code for each manager. Send each privately, with the address `http://<event box>:7797/`. If a code gets out, press New Code. The old one stops working at once.
4. **Wait for the sheets.** The desk shows who is ready. It never shows a sheet, or that one was saved. A manager who saved nothing plays with an average team.
5. **Start round 1.** Both matches start, and all four sheets lock at that moment. You can start before everyone is ready. The draft begins about a minute later. Managers see the address and password for watching on their page. The desk also shows the referee password.
6. **Between rounds.** Results arrive by themselves within seconds of a match ending. Each manager gets a report, can change the sheet and must press Ready again. Then start the next round.
7. **The final.** Start it game by game. Game 3 appears only at 1-1. The night ends with a champion on the page.

### When something goes wrong

| What you see | What to do |
| --- | --- |
| A start fails with "Server Full" or another refusal | The sheets are unlocked again. A finished match keeps its place for up to about two minutes while people read the results, so wait that long first. Fix the cause, then start again. In a round, only the match that failed starts again |
| A start fails with "No answer" | The sheets stay locked. Wait a minute and press Start again. The service finds the match if it did start, with the same passwords |
| A live match's server is gone and no result came | Void the match with a reason, then start it again. Managers can change their sheets in between. Its picks don't count as used |
| A game must not count | Void it. This works until a later part of the night depends on it: league matches until the final starts, a final game until the next one starts |
| A manager doesn't show up, or a match can't be played | Award the match with a reason. It counts as a win with no kills |
| A result is listed under problems | It didn't count. Its line says why. If its match is still live, void and start again, or award it |

Voiding or awarding a live match doesn't stop its server. It can't score any more, but it uses one of the box's matches until it ends. To stop it, run `sudo systemctl stop moba-match@<port>`. The port is the last part of the match's address, so note it before you void.

After a rehearsal, start clean with `sudo systemctl stop relay-managers`, move `/var/lib/moba/managers/state.json` away, and start the service again. Use another event ID for the real night.

## What stays private

- **Codes and the desk key travel over plain HTTP**, like the Referee Desk's key. Somebody on the same network (public Wi-Fi, for example) could read them. For an evening among friends that is a fair trade. Give out new codes for every night, and don't reuse the desk key anywhere. An HTTPS reverse proxy in front fixes it, but then every visitor shares the proxy's address for the limit below.
- Ten different wrong codes from one address within ten minutes make that address wait. Managers who share a home and have already signed in are not affected.
- Sheets are in `MANAGERS_DATA` and `SHEETS_DIR` in files only the moba account can read. Whoever has root on the box can read them.
- The two managers of a match see each other's locked sheet in the report once the match is done. Nobody else ever does. An awarded match shows sheets only if it had started.
- The audit log (`audit.jsonl`) has the desk's actions and Ready changes. It never has a code or anything about a sheet.

Back up `MANAGERS_DATA` privately. `state.json` is replaced in one step, so a crash leaves the old or the new one. The service refuses to start on a corrupt file. Restore a backup in that case.

## HTTP API

The calls and their answers are in the [shared description](../../docs/events/manager-night.md#night-service). Details it leaves open:

- Errors are `{"error": "a sentence"}`. A sheet with a problem gets 400, an action that doesn't fit the moment 409, and a lobby service problem 502 or 503.
- `POST /v1/manager/sheet` and `/ready` answer with the manager's new view plus `"ok": true`. Desk actions answer `{"ok": true}`. A start answers once the match servers run, which can take a minute for two matches, so give that call at least two minutes.
- A match that isn't done has `kills`, `duration` and `winner` null and empty `voyagers`. F1 and F2 are listed from the start, with `[null, null]` as teams until the league ends.
- `round` is the league round, or the game number in the final. `decided_by` is null, `referee`, `surrender` or `award`.
- `me.next` is the team's next match, or the live one. `me.locked` turns true a moment before `me.live` appears, while the server starts. `updated_at` doesn't change when a sheet is saved.
- `players` in a report has the manager's own team first.
- `GET /v1/admin/night` is the public view plus: `code` for each team; `reason`, `first_team`, `attempt`, `starting`, `started_at`, `connect`, `password`, `admin_password`, `file` and `server` (`up`, `gone` or null) for each match; `issues` (`file`, `status`, `error`) and the last 100 `audit` entries.
- A match's first start is tagged `<event>:<match id>`. After a void it is `<event>:<match id>:2` and so on, so a voided server that is still running can't score.

## Trying it without a game server

`python3 deploy/events/dev_managers.py` runs the real service on this computer with made-up matches that end after a few seconds. `--until final` starts with most of the night played, and `--pages <folder>` serves the pages from another checkout.

Tests: `python3 -m unittest discover -s deploy/events -p 'test_*manager*.py'`. Set `MANAGERS_SAMPLE_RESULT` to a result file from a game server to check the report against it.
