#!/usr/bin/env bash
# Installs a new server build and restarts that instance. Run as the `moba`
# user (GitHub Actions does this over SSH after uploading the build):
#   moba-deploy <main|beta> <path to new MOBA.x86_64> [max wait seconds]
# Waits (default up to 15 minutes) for nobody to be connected, so a deploy
# doesn't cut a match short, then swaps the build in, restarts, and checks
# the server says it is listening. Exits non-zero if the health check fails,
# after putting the previous build back.
set -euo pipefail
INST="$1"; NEW="$2"; WAIT="${3:-900}"
case "$INST" in main|beta) ;; *) echo "instance must be main or beta"; exit 2;; esac
DIR=/opt/moba/$INST
UNIT=moba-server@$INST
[ -s "$NEW" ] || { echo "no build at $NEW"; exit 2; }
chmod 755 "$NEW"

players() {
	# The server logs "DedicatedServer: tick N, P players, ..." every 10 s.
	journalctl -u "$UNIT" --since "-30s" -o cat 2>/dev/null | grep -o '[0-9]* players' | tail -1 | grep -o '^[0-9]*' || echo 0
}
if systemctl is-active --quiet "$UNIT"; then
	left=$WAIT
	while [ "$left" -gt 0 ] && [ "$(players)" != "0" ]; do
		echo "$(players) player(s) connected to $INST; waiting for them to finish ($left s left)"
		sleep 30; left=$((left - 30))
	done
fi

[ -f "$DIR/MOBA.x86_64" ] && cp -f "$DIR/MOBA.x86_64" "$DIR/MOBA.x86_64.previous"
mv -f "$NEW" "$DIR/MOBA.x86_64"
since=$(date '+%Y-%m-%d %H:%M:%S')
sudo /usr/bin/systemctl restart "$UNIT"

check() {
	for _ in $(seq 1 30); do
		if journalctl -u "$UNIT" --since "$since" -o cat 2>/dev/null | grep -q "listening on UDP"; then
			systemctl is-active --quiet "$UNIT" && return 0
		fi
		sleep 1
	done
	return 1
}
if check; then
	journalctl -u "$UNIT" --since "$since" -o cat | grep "listening on UDP" | tail -1
	echo "OK: $INST is up"
	exit 0
fi
echo "FAILED: $INST did not come up. Last log lines:"
journalctl -u "$UNIT" --since "$since" -o cat | tail -20
if [ -f "$DIR/MOBA.x86_64.previous" ]; then
	echo "Putting the previous build back."
	cp -f "$DIR/MOBA.x86_64.previous" "$DIR/MOBA.x86_64"
	sudo /usr/bin/systemctl restart "$UNIT"
fi
exit 1
