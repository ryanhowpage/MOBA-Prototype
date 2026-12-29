#!/bin/bash
# BETA test box only. Re-runs the box's setup as root from main's setup files,
# so a change to the server settings, the service file or the firewall rules
# lands without anyone needing the root password. Started by
# moba-setup-refresh.path when the moba user asks for it:
#   ssh moba@<beta box> 'touch /opt/moba/beta/refresh-setup'
# The log is /var/log/moba-cloud-init.log. The game server restarts at the end.
set -euo pipefail
rm -f /opt/moba/beta/refresh-setup
settings=/etc/moba/update.env
if [[ -e $settings || -L $settings ]]; then
	# setup-vps and use-storage install this under root-owned /etc/moba.
	if [[ -L $settings || ! -f $settings || $(stat -c %u "$settings") != 0 ]] ||
		(( 8#$(stat -c %a "$settings") & 022 )); then
		echo "Unsafe update settings permissions" >&2
		exit 1
	fi
	MOBA_FILES=$(sed -n 's/^MOBA_FILES=//p' "$settings")
	[[ -z $MOBA_FILES || $MOBA_FILES =~ ^https?://[A-Za-z0-9./:_-]+[A-Za-z0-9]$ ]] || exit 1
fi
export MOBA_FILES="${MOBA_FILES:-}"
# A box that hasn't moved to the storage (use-storage.sh) needs a public repository.
RAW="${MOBA_FILES:+$MOBA_FILES/setup/main}"
RAW="${RAW:-https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server}"
curl -fsSL --retry 5 "$RAW/cloud-init-beta.sh" | bash
