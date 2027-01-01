# Relay Accounts

Relay Accounts exchanges Discord identity for a Relay session. The launcher opens a browser for sign-in and completes the exchange through its own loopback listener. The game receives a one-day RS256 JWT. The service keeps Discord's identifier, username, global name and avatar hash. It requests `identify guilds.members.read` to check the configured Discord role. It keeps the refresh token encrypted with the state directory’s discord-token.key. Back up this key alongside the database.

## Local development

Use the Go version declared in `go.mod`. From `tools/accounts` run:

```sh
go vet ./...
go test ./...
go build -o relay-accounts .
ACCOUNTS_STATE_DIR="$(mktemp -d)" ACCOUNTS_PUBLIC_URL=http://127.0.0.1:8080 ./relay-accounts --http 127.0.0.1:8080
```

The local example starts in setup mode. Use `GET /healthz`, `GET /v1/box-key` and `GET /v1/keys` to check initialization. Tests exercise sign-in with an in-process fake Discord provider and new random keys and credentials. The HTTP listener is intended for local testing. Deployed instances serve HTTPS directly, renew their certificate with ACME and use port 80 for validation, redirection and a loopback-only updater health probe.

## Provisioning and releases

1. Configure DNS for `accounts.relaymoba.com` and register `https://accounts.relaymoba.com/auth/discord/callback` as the Discord redirect. Set the Actions secret `DISCORD_CLIENT_SECRET`. The public client ID is in `deploy/accounts/accounts.env`.
2. The DEV workflow tests the module, builds a static Linux/amd64 binary and publishes the `accounts` prerelease. The same files go to the servers' private storage address (`deploy/server/README.md`, "Where servers download from"). On a new Ubuntu 24.04 host use `deploy/accounts/cloud-init-accounts.sh` as user data, with `export MOBA_FILES=<that address>` added at the top, after a release is available. An existing host moves from the GitHub release to the storage when `deploy/accounts/use-storage.sh` is run on it once as root. It installs the unprivileged service and the root updater. Set `ACCOUNTS_ADMIN_DISCORD_IDS` and `ACCOUNTS_SERVER_IPS` to the intended comma-separated IDs and source IPs in the tracked environment file. Empty lists grant no access. The match endpoint checks the actual network peer.
3. Claude retrieves the base64 `box_pub` value from the HTTPS box-key endpoint into `data/accounts/box.pub` and the full keys JSON into `data/accounts/keys.json`. Verify these public keys against the host before committing. The service generates both private keys on the host. They stay under `/var/lib/relay-accounts`.
4. With the public box key present, Actions encrypts the Discord credential as a NaCl anonymous sealed box. Only the sealed bytes are uploaded. The updater polls every two minutes, verifies the binary checksum, installs config and binary atomically per file, and probes HTTPS health. If a replacement fails health checks it restores the previous binary and config. The sealed file reloads on SIGHUP or within 30 seconds. To rotate the Discord credential in Actions, update the secret and run the DEV workflow again.
5. Confirm `/healthz` reports `ready` and the expected build SHA. Coordinate launcher and game compatibility before enforcing account login. The local tests do not provision a host, request an ACME certificate or use a real Discord account.

## API

