#!/usr/bin/env bash
# One-time setup for the LIVE server after Patch 0.18 (December 27, 2026).
# Run as root on its box. It updates the match directory, sets the address in
# players' sign-in tickets and lets players sign in (moba-accounts optional).
# It is safe to run again, and each step undoes itself when it fails.
set -euo pipefail
# Tests run it on a folder of their own.
ROOT=${MOBA_ROOT:-}
FROM=${MOBA_FROM:-https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/main/deploy/server}
ADDRESS=64.177.8.184
PROTOCOL=150
ENV_FILE=$ROOT/etc/moba/main.env
BIN=$ROOT/usr/local/bin
SAVED=$ROOT/root/before-0.18

stop() { echo; echo "STOPPED: $1"; exit 1; }
[[ -n "$ROOT" || $EUID == 0 ]] || stop "run this as root. Nothing changed."
[[ -f "$ENV_FILE" ]] || stop "this is not the LIVE server. Nothing changed."
[[ -n "$ROOT" ]] || hostname -I | tr ' ' '\n' | grep -qxF "$ADDRESS" || stop "this is not the new LIVE server ($ADDRESS). Nothing changed."
running=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["protocol"])' "$ROOT/run/moba/7777.json" 2>/dev/null || true)
[[ "$running" == "$PROTOCOL" ]] || stop "the server isn't running Patch 0.18 yet. Nothing changed."

new=$(mktemp -d)
trap 'rm -rf "$new"' EXIT
for f in moba-lobby.py moba-match.sh accounts-mode.sh; do
    curl -fsSL --retry 3 "$FROM/$f" -o "$new/$f" || stop "couldn't download $f. Nothing changed."
done
(cd "$new" && sha256sum -c --quiet) <<'SUMS' || stop "the files are not the tested ones. Nothing changed."
52ea158983ee7a0a47ec6a7901db31a150894dc238ea16e18a6379bd8c531d0e  moba-lobby.py
df2e48280d5b788af089a78135cf5b872aeec7ff6cb645266eb6ffa9a3105753  moba-match.sh
1d155e6e4ec7bfe4374326efbbfac77f6c1a18570d5cd83a1c967c1f6376defc  accounts-mode.sh
SUMS

if cmp -s "$new/moba-lobby.py" "$BIN/moba-lobby" && cmp -s "$new/moba-match.sh" "$BIN/moba-match"; then
    echo "The match directory is already up to date."
else
    mkdir -p "$SAVED"
    cp -p "$BIN/moba-lobby" "$BIN/moba-match" "$SAVED/"
    install -m 755 "$new/moba-lobby.py" "$BIN/moba-lobby"
    install -m 755 "$new/moba-match.sh" "$BIN/moba-match"
    port=$(sed -n 's/^PORT=//p' "$ROOT/etc/moba/lobby.env" | tail -1)
    up=
    if systemctl restart moba-lobby; then
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            sleep 1
            if curl -fsS -m 3 -o /dev/null "http://127.0.0.1:${port:-7780}/v1/health" 2>/dev/null; then up=1; break; fi
        done
    fi
    if [[ -z "$up" ]]; then
        cp -p "$SAVED/moba-lobby" "$SAVED/moba-match" "$BIN/"
        systemctl restart moba-lobby || true
        stop "the match directory didn't start, so the old one is back. Sign-in is unchanged."
    fi
    echo "The match directory is updated."
fi

install -m 755 "$new/accounts-mode.sh" "$ROOT/usr/local/sbin/moba-accounts"
# The box was set up with the old LIVE server's address, which sign-in tickets
# for this one don't carry. The server reads it when moba-accounts restarts it.
if grep -q '^[[:space:]]*ACCOUNTS_AUDIENCE[[:space:]]*=' "$ENV_FILE"; then
    sed -i "s/^[[:space:]]*ACCOUNTS_AUDIENCE[[:space:]]*=.*/ACCOUNTS_AUDIENCE=$ADDRESS/" "$ENV_FILE"
fi
"$ROOT/usr/local/sbin/moba-accounts" optional || stop "sign-in is not on (the line above says why). You can run this command again."
echo
grep "^ACCOUNTS_" "$ENV_FILE"
echo "ALL DONE. Players can sign in on LIVE."
