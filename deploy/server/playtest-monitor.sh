#!/usr/bin/env bash
# Watches the game server during a playtest. Read-only: it never touches the
# server process, it only samples it and copies its log.
#
# Run on the VPS as the moba user:
#   bash playtest-monitor.sh start [hours]   sample in the background (default 8 hours)
#   bash playtest-monitor.sh status          is it running, and the last sample
#   bash playtest-monitor.sh report          summary of the newest session
#   bash playtest-monitor.sh stop            stop early
#
# Each session gets a folder under ~/playtest/ with:
#   stats.csv    one line every 10 s: CPU, memory, load, network, restarts
#   server.log   the server's own log for the session (joins, leaves, drafts,
#                matches, winners, playtest notes, errors)
set -u

# The box's own instance: beta on the BETA test server, else main (LIVE).
DEFAULT_INST=main
[ -d /opt/moba/beta ] && [ ! -d /opt/moba/main ] && DEFAULT_INST=beta
UNIT="${MOBA_UNIT:-moba-server@$DEFAULT_INST}"
ROOT="${MOBA_PLAYTEST_DIR:-$HOME/playtest}"
EVERY="${MOBA_SAMPLE_SECONDS:-10}"
PIDFILE="$ROOT/monitor.pid"

newest() { ls -1d "$ROOT"/20* 2>/dev/null | tail -1; }
running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }
server_pid() { systemctl show -p MainPID --value "$UNIT" 2>/dev/null; }
cpu_ticks() { awk '{print $14 + $15}' "/proc/$1/stat" 2>/dev/null || echo 0; }
net_bytes() { awk 'NR > 2 {sub(/:/, " "); if ($1 != "lo") {rx += $2; tx += $10}} END {printf "%.0f %.0f\n", rx, tx}' /proc/net/dev; }

save_log() {
	journalctl -u "$UNIT" --since "$(cat "$1/started")" --no-pager -o short-iso > "$1/server.log" 2>/dev/null
}

sample_loop() {
	local dir="$1" until="$2" hz pid last_pid="" ticks last_ticks=0 rx tx last_rx=0 last_tx=0 n=0
	hz=$(getconf CLK_TCK)
	echo "time,active,restarts,pid,cpu_percent,rss_mb,load1,mem_free_mb,rx_kbps,tx_kbps" > "$dir/stats.csv"
	read -r last_rx last_tx < <(net_bytes)
	while [ "$(date +%s)" -lt "$until" ]; do
		sleep "$EVERY"
		pid=$(server_pid)
		local cpu=0 rss=0
		if [ -n "$pid" ] && [ "$pid" != "0" ] && [ -r "/proc/$pid/stat" ]; then
			ticks=$(cpu_ticks "$pid")
			if [ "$pid" = "$last_pid" ]; then
				cpu=$(awk -v d=$((ticks - last_ticks)) -v hz="$hz" -v s="$EVERY" 'BEGIN {printf "%.1f", 100 * d / hz / s}')
			fi
			last_ticks=$ticks
			rss=$(awk '/VmRSS/ {printf "%.0f", $2 / 1024}' "/proc/$pid/status" 2>/dev/null)
		fi
		last_pid=$pid
		read -r rx tx < <(net_bytes)
		echo "$(date -u +%FT%TZ),$(systemctl is-active "$UNIT" 2>/dev/null),$(systemctl show -p NRestarts --value "$UNIT" 2>/dev/null),${pid:-0},$cpu,${rss:-0},$(cut -d' ' -f1 /proc/loadavg),$(awk '/MemAvailable/ {printf "%.0f", $2 / 1024}' /proc/meminfo),$(( (rx - last_rx) * 8 / 1000 / EVERY )),$(( (tx - last_tx) * 8 / 1000 / EVERY ))" >> "$dir/stats.csv"
		last_rx=$rx; last_tx=$tx
		n=$((n + 1))
		# Keep the log copy fresh, so a lost connection or reboot loses little.
		[ $((n % 6)) -eq 0 ] && save_log "$dir"
	done
	save_log "$dir"
	rm -f "$PIDFILE"
}

report() {
	local dir="$1"
	[ -d "$dir" ] || { echo "No playtest session found in $ROOT"; return 1; }
	running && save_log "$dir"
	local log="$dir/server.log" csv="$dir/stats.csv"
	echo "Playtest session: $dir"
	echo "Started: $(cat "$dir/started")   Samples: $(($(wc -l < "$csv") - 1)) (every $EVERY s)"
	awk -F, 'NR > 1 {n++; c += $5; if ($5 > cm) cm = $5; if ($5 >= 85) hot++; if ($6 > rm) rm = $6; if ($8 < mf || mf == "") mf = $8; if ($10 > tm) tm = $10; if ($2 != "active") down++; r = $3; if (NR == 2) r0 = $3}
		END {if (n) printf "CPU: average %.0f%%, peak %.0f%%, samples at 85%% or more: %d\nMemory: server peak %d MB, least free on the machine %d MB\nUpload peak: %d kbit/s\nSamples with the server not running: %d\nRestarts during the session: %d\n", c / n, cm, hot, rm, mf, tm, down, r - r0}' "$csv"
	if [ -s "$log" ]; then
		echo "Players joined: $(grep -c 'joins the' "$log")   left mid-game: $(grep -c 'a bot takes their seat' "$log")   never finished connecting: $(grep -c 'never said hello' "$log")"
		echo "Drafts started: $(grep -c 'draft starts' "$log")   matches started: $(grep -c 'match starts on' "$log")   matches won: $(grep -c 'team wins' "$log")   abandoned: $(grep -c 'everyone left the' "$log")"
		echo "Playtest notes: $(grep -c 'playtest note from' "$log")"
		echo "Error lines: $(grep -ciE 'SCRIPT ERROR|ERROR:|crash|segfault|core dumped|Out of memory' "$log")"
		grep -iE 'SCRIPT ERROR|ERROR:|crash|segfault|core dumped|Out of memory' "$log" | sed -E 's/^[^ ]+ [^ ]+ [^ ]+: //' | sort | uniq -c | sort -rn | head -15
	else
		echo "No server log captured yet."
	fi
}

case "${1:-}" in
	start)
		if running; then echo "Already watching (session $(newest))."; exit 0; fi
		hours="${2:-8}"
		dir="$ROOT/$(date -u +%Y-%m-%d_%H%M)"
		mkdir -p "$dir"
		date -u '+%Y-%m-%d %H:%M:%S UTC' > "$dir/started"
		until=$(( $(date +%s) + hours * 3600 ))
		# Its own session, so it keeps running after this SSH login ends.
		setsid nohup bash "$0" _loop "$dir" "$until" > "$dir/monitor.out" 2>&1 < /dev/null &
		echo $! > "$PIDFILE"
		echo "Watching $UNIT for $hours hours. Files go to $dir"
		;;
	status)
		if running; then
			echo "Watching. Session: $(newest)"
			tail -1 "$(newest)/stats.csv"
		else
			echo "Not watching. Newest session: $(newest)"
		fi
		;;
	stop)
		if running; then
			pkill -P "$(cat "$PIDFILE")" 2>/dev/null
			kill "$(cat "$PIDFILE")" 2>/dev/null
			rm -f "$PIDFILE"
			save_log "$(newest)"
			echo "Stopped. Session: $(newest)"
		else
			echo "Not watching."
		fi
		;;
	_loop)
		sample_loop "$2" "$3"
		;;
	report)
		report "$(newest)"
		;;
	*)
		sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
		;;
esac
