#!/usr/bin/env python3
"""Plays 3v3v3 bot sims with the same three lineups turned round the seats
(tests/bot_sim.gd --rotate), four at a time. A job is "kind:seed:rotate",
where kind is "fixed" (the default match's teams), "random" (drawn from seed)
or three Voyager ids, "strafe,keel,coil", that replace the green lineup.
Usage: delta_seat_batch.py GODOT OUT.json MINUTES JOB [JOB ...]"""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

godot, out, minutes, *jobs = sys.argv[1:]


def play(job):
    kind, seed, rotate = job.split(":")
    cmd = [godot, "--headless", "--path", ".", "--fixed-fps", "30", "res://tests/bot_sim.tscn", "--",
           "--delta", "--minutes=" + minutes, "--roster-seed=" + seed, "--rotate=" + rotate,
           "--sim-seed=%d" % (int(seed) * 10 + int(rotate) + (5 if kind == "random" else 0))]
    if kind == "random":
        cmd.append("--random-lineups")
    elif "," in kind:
        cmd.append("--green-lineup=" + kind)
    try:
        text = subprocess.run(cmd, capture_output=True, text=True, timeout=4200).stdout
    except subprocess.TimeoutExpired:
        return {"job": job, "error": "timeout"}
    for line in text.splitlines():
        if line.startswith("SIM_JSON "):
            r = json.loads(line[9:])
            r["job"] = job
            print(job, "winner", r["winner"], r["game_minutes"], "min", r["wall_seconds"], "s", flush=True)
            return r
    print(job, "no result", text[-800:], flush=True)
    return {"job": job, "error": "no SIM_JSON line"}


with ThreadPoolExecutor(4) as pool:
    results = list(pool.map(play, jobs))
json.dump({"sims": results}, open(out, "w"))
