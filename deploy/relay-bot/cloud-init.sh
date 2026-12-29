#!/bin/bash
# First-boot setup for the Relay Keeper Discord bot server: its own small
# Vultr instance (Ubuntu 24.04), separate from the LIVE and BETA game servers.
# Paste this whole file as "Cloud-Init User-Data" when creating the server.
# It creates the relaybot user, lets the deploy workflow (relay-bot-deploy.yml)
# log in with the relay-keeper key, turns off password logins and opens only SSH.
# The bot code, its settings and the Discord token arrive with the first deploy.
set -euxo pipefail
exec > >(tee -a /var/log/relay-bot-cloud-init.log) 2>&1
DEPLOY_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMO6Rq6pfcnpgPipRaRivRmsPRk2/t6LXNQ7DZFTFe59 relay-keeper"
ADMIN_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFq7QwYNL0J32d2nQ9I8S169X6vwuiU+626yfvTzPQpw ryans-relay-deploy"

export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q git python3 python3-venv ufw unattended-upgrades

id relaybot >/dev/null 2>&1 || useradd --create-home --shell /bin/bash relaybot
install -d -o relaybot -g relaybot -m 755 /opt/relay-bot /opt/relay-bot/releases
install -d -o relaybot -g relaybot -m 700 /etc/relay-bot /var/lib/relay-bot
runuser -u relaybot -- bash -eu -s -- "$DEPLOY_KEY" "$ADMIN_KEY" <<'KEYS'
umask 077
mkdir -p /home/relaybot/.ssh
cd /home/relaybot/.ssh
chmod 700 .
touch authorized_keys
chmod 600 authorized_keys
for key in "$@"; do
	grep -qxF -- "$key" authorized_keys || printf '%s\n' "$key" >> authorized_keys
done
KEYS

# Keep this first-boot copy in sync with relay-bot.service.
cat > /etc/systemd/system/relay-bot.service <<'UNIT'
[Unit]
Description=Relay Keeper Discord bot for Ryan's Relay
After=network-online.target
Wants=network-online.target

[Service]
User=relaybot
Group=relaybot
WorkingDirectory=/opt/relay-bot/current
EnvironmentFile=/etc/relay-bot/env
ExecStart=/opt/relay-bot/venv/bin/python -m relay_bot
Restart=always
RestartSec=10
NoNewPrivileges=true
ProtectSystem=strict
ReadWritePaths=/var/lib/relay-bot
PrivateTmp=true

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable relay-bot.service

# The deploy user may restart the bot and read its log.
cat > /etc/sudoers.d/relay-bot <<'SUDO'
relaybot ALL=(root) NOPASSWD: /usr/bin/systemctl restart relay-bot
SUDO
chmod 440 /etc/sudoers.d/relay-bot
visudo -cf /etc/sudoers.d/relay-bot
usermod -aG systemd-journal relaybot

# Keys only: no password logins.
sed -i 's/^#\?PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config
rm -f /etc/ssh/sshd_config.d/*cloudimg*.conf || true
echo "PasswordAuthentication no" > /etc/ssh/sshd_config.d/10-relay-bot.conf
systemctl reload ssh || systemctl reload sshd || true

ufw allow OpenSSH
ufw --force enable
echo "Relay Keeper server ready; waiting for the first deploy from GitHub Actions."
