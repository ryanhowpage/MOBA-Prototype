#!/usr/bin/env bash
# One-time setup of a fresh Ubuntu 24.04 server (a Vultr instance) for
# Ryan's Relay. Run as root from this folder:
#   sudo bash setup-vps.sh ["<admin public key>"] [main|beta|event]
# It creates the `moba` user (the servers and updates run as it), the build folder
# /opt/moba/<instance>, the settings /etc/moba/<instance>.env,
# installs the moba-server@ systemd service and the moba-update@ timers that
# pull new builds, lets `moba` restart only the game service, and
# opens SSH plus the instance's UDP port in the firewall.
# A box runs one instance: LIVE is `main` (UDP 7777, the default), the BETA
# test server is `beta` (UDP 7778) on its own, separate box, and the
# tournament box is `event` (UDP 7777, a locked build). The other instances are switched off here, so they never share a
# machine.
# Safe to run again: it keeps existing settings files.
set -euo pipefail
cd "$(dirname "$0")"
PUBKEY="${1:-}"
INST="${2:-main}"
case "$INST" in main) OTHERS="beta event";; beta) OTHERS="main event";; event) OTHERS="main beta";; *) echo "instance must be main, beta or event"; exit 2;; esac
PORT=$(grep -E '^PORT=' "$INST.env" | cut -d= -f2)

id moba >/dev/null 2>&1 || useradd --create-home --shell /bin/bash moba
install -d -o moba -g moba -m 755 /opt/moba /opt/moba/$INST
install -d -m 755 /etc/moba
for inst in $INST; do
	# MOBA_ENV_FROM_REPO=1 (the BETA box) replaces the settings with the repository's.
	if [ ! -f /etc/moba/$inst.env ] || [ "${MOBA_ENV_FROM_REPO:-}" = 1 ]; then
		install -m 644 $inst.env /etc/moba/$inst.env
	fi
done
# Where the update timer gets builds (see update-instance.sh). A rerun without it keeps the box's address.
if [ -n "${MOBA_FILES:-}" ]; then
	update_tmp=$(mktemp /etc/moba/update.env.XXXXXX)
	printf 'MOBA_FILES=%s\n' "$MOBA_FILES" > "$update_tmp"
	chgrp moba "$update_tmp"
	chmod 640 "$update_tmp"
	mv -T "$update_tmp" /etc/moba/update.env
fi
install -m 644 moba-server@.service /etc/systemd/system/moba-server@.service
install -m 755 moba-lobby.py /usr/local/bin/moba-lobby
install -m 755 moba-match.sh /usr/local/bin/moba-match
install -m 644 moba-match@.service moba-lobby.service /etc/systemd/system/
install -m 644 moba-tmpfiles.conf /etc/tmpfiles.d/moba.conf
systemd-tmpfiles --create /etc/tmpfiles.d/moba.conf
if [ ! -f /etc/moba/lobby.env ] || [ "$INST" = beta ] || [ "${MOBA_ENV_FROM_REPO:-}" = 1 ]; then
	# Preserve the event credential when refreshing the instance settings.
	lobby_tmp=$(mktemp /etc/moba/lobby.env.XXXXXX)
	sed -e "s/^INST=.*/INST=$INST/" -e "s/^DEFAULT_PORT=.*/DEFAULT_PORT=$PORT/" lobby.env >"$lobby_tmp"
	sed -n '/^RESULTS_DIR=/p' "/etc/moba/$INST.env" >>"$lobby_tmp"
	if [ -f /etc/moba/lobby.env ]; then
		sed -n '/^\(LOBBY_EVENT_KEY\|RANKED_HOST\)=/p' /etc/moba/lobby.env >>"$lobby_tmp"
	fi
	chgrp moba "$lobby_tmp"
	chmod 640 "$lobby_tmp"
	mv "$lobby_tmp" /etc/moba/lobby.env
	# An instance may set its own match cap (event.env does: a bigger box).
	CAP=$(sed -n 's/^LOBBY_MAX_MATCHES=//p' "$INST.env")
	if [ -n "$CAP" ]; then
		sed -i "s/^MAX_MATCHES=.*/MAX_MATCHES=$CAP/" /etc/moba/lobby.env
	fi
fi
install -m 755 deploy-instance.sh /usr/local/bin/moba-deploy
install -m 755 update-instance.sh /usr/local/bin/moba-update
install -m 644 moba-update@.service /etc/systemd/system/moba-update@.service
install -m 644 moba-update@.timer /etc/systemd/system/moba-update@.timer

# The deploy user may restart the game servers and read their logs, nothing else.
cat > /etc/sudoers.d/moba-deploy <<SUDO
moba ALL=(root) NOPASSWD: /usr/bin/systemctl restart moba-server@$INST, /usr/bin/systemctl start moba-server@$INST, /usr/bin/systemctl stop moba-server@$INST
SUDO
for port in $(seq 7781 7796); do
	for verb in start stop restart; do
		echo "moba ALL=(root) NOPASSWD: /usr/bin/systemctl $verb moba-match@$port" >> /etc/sudoers.d/moba-deploy
	done
done
chmod 440 /etc/sudoers.d/moba-deploy
visudo -cf /etc/sudoers.d/moba-deploy
usermod -aG systemd-journal moba

if [ -n "$PUBKEY" ]; then
	runuser -u moba -- bash -eu -s -- "$PUBKEY" <<'KEY'
umask 077
mkdir -p /home/moba/.ssh
cd /home/moba/.ssh
chmod 700 .
touch authorized_keys
chmod 600 authorized_keys
grep -qxF -- "$1" authorized_keys || printf '%s\n' "$1" >> authorized_keys
KEY
fi

if command -v ufw >/dev/null; then
	ufw allow OpenSSH
	ufw allow 7780/tcp
	ufw allow 7781:7796/udp
	# ufw rejects apostrophes in rule comments.
	ufw allow $PORT/udp comment "Ryans Relay $INST"
	# Replay downloads (--replay-share) use TCP on the same port number.
	if grep -qE '^EXTRA_ARGS=.*--replay-share' /etc/moba/$INST.env; then
		ufw allow $PORT/tcp comment "Ryans Relay $INST replays"
	fi
	if [ "$INST" != beta ]; then
		ufw delete allow 7778/udp >/dev/null 2>&1 || true
	fi
	ufw --force enable
fi

systemctl daemon-reload
systemctl enable moba-lobby.service >/dev/null
# Stateless HTTP: restarting it picks up new code and settings without touching matches.
systemctl restart moba-lobby.service
# One instance per box: make sure the other one stays off.
for other in $OTHERS; do
	systemctl disable --now moba-update@$other.timer moba-server@$other >/dev/null 2>&1 || true
done
for inst in $INST; do
	systemctl enable moba-server@$inst >/dev/null
	# Pulls each new build; the first run installs the current one.
	systemctl enable --now moba-update@$inst.timer >/dev/null
	# Start only once a build has been deployed.
	if [ -x /opt/moba/$inst/MOBA.x86_64 ]; then
		systemctl start moba-server@$inst
	fi
done
echo "Setup done ($INST). New builds install themselves within a few minutes of being published."
echo "Check with: systemctl list-timers 'moba-update@*'; journalctl -u moba-update@$INST"
