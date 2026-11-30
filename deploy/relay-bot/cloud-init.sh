#!/bin/bash
# First-boot setup for the Relay Keeper Discord bot server: its own small
# Vultr instance (Ubuntu 24.04), separate from the LIVE and BETA game servers.
# Paste these two lines as "Cloud-Init User-Data" when creating the server:
#   #!/bin/bash
#   curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/relay-bot/cloud-init.sh | bash
# If the repository is private, paste this whole file as the User-Data instead.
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
install -d -o relaybot -g relaybot -m 700 /home/relaybot/.ssh
printf '%s\n%s\n' "$DEPLOY_KEY" "$ADMIN_KEY" > /home/relaybot/.ssh/authorized_keys
chown relaybot:relaybot /home/relaybot/.ssh/authorized_keys
chmod 600 /home/relaybot/.ssh/authorized_keys

# The deploy user may restart the bot and read its log, nothing else.
cat > /etc/sudoers.d/relay-bot <<'SUDO'
relaybot ALL=(root) NOPASSWD: /usr/bin/systemctl restart relay-bot, /usr/bin/systemctl stop relay-bot, /usr/bin/systemctl start relay-bot, /usr/bin/systemctl daemon-reload, /usr/bin/install -m 644 /opt/relay-bot/current/deploy/relay-bot.service /etc/systemd/system/relay-bot.service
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
