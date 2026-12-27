#!/bin/bash
# First-boot script for a new Vultr instance (paste it as "User Data" / pass
# it as user_data when creating the server), with MOBA_FILES below set to the
# address from `python tools/server_publish.py base`. It downloads the setup
# files from there and runs setup-vps.sh, so the box needs no manual SSH: the
# update timers then install the newest server builds.
set -euxo pipefail
exec > >(tee -a /var/log/moba-cloud-init.log) 2>&1
export MOBA_FILES="${MOBA_FILES:-}"
RAW="${MOBA_FILES:+$MOBA_FILES/setup/main}"
RAW="${RAW:-https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server}"    # public repository only
ADMIN_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFq7QwYNL0J32d2nQ9I8S169X6vwuiU+626yfvTzPQpw ryans-relay-deploy"
mkdir -p /root/moba-setup
cd /root/moba-setup
for f in moba-lobby.py moba-lobby.service moba-match@.service moba-match.sh moba-tmpfiles.conf lobby.env setup-vps.sh deploy-instance.sh update-instance.sh moba-server@.service \
		moba-update@.service moba-update@.timer main.env; do
	curl -fsSL --retry 5 -o "$f" "$RAW/$f"
done
bash setup-vps.sh "$ADMIN_KEY"
# Install the current build now instead of waiting for the first timer run.
systemctl start moba-update@main.service || true