| Endpoint | Caller and result |
| --- | --- |
| GET /auth/discord/start, GET /auth/discord/callback | Browser OAuth flow. Launcher passes port, state and SHA-256 verifier challenge. Admin sign-in uses mode=web. |
| POST /v1/auth/redeem | One-use handoff code and verifier yield account, session JWT, refresh token and expiry. |
| POST /v1/session, POST /v1/logout | Rotate or revoke a refresh token. Reuse of a revoked token invalidates the account's remaining refresh tokens. |
| GET /v1/me, POST /v1/me/name | Bearer session retrieves the profile or changes its unique display name. Renaming returns fresh credentials. |
| GET /v1/me/matches | Bearer session retrieves the newest 20 results by default, up to 50. `details=1` adds the player's level, CS, build, MVP or ACE badge, finishing place, network protocol and replay file name. |
| GET /v1/me/matches/{id} | Bearer session retrieves the full scoreboard of one of its own matches, with each signed-in player's current name. Other matches answer 404. |
| GET /v1/me/settings, PUT /v1/me/settings | Bearer session loads or saves the game's settings, item builds and Reactor pages for `?channel=main` or `?channel=dev` (separate copies). The body is `{rev, data}`, at most 256 KB; `rev` is the last one the client saw (0 for none), and a 409 returns the newer copy to merge. The service never reads `data`. |
| GET /v1/me/progress | Bearer session retrieves the account's level, XP, Voyager Keys, Credits, unlocked Voyagers, badges, missions, Voyager mastery, skins and newest paid match for `?channel=main` or `?channel=dev` (separate progress). |
| POST /v1/me/unlock | Spends a Voyager Key: body `{voyager}`. 409 without a Key or when the Voyager is already owned. |
| POST /v1/me/badge | Wears a badge the account has: body `{badge}`, or `"none"`. |
| POST /v1/me/skin | Wears a skin the account has: body `{voyager, skin}`, with `skin` empty for the default look. |
| POST /v1/me/buy-skin | Opens a basic skin with Credits: body `{skin}`. |
| POST /v1/me/purchase | Opens a PayPal order for a skin sold for money: body `{skin, agree}`, with `agree` true once the player ticked the box about no money back. Answers `{id, url, state}`, with `url` the page to pay on. See Skins for money. |
| POST /v1/me/return-skin | Gives a skin bought for money back for Credits: body `{skin}`. |
| GET /v1/me/purchase | Says where a purchase (`?id=`) stands: `open`, `declined`, `pending`, `paid`, `closed`, `returned` or `refunded`. The game asks every four seconds while its player pays. |
| GET /pay/done, GET /pay/canceled | Where PayPal sends the player's browser back to. |
| POST /v1/paypal/{channel} | PayPal's webhook for `dev` or `main`. Refused without PayPal's signature. |
| POST /v1/me/style | Wears a title, banner, ward look or map look the account has: body `{kind, id}`, with `id` empty for none. |
| POST /v1/me/swap-mission | Trades an unfinished daily mission for another: body `{mission}`. `missions.daily_swaps` a day. |
| POST /v1/me/test-as-new | DEV channel only: body `{on, reset}` shows the account the game as a new player sees it, and can start its DEV progress over. |
| GET /v1/progression | Public: whether unlocks are on for `?channel=`, the starters, this week's free Voyagers, new ones and the locked list game servers enforce. |
| POST /v1/social | Bearer session says what the player is doing (`{status, map, size, players, seats, protocol, server, open, full}`) and gets their friends, requests, lobby invites and blocked players back; `full` adds players from recent matches. The game calls it every 4 to 40 seconds. |
| POST /v1/social/{action} | One change, answered with the same list: `request` (`{name}` or `{id}`), `accept`, `decline`, `cancel`, `remove`, `block`, `unblock`, `invite`, `dismiss` (all `{id}`), `hidden` (`{on}`), `discord` (the answer's `url` is Discord's permission page) and `discord-off`. |
| GET /v1/profile | Bearer session opens a player's profile for `?channel=` and `?id=` or `?name=` (neither: its own): name, level, badge, title, banner, whether they are friends, and `private`. An open one adds badges, mastery ranks, the five most played Voyagers and the seven newest matches. |
| POST /v1/me/profile | Sets who may open the caller's profile: body `{who}`, `everyone` (the default), `friends` or `me`. |
| GET /v1/drafts | Bearer session gets the player's captain drafts: open ones, and finished ones from the last 30 days. |
| POST /v1/drafts | Starts a captain draft (`{format, best, fearless, timer}`) and answers with it, its six-character `code` included. |
| POST /v1/drafts/{code} | Says the player is there and what they hover (`{hover}`), and gets the draft back. The game asks once a second. |
| POST /v1/drafts/{code}/{action} | One change, answered with the draft: `join`, `ready` (`{ready}`), `choose` (`{choice}`), `lock` (`{game, step, id}`), `result` (`{game, winner}`), `invite` (`{id}`), and `leave` and `dismiss`, answered with `ok`. |
| POST /v1/draft-matches | Allowlisted game servers say they have a captain draft's game: `{code, account, instance, game, bots, playing}`, with `account` the captain who loaded it, or `over` when they let it go. Answers with the lineup, Blue first. |
| POST /v1/reports | Bearer session with `?channel=` reports a player: `{name or id, reason, note, match}`, with `match` the id the game server gave its players, or empty. |
| GET /v1/revoked | Public ban and session invalidation data for game servers. |
| POST /v1/matches | Allowlisted game servers send a UUIDv4 match ID and the game's result dictionary. Duplicate reports return 200, new reports return 201. |
| GET /v1/ranked/me, POST /v1/ranked/queue, /leave, /accept, /pair | Bearer session with `?channel=`: the player's ranked standing, queue, pair, match and last result in one reply, and the actions that change it. See Ranked. |
| POST /v1/ranked/servers | Allowlisted game servers with an empty lobby ask for an unranked match every three seconds. |
| GET /v1/ranked/top | Public top ten of the last rank for a channel. |
| GET /v1/ranked/matches/{id}, POST .../cancel | Allowlisted game servers read a ranked match's seats, or end one that never got going and name who left. |
| POST /v1/crashes | The launcher sends a crash report the player agreed to: `{channel, build, launcher, windows, graphics, memory, exit, log, note}`, at most 64 KB, five a minute and 20 a day per IP. No sign-in, and neither the account nor the IP is stored. |
| GET /admin/crashes | Discord-authenticated crash report list, grouped by crash. Reports are deleted after 90 days, and only the newest 1,000 are kept (`crashes.go`). |
| GET /admin | Discord-authenticated administrative search and account actions. |
| GET /admin/reports | Discord-authenticated list of player reports, with buttons to dismiss them, ban or rename. |
| GET /cup/v1/event, GET /cup/v1/teams | Public tournament signup state and the entered teams (no Discord names). |
| POST /cup/v1/teams | Register a team; returns a private edit token. GET, PUT and DELETE /cup/v1/teams/{id} with that token view, edit and withdraw; POST .../checkin checks in; PUT .../logo uploads a logo. |
| GET /admin/cup | Discord-authenticated tournament signup list: every team, place, players and Discord names, check-in, CSV and teams.json download, open or close signups, remove a team, finalize the field. |

