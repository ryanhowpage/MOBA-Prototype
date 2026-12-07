#!/bin/sh
set -eu
case "$INST" in main|beta|event) ;; *) exit 2;; esac
cd "/opt/moba/$INST"
exec /usr/bin/stdbuf -oL -eL ./MOBA.x86_64 --headless -- --server "--port=$1" \
    "--map=$MAP" "--team-size=$TEAM_SIZE" "--max-players=10" "--match-name=$MATCH_NAME" \
    "--status-file=/run/moba/$1.json" "--exit-when-idle=$IDLE_EXIT" --record
