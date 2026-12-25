# Dedicated server on a VPS

The live server runs on a Vultr High Frequency instance in Chicago (`relay-live`,
Ubuntu 24.04, 1 vCPU / 2 GB) at the address in `live-host.txt`. It runs one match built from `main`. DEV has its own separate box (see "DEV test server" below).

Players join with **Join** in the main menu and `IP:7777`.

## How a deploy works

`.github/workflows/deploy-server.yml` exports the Linux build ("Linux" preset),
and runs `tests/server_smoke.tscn` against it. A push to `main` stops there, so
merging never changes the live server. On Ryan's go, running the workflow by hand on `main`
(Actions → Deploy server → Run workflow) also publishes the build to the GitHub
release `server-main` (a prerelease, not meant for players) and to the servers'
storage (next section).
On the VPS, the timer `moba-update@main.timer` checks for a new build every
two minutes. When the checksum changes, `moba-update` downloads the build,
checks its checksum, atomically replaces the binary, and asks the running matches
to drain. Players in the lobby and spectators can finish their sessions. The
timer resumes the health check if the default match is still busy after 15 minutes.
A failed health check restores the previous binary and marks the release failed.

The server pulls builds itself, so the workflow needs no SSH access.

## Where servers download from

GitHub only gives files to a server that isn't signed in while the repository is
public. So every server build, and the setup files in this folder, are also
copied to the launcher's storage by `tools/server_publish.py`. They sit under an
address nobody can guess. Treat it like a password: don't commit it or post it. To see it:

```sh
python tools/server_publish.py base
```

- **Moving a server over:** run this once on it, as root. It replaces the update
  script and its settings, doesn't restart the game server, and changes nothing
  if the storage doesn't hold the build the server is running.

  ```sh
  A=<the address>
  curl -fsSL $A/setup/main/use-storage.sh | bash -s -- $A
  ```

- **Until then** a server keeps reading the GitHub releases. To go back:
  `rm /etc/moba/update.env` (works only while the repository is public).
- **Setup files** are copied by `publish-server-setup.yml`: main's to `setup/main/`,
  DEV's to `setup/dev/`.
- **Replacing the storage keys** changes the address. First save the old code as
  the Actions secret `RELAY_SERVER_CODE`, or the servers stop getting updates.

## First-time setup of a new VPS

Easiest: when creating the Vultr instance, paste `cloud-init.sh` into **User Data**
(or pass it as `user_data` through the API), with `MOBA_FILES` in it set to the
address above. It downloads `main`'s setup files
and runs `setup-vps.sh` on first boot; the log is `/var/log/moba-cloud-init.log`.
After that, put the IP in `live-host.txt` to run the Check servers workflow.

By hand instead:

Create the instance with an admin SSH key, then as root:

```sh
scp deploy/server/* root@IP:/root/moba-setup/
ssh root@IP 'cd /root/moba-setup && bash setup-vps.sh "ssh-ed25519 AAAA... admin"'
```

`setup-vps.sh` creates the `moba` user and the instance directory. It installs systemd
units for the default match, lobby, extra matches and updates. It keeps existing LIVE settings,
grants service-control permissions for the configured units, and opens the default
UDP port and the match directory ports in ufw. The timer installs the current build within a couple of minutes.

## Day to day

```sh
sudo systemctl status moba-server@main
journalctl -u moba-server@main -f        # live log
sudo nano /etc/moba/main.env             # map, team size, max players
sudo systemctl restart moba-server@main  # apply env changes
journalctl -u moba-update@main           # what the updater installed, and when
sudo systemctl start moba-update@main    # check for a new build right now
```

## Player accounts on LIVE

`/etc/moba/main.env` stays as it is when builds and setup files change, so accounts are switched on the box itself, as root:

```sh
# Once, to install the command:
curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server/accounts-mode.sh -o /usr/local/sbin/moba-accounts && chmod 755 /usr/local/sbin/moba-accounts

moba-accounts            # what is on now
moba-accounts optional   # players may sign in; guests can still play
moba-accounts required   # everyone has to sign in (the 5v5 queue needs this)
moba-accounts off        # nobody signs in
```

