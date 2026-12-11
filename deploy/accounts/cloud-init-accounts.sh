#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl jq ufw
id -u relay-accounts >/dev/null 2>&1 || useradd --system --home-dir /var/lib/relay-accounts --shell /usr/sbin/nologin relay-accounts
install -d -m0700 -o relay-accounts -g relay-accounts /var/lib/relay-accounts
install -d -m0755 /etc/relay-accounts /usr/local/sbin
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable
base=https://github.com/ryanhowpage/MOBA-Prototype/releases/download/accounts
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
for file in relay-accounts.service relay-accounts-update.service relay-accounts-update.timer relay-accounts-update.sh; do
  curl --proto '=https' --proto-redir '=https' -fsSL --retry 5 "$base/$file" -o "$stage/$file"
done
install -m0755 "$stage/relay-accounts-update.sh" /usr/local/sbin/relay-accounts-update
install -m0644 "$stage/"*.service "$stage/"*.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable relay-accounts.service
systemctl enable --now relay-accounts-update.timer
/usr/local/sbin/relay-accounts-update
