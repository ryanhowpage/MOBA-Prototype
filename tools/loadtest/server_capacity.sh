#!/usr/bin/env bash
# Run on the game host as moba. No test process uses a production match port.
set -euo pipefail
if [[ $(id -un) != moba || $EUID -eq 0 ]]; then
    echo "Run as the moba user." >&2
    exit 2
fi
set -a
source /etc/moba/lobby.env
set +a
exec python3 - "$@" <<'PY'
import argparse
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--max", type=int, default=6, choices=range(1, 65))
parser.add_argument("--out", default="server_capacity.json")
args = parser.parse_args()
binary = Path("/opt/moba") / os.environ["INST"] / "MOBA.x86_64"
status = Path("/run/moba") / (os.environ["DEFAULT_PORT"] + ".json")
stats = re.compile(r"frame avg ([\d.]+) ms, p99 ([\d.]+) ms, max ([\d.]+) ms, slow frames (\d+)/(\d+), processing avg ([\d.]+) ms, p99 ([\d.]+) ms, max ([\d.]+) ms, cpu ([\d.]+)%")
processes = []
rows = []


def idle_lobby():
    row = json.loads(status.read_text())
    if not (0 <= time.time() - row["updated"] <= 10 and row["phase"] == "lobby"
            and row["players"] == row["spectators"] == 0):
        raise SystemExit("Default match is occupied or its status is stale.")


def launch(command, log):
    with log.open("w") as stream:
        process = subprocess.Popen(command, stdout=stream, stderr=subprocess.STDOUT)
    processes.append(process)
    return process


def stop():
    for proc in processes:
        if proc.poll() is None:
            proc.terminate()
    for proc in processes:
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
    processes.clear()


def wait_checked(seconds):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        idle_lobby()
        if any(proc.poll() is not None for proc in processes):
            raise SystemExit("A test process exited before sampling finished.")
        time.sleep(min(1, max(0, deadline - time.monotonic())))


def cpu_ticks():
    fields = list(map(int, Path("/proc/stat").read_text().splitlines()[0].split()[1:9]))
    return sum(fields), fields[3] + fields[4]


def memory_mb(path, field):
    line = next(s for s in path.read_text().splitlines() if s.startswith(field + ":"))
    return int(line.split()[1]) / 1024


def persist(capacity):
    target = Path(args.out)
    with tempfile.NamedTemporaryFile(mode="w", dir=target.parent, delete=False) as out:
        json.dump(dict(capacity_bots_only=capacity, trials=rows), out, indent=2)
    os.replace(out.name, target)


def interrupted(*_):
    raise KeyboardInterrupt


signal.signal(signal.SIGTERM, interrupted)
capacity = 0
idle_lobby()
with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    try:
        print("N Match Wall_avg_ms Wall_p99_ms Wall_max_ms Busy_avg_ms Busy_p99_ms Busy_max_ms Slow_pct  CPU_%  RSS_MB  Free_MB  Idle_%  Load1")
        for count in range(1, args.max + 1):
            logs = []
            for i in range(count):
                idle_lobby()
                log = folder / f"match-{i}.log"
                logs.append(log)
                launch([str(binary), "--headless", "--audio-driver", "Dummy", "--", "--server", "--autoplay-bots",
                        f"--port={7881+i}", "--record=false", "--tick-rate=60", "--map=prime", "--team-size=5"], log)
            wait_checked(60)
            offsets = [log.stat().st_size for log in logs]
            previous = cpu_ticks()
            idle_min, free_min, load_max = 100.0, float("inf"), 0.0
            rss = [0.0] * count
            for second in range(120):
                wait_checked(1)
                current = cpu_ticks()
                idle_min = min(idle_min, 100 * (current[1]-previous[1]) / max(1, current[0]-previous[0]))
                previous = current
                free_min = min(free_min, memory_mb(Path("/proc/meminfo"), "MemAvailable"))
                load_max = max(load_max, float(Path("/proc/loadavg").read_text().split()[0]))
                for i, proc in enumerate(processes):
                    rss[i] = max(rss[i], memory_mb(Path(f"/proc/{proc.pid}/status"), "VmRSS"))
                if free_min < 200 or idle_min < 10:
                    break
            passed = free_min >= 200 and idle_min >= 10
            measurements = []
            for i, log in enumerate(logs):
                with log.open("rb") as stream:
                    stream.seek(offsets[i])
                    samples = [list(map(float, m)) for m in stats.findall(stream.read().decode(errors="replace"))]
                if not samples:
                    passed = False
                    measurements.append(dict(port=7881+i, error="No stats in sample window"))
                    continue
                wall, wall_p99, wall_max, slow, frames, avg, p99, maximum, cpu = zip(*samples)
                slow_pct = 100 * sum(slow) / sum(frames)
                metrics = dict(port=7881+i, wall_avg_ms=sum(w*n for w,n in zip(wall,frames))/sum(frames),
                               wall_p99_ms=max(wall_p99), wall_max_ms=max(wall_max), slow_pct=slow_pct,
                               avg_ms=sum(v*n for v,n in zip(avg,frames))/sum(frames), p99_ms=max(p99),
                               max_ms=max(maximum), cpu=sum(cpu)/len(cpu), rss_mb=rss[i])
                measurements.append(metrics)
                print(f"{count} {i+1} {metrics['wall_avg_ms']:.2f} {max(wall_p99):.2f} {max(wall_max):.2f} "
                      f"{metrics['avg_ms']:.2f} {max(p99):.2f} {max(maximum):.2f} {slow_pct:.2f} "
                      f"{metrics['cpu']:.1f} {rss[i]:.1f} {free_min:.1f} {idle_min:.1f} {load_max:.2f}")
                passed = passed and max(p99) <= 12.5 and slow_pct < 2
            rows.append(dict(count=count, matches=measurements, passed=passed, min_idle_pct=idle_min,
                             min_available_mb=free_min, max_load1=load_max))
            stop()
            if passed:
                capacity = count
            persist(capacity)
            if not passed:
                break
        print(f"CAPACITY_BOTS_ONLY={capacity}")
    finally:
        stop()
PY