It restarts the server, which takes under a minute, and refuses while anyone is on it, while a match runs on another port or while a new build is being installed. If the server doesn't come up with the new setting, it puts the old one back. `python3 deploy/server/test_accounts_mode.py` tests it on a made-up box.

## Reading playtest notes

Players press **F3** in a match to send a short note with a screenshot. The
server saves them in `/opt/moba/main/playtest_reports` (next to the server
build, so deploys keep them): one `.txt` and one `.jpg` per note, every note in
`notes.jsonl`, and `index.html` listing them all, newest first, with their
screenshots. Each note says who sent it, their Voyager, team, map, match clock
and both builds.

```sh
# Copy them all to your PC (PowerShell or any terminal), then open index.html.
# Log in as moba with the admin key setup-vps.sh installed (add -i <key file>
# if it isn't your default key):
scp -r moba@64.177.8.184:/opt/moba/main/playtest_reports .
# Or read them on the server:
ssh moba@64.177.8.184 'cat /opt/moba/main/playtest_reports/*.txt'
journalctl -u moba-server@main | grep "playtest note"   # one line per note
```

To start fresh for the next session, move the folder away (the server makes a
new one): `mv /opt/moba/main/playtest_reports ~/playtest_reports_$(date +%F)` (as moba).

## DEV test server

A second, separate Vultr instance runs the DEV build so it can be tested
without Ryan's PC. It never shares a machine with LIVE.

- **Create it:** a new instance (Chicago, Ubuntu 24.04) with these three lines as
  Cloud-Init User-Data:

  ```
  #!/bin/bash
  export MOBA_FILES=<the address above>
  curl -fsSL $MOBA_FILES/setup/main/cloud-init-beta.sh | bash
  ```

  Then put its IP in `beta-host.txt`.
- **Update it:** every DEV merge that changes the game runs *DEV update* (`dev-daily-publish.yml`), which publishes the server and the launcher build for the newest DEV commit. It also checks once a day at 11:00 UTC. For a manual deploy, run the *Deploy DEV server* workflow with the DEV branch or
  commit (`deploy-beta-server.yml`, input `ref`). It builds, smoke tests and
  publishes to the release `server-beta`; the box installs it within about two
  minutes (it waits for a match in progress to end).
- **Check it:** run *Check DEV server* (`check-beta-server.yml`) with the
  same `ref`; a client from that branch joins UDP 7778.
- **On the box:** the instance is `beta` (`moba-server@beta`, `/opt/moba/beta`,
  `/etc/moba/beta.env`). `~/playtest-monitor.sh` (see its header) watches
  that instance during a playtest.
- **Replays:** `beta.env` sets `EXTRA_ARGS=--record --replay-share
  --replay-keep=200`. Every match is saved to
  `/home/moba/.local/share/godot/app_userdata/Ryan's Relay BETA/replays/`
  (the newest 200 are kept), and players download them from the DEV client
  (Play > Online > Replays > **Get Replays From The DEV Server**) over TCP 7778.
  Downloads need a DEV build with replay sharing; an older build ignores
  the options it doesn't know (one with replays still records).
- **Changing its setup:** the DEV box's settings, service file and firewall
  rules come from `deploy/server/` on `main` (`beta.env` is replaced on each
  run, so edit it in the repository, not on the box). After a change merges,
  apply it without root:

  ```sh
  ssh moba@<DEV IP> 'touch /opt/moba/beta/refresh-setup'
  ```

  A root service (`moba-setup-refresh`) then re-runs `cloud-init-beta.sh` from
  `main` and installs the service settings; the log is `/var/log/moba-cloud-init.log`
  (`journalctl -u moba-setup-refresh`). This means whatever is on `main` under
  `deploy/server/` runs as root on the DEV box when asked. LIVE has no such
  service.

## Event (tournament) server

