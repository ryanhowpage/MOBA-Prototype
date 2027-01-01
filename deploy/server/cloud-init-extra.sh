#!/bin/bash
# First-boot script for an extra match server, a Vultr instance that the
# account service rents while the unranked queue is busy and deletes afterwards
# (tools/accounts/extra_servers.go, which also writes the lines that start
# this). It needs in its environment:
#   MOBA_INSTANCE  main or beta: whose build and settings to use
#   MOBA_SETUP     the address of the setup files
#   MOBA_FILES     the private storage address, empty while GitHub is used
# The server is the same as LIVE's or DEV's, but it always requires accounts,
# names its own address in them, and keeps no replays, because they would be
# deleted with it. No secret is on this box.
set -euxo pipefail
exec > >(tee -a "${MOBA_LOG:-/var/log/moba-cloud-init.log}") 2>&1
INST="${MOBA_INSTANCE:?main or beta}"
case "$INST" in main|beta) ;; *) echo "MOBA_INSTANCE must be main or beta"; exit 2;; esac
: "${MOBA_SETUP:?the address of the setup files}"
export MOBA_FILES="${MOBA_FILES:-}"
ADMIN_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFq7QwYNL0J32d2nQ9I8S169X6vwuiU+626yfvTzPQpw ryans-relay-deploy"
SETUP_DIR="${MOBA_SETUP_DIR:-/root/moba-setup}"
mkdir -p "$SETUP_DIR"
cd "$SETUP_DIR"
for f in moba-lobby.py moba-lobby.service moba-match@.service moba-match.sh moba-tmpfiles.conf lobby.env setup-vps.sh deploy-instance.sh update-instance.sh moba-server@.service \
		moba-update@.service moba-update@.timer "$INST.env"; do
	curl -fsSL --retry 5 -o "$f" "$MOBA_SETUP/$f"
done
# Vultr puts the public address on the network card itself.
IP=$(ip -4 route get 1.1.1.1 | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1)
[[ "$IP" =~ ^[0-9]+(\.[0-9]+){3}$ ]]
sed -i -E '/^(ACCOUNTS_MODE|ACCOUNTS_AUDIENCE|EXTRA_ARGS)=/d' "$INST.env"
printf '\nACCOUNTS_MODE=required\nACCOUNTS_AUDIENCE=%s\n' "$IP" >> "$INST.env"
MOBA_ENV_FROM_REPO=1 bash setup-vps.sh "$ADMIN_KEY" "$INST"
# Install the build now instead of waiting for the first timer run.
systemctl start --no-block "moba-update@$INST.service" || true
