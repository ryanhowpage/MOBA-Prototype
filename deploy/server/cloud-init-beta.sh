#!/bin/bash
# First-boot script for the BETA test server, a Vultr instance of its own
# (LIVE is a different box and is never touched by this). Paste these two
# lines as "Cloud-Init User-Data" when creating the server:
#   #!/bin/bash
#   curl -fsSL https://ewr1.vultrobjects.com/relay-updates/servers/setup/main/deploy/server/cloud-init-beta.sh | bash
# It downloads the setup files from the update bucket (the repository is private) and runs
# setup-vps.sh for the `beta` instance (UDP 7778); the update timer then
# installs each build published to servers/beta/ in the bucket.
set -euxo pipefail
exec > >(tee -a /var/log/moba-cloud-init.log) 2>&1
# Setup files are copied from main to the update bucket by publish-server-setup.yml.
RAW=https://ewr1.vultrobjects.com/relay-updates/servers/setup/main/deploy/server
ADMIN_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFq7QwYNL0J32d2nQ9I8S169X6vwuiU+626yfvTzPQpw ryans-relay-deploy"
mkdir -p /root/moba-setup
cd /root/moba-setup
for f in moba-lobby.py moba-lobby.service moba-match@.service moba-match.sh moba-tmpfiles.conf lobby.env setup-vps.sh deploy-instance.sh update-instance.sh moba-server@.service \
		moba-update@.service moba-update@.timer beta.env playtest-monitor.sh \
		moba-setup-refresh.sh moba-setup-refresh.service moba-setup-refresh.path; do
	curl -fsSL --retry 5 -o "$f" "$RAW/$f"
done
# The BETA box's settings live in the repository: beta.env is replaced on
# every run (first boot and each refresh), unlike LIVE's main.env.
MOBA_ENV_FROM_REPO=1 bash setup-vps.sh "$ADMIN_KEY" beta
install -o moba -g moba -m 755 playtest-monitor.sh /home/moba/playtest-monitor.sh
# Lets the moba user re-run this setup later without root (see moba-setup-refresh.sh).
install -m 755 moba-setup-refresh.sh /usr/local/sbin/moba-setup-refresh
install -m 644 moba-setup-refresh.service /etc/systemd/system/moba-setup-refresh.service
install -m 644 moba-setup-refresh.path /etc/systemd/system/moba-setup-refresh.path
systemctl daemon-reload
systemctl enable --now moba-setup-refresh.path
# Install the current build now instead of waiting for the first timer run.
systemctl start --no-block moba-update@beta.service || true
