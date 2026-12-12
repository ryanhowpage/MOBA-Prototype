#!/usr/bin/env bash
# Install a release and let every old process finish serving its humans.
# A timer resumes the health check after a busy default match drains.
set -euo pipefail
INST=$1
NEW=$2
WAIT=${3:-900}
case "$INST" in main|beta|event) ;; *) exit 2;; esac
DIR=/opt/moba/$INST
UNIT=moba-server@$INST
PORT=$(sed -n 's/^PORT=//p' "/etc/moba/$INST.env")
[[ "$PORT" =~ ^[0-9]+$ ]]
pending="$DIR/pending.sha256"
extra_drains="$DIR/drained-extra-ports"
bin="$DIR/MOBA.x86_64"
occupancy() {
    if python3 - "/run/moba/$PORT.json" <<'PY'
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
    then return; fi
    journalctl -u "$UNIT" --since '-30s' -o cat | sed -n 's/.*tick [0-9]*, \([0-9]*\) players,.*/\1/p' | tail -1
}
# The old deploy's rule: the journal's last player count in 30 s, 0 when none is logged.
journal_players() {
    local n
    n=$(journalctl -u "$UNIT" --since '-30s' -o cat | sed -n 's/.*tick [0-9]*, \([0-9]*\) players,.*/\1/p' | tail -1)
    echo "${n:-0}"
}
invocation() { systemctl show "$UNIT" -p InvocationID --value; }

if [[ "$NEW" != --resume ]]; then
    [[ ! -e "$pending" && -s "$NEW" ]]
    chmod 755 "$NEW"
    want=$(sha256sum "$NEW" | cut -d' ' -f1)
    if [[ -f "$bin" ]]; then
        cp "$bin" "$bin.previous.tmp"
        mv "$bin.previous.tmp" "$bin.previous"
    fi
    # Persist the transaction before renaming the staged binary on this filesystem.
    [[ "$NEW" == "$bin.staged" ]] || mv "$NEW" "$bin.staged"
    rm -f "$DIR/drain.sent" "$extra_drains"
    invocation > "$DIR/previous.invocation"
    echo "$want" > "$pending.tmp"
    mv "$pending.tmp" "$pending"
fi
want=$(cat "$pending")
old=$(cat "$DIR/previous.invocation")
if [[ -f "$bin.staged" ]]; then
    mv -f "$bin.staged" "$bin"
fi

# Serialize allocation and drain marking. A match allocated later uses the new binary.
exec 9>/run/moba/allocate.lock
flock 9
if [[ ! -e "$DIR/drain.sent" ]]; then
    if [[ -n "$old" && "$(invocation)" == "$old" ]]; then
        touch "/run/moba/$PORT.drain"
        # A concurrent natural restart can clear (or precede) our touch.
        if [[ "$(invocation)" != "$old" ]]; then rm -f "/run/moba/$PORT.drain"; fi
    fi
    units=$(systemctl list-units --state=active,activating --no-legend --plain 'moba-match@*.service')
    while read -r unit _; do
        [[ "$unit" =~ ^moba-match@([0-9]+)\.service$ ]] || continue
        marker=/run/moba/${BASH_REMATCH[1]}.drain
        if [[ ! -e "$marker" ]]; then
            echo "${BASH_REMATCH[1]}" >> "$extra_drains"
            touch "$marker"
        fi
        if ! systemctl is-active --quiet "$unit"; then
            state=$(systemctl show "$unit" -p ActiveState --value)
            [[ "$state" != inactive && "$state" != failed ]] || rm -f "$marker"
        fi
    done <<< "$units"
    touch "$DIR/drain.sent"
fi
flock -u 9
if ! systemctl is-active --quiet "$UNIT"; then
    sudo /usr/bin/systemctl start "$UNIT" || true
fi
# True when the running server process was started without --status-file:
# a build or service file from before drain support, which ignores markers.
legacy_process() {
    local pid
    pid=$(systemctl show "$UNIT" -p MainPID --value)
    [[ -n "$pid" && "$pid" != 0 && -r "/proc/$pid/cmdline" ]] || return 1
    ! tr '\0' '\n' < "/proc/$pid/cmdline" | grep -q -- '^--status-file='
}
deadline=$((SECONDS + WAIT))
while [[ -n "$old" && "$(invocation)" == "$old" ]] && systemctl is-active --quiet "$UNIT"; do
    # A build from before drain support writes no status file and ignores the
    # drain marker: restart it the old way, once its journal shows nobody in a match.
    if legacy_process && [[ "$(journal_players)" == 0 ]]; then
        echo "$UNIT runs a build without drain support and is empty; restarting it"
        rm -f "/run/moba/$PORT.drain"
        sudo /usr/bin/systemctl restart "$UNIT"
        break
    fi
    if (( SECONDS >= deadline )); then
        count=$(occupancy || true)
        echo "Waiting for $UNIT to drain (last occupancy: ${count:-unknown})"
        exit 0
    fi
    sleep 1
done
# A new build first logs "listening on UDP" after Godot boots; give a slow
# box (1 vCPU) up to 3 minutes before calling the build failed.
for _ in {1..180}; do
    current=$(invocation)
    if [[ -n "$current" && "$current" != "$old" ]] && systemctl is-active --quiet "$UNIT" &&
        journalctl -u "$UNIT" "_SYSTEMD_INVOCATION_ID=$current" -o cat | grep -F "listening on UDP $PORT," >/dev/null; then
        echo "$want" > "$DIR/build.sha256.tmp"
        mv "$DIR/build.sha256.tmp" "$DIR/build.sha256"
        rm -f "$pending" "$extra_drains" "$DIR/drain.sent" "$DIR/failed.sha256" "$DIR/previous.invocation"
        echo "$UNIT is listening on the new build"
        exit 0
    fi
    sleep 1
done
if [[ -s "$bin.previous" ]]; then
    cp "$bin.previous" "$bin.rollback"
    mv "$bin.rollback" "$bin"
    flock 9
    if [[ -f "$extra_drains" ]]; then
        while read -r extra; do
            [[ "$extra" =~ ^[0-9]+$ ]] && rm -f "/run/moba/$extra.drain"
        done < "$extra_drains"
    fi
    flock -u 9
    # The failed build never listened, so nobody is on it: replace it now.
    rm -f "/run/moba/$PORT.drain"
    sudo /usr/bin/systemctl restart "$UNIT" || true
fi
echo "$want" > "$DIR/failed.sha256"
rm -f "$pending" "$extra_drains" "$DIR/drain.sent" "$DIR/previous.invocation"
echo "$UNIT failed its health check" >&2
exit 1
