#!/bin/sh
set -eu
case "$INST" in main|beta|event) ;; *) exit 2;; esac
cd "/opt/moba/$INST"
# Match units inherit the account policy for the named deployment.
ACCOUNTS_INSTANCE=$INST
account_setting() {
    awk -v key="$1" '
        $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
            value = $0
            sub(/^[^=]*=[[:space:]]*/, "", value)
            sub(/[[:space:]]+$/, "", value)
            quote = substr(value, 1, 1)
            if ((quote == "\"" || quote == "\047") && substr(value, length(value), 1) == quote)
                value = substr(value, 2, length(value) - 2)
        }
        END {print value}
    ' "/etc/moba/$INST.env"
}
ACCOUNTS_MODE=$(account_setting ACCOUNTS_MODE)
ACCOUNTS_AUDIENCE=$(account_setting ACCOUNTS_AUDIENCE)
ACCOUNTS_PUBLIC_URL=$(account_setting ACCOUNTS_PUBLIC_URL)
ACCOUNTS_REQUIRE_DEV=$(account_setting ACCOUNTS_REQUIRE_DEV)
export ACCOUNTS_INSTANCE ACCOUNTS_MODE ACCOUNTS_AUDIENCE ACCOUNTS_PUBLIC_URL ACCOUNTS_REQUIRE_DEV
port=$1
set --
# Only decision logging, build checks and replay retention follow EXTRA_ARGS. Match
# ports, replay sharing and lobby options keep their existing settings.
extra_enabled() {
    awk -v flag="$1" '
    /^[[:space:]]*EXTRA_ARGS=/ {
        sub(/^[[:space:]]*EXTRA_ARGS=[[:space:]]*/, "")
        gsub(/^[\"\047]|[\"\047][[:space:]]*$/, "")
        enabled = 0
        keep = ""
        for (i = 1; i <= NF; i++) {
            if ($i ~ /^--replay-keep=[0-9]+$/) keep = $i
            if ($i == flag) enabled = 1
            if (flag == "--decision-log" && $i == "--decision-log=true") enabled = 1
            if (flag == "--decision-log" && $i == "--decision-log=false") enabled = 0
        }
    }
    END {
        if (flag == "--replay-keep") print keep
        else exit !enabled
    }
    ' "/etc/moba/$INST.env"
}
if extra_enabled --decision-log; then set -- "$@" --decision-log; fi
if extra_enabled --build-check; then set -- "$@" --build-check; fi
keep=$(extra_enabled --replay-keep)
[ -z "$keep" ] || set -- "$@" "$keep"
[ "${TOURNAMENT:-false}" != true ] || set -- "$@" --tournament
[ -z "${SERIES:-}" ] || set -- "$@" "--series=$SERIES"
[ -z "${TEAM_NAMES:-}" ] || set -- "$@" "--team-names=$TEAM_NAMES"
[ -z "${PASSWORD:-}" ] || set -- "$@" "--password=$PASSWORD"
[ -z "${ADMIN_PASSWORD:-}" ] || set -- "$@" "--admin-password=$ADMIN_PASSWORD"
[ -z "${SPECTATOR_DELAY:-}" ] || set -- "$@" "--spectator-delay=$SPECTATOR_DELAY"
[ -z "${EVENT_MATCH:-}" ] || set -- "$@" "--event-match=$EVENT_MATCH"
[ -z "${SERIES_WINS:-}" ] || set -- "$@" "--series-wins=$SERIES_WINS"
[ -z "${START_WINS:-}" ] || set -- "$@" "--start-wins=$START_WINS"
[ -z "${USED_VOYAGERS:-}" ] || set -- "$@" "--used-voyagers=$USED_VOYAGERS"
[ -z "${RANKED_MATCH:-}" ] || set -- "$@" "--ranked-match=$RANKED_MATCH"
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
