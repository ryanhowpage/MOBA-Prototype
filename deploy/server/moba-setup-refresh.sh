#!/bin/bash
# BETA test box only. Re-runs the box's setup as root from main's setup files,
# so a change to the server settings, the service file or the firewall rules
# lands without anyone needing the root password. Started by
# moba-setup-refresh.path when the moba user asks for it:
#   ssh moba@<beta box> 'touch /opt/moba/beta/refresh-setup'
# The log is /var/log/moba-cloud-init.log. The game server restarts at the end.
set -euo pipefail
rm -f /opt/moba/beta/refresh-setup
if [ -r /etc/moba/update.env ]; then . /etc/moba/update.env; fi
export MOBA_FILES="${MOBA_FILES:-}"
# A box that hasn't moved to the storage (use-storage.sh) needs a public repository.
RAW="${MOBA_FILES:+$MOBA_FILES/setup/main}"
RAW="${RAW:-https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server}"
curl -fsSL --retry 5 "$RAW/cloud-init-beta.sh" | bash
