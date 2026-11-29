# Dedicated server on a VPS

The live servers run on a Vultr Cloud Compute instance in Chicago (Ubuntu 24.04,
1 vCPU / 2 GB). Two copies of the headless server run side by side:

| Instance | Port (UDP) | Deployed from |
| --- | --- | --- |
| `main` | 7777 | every push to `main` |
| `beta` | 7778 | every push to a `beta/**` branch |

Players join with **Join** in the main menu and the server's `IP:port`.

## How a deploy works

`.github/workflows/deploy-server.yml` exports the Linux build ("Linux" preset),
runs `tests/server_smoke.tscn` against it, then publishes it to the GitHub
release `server-main` or `server-beta` (prereleases, not meant for players).
On the VPS, the timer `moba-update@<instance>.timer` checks that release every
two minutes. When the checksum changes, `moba-update` downloads the build,
checks its checksum, and runs `moba-deploy`, which:

1. waits (up to 15 minutes) while a match has players in it,
2. keeps the old build as `MOBA.x86_64.previous` and restarts the service,
3. checks the server prints `listening on UDP` within 30 seconds,
4. rolls back to the previous build if it does not. That build is marked
   failed and is not retried until a newer one is published.

Players sitting in the lobby (no match started yet) are not counted, because the
server only logs player counts during a match, so a deploy can drop a lobby.

The server pulls builds itself, so the workflow needs no secrets or SSH access.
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

`setup-vps.sh` creates the `moba` user, `/opt/moba/{main,beta}`, the systemd
units `moba-server@.service` and `moba-update@.{service,timer}`, `/etc/moba/{main,beta}.env` (kept if they already
exist), a sudoers rule that only lets `moba` restart those two services, and
opens UDP 7777 and 7778 in ufw. The timers install the current builds within
a couple of minutes (run the workflow once for `beta` if no beta build exists yet).

## Day to day

```sh
sudo systemctl status moba-server@main
journalctl -u moba-server@main -f        # live log
sudo nano /etc/moba/main.env             # map, team size, max players
sudo systemctl restart moba-server@main  # apply env changes
journalctl -u moba-update@main           # what the updater installed, and when
sudo systemctl start moba-update@main    # check for a new build right now
```
