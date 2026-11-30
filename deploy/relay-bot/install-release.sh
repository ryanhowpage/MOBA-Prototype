#!/bin/bash
# Run on the bot server by the deploy workflow, as relaybot, from an unpacked
# release folder: installs it, restarts the bot, and rolls back if the new
# version doesn't log in to Discord within 45 seconds.
#   bash install-release.sh <release folder>
set -euo pipefail
REL="$1"
cd /opt/relay-bot
PREV=""
[ -L current ] && PREV=$(readlink -f current)
[ -d venv ] || python3 -m venv venv
venv/bin/pip install -q --disable-pip-version-check -r "$REL/requirements.txt"
ln -sfn "$REL" current.new && mv -T current.new current
sudo /usr/bin/install -m 644 /opt/relay-bot/current/deploy/relay-bot.service /etc/systemd/system/relay-bot.service
sudo /usr/bin/systemctl daemon-reload
since=$(date '+%Y-%m-%d %H:%M:%S')
sudo /usr/bin/systemctl restart relay-bot
for _ in $(seq 45); do
	if journalctl -u relay-bot --since "$since" --no-pager -q | grep -q "Logged in as"; then
		echo "Relay Keeper $(basename "$REL") is up."
		# Keep the five newest releases.
		ls -1dt releases/*/ | tail -n +6 | xargs -r rm -rf
		exit 0
	fi
	sleep 1
done
echo "::error::The new version didn't log in. Last log lines:"
journalctl -u relay-bot --since "$since" --no-pager -q | tail -20 | sed -E 's/[A-Za-z0-9_-]{24,}\.[A-Za-z0-9_-]{6,}\.[A-Za-z0-9_-]{27,}/<token>/g'
if [ -n "$PREV" ] && [ -d "$PREV" ] && [ "$PREV" != "$(readlink -f "$REL")" ]; then
	ln -sfn "$PREV" current.new && mv -T current.new current
	sudo /usr/bin/systemctl restart relay-bot
	echo "Rolled back to $(basename "$PREV")."
fi
exit 1
