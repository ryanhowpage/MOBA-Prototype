#!/bin/bash
set -eu
[ "$(id -u)" -eq 0 ] || { echo 'Run as root' >&2; exit 1; }
cd "$(dirname "$0")"
for file in relay-bracket.py delta_cup.py static/admin.html static/bracket.html static/style.css relay-bracket.service; do
    test -r "$file" || { echo "Missing phase 2 file: $file" >&2; exit 1; }
done
id moba >/dev/null
install -d /opt/moba-events/static /etc/moba
install -m 0644 relay-bracket.py delta_cup.py /opt/moba-events/
install -m 0644 static/{admin.html,bracket.html,style.css} /opt/moba-events/static/
install -m 0644 relay-bracket.service /etc/systemd/system/
python3 - <<'PY'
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

def write(path, text, values, preserve=False):
    lines = [line for line in text.splitlines() if line.split("=", 1)[0].strip() not in values]
    lines.extend(f"{k}={v}" for k,v in values.items())
    with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False) as f:
        f.write("\n".join(lines) + "\n")
        if preserve:
            old = path.stat()
            os.fchown(f.fileno(), old.st_uid, old.st_gid)
            os.fchmod(f.fileno(), old.st_mode & 0o777)
    os.replace(f.name, path)

bracket = Path("/etc/moba/bracket.env")
lobby = Path("/etc/moba/lobby.env")
if not lobby.is_file():
    raise SystemExit("Install the lobby service before the bracket service")
bt, b = read(bracket)
lt, l = read(lobby)
if b.get("LOBBY_EVENT_KEY") and l.get("LOBBY_EVENT_KEY") and b["LOBBY_EVENT_KEY"] != l["LOBBY_EVENT_KEY"]:
    raise SystemExit("Existing LOBBY_EVENT_KEY settings disagree")
shared = b.get("LOBBY_EVENT_KEY") or l.get("LOBBY_EVENT_KEY")
admin = b.get("BRACKET_ADMIN_KEY")
fresh = {}
if not shared:
    shared = fresh["LOBBY_EVENT_KEY"] = secrets.token_urlsafe(32)
if not admin:
    admin = fresh["BRACKET_ADMIN_KEY"] = secrets.token_urlsafe(32)
if "CASTER_KEY" not in b:  # An empty one is switched off on purpose.
    fresh["CASTER_KEY"] = secrets.token_urlsafe(12)
data = Path(b.get("BRACKET_DATA", "/var/lib/moba/bracket"))
if not data.is_absolute():
    raise SystemExit("BRACKET_DATA must be absolute")
account = pwd.getpwnam("moba")
data.mkdir(mode=0o700, parents=True, exist_ok=True)
os.chown(data, account.pw_uid, account.pw_gid)
if l.get("LOBBY_EVENT_KEY") != shared:
    write(lobby, lt, {"LOBBY_EVENT_KEY": shared}, preserve=True)
if fresh or b.get("LOBBY_EVENT_KEY") != shared:
    write(bracket, bt, {"LOBBY_EVENT_KEY": shared, "BRACKET_ADMIN_KEY": admin,
                        "CASTER_KEY": b.get("CASTER_KEY", fresh.get("CASTER_KEY", ""))})
for name, value in fresh.items():
    print(f"{name}={value}")
PY
systemctl daemon-reload
systemctl try-restart moba-lobby.service
if command -v ufw >/dev/null && ufw status | grep -q '^Status: active'; then
    ufw allow 7798/tcp
fi
systemctl enable relay-bracket.service
systemctl restart relay-bracket.service
