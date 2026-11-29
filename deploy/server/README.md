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
runs `tests/server_smoke.tscn` against it, then copies it to the VPS and runs
`moba-deploy <instance> <binary>`. That script:

1. waits (up to 15 minutes) while a match has players in it,
2. keeps the old build as `MOBA.x86_64.previous` and restarts the service,
3. checks the server prints `listening on UDP` within 30 seconds,
4. rolls back to the previous build if it does not.

Players sitting in the lobby (no match started yet) are not counted, because the
server only logs player counts during a match, so a deploy can drop a lobby.

The deploy step is skipped until both repository secrets exist:

- `DEPLOY_HOST`: the VPS's IP address
- `DEPLOY_SSH_KEY`: the private half of the deploy key (never commit it)

You can also run the workflow by hand (Actions → Deploy server → Run workflow).

## First-time setup of a new VPS

Easiest: when creating the Vultr instance, paste `cloud-init.sh` into **User Data**
(or pass it as `user_data` through the API). It downloads these files from `main`
and runs `setup-vps.sh` on first boot; the log is `/var/log/moba-cloud-init.log`.

By hand instead:

Create the instance with the deploy public key, then as root:

```sh
scp deploy/server/* root@IP:/root/moba-setup/
ssh root@IP 'cd /root/moba-setup && bash setup-vps.sh "ssh-ed25519 AAAA... ryans-relay-deploy"'
```

`setup-vps.sh` creates the `moba` user, `/opt/moba/{main,beta}`, the systemd
unit `moba-server@.service`, `/etc/moba/{main,beta}.env` (kept if they already
exist), a sudoers rule that only lets `moba` restart those two services, and
opens UDP 7777 and 7778 in ufw. Then run the workflow once for each instance.

## Day to day

```sh
sudo systemctl status moba-server@main
journalctl -u moba-server@main -f        # live log
sudo nano /etc/moba/main.env             # map, team size, max players
sudo systemctl restart moba-server@main  # apply env changes
```
