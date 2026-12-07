#!/bin/bash
# One-time setup of the tournament signup API on a server box (run as root).
# Safe to run again: it updates the code and keeps the settings, database and logos.
#   curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/<branch>/deploy/events/install.sh | sudo bash -s <branch>
# Before running: point the DNS name events.relaymoba.com at this box's IP (an A
# record), so Caddy can get the HTTPS certificate. Signups stay closed until the
# launch button (relaymoba-site Actions) opens them.
set -euo pipefail
BRANCH="${1:-main}"
RAW="https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/$BRANCH/deploy/events"
HOST_NAME="${EVENTS_HOST:-events.relaymoba.com}"

id moba >/dev/null 2>&1 || useradd --system --create-home --shell /usr/sbin/nologin moba
mkdir -p /etc/moba /var/lib/relay-events
chown moba:moba /var/lib/relay-events

curl -fsSL --retry 5 -o /usr/local/bin/relay-events "$RAW/relay-events.py"
chmod 755 /usr/local/bin/relay-events
curl -fsSL --retry 5 -o /etc/systemd/system/relay-events.service "$RAW/relay-events.service"

if [ ! -f /etc/moba/events.env ]; then
	curl -fsSL --retry 5 -o /etc/moba/events.env "$RAW/events.env.example"
	key=$(head -c 32 /dev/urandom | base64 | tr -d '/+=' | head -c 40)
	sed -i "s|^EVENTS_ADMIN_KEY=.*|EVENTS_ADMIN_KEY=$key|" /etc/moba/events.env
	echo "New admin key (save it as the EVENTS_ADMIN_KEY secret in relaymoba-site): $key"
fi
chmod 600 /etc/moba/events.env
touch /etc/moba/events-blocklist.txt

# Caddy terminates HTTPS and forwards to the API on 127.0.0.1:7790.
if ! command -v caddy >/dev/null; then
	apt-get update -q
	apt-get install -y -q debian-keyring debian-archive-keyring apt-transport-https curl gnupg
	curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --batch --yes --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
	curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' > /etc/apt/sources.list.d/caddy-stable.list
	apt-get update -q
	apt-get install -y -q caddy
fi
if ! grep -q "$HOST_NAME" /etc/caddy/Caddyfile 2>/dev/null; then
	grep -q "^:80" /etc/caddy/Caddyfile 2>/dev/null && : > /etc/caddy/Caddyfile   # drop the package's demo site
	printf '%s {\n\treverse_proxy 127.0.0.1:7790\n}\n' "$HOST_NAME" >> /etc/caddy/Caddyfile
fi
if command -v ufw >/dev/null && ufw status | grep -q active; then
	ufw allow 80/tcp
	ufw allow 443/tcp
fi

systemctl daemon-reload
systemctl enable --now relay-events
systemctl restart relay-events
systemctl reload caddy || systemctl restart caddy
sleep 2
curl -fsS http://127.0.0.1:7790/v1/event && echo && echo "relay-events is running. Check https://$HOST_NAME/v1/event from your browser."
