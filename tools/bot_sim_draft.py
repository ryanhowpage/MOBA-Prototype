#!/usr/bin/env python3
"""5v5 bot sims with a learning draft: bots draft both teams from weights that
start equal and learn from results, batch after batch.

Each batch: draft `--drafts` matches (alternating picks, blue first, no
duplicates), play each one twice with the teams on swapped sides (so map
side cancels out), then update the draft policy from every result so far.
Nothing about the Voyagers themselves changes: this only measures.

The policy (kept in --state, a JSON file carried over between batches):
- strength[v]: from v's win rate, shrunk toward 50% while games are few.
- synergy[a|b]: how much better a and b do together than their own win
  rates predict (same team).
- counter[a|b]: how much better a does against b than their win rates
  predict (opposite teams).
A pick's score is LEARN * (strength + mean synergy with the picks already on
its team + mean counter against the enemy picks so far). Pick odds are
softmax(score) mixed with a FLOOR share of uniform, so no Voyager's odds ever
reach zero; nothing else forces variety.

Usage, from the project folder:
  python3 tools/bot_sim_draft.py --godot PATH --batches 10 --drafts 15 --jobs 4 \
      --out-dir /path/to/bot-sims
Each batch appends its games to games.jsonl and its weights to weights.jsonl
in --out-dir; --state defaults to <out-dir>/draft_state.json. Run it again
with the same --out-dir to add batches.
"""
import argparse
import itertools
import json
import math
import os
import random
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

LEARN = 4.0       # how sharply the draft leans on what it has learned
FLOOR = 0.05      # share of pick odds spread evenly over every free Voyager
PRIOR = 4.0       # pseudo-games at 50% that shrink small samples
PICK_ORDER = [0, 1, 0, 1, 0, 1, 0, 1, 0, 1]   # blue, red, alternating


def voyagers(project):
    out = []
    data = os.path.join(project, "data")
    for f in sorted(os.listdir(data)):
        if not f.endswith(".tres"):
            continue
        with open(os.path.join(data, f), encoding="utf-8") as fh:
            head = fh.readline()
        if 'script_class="ChampionData"' in head:
            out.append(f[:-5])
    return out


def key(a, b):
    return a + "|" + b


def pair(a, b):
    return key(*sorted((a, b)))


def shrunk(wins, games):
    return (wins + PRIOR * 0.5) / (games + PRIOR)


def new_state(pool):
    return {"pool": pool, "batches": 0, "strength": {v: 0.0 for v in pool},
            "synergy": {}, "counter": {}, "totals": {"solo": {}, "duo": {}, "vs": {}}}


def score(state, v, mine, theirs):
    s = state["strength"].get(v, 0.0)
    if mine:
        s += sum(state["synergy"].get(pair(v, m), 0.0) for m in mine) / len(mine)
    if theirs:
        s += sum(state["counter"].get(key(v, e), 0.0) for e in theirs) / len(theirs)
    return LEARN * s


def draft(state, rng):
    """Returns (teams, picks): picks are {slot, team, voyager, prob}."""
    free = list(state["pool"])
    teams = [[], []]
    picks = []
    for slot, t in enumerate(PICK_ORDER, start=1):
        scores = [score(state, v, teams[t], teams[1 - t]) for v in free]
        top = max(scores)
        ex = [math.exp(s - top) for s in scores]
        tot = sum(ex)
        probs = [(1.0 - FLOOR) * e / tot + FLOOR / len(free) for e in ex]
        r = rng.random()
        acc = 0.0
        idx = len(free) - 1
        for i, p in enumerate(probs):
            acc += p
            if r <= acc:
                idx = i
                break
        v = free.pop(idx)
        teams[t].append(v)
        picks.append({"slot": slot, "team": t, "voyager": v, "prob": round(probs[idx], 4)})
    return teams, picks


def update(state):
    """Recomputes strength, synergy and counter from every result so far."""
    tot = state["totals"]
    wr = {}
    for v in state["pool"]:
        w, g = tot["solo"].get(v, [0, 0])
        wr[v] = shrunk(w, g)
        state["strength"][v] = wr[v] - 0.5
    state["synergy"] = {}
    for k, (w, g) in tot["duo"].items():
        a, b = k.split("|")
        if a not in wr or b not in wr:
            continue
        state["synergy"][k] = shrunk(w, g) - (wr[a] + wr[b]) / 2.0
    state["counter"] = {}
    for k, (w, g) in tot["vs"].items():
        a, b = k.split("|")
        if a not in wr or b not in wr:
            continue
        state["counter"][k] = shrunk(w, g) - (0.5 + (wr[a] - wr[b]) / 2.0)


