#!/usr/bin/env python3
"""Runs tests/delta_wave_probe.tscn for many seeds and both spawn orders.
Usage: delta_wave_batch.py GODOT OUT.json MINUTES "SEED ORDER" ..."""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

godot, out, minutes, *jobs = sys.argv[1:]


def play(job):
    seed, order = job.split()
    text = subprocess.run([godot, "--headless", "--path", ".", "--fixed-fps", "30", "res://tests/delta_wave_probe.tscn",
                           "--", "--minutes=" + minutes, "--sim-seed=" + seed, "--order=" + order],
                          capture_output=True, text=True, timeout=2400).stdout
    for line in text.splitlines():
        if line.startswith("PROBE "):
            print(job, flush=True)
            return json.loads(line[6:])
    return {"job": job, "error": text[-300:]}


with ThreadPoolExecutor(4) as pool:
    results = list(pool.map(play, jobs))
json.dump({"sims": results}, open(out, "w"))