Clients receive JSON error codes and player-readable messages. Authentication endpoints return 503 during setup. The service limits authentication requests to 10 per IP per minute and other routes to 30, except `/v1/social` and `/v1/ranked/` at 150 each because open games ask every few seconds, and `/v1/drafts` at 300 because everyone in a draft asks once a second. Deploy it at the network edge so it sees the game server's actual source IP. Configure proxies and access logs to exclude OAuth query strings, cookies and authorization headers.

## Levels, unlocks and badges

`progression.json` holds every number: XP per match, what a level costs, Keys, the starters, the weekly rotation, and one line per Voyager (`id` as in `data/<id>.tres`, `class`, and `added` for the date a new one arrives, which opens it to everyone for `new_open_days`). `"held": true` keeps a Voyager that is on DEV off LIVE: no free week, no Key. Replace it with an `added` day when that Voyager goes LIVE. `tests/voyager_unlock_smoke.gd` fails when a Voyager is missing. `progression.go` pays XP when a match report arrives and writes every change to `progress_ledger`, so a report sent twice pays once.

- `enforce` turns locked Voyagers on per channel. While it is false for a channel, levels and Keys still count but everything is open.
- `founders_before` is the date unlocks go LIVE (empty: not yet). Accounts made before it keep every Voyager and get the Founder badge.
- Developer and Contributor badges are given on the admin page or with `give-badge`. DEV Tester comes from the Discord role, and the Creator always has it (unless DEV Access is set to Never on the admin page). Creator belongs to the first ID in `ACCOUNTS_ADMIN_DISCORD_IDS`; that account shows no level to anyone. Creators, developers and testers have every Voyager, new ones included.
- Join tickets carry the channel, level, unlocked Voyagers, worn badge, skins, title, banner and ward look, so a game server checks picks without asking the service. A server that hasn't reached the service yet locks nothing.

### Missions, mastery and skins

`rewards.go` holds these, with their numbers in `progression.json`.

