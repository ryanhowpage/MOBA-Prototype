#!/bin/bash
# First-boot script for the tournament (event) server, a Vultr instance of
# its own (LIVE and DEV are different boxes and are never touched by this).
# Paste these two lines as "Cloud-Init User-Data" when creating the server:
#   #!/bin/bash
#   curl -fsSL https://ewr1.vultrobjects.com/relay-updates/servers/setup/main/deploy/server/cloud-init-event.sh | bash
# It downloads the setup files from the update bucket (the repository is private) and runs
# setup-vps.sh for the `event` instance (UDP 7777, lobby service TCP 7780,
# extra matches UDP 7781-7796); the update timer then installs whatever build
# was last published to servers/event/ in the bucket (the locked event build).
# Running it again as root re-applies event.env and the service files without
# touching a running match's build.
set -euxo pipefail
exec > >(tee -a /var/log/moba-cloud-init.log) 2>&1
# Setup files come from main (copied to the bucket by publish-server-setup.yml).
# To try DEV's copy first, run as root:
#   curl -fsSL <this file's URL> | MOBA_SETUP_BRANCH=dev bash
BRANCH="${MOBA_SETUP_BRANCH:-main}"
SETUP=https://ewr1.vultrobjects.com/relay-updates/servers/setup/$BRANCH
RAW=$SETUP/deploy/server
ADMIN_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFq7QwYNL0J32d2nQ9I8S169X6vwuiU+626yfvTzPQpw ryans-relay-deploy"
mkdir -p /root/moba-setup
cd /root/moba-setup
for f in moba-lobby.py moba-lobby.service moba-match@.service moba-match.sh moba-tmpfiles.conf lobby.env setup-vps.sh deploy-instance.sh update-instance.sh moba-server@.service \
		moba-update@.service moba-update@.timer event.env; do
	curl -fsSL --retry 5 -o "$f" "$RAW/$f"
done
# The event box's settings live in the repository: event.env (and the match
# cap in it) replaces the box's copy on every run.
MOBA_ENV_FROM_REPO=1 bash setup-vps.sh "$ADMIN_KEY" event
# The capacity test runs as moba from its home folder.
curl -fsSL --retry 5 -o /home/moba/server_capacity.sh \
	"$SETUP/tools/loadtest/server_capacity.sh"
chown moba:moba /home/moba/server_capacity.sh
# Install the locked build now instead of waiting for the first timer run.
systemctl start --no-block moba-update@event.service || true
