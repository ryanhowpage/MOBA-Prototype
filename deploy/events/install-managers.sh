#!/bin/bash
# Installs or updates Manager Night on the event box. See README-managers.md.
#   sudo EVENT_HOST=<public address> deploy/events/install-managers.sh
set -eu
[ "$(id -u)" -eq 0 ] || { echo 'Run as root' >&2; exit 1; }
cd "$(dirname "$0")"
for file in relay-managers.py manager_night.py manager_report.py relay-managers.service \
    static/managers/index.html static/managers/desk.html static/managers/voyagers.json; do
    test -r "$file" || { echo "Missing Manager Night file: $file" >&2; exit 1; }
done
id moba >/dev/null
install -d /opt/moba-events/static /etc/moba
install -m 0644 relay-managers.py manager_night.py manager_report.py /opt/moba-events/
# Replace the pages as a whole, so a file that was removed doesn't stay behind.
rm -rf /opt/moba-events/static/managers
(cd static && find managers -type f ! -name '.*' -exec install -D -m 0644 '{}' '/opt/moba-events/static/{}' \;)
install -m 0644 relay-managers.service /etc/systemd/system/
EVENT_HOST="${EVENT_HOST:-}" python3 - <<'PY'
import os, pwd, secrets, tempfile
from pathlib import Path

def read(path):
    text = path.read_text() if path.exists() else ""
    values = {}
    for line in text.splitlines():
        if line.strip() and not line.lstrip().startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip().strip("\"'")
    return text, values

def write(path, text, values, mode=0o600, group=0):
    lines = [line for line in text.splitlines() if line.split("=", 1)[0].strip() not in values]
    lines.extend(f"{k}={v}" for k, v in values.items())
    with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False) as f:
        f.write("\n".join(lines) + "\n")
    os.chmod(f.name, mode)
    os.chown(f.name, 0, group)
    os.replace(f.name, path)

managers = Path("/etc/moba/managers.env")
lobby = Path("/etc/moba/lobby.env")
if not lobby.is_file():
    raise SystemExit("Install the lobby service before Manager Night")
mt, m = read(managers)
lt, l = read(lobby)
_, b = read(Path("/etc/moba/bracket.env"))
if m.get("LOBBY_EVENT_KEY") and l.get("LOBBY_EVENT_KEY") and m["LOBBY_EVENT_KEY"] != l["LOBBY_EVENT_KEY"]:
    raise SystemExit("Existing LOBBY_EVENT_KEY settings disagree")
fresh = {}
shared = l.get("LOBBY_EVENT_KEY") or m.get("LOBBY_EVENT_KEY")
if not shared:
    shared = fresh["LOBBY_EVENT_KEY"] = secrets.token_urlsafe(32)
admin = m.get("MANAGERS_ADMIN_KEY")
if not admin:
    admin = fresh["MANAGERS_ADMIN_KEY"] = secrets.token_urlsafe(32)
# The match servers and this service must agree on both folders.
results = l.get("RESULTS_DIR") or "/var/lib/moba/results"
sheets = l.get("SHEETS_DIR") or "/var/lib/moba/sheets"
host = os.environ["EVENT_HOST"].strip() or m.get("EVENT_HOST") or b.get("EVENT_HOST") or ""
account = pwd.getpwnam("moba")
data = m.get("MANAGERS_DATA", "/var/lib/moba/managers")
for folder, mode in ((data, 0o700), (sheets, 0o700), (results, 0o750)):
    folder = Path(folder)
    if not folder.is_absolute():
        raise SystemExit(f"{folder} must be an absolute path")
    if not folder.exists():
        folder.mkdir(parents=True)
        os.chmod(folder, mode)
        os.chown(folder, account.pw_uid, account.pw_gid)
wanted = {"LOBBY_EVENT_KEY": shared, "RESULTS_DIR": results}
if any(l.get(k) != v for k, v in wanted.items()):
    write(lobby, lt, wanted, 0o640, account.pw_gid)
wanted = {"LOBBY_EVENT_KEY": shared, "MANAGERS_ADMIN_KEY": admin, "RESULTS_DIR": results, "SHEETS_DIR": sheets}
if host:
    wanted["EVENT_HOST"] = host
if any(m.get(k) != v for k, v in wanted.items()):
    write(managers, mt, wanted)
for name, value in fresh.items():
    print(f"{name}={value}")
if not host:
    print("Set EVENT_HOST in /etc/moba/managers.env to this box's public address, or managers can't watch.")
capped = l.get("INST") in ("main", "beta") and l.get("RANKED_HOST") != "true"
if capped or int(l.get("MAX_MATCHES", 2)) < 3:
    print("This box can't run two matches at once. Manager Night needs the event box, with MAX_MATCHES of 3 or more.")
PY
systemctl daemon-reload
systemctl try-restart moba-lobby.service
if command -v ufw >/dev/null && ufw status | grep -q '^Status: active'; then
    ufw allow 7797/tcp
fi
systemctl enable relay-managers.service
systemctl restart relay-managers.service