def add_result(state, teams, winner):
    tot = state["totals"]
    for t in (0, 1):
        won = 1 if winner == t else 0
        for v in teams[t]:
            s = tot["solo"].setdefault(v, [0, 0])
            s[0] += won
            s[1] += 1
        for a, b in itertools.combinations(teams[t], 2):
            s = tot["duo"].setdefault(pair(a, b), [0, 0])
            s[0] += won
            s[1] += 1
        for a in teams[t]:
            for b in teams[1 - t]:
                s = tot["vs"].setdefault(key(a, b), [0, 0])
                s[0] += won
                s[1] += 1


def run_one(args, teams, swap):
    blue, red = (teams[1], teams[0]) if swap else (teams[0], teams[1])
    cmd = [args.godot, "--headless", "--path", ".", "--fixed-fps", "30",
           "res://tests/bot_sim.tscn", "--", "--minutes=%g" % args.minutes,
           "--roster=%s/%s" % (",".join(blue), ",".join(red))]
    t0 = time.time()
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=args.timeout).stdout
    except subprocess.TimeoutExpired:
        return {"error": "timeout"}
    for line in out.splitlines():
        if line.startswith("SIM_JSON "):
            r = json.loads(line[len("SIM_JSON "):])
            r["wall_total"] = round(time.time() - t0, 1)
            return r
    return {"error": "no SIM_JSON line", "tail": out[-400:]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", default="godot")
    ap.add_argument("--batches", type=int, default=1)
    ap.add_argument("--drafts", type=int, default=15, help="drafts per batch (each played twice)")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--minutes", type=float, default=55.0)
    ap.add_argument("--timeout", type=float, default=3600.0)
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--state", default="")
    ap.add_argument("--seed", type=int, default=0, help="draft RNG seed (default: batch number)")
    ap.add_argument("--until", type=float, default=0.0,
                    help="continuous mode: keep every job busy until this Unix time (no new game "
                         "starts within --last-start seconds of it); the policy updates every "
                         "2 x --drafts finished games, and each update counts as a batch")
    ap.add_argument("--last-start", type=float, default=900.0)
    ap.add_argument("--after-batch", default="", help="shell command to run after each batch")
    ap.add_argument("--export", default="", help="only write the in-game weights JSON from --state to this path")
    args = ap.parse_args()
    os.makedirs(args.out_dir, exist_ok=True)
    state_path = args.state or os.path.join(args.out_dir, "draft_state.json")
    if os.path.exists(state_path):
        with open(state_path) as f:
            state = json.load(f)
        if not args.export:
            state["pool"] = voyagers(".")
            for name in state["pool"]:
                state["strength"].setdefault(name, 0.0)
    else:
        state = new_state(voyagers("."))
    if args.export:
        export_weights(state, args.export)
        print("wrote", args.export)
        return 0
    print("pool: %d Voyagers" % len(state["pool"]), flush=True)
    if args.until > 0:
        return continuous(args, state, state_path)

    for _ in range(args.batches):
        b = state["batches"] + 1
        rng = random.Random(args.seed * 1000 + b if args.seed else b)
        drafts = [draft(state, rng) for _ in range(args.drafts)]
        jobs = [(i, sw) for i in range(len(drafts)) for sw in (False, True)]
        print("batch %d: %d drafts, %d games" % (b, len(drafts), len(jobs)), flush=True)
        t0 = time.time()
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            results = list(pool.map(lambda j: run_one(args, drafts[j[0]][0], j[1]), jobs))
        with open(os.path.join(args.out_dir, "games.jsonl"), "a") as f:
            for (i, sw), r in zip(jobs, results):
                teams, picks = drafts[i]
                # Winner as a draft team (0 = drafted first), whatever side it played.
                w = r.get("winner", -1)
                dwin = -1 if w < 0 else (1 - w if sw else w)
                if "error" not in r and dwin >= 0:
                    add_result(state, teams, dwin)
                f.write(json.dumps({"batch": b, "draft": i, "swapped": sw, "draft_teams": teams,
                                    "picks": picks, "draft_winner": dwin, "sim": r}) + "\n")
        weights_before = dict(state["strength"])
        update(state)
        state["batches"] = b
        with open(state_path, "w") as f:
            json.dump(state, f)
        ok = sum(1 for r in results if "error" not in r and r.get("winner", -1) >= 0)
        with open(os.path.join(args.out_dir, "weights.jsonl"), "a") as f:
            f.write(json.dumps({"batch": b, "decided": ok, "games": len(results),
                                "strength_before": weights_before, "strength": state["strength"],
                                "pick_odds_first": first_pick_odds(state)}) + "\n")
        print("batch %d done in %.0f min: %d/%d decided" % (b, (time.time() - t0) / 60, ok, len(results)), flush=True)
    return 0


def continuous(args, state, state_path):
    """Keeps --jobs games running until --until. Each draft is played on both
    sides; new drafts use the newest policy. Every 2 x --drafts finished games
    the policy is re-learned (one batch)."""
    import queue
    import threading
    done = queue.Queue()
    per_batch = 2 * args.drafts
    rng = random.Random(args.seed or int(time.time()))
    next_draft = [0]
    history = os.path.join(args.out_dir, "games.jsonl")
    if os.path.exists(history):
        with open(history) as f:
            for line in f:
                next_draft[0] = max(next_draft[0], json.loads(line).get("draft", 0) + 1)
    pending = []      # jobs waiting for a free worker: (draft id, batch, teams, picks, swapped)
    running = [0]
    finished = []

    def worker(job):
        did, b, teams, picks, sw = job
        r = run_one(args, teams, sw)
        done.put((did, b, teams, picks, sw, r))

    def start_more():
        while running[0] < args.jobs and time.time() < args.until - args.last_start:
            if not pending:
                teams, picks = draft(state, rng)
                b = state["batches"] + 1
                pending.append((next_draft[0], b, teams, picks, False))
                pending.append((next_draft[0], b, teams, picks, True))
                next_draft[0] += 1
            job = pending.pop(0)
            running[0] += 1
            threading.Thread(target=worker, args=(job,), daemon=True).start()

    t0 = time.time()
    start_more()
    while running[0] > 0:
        did, b, teams, picks, sw, r = done.get()
        running[0] -= 1
        w = r.get("winner", -1)
        dwin = -1 if w < 0 else (1 - w if sw else w)
        if "error" not in r and dwin >= 0:
            add_result(state, teams, dwin)
        with open(os.path.join(args.out_dir, "games.jsonl"), "a") as f:
            f.write(json.dumps({"batch": b, "draft": did, "swapped": sw, "draft_teams": teams,
                                "picks": picks, "draft_winner": dwin, "sim": r}) + "\n")
        finished.append(r)
        print("game done: draft %d%s, winner %s (%d this batch)" % (did, " swapped" if sw else "", dwin, len(finished)), flush=True)
        if len(finished) >= per_batch or (running[0] == 0 and finished and not pending):
            end_batch(args, state, state_path, finished, t0)
            finished = []
            t0 = time.time()
        start_more()
    return 0


def end_batch(args, state, state_path, results, t0):
    b = state["batches"] + 1
    weights_before = dict(state["strength"])
    update(state)
    state["batches"] = b
    with open(state_path, "w") as f:
        json.dump(state, f)
    ok = sum(1 for r in results if "error" not in r and r.get("winner", -1) >= 0)
    with open(os.path.join(args.out_dir, "weights.jsonl"), "a") as f:
        f.write(json.dumps({"batch": b, "decided": ok, "games": len(results),
                            "strength_before": weights_before, "strength": state["strength"],
                            "pick_odds_first": first_pick_odds(state)}) + "\n")
    print("batch %d done in %.0f min: %d/%d decided" % (b, (time.time() - t0) / 60, ok, len(results)), flush=True)
    if args.after_batch:
        subprocess.run(args.after_batch, shell=True)


def export_weights(state, path):
    """Writes the learned policy for the in-game bot draft (net/learned_draft.gd)."""
    def clean(d):
        return {k: round(v, 4) for k, v in sorted(d.items()) if abs(v) >= 0.001}
    games = sum(g for _, g in state["totals"]["solo"].values()) // 10
    with open(path, "w") as f:
        json.dump({"version": 1, "batches": state["batches"], "games": games, "learn": LEARN, "floor": FLOOR,
                   "strength": clean(state["strength"]), "synergy": clean(state["synergy"]),
                   "counter": clean(state["counter"])}, f, indent="\t", sort_keys=True)
        f.write("\n")


def first_pick_odds(state):
    """The odds of each Voyager as the very first pick, under the current policy."""
    free = state["pool"]
    scores = [score(state, v, [], []) for v in free]
    top = max(scores)
    ex = [math.exp(s - top) for s in scores]
    tot = sum(ex)
    return {v: round((1.0 - FLOOR) * e / tot + FLOOR / len(free), 4) for v, e in zip(free, ex)}


if __name__ == "__main__":
    sys.exit(main())
