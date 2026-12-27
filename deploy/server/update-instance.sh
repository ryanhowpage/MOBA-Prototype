#!/usr/bin/env bash
# Pulls the newest server build for one instance and installs it with
# moba-deploy. Run by the timer
# moba-update@main.timer every two minutes, as the `moba` user:
#   moba-update main
# Builds come from the private storage address MOBA_FILES in
# /etc/moba/update.env (use-storage.sh sets it), where the deploy workflows
# put MOBA.x86_64 plus MOBA.x86_64.sha256. A box without that setting reads
# the GitHub release server-main instead, which needs a public repository.
# A build is only
# fetched when that checksum changes, and a build that failed its health
# check is not retried until a newer one appears.
set -euo pipefail
INST="$1"
case "$INST" in main|beta|event) ;; *) echo "instance must be main, beta or event"; exit 2;; esac
if [ -r /etc/moba/update.env ]; then . /etc/moba/update.env; fi
DIR=/opt/moba/$INST
if [ -n "${MOBA_FILES:-}" ]; then
	URL="$MOBA_FILES/$INST"
else
	URL="https://github.com/${MOBA_REPO:-ryanhowpage/MOBA-Prototype}/releases/download/server-$INST"
fi

# Both manual and timer updates use the same transaction.
exec 8>"$DIR/update.lock"
flock -n 8 || exit 0
if [[ -f "$DIR/pending.sha256" ]]; then
	exec /usr/local/bin/moba-deploy "$INST" --resume 0
fi

want=$(curl -fsSL --max-time 30 "$URL/MOBA.x86_64.sha256" 2>/dev/null | awk '{print $1}') || true
if [ -z "$want" ]; then    # nothing published yet, or it is being replaced right now
	echo "No $INST build to read right now; trying again next run"
	exit 0
fi
have=$(cat "$DIR/build.sha256" 2>/dev/null || true)
failed=$(cat "$DIR/failed.sha256" 2>/dev/null || true)
[ "$want" = "$have" ] && exit 0
[ "$want" = "$failed" ] && exit 0

echo "New $INST build ${want:0:12} (installed: ${have:0:12})"
tmp="$DIR/MOBA.x86_64.new"
curl -fsSL --max-time 600 -o "$tmp" "$URL/MOBA.x86_64"
got=$(sha256sum "$tmp" | awk '{print $1}')
if [ "$got" != "$want" ]; then
	echo "Checksum mismatch (got ${got:0:12}); trying again next run"
	rm -f "$tmp"
	exit 1
fi
exec /usr/local/bin/moba-deploy "$INST" "$tmp"