A third, separate Vultr instance hosts tournaments such as the Delta Cup
(March 2027). It is planned as **CPU Optimized, 8 vCPU / 16 GB** (dedicated
vCPU, $0.238/h or $160/mo) in Chicago, and is switched on only for events.
It never shares a machine with LIVE or DEV.

- **Create it:** a new instance (Chicago, Ubuntu 24.04, CPU Optimized
  8 vCPU / 16 GB) with these three lines as Cloud-Init User-Data:

  ```
  #!/bin/bash
  export MOBA_FILES=<the address above>
  curl -fsSL $MOBA_FILES/setup/main/cloud-init-event.sh | bash
  ```

  Then put its IP in `event-host.txt`.
- **Locked build:** the box installs only what is published as the event
  build, and only the *Deploy event server* workflow
  (`deploy-event-server.yml`, run by hand with input `ref`) publishes there.
  Merges to main or DEV and LIVE deploys never change it. Lock a build by
  tagging the commit the players' client is on (for example
  `event-delta-cup-2027`) and running the workflow with that tag. The
  server and the players' client must have the same protocol, so lock it
  from main at the client version players have, and hold main's protocol
  steady during event week.
- **On the box:** the instance is `event` (`moba-server@event`,
  `/opt/moba/event`, `/etc/moba/event.env`), default match UDP 7777 on The
  Delta, lobby service TCP 7780, extra matches UDP 7781-7796.
- **Settings:** `event.env` lives in the repository and replaces the box's
  copy whenever `cloud-init-event.sh` runs (as root, it is safe to rerun).
  `LOBBY_MAX_MATCHES` in it becomes `MAX_MATCHES` in `/etc/moba/lobby.env`;
  it allows 10 processes. Four finished Cup lobbies can drain while four
  new games play alongside the default match, with one slot spare. The 16
  extra UDP ports cover the nine possible extra processes. A finished event
  series closes after 60 seconds empty. Unfinished series keep the normal timeout.
- **Capacity test:** first boot puts `server_capacity.sh` in
  `/home/moba`. With no players on the box:

  ```sh
  sudo -u moba bash -c 'cd ~ && bash server_capacity.sh --max 10 --out ~/capacity.json'
  ```

  Check the result against the number of simultaneous live games, allowing
  headroom for players and spectators. The process cap also includes idle
  lobbies between rounds.
- **Replays:** `event.env` records every match and shares the newest 500
  on TCP 7777.

## Match directory

The default match keeps its usual UDP port (7777 on LIVE, 7778 on DEV).
Read the JSON directory with `curl http://localhost:7780/v1/matches`. Each
row gives the match port, map, team size, phase, build, protocol and occupancy.
Extra matches listen on UDP 7781 through 7796 and exit after five idle minutes.
They record replays in the usual directory. The default process serves downloads.

The match cap includes the default match. LIVE and DEV enforce one match
even on hosts with an older directory service. The timer replaces only the
game binary. Before publishing status, the default server reserves the extra
ports with the directory's existing drain markers in /run/moba. It restores
missing markers on each status refresh and refuses extra launches. Existing
matches drain normally. An old directory can still report its prior numeric
cap, but cannot allocate the reserved ports. Event servers retain their own
configured cap. At 60 Hz, a
5v5 match uses about 0.65 to 0.7 of a core, so a 1 vCPU box (LIVE, DEV) holds
one match cleanly (performance audit, 12/12; the 12/9 figure of 0.34 core per
match was measured at 30 Hz). Changing that ceiling requires updating both
the game and directory policies after a capacity test on a larger host.


During an update, existing players and spectators finish on their current build.
While a match drains, returning players and spectators can reconnect, but newcomers cannot join. The timer checks the default service's
new invocation before recording the release as healthy. A pending checksum in
the instance directory identifies an update still awaiting that check. Extra
matches stop after draining and use the new executable on their next allocation.

Run `tools/loadtest/server_capacity.sh --max 6 --out capacity.json` on the
server as moba while the default lobby is empty. It stops if that changes.
The result measures bots-only capacity with recording disabled.