- `missions`: each day an account gets `daily_new` missions and keeps up to `daily_waiting` unfinished ones; each pays `daily_xp`. The three weekly ones pay `weekly_keys` together. A mission counts a `metric` from the match report, or, with `different`, how many classes, Voyagers or maps it was done with; `map` or `rotation` narrows which matches count. `daily_swaps` is how many unfinished daily missions an account may trade each day.
- `mastery`: XP earned while playing a Voyager also counts for that Voyager. `ranks` are the totals each rank needs and `rewards` what a rank gives: Credits, or a Voyager title such as `ace:rivet` ("Rivet Ace").
- `skins`: every skin the game has, matching `data/voyager_skins.json` (`tests/voyager_unlock_smoke.gd` checks it). Tier 0 skins open at mastery rank `skin_rank` with their Voyager, or for `skin_credits` Credits. A skin with a `season` is won in that season only, never by mastery or Credits. Never rename an id.
- `season` (`season.go`): one free track. All XP earned while it runs also fills it, `tier_xp` a tier, and a reward is handed over the moment its tier is reached. After the last tier every `bonus.xp` gives `bonus.credits`, again and again. One of the `chapters` opens each week and stays open until the season ends: three missions worth `mission_xp` each, and a reward for finishing all three. `starts` sets the first day per channel; a channel without one has no season. For the next season change `id`, `name`, `starts`, `rewards` and `chapters` (with new mission ids); what players won stays theirs.
- `styles`: every title, banner, ward look and map look, matching `data/cosmetics.json` (names, colors; banner art from `tools/banners/build.py`, map look pictures from `tools/map_looks/capture.tscn`). A title, banner or ward look with the same id as a Deep Space (tier 3) or Flagship (tier 4) skin comes with that skin: it has no entry here, and `stylesOf` in `season.go` gives it to whoever owns the skin.
- The Creator has every cosmetic of every tier on both channels, and so does any account with All Cosmetics turned on (admin page, or `give-cosmetics`). It adds no badge, Voyagers, Keys or level, and turning it off leaves what the account earned. A new kind of cosmetic must ask `everyCosmetic` too. Developers and testers wear every skin on DEV.

## Skins for money

`purchases.go` sells skins of tier 1 to 4 through PayPal. The game opens an order, the player pays on PayPal's page, and the skin is handed over when PayPal says it has the money. The service asks PayPal itself every time; what the browser, the game or a webhook says is only a reason to look.

- `/admin/releases` (`releases.go`) says which skins are out, for LIVE and DEV apart: Off (hidden from players), Coming Later, On, or On from a day. Until someone changes it, every skin is On, except paid ones on LIVE, which are Off. Owners keep a skin whatever its state. `releases.json` holds the planned drops and the skins' names for that page only; a skin missing there is listed under Other Paid Skins or Basic Skins. The game leaves out what isn't in `skins.all` and shows `skins.later` as Coming Later.
- `store` in `progression.json` holds `open` per channel and the price of each tier in US cents. A channel sells nothing until it is open here and has its own PayPal keys. LIVE is closed.
- DEV uses PayPal's sandbox: test accounts, no real money, and the skin is only owned on DEV. Testers own every skin on DEV, so turn on Profile > Play As A New Player to try a purchase.
- Set up a sandbox app at developer.paypal.com (Apps & Credentials, Sandbox) with a webhook to `https://accounts.relaymoba.com/v1/paypal/dev` for `Checkout order approved` and `Payment capture completed, pending, declined, denied, refunded, reversed`. Its client ID, secret and webhook ID are the Actions secrets `PAYPAL_SANDBOX_CLIENT_ID`, `PAYPAL_SANDBOX_SECRET` and `PAYPAL_SANDBOX_WEBHOOK_ID`; all three are needed. Run the Deploy accounts workflow after changing them.
- Players don't get money back in the game. `returns.go` lets them return a skin for Credits instead: `store.credits_per_dollar` for each dollar paid, within `store.return_days`, and only if it was never in an online match (match reports say which skin each player wore).
- If money goes back after a return, the Credits go back too. When they are spent, the newest skins bought with Credits since the return go, and what is still missing leaves the balance below zero. Part of the money takes the same part of the Credits.
- Refund on PayPal's own site. A full refund or a chargeback takes the skin back, a partial refund doesn't. A chargeback won later doesn't return the skin by itself.
- Prices are charged as shown: no sales tax is added at checkout.
- An account's purchases are deleted with it. PayPal keeps its own records of the payments. Orders nobody paid are forgotten after seven days.
- Before LIVE sells anything: a live PayPal app and its keys in `cmd/seal` and the workflow (`paypal.main`), purchase terms and a refund policy on the website, and a line about purchases on the privacy page.

