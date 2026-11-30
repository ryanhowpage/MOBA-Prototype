#!/bin/bash
# BETA test box only. Re-runs the box's setup as root from the files on main (as published to the launcher bucket),
# so a change to the server settings, the service file or the firewall rules
# lands without anyone needing the root password. Started by
# moba-setup-refresh.path when the moba user asks for it:
#   ssh moba@<beta box> 'touch /opt/moba/beta/refresh-setup'
# The log is /var/log/moba-cloud-init.log. The game server restarts at the end.
set -euo pipefail
rm -f /opt/moba/beta/refresh-setup
curl -fsSL --retry 5 https://ewr1.vultrobjects.com/relay-updates/server/setup/cloud-init-beta.sh | bash
