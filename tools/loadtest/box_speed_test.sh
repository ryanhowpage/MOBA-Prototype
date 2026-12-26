#!/usr/bin/env bash
# How well does this machine run one 5v5? Plays the opening of a bots-only
# match with the published DEV server build and reports how close to 60 updates
# a second it stays as the units pile up. Compare machines by running it on each.
#
# On a new rented Ubuntu server, paste this as its Cloud-Init User-Data. When it
# is done (about 3 minutes) the result is at http://<server address>/ :
#   #!/bin/bash
#   curl -fsSL https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/beta/nebula-touched/tools/loadtest/box_speed_test.sh | bash -s -- --serve
# By hand, on any Linux machine (never while players are on it):
#   bash box_speed_test.sh [--seconds=100] [--port=7990]
# It installs nothing and writes only to a temporary folder. --serve also opens
# port 80 and needs root. It downloads the public server-beta release.
set -euo pipefail
seconds=100 port=7990 serve=false
for a in "$@"; do
    case "$a" in
        --seconds=*) seconds=${a#*=} ;;
        --port=*) port=${a#*=} ;;
        --serve) serve=true ;;
        *) echo "Unknown option: $a" >&2; exit 2 ;;
    esac
done
dir=$(mktemp -d)
out=$dir/www
mkdir -p "$out"
echo "Test running. Reload in a few minutes." > "$out/index.txt"
if $serve; then
    if command -v ufw >/dev/null; then ufw allow 80/tcp >/dev/null || true; fi
    cat > "$dir/serve.py" <<'PY'
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        body = open(sys.argv[1], "rb").read()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a): pass
http.server.HTTPServer(("", 80), H).serve_forever()
PY
    nohup python3 "$dir/serve.py" "$out/index.txt" >/dev/null 2>&1 &
fi
bin=$dir/MOBA.x86_64
url=https://github.com/ryanhowpage/MOBA-Prototype/releases/download/server-beta
curl -fsSL -o "$bin" "$url/MOBA.x86_64"
want=$(curl -fsSL "$url/MOBA.x86_64.sha256" | cut -d' ' -f1)
[[ "$(sha256sum "$bin" | cut -d' ' -f1)" == "$want" ]] || { echo "Bad download" | tee "$out/index.txt"; exit 1; }
chmod +x "$bin"
# One core, as on the game servers; its own user folder, so no saves are touched.
HOME=$dir taskset -c 0 stdbuf -oL "$bin" --headless -- --server --autoplay-bots --port="$port" \
    --map=prime --team-size=5 --record --decision-log > "$dir/server.log" 2>&1 &
pid=$!
trap 'kill $pid 2>/dev/null || true' EXIT
for _ in {1..240}; do
    if grep -q "DedicatedServer: tick [1-9]" "$dir/server.log"; then break; fi
    kill -0 "$pid" || { tail -20 "$dir/server.log" | tee "$out/index.txt"; exit 1; }
    sleep 1
done
steal() { awk '/^cpu /{print $9, $2+$3+$4+$5+$6+$7+$8+$9}' /proc/stat; }
read -r s0 t0 < <(steal)
sleep "$seconds"
read -r s1 t1 < <(steal)
kill "$pid" 2>/dev/null || true
{
    echo "One 5v5 with bots, first $seconds s of the match. Target: 60 updates a second, processing under 16.7 ms."
    echo "Build $(echo "$want" | cut -c1-12), $(date -u +%FT%TZ)"
    echo "CPU: $(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1), $(nproc) core(s), $(sed -n 's/^cpu MHz[^:]*: //p' /proc/cpuinfo | head -1) MHz"
    echo "CPU time taken by the host: $(awk -v s=$((s1 - s0)) -v t=$((t1 - t0)) 'BEGIN { printf "%.1f%%", 100 * s / (t ? t : 1) }')"
    echo
    printf '%8s %6s %12s %14s %14s\n' tick units updates/s process_ms process_p99
    grep "DedicatedServer: tick [1-9]" "$dir/server.log" | sed -nE \
        's/.*tick ([0-9]+), [0-9]+ players, ([0-9]+) units.*frame avg ([0-9.]+) ms.*processing avg ([0-9.]+) ms, p99 ([0-9.]+) ms.*/\1 \2 \3 \4 \5/p' |
        awk '{ printf "%8d %6d %12.1f %14.1f %14.1f\n", $1, $2, 1000 / $3, $4, $5 }'
} | tee "$out/index.txt"
