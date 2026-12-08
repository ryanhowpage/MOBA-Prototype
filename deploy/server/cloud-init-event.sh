#!/bin/bash
# First-boot script for the tournament (event) server, a Vultr instance of
# its own (LIVE and DEV are different boxes and are never touched by this).
# Paste these two lines as "Cloud-Init User-Data" when creating the server:
#   #!/bin/bash
#   curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server/cloud-init-event.sh | bash
# It downloads the setup files from the public repository and runs
# setup-vps.sh for the `event` instance (UDP 7777, lobby service TCP 7780,
# extra matches UDP 7781-7796); the update timer then installs whatever build
# was last published to the server-event release (the locked event build).
# Running it again as root re-applies event.env and the service files without
# touching a running match's build.
set -euxo pipefail
exec > >(tee -a /var/log/moba-cloud-init.log) 2>&1
REPO=ryanhowpage/MOBA-Prototype
# Setup files come from main. To try them from another branch first, run as
# root:  curl -fsSL <this file's raw URL> | MOBA_SETUP_BRANCH=<branch> bash
BRANCH="${MOBA_SETUP_BRANCH:-main}"
RAW=https://raw.githubusercontent.com/$REPO/$BRANCH/deploy/server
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
	"https://raw.githubusercontent.com/$REPO/$BRANCH/tools/loadtest/server_capacity.sh"
chown moba:moba /home/moba/server_capacity.sh
# Install the locked build now instead of waiting for the first timer run.
systemctl start --no-block moba-update@event.service || true