## Friends

`friends.go` keeps friendships, requests and blocks in the database; who is online and lobby invites only in memory, so a restart shows everyone offline for a few seconds.

- Friends see a lobby's address only when it is one of the public servers with a free seat. Any other server takes an invite, which lasts two minutes and ends when the inviter leaves.
- A blocked player isn't told. Their requests are stored but never shown.
- Friends don't depend on `?channel=`, but levels, badges and invites do.

Discord friends: Find Discord Friends in the game sends the player through Discord's permission page for `identify relationships.read`, apart from the launcher's sign-in. The service then reads their Discord friends (`GET /users/@me/relationships`), adds the ones who have a Relay account and forgets the rest: ids of people without an account are never stored. It reads the list again every six hours while the player is online. Someone removed or blocked in the game isn't added again. The Discord refresh token is stored encrypted, and Turn Off deletes it. The scope needs the Social SDK switched on for the app in Discord's developer portal (done 2026-12-22). `DISCORD_FRIENDS=off` hides the button. Install the updated relay-accounts-update script on existing boxes before adding this setting.

## Messages

`messages.go` keeps private messages between friends. The game asks `POST /v1/messages` for what is new every few seconds; `/list`, `/send` and `/seen` belong to one chat.

- Friends only. Removing or blocking a friend ends the chat for both, and becoming friends again starts an empty one. Neither is told.
- 300 characters on one line, four in a row and then one every 1.5 seconds, 1000 a day.
- Messages are stored encrypted with the service's token key and deleted after 30 days (hourly in `main.go`), or with either account.
- A report with `messages: true` copies the last 20 between the two into `report_messages`. Nobody can read messages any other way: `/admin/reports` shows only that copy, and it is deleted 30 days after the report was handled.
- Messages don't depend on `?channel=`. `can_read` is false for a friend whose game never asked for messages, so the sender hears that they need to update.

## Profiles

`profiles.go` answers with another player's profile. What each player chose in `profile_privacy` holds on both channels. On LIVE every profile is private to others until `open_profiles.main` in `progression.json` is true: turn it on with the LIVE patch that brings Who Can See My Profile, not before. To someone they blocked, a profile looks the same as one set to `me`, so the blocked player isn't told. The Creator's profile has no level and no mastery. Match ids and replay names are never sent, because a scoreboard is only for those who played in the match. The privacy page on the website says what others can see: keep the two the same.

## Captain drafts

`drafts.go` runs live drafts between two players (Collection > Draft Tool > Captain Draft). The first two people with a code are the captains, anyone after them watches. The service keeps the turn order, the clocks and the Fearless locks, and never tells anyone what a captain hovers.

- The order has to match the game's tournament draft: `testdata/draft_order.json` is checked by `drafts_test.go` and by `tests/captain_draft_smoke.gd`. Change bans or timers in `data/draft_rules.gd` and here together.
- Drafts live in the `drafts` table and are saved on every change, so a restart only gives the current turn its time back. An open draft is kept for 24 hours after its last change, a finished one for 30 days.
- A captain who is silent for ten seconds lost the connection: the clock waits up to two minutes a game for them. When both are gone it waits until both are back.
- A game server that loads a drafted game (`net/loaded_draft.gd`) repeats `/v1/draft-matches` every 20 seconds. The draft's `match` tells everyone in it that a lobby or match is open, and goes away after 50 seconds without news. It is only kept in memory.
- The match report's `captain_draft` (`{code, game, by, present}`) settles the game: at once when both captains are in `present`, otherwise as the claim of the one who was there. It is taken out before the report is stored.
- Both captains need the same `?channel=`; on `dev` they need the DEV Tester role, like the queues.

## Player reports

`reports.go` keeps what players send from Report A Player. An administrator reads them at `/admin/reports`, grouped by the reported player, and picks Dismiss, Ban or Force Rename. Nothing penalizes anyone by itself, and the reported player isn't told.

