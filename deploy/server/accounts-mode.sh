#!/usr/bin/env bash
# Turns player accounts on or off for the LIVE server. Run as root on its box,
# where it is installed as moba-accounts (README.md, "Player accounts on LIVE"):
#   moba-accounts            what is on now
#   moba-accounts optional   players may sign in; guests can still play
#   moba-accounts required   everyone has to sign in
#   moba-accounts off        nobody signs in
# It restarts the server, so it does nothing while anyone is on it, and it puts
# the old settings back when the server doesn't come up with the new ones.
set -euo pipefail
# Tests run it on a folder of their own.
ROOT=${MOBA_ROOT:-}
WAIT=${MOBA_WAIT:-180}
UNIT=moba-server@main
ENV_FILE=$ROOT/etc/moba/main.env
STATUS=$ROOT/run/moba

die() { echo "$1" >&2; exit 1; }
setting() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$2" | tail -1 | tr -d "\"'[:space:]"; }
# What the running server was started with, which can differ from the file.
running() {
    local pid
    pid=$(systemctl show "$UNIT" -p MainPID --value)
    [[ "$pid" =~ ^[1-9][0-9]*$ && -r "$ROOT/proc/$pid/environ" ]] || return 0
    tr '\0' '\n' < "$ROOT/proc/$pid/environ" | sed -n "s/^ACCOUNTS_MODE=//p" | tail -1 | tr -d "\"'[:space:]"
}
# Players and spectators on one port; fails when its status is missing or old.
people() {
    python3 - "$1" <<'PY'
import json, sys, time
try:
    with open(sys.argv[1]) as handle:
        row = json.load(handle)
    if not 0 <= time.time() - row["updated"] <= 10:
        sys.exit(1)
    print(int(row["players"]) + int(row["spectators"]))
except (OSError, KeyError, TypeError, ValueError):
    sys.exit(1)
PY
}
# Restarts the server and waits until it takes players.
restart() {
    local old current log
    old=$(systemctl show "$UNIT" -p InvocationID --value)
    systemctl restart "$UNIT" || return 1
    for ((i = 0; i < WAIT; i++)); do
        current=$(systemctl show "$UNIT" -p InvocationID --value)
        if [[ -n "$current" && "$current" != "$old" ]] && systemctl is-active --quiet "$UNIT"; then
            log=$(journalctl -u "$UNIT" "_SYSTEMD_INVOCATION_ID=$current" -o cat)
            # The server falls back to no accounts when its build holds no keys.
            if grep -qF "Running with accounts off" <<< "$log"; then
                echo "The server's build has no sign-in keys." >&2
                return 1
            fi
            if grep -qF "listening on UDP $PORT," <<< "$log"; then return 0; fi
        fi
        sleep 1
    done
    return 1
}

[[ -f "$ENV_FILE" ]] || die "This is not the LIVE server: $ENV_FILE is missing. Nothing changed."
PORT=$(setting PORT "$ENV_FILE")
[[ "$PORT" =~ ^[0-9]+$ ]] || die "No PORT in $ENV_FILE. Nothing changed."
MODE=${1:-}
now=$(running)
case "$MODE" in
    "") echo "Accounts are ${now:-off} on the running server and $(setting ACCOUNTS_MODE "$ENV_FILE") in the settings."; exit 0;;
    off|optional|required) ;;
    *) die "Usage: moba-accounts [off|optional|required]";;
esac
[[ -n "$ROOT" || $EUID == 0 ]] || die "Run this as root. Nothing changed."
if [[ "$now" == "$MODE" && "$(setting ACCOUNTS_MODE "$ENV_FILE")" == "$MODE" ]]; then
    echo "Accounts are already $MODE. Nothing changed."
    exit 0
fi
# No match may start on another port between the check and the restart.
exec 9> "$STATUS/allocate.lock"
flock -w 30 9 || die "The server is busy starting a match. Try again in a minute. Nothing changed."
# Asked only now, because a deploy can start while this waits for the lock.
[[ ! -e "$ROOT/opt/moba/main/pending.sha256" ]] || die "A new build is being installed. Try again in a few minutes. Nothing changed."
extra=$(systemctl list-units --state=active,activating --no-legend --plain 'moba-match@*.service')
[[ -z "$extra" ]] || die "A match is running on this box. Try again when it is over. Nothing changed."
if systemctl is-active --quiet "$UNIT"; then
    count=$(people "$STATUS/$PORT.json") || die "Can't tell whether anyone is playing. Nothing changed."
    [[ "$count" == 0 ]] || die "$count on the server right now. Try again when it is empty. Nothing changed."
fi

# Finish, or undo, even when the connection to the box drops.
trap '' HUP PIPE
backup=$ENV_FILE.before-accounts
cp -p "$ENV_FILE" "$backup"
next=$(mktemp "$ENV_FILE.XXXXXX")
trap 'rm -f "$next"' EXIT
grep -Ev '^[[:space:]]*ACCOUNTS_(MODE|INSTANCE)[[:space:]]*=' "$backup" > "$next" || true
[[ -z "$(tail -c1 "$next")" ]] || echo >> "$next"
printf 'ACCOUNTS_MODE=%s\nACCOUNTS_INSTANCE=main\n' "$MODE" >> "$next"
# Players' sign-in tickets name the address they join.
[[ -n "$(setting ACCOUNTS_AUDIENCE "$next")" ]] || echo "ACCOUNTS_AUDIENCE=149.28.122.181" >> "$next"
chmod --reference="$backup" "$next"
chown --reference="$backup" "$next"
mv "$next" "$ENV_FILE"

if restart && [[ "$(running)" == "$MODE" ]]; then
    echo "Done. Accounts are $MODE and the server takes players on port $PORT."
    echo "To go back: moba-accounts ${now:-off}"
    exit 0
fi
cp -p "$backup" "$ENV_FILE"
echo "The server didn't come up with accounts $MODE. Putting the old settings back." >&2 || true
restart || die "The server didn't come back with the old settings either. Look at: journalctl -u $UNIT -n 50"
die "The old settings are back and the server takes players. Accounts did not change."
