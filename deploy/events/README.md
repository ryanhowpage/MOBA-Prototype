# Tournament signup API (relay-events)

Backs the team signup page at relaymoba.com/tournament. One Python file, standard
library only, SQLite storage. **Not deployed yet**, and it refuses signups until
they're switched on (`EVENTS_ENABLED=1`, or the launch button calling
`POST /v1/admin/open`).

## Rules it enforces

- Team name 3 to 20 characters (letters, digits, space and `- _ . ' &`, the same
  set `net/competition.gd` allows for in-game team names), unique ignoring case,
  not Blue, Red, Green, Neutral or Admin. Tri code (team abbreviation like TSM,
  100T, C9): 3 letters or digits, 2 to 4 allowed, unique.
- Team color: a hex code like `#4FC3F7` (required).
- Team logo (optional at signup, can be added until roster lock): square PNG or
  JPG, 256x256 to 2048x2048, 1 MB max; 512x512 PNG with a transparent background
  recommended. Stored in `EVENTS_LOGO_DIR` (default `logos/` next to the database).
- Roster of 5 to 7 players. IGN follows `core/player_profile.gd` (3 to 16
  characters, letters, digits, space and `- _ .`). Each IGN and Discord username
  can be on only one active team. Player 1 is the captain.
- No accounts: registering returns a private edit token. The site puts it in the
  captain's edit link (`/tournament/team.html#<id>.<token>`); only its hash is stored.
- The first `EVENTS_CAP` (12) active teams by signup order hold berths, the rest
  are the waitlist. Withdrawing or an admin removal moves the waitlist up
  automatically (logged as `promoted`).
- Signups and roster edits close at `EVENTS_DEADLINE` (roster lock, 1 week before
  the event). Admins can still edit a roster after lock (emergency sub).
- Check-in is open for `EVENTS_CHECKIN_MINUTES` (60) before `EVENTS_FIRST_MATCH`.
  Waitlist teams may check in as standby.
- `POST /v1/admin/finalize` (after the deadline) fixes the field: checked-in berth
  teams keep their place, and each berth of a team that didn't check in goes to
  the next checked-in waitlist team, then draws a random Stage 1 order
  (`stage1_draw`, 1 to 12; teams.json lists teams in draw order).

## Endpoints

| Method and path | Who | What |
| --- | --- | --- |
| `GET /v1/event` | anyone | name, phase, berths taken, waitlist size, dates |
| `GET /v1/teams` | anyone | teams with status, position and IGNs (no Discord names) |
| `POST /v1/teams` | anyone, while open | register; returns the team and its `token` |
| `GET /v1/teams/<id>` | edit token | full roster with Discord names |
| `PUT /v1/teams/<id>` | edit token, while open | change name, tri code, roster (keeps signup place) |
| `DELETE /v1/teams/<id>` | edit token | withdraw |
| `POST /v1/teams/<id>/checkin` | edit token, check-in window | check in |
| `PUT /v1/teams/<id>/logo` | edit token, while open | upload logo (body = PNG/JPG bytes, `Content-Type: image/png` or `image/jpeg`) |
| `GET /v1/teams/<id>/logo` | anyone | the logo image |
| `GET /admin` | none (the page asks for the admin key) | private signup list: every team, place, players and Discord names, refreshes every 30 s, CSV download |
| `GET /v1/admin/teams` | admin key | every team, Discord names, last 200 log lines |
| `PUT /v1/admin/teams/<id>` | admin key | edit any time; `"checked_in": true/false` too |
| `DELETE /v1/admin/teams/<id>` | admin key | remove a team |
| `PUT /v1/admin/teams/<id>/logo` | admin key | upload a logo any time before finalize |
| `POST /v1/admin/open` | admin key | switch signups on (the launch button calls this); `/v1/admin/close` switches them off |
| `POST /v1/admin/finalize` | admin key | fix the field and return teams.json |
| `GET /v1/admin/export` | admin key | teams.json (final field, or current berths) |

Tokens and the admin key go in `Authorization: Bearer ...`. Phases reported by
`/v1/event`: `not_open`, `upcoming`, `open`, `locked`, `checkin`, `started`, `final`.

teams.json, for the event service (tournament mode phase 2):

```json
{"event": "delta-cup-2027", "name": "The Delta Cup", "final": true,
 "generated_at": "...", "teams": [
  {"id": "T1a2b3c4d", "name": "Nebula Five", "tricode": "NB5", "color": "#4FC3F7",
   "logo": "/v1/teams/T1a2b3c4d/logo?v=1", "signup_order": 4,
   "stage1_draw": 1,
   "captain": "Vexa", "players": [{"ign": "Vexa", "discord": "vexa_plays"}],
   "subs": [], "checked_in": true}]}
```

## Run and test

```
python3 -m unittest deploy/events/test_relay_events.py   # from the repo root, or inside deploy/events
EVENTS_ENABLED=1 EVENTS_DB=/tmp/events.db python3 deploy/events/relay-events.py   # http://127.0.0.1:7790
```

## Setup and launch

One-time setup (signups stay closed afterwards):

1. Add a DNS A record `events.relaymoba.com` pointing at the box (the LIVE box in
   Chicago is enough: the API is tiny).
2. On the box, as root: `curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/events/install.sh | bash -s main`.
   It installs the API and Caddy (HTTPS), and prints a new admin key.
3. Save that key as the `EVENTS_ADMIN_KEY` Actions secret in relaymoba-site.
4. Optional: set `EVENTS_DEADLINE` and `EVENTS_FIRST_MATCH` in `/etc/moba/events.env`,
   then `systemctl restart relay-events`.

Launch: in relaymoba-site, Actions > "Launch The Delta Cup signups" > Run workflow
(type LAUNCH). It checks the API is up, publishes the signup page (merges the page
PR, adds the nav link) and opens signups. To close signups again:
`curl -X POST -H "Authorization: Bearer <key>" https://events.relaymoba.com/v1/admin/close`.

Back up `/var/lib/relay-events/` (the SQLite file and `logos/`) before the deadline.

## Seeing every signup

- **Private list:** open `https://events.relaymoba.com/admin` and paste the admin
  key. It shows every team (berths, waitlist, withdrawn), each player's Discord
  name and check-in, and downloads a CSV. The key stays in that browser tab only.
- **A message per signup:** set `EVENTS_NOTIFY_WEBHOOK` in `/etc/moba/events.env`
  to a webhook for a private Discord channel and restart `relay-events`. Every
  signup, roster edit, withdrawal, waitlist promotion and check-in posts there.
  The service remembers the last message it sent, so a Discord outage or a
  restart only delays messages, never drops them.
