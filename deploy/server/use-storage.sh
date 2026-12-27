#!/bin/bash
# Moves one game server from GitHub releases to the private storage address,
# so its updates keep working once the repository is private. Run once, as
# root, on the LIVE, DEV or event box:
#   A=<the address printed by: python tools/server_publish.py base>
#   curl -fsSL $A/setup/main/use-storage.sh | bash -s -- $A
# It only replaces the update script and its settings. The game server isn't
# restarted, and it stops without changing anything if the storage doesn't
# hold the very build this box runs. To go back while the repository is
# public: rm /etc/moba/update.env
set -euo pipefail
FILES="${1:-}"
REF="${2:-main}"    # main, or dev to try DEV's copy of the scripts
if [[ ! "$FILES" =~ ^https?://[A-Za-z0-9./:_-]+[A-Za-z0-9]$ ]]; then echo "Usage: use-storage.sh <address> [main|dev]"; exit 2; fi

INST=
for i in main beta event; do
	if systemctl is-enabled --quiet "moba-update@$i.timer" 2>/dev/null; then INST=$i; fi
done
[ -n "$INST" ] || { echo "No game server updates run on this box; nothing changed."; exit 1; }

want=$(curl -fsSL --max-time 30 "$FILES/$INST/MOBA.x86_64.sha256" | awk '{print $1}')
have=$(cat "/opt/moba/$INST/build.sha256")
if [ "$want" != "$have" ]; then
	echo "The storage holds $INST build ${want:0:12}, but this box runs ${have:0:12}."
	echo "Nothing changed. Publish the build (or let the box finish updating), then run this again."
	exit 1
fi

stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
fetch() { curl -fsSL --max-time 30 --retry 3 -o "$stage/$1" "$FILES/setup/$REF/$1"; bash -n "$stage/$1"; }
fetch update-instance.sh
fetch moba-setup-refresh.sh

grep -v '^MOBA_FILES=' /etc/moba/update.env > "$stage/update.env" 2>/dev/null || true
echo "MOBA_FILES=$FILES" >> "$stage/update.env"
install -m 755 "$stage/update-instance.sh" /usr/local/bin/moba-update.new
mv -T /usr/local/bin/moba-update.new /usr/local/bin/moba-update
if [ -e /usr/local/sbin/moba-setup-refresh ]; then
	install -m 755 "$stage/moba-setup-refresh.sh" /usr/local/sbin/moba-setup-refresh
fi
install -o root -g moba -m 640 "$stage/update.env" /etc/moba/update.env
systemctl start "moba-update@$INST.service"
echo "Done: the $INST server now gets its updates from the storage."
