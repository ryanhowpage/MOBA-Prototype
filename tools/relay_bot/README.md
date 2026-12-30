# Relay Keeper (Discord manager bot)

The always-on bot for The Relay's Discord. It runs on its own small Vultr
server (not the game servers) and is redeployed by GitHub Actions
(`.github/workflows/relay-bot-deploy.yml`) whenever this folder changes on
main. Project threads reach it through GitHub, so nothing needs Ryan's PC.

## Phase 1 features

| Feature | How |
| --- | --- |
| Project updates | Posted as a digest at most once a day (24 hours; `/bot digest <hours>` or an `{"op": "digest", "hours": 24}` file in `ops/` changes it; only the newest status checklist is posted). PDFs and images, like the daily roadmap, post right away. Every minute it pulls the private `relay-mailbox` repo and posts `outbox/` files to the **updates** channel, same format as the old PC poster (`LIVE:` / `DEV:` lines grouped under headers, `*-status.txt` posted as written, PDFs/images with an optional `.caption`). The bot's copy holds only the folders it uses (`FOLDERS` in `relay_bot/mailbox.py`), so a new top-level folder for the bot has to be added there. Files then move to `sent/` (with the message link in `<name>.result`) or `failed/` (with the error). |
| Build announcements | Every 3 minutes it reads the launcher's update server. A new LIVE build posts to **builds**, a new DEV build to **beta_builds** (needs `RELAY_BETA_CODE`; DEV publishes after every merge, so its post goes out at most once per digest interval, for the newest build), each with the patch notes that are new since the last build. A new launcher posts to **builds**. Old builds are never re-announced. |
| Feedback archive | Every 10 minutes it copies new messages from **feedback** (default #reviews-and-suggestions, and its threads) to `feedback/<date>.md` in the mailbox, including the game's in-game Bug report / Feedback posts (webhook embeds, archived as `[in-game Bug report] ...` with the sender, version and OS). |
| Server actions | Threads drop `ops/<ts>-<slug>.json` in the mailbox; the bot runs it and moves it to `sent/` (result: message link) or `failed/`. Supported: `{"op": "create_channel", "name": "website", "topic": "...", "message": "...", "read_only": true, "pin": true, "category": "optional name"}`. It reuses a channel that already has the name and edits its earlier message instead of posting a new one. |
| Server layout | `{"op": "layout", "steps": [...]}` in `ops/`: snapshot the server to `status/guild.json`, set the bot's channels, create or order categories, move, rename, archive (never delete), make channels read-only or role-only. Step list: `relay_bot/layout.py`. |
| Version posts | New LIVE/BETA builds and launchers replace the bot's previous post about the same item, so each channel shows only the latest. Threads can do the same in any channel with `{"op": "post", "channel": "game-files", "key": "launcher", "text": "..."}`; a post with the same key replaces the last one. |
| Delete posts | `{"op": "delete", "channel": "announcements", "messages": ["<message id>", ...]}` in `ops/` deletes the bot's own earlier posts (it refuses messages anyone else wrote). |
| 5v5 test matches | A sign-up board in **matches** (`#match-signups`) with Join, Leave, Ready and Playtester Role buttons. 10 slots plus a waitlist; at 10 players a 3-minute ready check runs (no-shows drop, the waitlist moves up), then the bot shuffles Team 1 / Team 2, posts a match card with the build to play and the team voice channels (`Match N · Team 1/2`), moves players already in voice (needs Move Members) and opens the next lobby, so several matches run at once. **Match Over** on the card frees the voice pair (auto after 3 h). Managers: `/match setup`, `/match start` (early, 2+ players), `/match end`, `/match reset`, `/match build LIVE/DEV`. Threads: `{"op": "match_board", "channel": "match-signups", "build": "live"}` and the layout `voice` step. Logic: `relay_bot/matches.py`. |
| Voyager guides | One message with Voyager menus; each player gets a private guide with a looping clip per ability and Passive, Q, W, E and R buttons. Put `index.json`, the clips (animated WebP) and the banner on the mailbox repo's `guides` branch, in a clone of its own (`git clone --depth 1 -b guides`). The bot fetches it every minute. Other mailbox clones should use `git pull origin main`, since a plain `git pull` also downloads the clips. Then `{"op": "guide_board", "channel": "voyager-guides"}` in `ops/` posts the board, or updates it after Voyagers are added. List only Voyagers that players can already use. File format: `relay_bot/guides.py`. |
| Routed text | Commit an outbox text file and its `<name>.txt.channel` sidecar together. Use `updates` or `beta_builds` from `status/channels.json` to post the text on the next poll without a digest or mention notifications. Invalid purposes move both files to `failed/` with an error. |
| Away mode | While Ryan is away, the newest `outbox/*-status.txt` posts to **updates** within a minute, pinging Ryan (the bot adds the ping; files stay mention-free), instead of waiting for the digest. Older status files are superseded; `LIVE:`/`BETA:` item files still wait for the digest. On: `{"op": "away", "hours": 4}` (or `"until": "<ISO time>"`, max 24 h, default 4 h) in `ops/`; off: `{"op": "away", "until": ""}`. It turns itself off at the end time. `/bot health` shows it. |
| Go-live holds | A held item's version post waits until its go-live time, then posts on the next 3-minute check: `main` (LIVE build post; while held, outbox files with `LIVE:` lines also stay in `outbox/`), `beta`, `launcher`. The built-in hold on `main` (`DEFAULT_HOLDS` in `relay_bot/holds.py`) ran out on 2026-12-07, so nothing is held by default. Threads set a hold without a deploy: `{"op": "hold", "item": "main", "until": "2027-01-04T05:00:00Z"}` in `ops/` (empty `until` lifts it now). `/bot health` lists active holds. |
| Bot avatar | `{"op": "set_avatar", "file": "config/avatar.png"}` sets the bot's profile picture from a PNG in the mailbox. |
| Heartbeat | `status/heartbeat.json` and `status/channels.json` in the mailbox, every 30 minutes. |
| `/download` | Launcher link and the SmartScreen tip. |
| `/patchnotes [LIVE/DEV]` | Notes of the current build (DEV for the DEV Tester role only). |
| `/status` | Current LIVE build (and DEV for the DEV Tester role), launcher date. |
| `/bot channel`, `/bot health`, `/bot test` | Manage-server only: pick where each kind of post goes, see loop health, post a test. |
| `/todo add`, `/todo list`, `/todo done` | The server owner's private checklist (`relay_bot/todo.py`). Only the owner can use it and only they see the answers. A DM at 8:05 AM ET lists what is due and what is open, and an item with a time gets a DM at that time. The checklist itself is in a private web app: a scheduled job copies data both ways through the mailbox branches `todo-list` (written by the job) and `todo-adds` (written by the bot). |

The bot never pings anyone except Ryan (the server owner) on update posts, and
it strips `@everyone`, `@here` and mentions from thread text.

## Posting from a thread

Threads add `relay-mailbox` to their session (`add_repo`, push access) and
create the file with the contents API, for example:

```
gh api -X PUT repos/ryanhowpage/relay-mailbox/contents/outbox/20261130-201500-my-fix.txt \
  -f message="Update: my fix" -f content="$(printf 'DEV: Cooldowns tick while dead\n' | base64 -w0)"
```

Attachments (PDF, PNG, JPG, GIF, ZIP, MP4, WebM, MOV; 9.5 MB at most): put the caption first
(`outbox/<name>.pdf.caption`), then the file. The bot posts within about a minute.

Scheduled posts: an attachment whose name starts with a UTC time still in the future,
such as `outbox/20261205-220000-trailer.mp4` (with `20261205-220000-trailer.mp4.caption`),
stays in `outbox/` and posts on the first minute check at or after that time.

## Secrets (GitHub only)

Never in chat, Discord, the repo or a doc. Ryan adds them under the repo's
**Settings > Secrets and variables > Actions**. The deploy writes them over SSH
into `/etc/relay-bot/` on the server, readable only by the bot's user.

| Name | Kind | What |
| --- | --- | --- |
| `DISCORD_BOT_TOKEN` | Secret | The bot's token from the Discord developer portal |
| `RELAY_BOT_SSH_KEY` | Secret | Private key `relay-keeper`. Lets Actions log in to the bot server, and lets the bot read and write `relay-mailbox` (added there as a deploy key with write access) |
| `RELAY_BOT_HOST` | Secret | The bot server's IP address |
| `RELAY_BETA_CODE` | Secret, optional | Enables DEV build announcements and `/patchnotes DEV` |
| `RELAY_GUILD_ID` | Variable, optional | Server id; without it the bot uses the first server it's in |

## Server

Created in Vultr (Cloud Compute, Ubuntu 24.04, about $6 a month) with
`deploy/relay-bot/cloud-init.sh` as its Cloud-Init User-Data. It makes the
`relaybot` user, allows key logins only and opens only SSH. Each deploy
unpacks a release under `/opt/relay-bot/releases/`, switches `current` to it,
restarts the `relay-bot` service and rolls back automatically if the new
version doesn't log in within 45 seconds. Logs: `journalctl -u relay-bot`.

## Tests

```
cd tools/relay_bot
pip install -r requirements.txt
python -m unittest discover -s tests
```
