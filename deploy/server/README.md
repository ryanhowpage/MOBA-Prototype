# Dedicated server on a VPS

The live server runs on a Vultr Cloud Compute instance in Chicago (Ubuntu 24.04,
1 vCPU / 2 GB) at the address in `live-host.txt`. It runs one copy of the
headless server, built from `main`. BETA has its own separate box (see "BETA test server" below).


Players join with **Join** in the main menu and `IP:7777`.

## How a deploy works

`.github/workflows/deploy-server.yml` exports the Linux build ("Linux" preset),
runs `tests/server_smoke.tscn` against it. Pushes to `main` stop there: the
live server is frozen until Ryan says go. Running the workflow by hand
(Actions → Deploy server → Run workflow) also publishes the build to `server/main/` in the
public-read launcher bucket (`publish-to-storage.sh`; the GitHub release
`server-main` is still written too). The GitHub repository is private, so the
servers never read from GitHub.
On the VPS, the timer `moba-update@main.timer` checks the bucket every
two minutes. When the checksum changes, `moba-update` downloads the build,
checks its checksum, and runs `moba-deploy`, which:

1. waits (up to 15 minutes) while a match has players in it,
2. keeps the old build as `MOBA.x86_64.previous` and restarts the service,
3. checks the server prints `listening on UDP` within 30 seconds,
4. rolls back to the previous build if it does not. That build is marked
   failed and is not retried until a newer one is published.

Players sitting in the lobby (no match started yet) are not counted, because the
server only logs player counts during a match, so a deploy can drop a lobby.

The server pulls builds itself, so no SSH access is needed. Publishing needs the
Actions secrets `RELAY_S3_ENDPOINT`, `RELAY_S3_BUCKET`, `RELAY_S3_ACCESS_KEY` and
`RELAY_S3_SECRET_KEY` (the launcher bucket keys). Every run on `main` also
publishes `deploy/server/*` to `server/setup/`, which the cloud-init scripts and
`moba-setup-refresh` download.
You can also run the workflow by hand (Actions → Deploy server → Run workflow).

## First-time setup of a new VPS

Easiest: when creating the Vultr instance, paste `cloud-init.sh` into **User Data**
(or pass it as `user_data` through the API). It downloads these files from `main`
and runs `setup-vps.sh` on first boot; the log is `/var/log/moba-cloud-init.log`.
After that, put the IP in `live-host.txt` to run the Check servers workflow.

By hand instead:

Create the instance with an admin SSH key, then as root:

```sh
scp deploy/server/* root@IP:/root/moba-setup/
ssh root@IP 'cd /root/moba-setup && bash setup-vps.sh "ssh-ed25519 AAAA... admin"'
```

`setup-vps.sh` creates the `moba` user, `/opt/moba/main`, the systemd
units `moba-server@.service` and `moba-update@.{service,timer}`, `/etc/moba/main.env` (kept if they already
exist), a sudoers rule that only lets `moba` restart the game service, and
opens UDP 7777 in ufw. The timer installs the current build within a couple of minutes.

## Day to day

```sh
sudo systemctl status moba-server@main
journalctl -u moba-server@main -f        # live log
sudo nano /etc/moba/main.env             # map, team size, max players
sudo systemctl restart moba-server@main  # apply env changes
journalctl -u moba-update@main           # what the updater installed, and when
sudo systemctl start moba-update@main    # check for a new build right now
```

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
scp -r moba@149.28.122.181:/opt/moba/main/playtest_reports .
# Or read them on the server:
ssh moba@149.28.122.181 'cat /opt/moba/main/playtest_reports/*.txt'
journalctl -u moba-server@main | grep "playtest note"   # one line per note
```

To start fresh for the next session, move the folder away (the server makes a
new one): `mv /opt/moba/main/playtest_reports ~/playtest_reports_$(date +%F)` (as moba).

## BETA test server

A second, separate Vultr instance runs the BETA build so it can be tested
without Ryan's PC. It never shares a machine with LIVE.

- **Create it:** a new instance (Chicago, Ubuntu 24.04) with these two lines as
  Cloud-Init User-Data:

  ```
  #!/bin/bash
  curl -fsSL https://ewr1.vultrobjects.com/relay-updates/server/setup/cloud-init-beta.sh | bash
  ```

  Then put its IP in `beta-host.txt`.
- **Update it:** run the *Deploy BETA server* workflow with the BETA branch or
  commit (`deploy-beta-server.yml`, input `ref`). It builds, smoke tests and
  publishes to `server/beta/` in the launcher bucket; the box installs it within about two
  minutes (it waits for a match in progress to end).
- **Check it:** run *Check BETA server* (`check-beta-server.yml`) with the
  same `ref`; a client from that branch joins UDP 7778.
- **On the box:** the instance is `beta` (`moba-server@beta`, `/opt/moba/beta`,
  `/etc/moba/beta.env`). `~/playtest-monitor.sh` (see its header) watches
  that instance during a playtest.
- **Replays:** `beta.env` sets `EXTRA_ARGS=--record --replay-share
  --replay-keep=200`. Every match is saved to
  `/home/moba/.local/share/godot/app_userdata/Ryan's Relay BETA/replays/`
  (the newest 200 are kept), and players download them from the BETA client
  (Multiplayer > Replays > *Get replays from the BETA server*) over TCP 7778.
  Downloads need a BETA build with replay sharing; an older build ignores
  the options it doesn't know (one with replays still records).
- **Changing its setup:** the BETA box's settings, service file and firewall
  rules come from `deploy/server/` on `main` (`beta.env` is replaced on each
  run, so edit it in the repository, not on the box). After a change merges,
  apply it without root:

  ```sh
  ssh moba@<BETA IP> 'touch /opt/moba/beta/refresh-setup'
  ```

  A root service (`moba-setup-refresh`) then re-runs `cloud-init-beta.sh` from
  `main` and restarts the game server; the log is `/var/log/moba-cloud-init.log`
  (`journalctl -u moba-setup-refresh`). This means whatever is on `main` under
  `deploy/server/` runs as root on the BETA box when asked. LIVE has no such
  service.
