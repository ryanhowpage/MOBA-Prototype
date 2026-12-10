#!/bin/sh
set -eu
case "$INST" in main|beta|event) ;; *) exit 2;; esac
cd "/opt/moba/$INST"
port=$1
set --
# Only the decision log follows the instance service's EXTRA_ARGS. Match
# ports, replay sharing and lobby options keep their existing settings.
if awk '
    /^[[:space:]]*EXTRA_ARGS=/ {
        sub(/^[[:space:]]*EXTRA_ARGS=[[:space:]]*/, "")
        gsub(/^[\"\047]|[\"\047][[:space:]]*$/, "")
        enabled = 0
        for (i = 1; i <= NF; i++) {
            if ($i == "--decision-log" || $i == "--decision-log=true") enabled = 1
            if ($i == "--decision-log=false") enabled = 0
        }
    }
    END { exit !enabled }
' "/etc/moba/$INST.env"; then
    set -- "$@" --decision-log
fi
[ "${TOURNAMENT:-false}" != true ] || set -- "$@" --tournament
[ -z "${SERIES:-}" ] || set -- "$@" "--series=$SERIES"
[ -z "${TEAM_NAMES:-}" ] || set -- "$@" "--team-names=$TEAM_NAMES"
[ -z "${PASSWORD:-}" ] || set -- "$@" "--password=$PASSWORD"
[ -z "${ADMIN_PASSWORD:-}" ] || set -- "$@" "--admin-password=$ADMIN_PASSWORD"
[ -z "${SPECTATOR_DELAY:-}" ] || set -- "$@" "--spectator-delay=$SPECTATOR_DELAY"
[ -z "${EVENT_MATCH:-}" ] || set -- "$@" "--event-match=$EVENT_MATCH"
[ -z "${FIRST_TEAM:-}" ] || set -- "$@" "--first-team=$FIRST_TEAM"
[ -z "${RESULTS_DIR:-}" ] || set -- "$@" "--results-dir=$RESULTS_DIR"
case "${OFFICIAL:-}" in
    true) set -- "$@" --official ;;
    false) set -- "$@" --no-official ;;
esac
case "${FEARLESS:-}" in
    true) set -- "$@" --fearless ;;
    false) set -- "$@" --no-fearless ;;
esac
exec /usr/bin/stdbuf -oL -eL ./MOBA.x86_64 --headless -- --server "--port=$port" \
    "--map=$MAP" "--team-size=$TEAM_SIZE" "--max-players=10" "--match-name=$MATCH_NAME" \
    "--status-file=/run/moba/$port.json" "--exit-when-idle=$IDLE_EXIT" --record "$@"