- Reasons: `chat`, `away`, `griefing`, `cheating`, `name`, `other`. A note of up to 300 characters is optional. Ten reports a day per player, and one per player and match.
- In a match, the game server gives signed-in players its id and the accounts of the others who signed in; only those can be reported. The report names that match, and the page shows how the reported player did, whether they left, and what they typed once the result arrives. If either of them wasn't in it, the report loses the match. A leaver whose seat went to someone else is listed in the result's `replaced`. From the friends list, a report gets the last match the two shared in the past week, if any.
- Game servers send the typed chat of a match with its result. It is stored apart from the result and deleted after 14 days. If someone in that match was reported, it stays until 30 days after the last of those reports was handled. The game server sends results-screen chat separately, and the service adds it to the same transcript.

## Account administration

Run the CLI as the service user with the same state directory, for example `sudo -u relay-accounts /usr/local/bin/relay-accounts admin list`.

```text
admin list [search]
admin ban ACCOUNT 1d|7d|30d|permanent REASON
admin unban ACCOUNT
admin rename ACCOUNT DISPLAY NAME
admin signout ACCOUNT
admin give-badge ACCOUNT developer|contributor [WORK]
admin take-badge ACCOUNT developer|contributor
admin give-cosmetics ACCOUNT
admin take-cosmetics ACCOUNT
admin rotate-key
```

Deleting an account is on the admin page only, because just the running service knows who is in a queue: type the player's display name next to Delete Account. Check that the request comes from the Discord account it names. It removes every row that names the account (`delete.go` finds the tables through their foreign keys, so a new table needs `REFERENCES accounts(id)`), takes its id out of the stored match results and deletes its chat lines. Matches stay for the others who played them. It refuses while the player is in a queue, a party or a match, while a ban runs, and for the Creator. `admin.log` keeps the id. Daily backups lose the account when they expire. Playtest notes, Feedback posts, crash reports, replays and tournament signups aren't tied to an account: remove those by hand when the player asks.

Changes are recorded in `admin.log`. Grant or remove Discord admin IDs in the environment file. The admin flag updates at sign-in. Signing key rotation retains older public keys for existing sessions. The running service loads the new signer within 30 seconds or on SIGHUP. Publish refreshed public keys for game servers before relying on the new signer.

SQLite uses WAL. After 09:00 UTC the service makes an online snapshot for the day and retains the newest 14 in `backups/`, compressed as `accounts-<day>.db.gz` (unpack one with `gunzip -k`; backups from before this change are plain `.db` files). Expired short-lived sign-in rows are cleaned hourly. Refresh records are kept for seven days after expiry for reuse detection. Restore a database snapshot with the service stopped into a clean state directory, retaining the original host keys and keeping the database and key material accessible only to the service user.

## Ranked

Every ranked number lives in `ranked.json`: ranks, placements, queue limits, penalties, hours, season and rewards. Code: `ranked_rating.go` (ratings, ranks, seasons), `ranked.go` (queue, accept, pairs, results). The game's side is in `net/ranked_match.gd` and `data/ranked_rules.tres`.

Ranked ships closed. A channel takes players only when all three are true:

1. `channels.<name>.open` is true.
2. `channels.<name>.lobby` is the lobby service of a match server, such as `http://203.0.113.5:7780`. This service asks it for one match per ten accepted players.
3. The Actions secret `RANKED_LOBBY_KEY` holds that server's `LOBBY_EVENT_KEY`. It is sealed like `DISCORD_CLIENT_SECRET`.

That server also needs its IP in `ACCOUNTS_SERVER_IPS`, `ACCOUNTS_MODE=required`, and its public address in `ACCOUNTS_AUDIENCE`. In its `/etc/moba/lobby.env`, `RANKED_HOST=true` lifts the one-match limit of the small LIVE and DEV servers, and `MAX_MATCHES` sets how many matches its processor can carry, plus one for its always-on match.

### Unranked

The unranked queue shares the code, the endpoints and the accept step (`{"mode": "unranked"}` in `POST /v1/ranked/queue`). Its numbers are under `unranked` in `ranked.json`: parties of up to five, no rank and no points, and bots in the empty seats once someone has waited `bots_after_seconds` and `min_players` are there. Matches are stored with season 0, and full ones move only the hidden rating that also gives newcomers to ranked their start. Leaving or not accepting costs a short wait.

