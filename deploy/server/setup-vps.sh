#!/usr/bin/env bash
# One-time setup of a fresh Ubuntu 24.04 server (a Vultr instance) for
# Ryan's Relay. Run as root from this folder:
#   sudo bash setup-vps.sh ["<admin public key>"]
# It creates the `moba` user (the servers and updates run as it), the build folders
# /opt/moba/main, the settings /etc/moba/main.env,
# installs the moba-server@ systemd service and the moba-update@ timers that
# pull new builds from GitHub, lets `moba` restart only the game service, and
# opens SSH plus UDP 7777 in the firewall. BETA is hosted on Ryan's PC, not here;
# an older BETA instance on this box is switched off.
# Safe to run again: it keeps existing settings files.
set -euo pipefail
cd "$(dirname "$0")"
PUBKEY="${1:-}"

id moba >/dev/null 2>&1 || useradd --create-home --shell /bin/bash moba
install -d -o moba -g moba -m 755 /opt/moba /opt/moba/main
install -d -m 755 /etc/moba
for inst in main; do
	[ -f /etc/moba/$inst.env ] || install -m 644 $inst.env /etc/moba/$inst.env
done
install -m 644 moba-server@.service /etc/systemd/system/moba-server@.service
install -m 755 deploy-instance.sh /usr/local/bin/moba-deploy
install -m 755 update-instance.sh /usr/local/bin/moba-update
install -m 644 moba-update@.service /etc/systemd/system/moba-update@.service
install -m 644 moba-update@.timer /etc/systemd/system/moba-update@.timer

# The deploy user may restart the game servers and read their logs, nothing else.
cat > /etc/sudoers.d/moba-deploy <<'SUDO'
moba ALL=(root) NOPASSWD: /usr/bin/systemctl restart moba-server@main, /usr/bin/systemctl start moba-server@main, /usr/bin/systemctl stop moba-server@main
SUDO
chmod 440 /etc/sudoers.d/moba-deploy
visudo -cf /etc/sudoers.d/moba-deploy
usermod -aG systemd-journal moba

if [ -n "$PUBKEY" ]; then
	install -d -o moba -g moba -m 700 /home/moba/.ssh
	touch /home/moba/.ssh/authorized_keys
	grep -qF "$PUBKEY" /home/moba/.ssh/authorized_keys || echo "$PUBKEY" >> /home/moba/.ssh/authorized_keys
	chown moba:moba /home/moba/.ssh/authorized_keys
	chmod 600 /home/moba/.ssh/authorized_keys
fi

if command -v ufw >/dev/null; then
	ufw allow OpenSSH
	# ufw rejects apostrophes in rule comments.
	ufw allow 7777/udp comment "Ryans Relay main"
	ufw delete allow 7778/udp >/dev/null 2>&1 || true
	ufw --force enable
fi

systemctl daemon-reload
# BETA used to run here too; make sure it stays off.
systemctl disable --now moba-update@beta.timer moba-server@beta >/dev/null 2>&1 || true
for inst in main; do
	systemctl enable moba-server@$inst >/dev/null
	# Pulls each new build from GitHub; the first run installs the current one.
	systemctl enable --now moba-update@$inst.timer >/dev/null
	# Start only once a build has been deployed.
	if [ -x /opt/moba/$inst/MOBA.x86_64 ]; then
		systemctl restart moba-server@$inst
	fi
done
echo "Setup done. New builds install themselves within a few minutes of a merge."
echo "Check with: systemctl list-timers 'moba-update@*'; journalctl -u moba-update@main"