It needs no rented server and no lobby key. The always-on LIVE and DEV servers take the matches (`net/queue_host.gd`) as soon as they run with `ACCOUNTS_MODE=required`, have their public address in `ACCOUNTS_AUDIENCE` and their IP is in `ACCOUNTS_SERVER_IPS`. `--unranked-queue` lets any other server do it, and `--unranked-queue=false` keeps one out. While nobody is in its lobby it asks for work, plays one match and restarts. While the players of a found match accept, that server is held for them and refuses everyone else. Its lobby is otherwise open for custom matches; if players in the queue wait for the server, a lobby that doesn't start gets two minutes.

When players wait and no server is free, this service can rent more; see Extra match servers.

To open it on a channel, set `channels.<name>.unranked` to true. Players then see Play > Unranked, and Play > Online becomes Custom Match.

The queues and parties live in memory, so an update of this service empties the queue; running matches, ratings and penalties are in the database. A match server asks for its seats again every half minute. When it stays quiet for `silent_seconds`, or has no result after `result_minutes`, the match counts for nobody and its players can queue again; a late report is still accepted. To start a new season raise `season.number`: ratings move part of the way back to the middle, placements start over and the finished season's rewards are paid once through the progress ledger.

## Extra match servers

One small server holds one full 5v5. When the unranked queue needs more, this service rents servers at Vultr by the hour and deletes them again (`extra_servers.go`). It ships switched off. Renting needs both:

1. The Actions secret `VULTR_API_KEY`, sealed like `DISCORD_CLIENT_SECRET`. A Vultr key can do anything its user can, so use a sub-user that may only view, deploy and manage servers, and allow only this server's IP in the key's Access Control.
2. A limit above zero for the channel in `extra_servers.max` (`ranked.json`).

How it works:

- A server is ordered once the waiting players have needed one more than there are for `wait_seconds`. At least `unranked.min_players` must wait.
- It installs itself with `deploy/server/cloud-init-extra.sh`, which must be on the channel's branch (or in the storage, once that is in use), together with a published build. It may report as soon as its address is known; it needs no line in `ACCOUNTS_SERVER_IPS`.
- It only plays matches from the queue: everybody else is refused. The always-on servers get matches first.
- Vultr bills every hour begun, so a free server stays until minute `remove_at_minute` of its paid hour and is deleted then if nobody waits. It is never deleted while a match is live or being accepted.
- One that isn't up after `boot_minutes`, or is neither free nor sends anything about a match for `lost_minutes`, is deleted too. The next order waits `retry_minutes` after a failure.
- No new server is ordered once this month's hours reach `month_dollars`. A free server is then deleted at the end of its paid hour even if players wait. Only matches still being played can take the total above it.
- Every five minutes the list is compared with Vultr's. Only servers whose label is on our list, or that have both the tag `relay-extra` and such a label, are ever deleted.

`/admin/servers` shows each one with how long it took to start, its hours and its cost, and has a button that rents one DEV server as a test. The test button needs the key but not the limit. Set `dollars_per_hour` together with `plan`; it is only used for these sums. Replays and logs of an extra server are deleted with it.

To switch off, set `max` to 0: running servers finish and go. Keep the key until the page shows none left, because without it this service can't delete them.

## Tournament signups

The Delta Cup signup page (relaymoba.com/tournament) talks to `/cup/` on this service, so signups need no separate server. Event name, berth count, signup deadline (roster lock), first match and check-in window live in `cup.json`; change them there. Signups stay closed until an admin presses Open Signups at `/admin/cup` (or `cup.json` sets `"open": true`). The first `cap` teams hold berths and the rest wait; the waitlist moves up when a team withdraws or is removed. After the deadline, Finalize The Field gives the berths to checked-in teams in signup order, draws Stage 1 at random and downloads teams.json for the bracket service.

Each signup, roster edit, withdrawal, waitlist promotion and check-in is posted to a private Discord channel when the Actions secret `SIGNUP_WEBHOOK` holds that channel's webhook URL (Channel settings, Integrations, Webhooks, Copy Webhook URL). It is sealed with the Discord credential like `DISCORD_CLIENT_SECRET`, so only the host can read it. Messages include players' Discord usernames, so use a channel only admins can see. The last message sent is recorded in the database, so a restart or a Discord outage delays messages without dropping any. Signup data is in `accounts.db` (backed up daily with the accounts); logos are in `cup-logos/`.
