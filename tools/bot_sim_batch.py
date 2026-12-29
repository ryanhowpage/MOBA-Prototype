#!/usr/bin/env python3
"""Runs many 5v5 bot sims with random rosters and prints per-Voyager win rates.

Each roster seed is played twice, once as drawn and once with the teams on
the other sides (--swap-sides), so the side the map favors cancels out.
Matches that hit the time cap without a core falling count as no result.

Usage, from the project folder:
  python tools/bot_sim_batch.py --godot "C:/path/to/godot.exe" --seeds 40 --jobs 4
Options:
  --godot PATH     Godot 4 executable (default: "godot" on PATH)
  --seeds N        roster seeds to play (each twice), default 20
  --first N        first seed, default 1 (to add more seeds to an earlier run)
  --jobs N         sims at once, default 2
  --minutes N      game-minute cap per sim, default 55
  --out PATH       also write every sim's summary and the table as JSON
  --timeout S      wall seconds before a sim is killed, default 3000
  --feature A,B    Voyagers (data file names) to test: each seed puts two of
                   them on opposite teams, rotating through the list
  --solo           with --feature: one featured Voyager a seed (rotating),
                   the other nine random and none of the featured ones
  --label TEXT     name for this run on the sim progress dashboard
  --delta          3v3v3 on The Delta: nine random Voyagers a seed, played three
                   times so each team has each base once. An even team wins 33%.
With --out, each finished match is saved right away to <out>.<id>.partial.jsonl. Run the
same command again after a stop to play only the missing and failed matches. The file goes
away once --out is written. The id changes with the settings and the game's files, so a
rerun on another build starts over and leaves the old matches in their own file.
Progress goes to sim-progress/<run>.json and the relay dashboard (see sim_progress.py).
"""
import argparse
import hashlib
import json
import os
import shlex
from pathlib import Path
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed

from sim_progress import SimProgress


def wilson(wins, games, z=1.96):
    """95% Wilson score interval for a win rate (sane at 0% and 100%)."""
    if games == 0:
        return 0.0, 1.0
    p = wins / games
    d = 1 + z * z / games
    c = (p + z * z / (2 * games)) / d
    h = z * ((p * (1 - p) / games + z * z / (4 * games * games)) ** 0.5) / d
    return max(0.0, c - h), min(1.0, c + h)


def read_log(path):
    """Rows of a one-game-per-line log. Cuts off a last line that was never finished."""
    rows = []
    if path.exists():
        with path.open("rb+") as f:
            while line := f.readline():
                if not line.endswith(b"\n"):
                    f.truncate(f.tell() - len(line))
                    break
                rows.append(json.loads(line))
    return rows


def write(path, text):
    """Replace a file in one step, so a crash never leaves half of it."""
    temp = path.with_suffix(path.suffix + ".tmp")
    temp.write_text(text, encoding="utf8")
    temp.replace(path)


def partial_log(args, out):
    """Where a run keeps its finished matches until `out` is written."""
    settings = {k: str(v) for k, v in vars(args).items() if k not in ("godot", "jobs", "timeout", "label", "out")}
    digest = hashlib.sha256(json.dumps(settings, sort_keys=True).encode())
    for folder, dirs, files in os.walk("."):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        for name in sorted(files):
            path = Path(folder, name)
            if path.suffix in (".gd", ".tres", ".tscn") or (path.suffix == ".json" and path.parts[0] == "data"):
                digest.update(path.as_posix().encode() + path.read_bytes())
    return Path(f"{out}.{digest.hexdigest()[:12]}.partial.jsonl")


def run_sim(args, flags):
    """Plays one match and returns its SIM_JSON summary, or {"error": ...}."""
    cmd = [args.godot, "--headless", "--path", ".", "--fixed-fps", "30",
           "res://tests/bot_sim.tscn", "--", "--minutes=%g" % args.minutes, *flags]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=args.timeout).stdout
    except subprocess.TimeoutExpired:
        return {"error": "timeout"}
    for line in out.splitlines():
        if line.startswith("SIM_JSON "):
            return json.loads(line[len("SIM_JSON "):])
    return {"error": "no SIM_JSON line", "tail": out[-400:]}


def decision_log_stem(seed, swap, rotate=None):
    return f"seed{seed}" + ("_swap" if swap else "") + (f"_turn{rotate}" if rotate else "")


def run_one(args, seed, swap, extra_flags=(), rotate=None):
    flags = ["--roster-seed=%d" % seed]
    if swap:
        flags.append("--swap-sides")
    if args.feature:
        flags.append("--feature=" + args.feature)
        if args.solo:
            flags.append("--feature-solo")
    if getattr(args, "decision_log_dir", None):
        stem = decision_log_stem(seed, swap, rotate)
        flags.append(f"--decision-log={args.decision_log_dir.resolve() / (stem + '.dlog')}")
    flags.extend(getattr(args, "extra", ()))
    if rotate is not None:
        flags += ["--delta", "--rotate=%d" % rotate]
    flags.extend(extra_flags)
    r = run_sim(args, flags)
    if "error" in r:
        return {"roster_seed": seed, "swapped": swap, "rotate": rotate or 0, "error": r["error"]}
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", default="godot")
    ap.add_argument("--seeds", type=int, default=20)
    ap.add_argument("--first", type=int, default=1)
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--minutes", type=float, default=55.0)
    ap.add_argument("--out", default="")
    ap.add_argument("--timeout", type=float, default=3000.0)
    ap.add_argument("--feature", default="", help="comma list of Voyagers to put in every seed (two a seed, opposite teams)")
    ap.add_argument("--solo", action="store_true", help="with --feature: one featured Voyager a seed, against random Voyagers")
    ap.add_argument("--label", default="", help="name shown on the sim progress dashboard")
    ap.add_argument("--decision-log-dir", type=Path, help="write a decision log per match")
    ap.add_argument("--delta", action="store_true", help="3v3v3 on The Delta, each seed played from all three bases")
    ap.add_argument("--extra", default="", help="quoted additional sim flags")
    # argparse treats a single quoted --tune-team flag as another option.
    argv = sys.argv[1:]
    if "--extra" in argv:
        index = argv.index("--extra")
        if index + 1 < len(argv):
            argv[index:index+2] = ["--extra=" + argv[index+1]]
    args = ap.parse_args(argv)
    args.extra = shlex.split(args.extra)
    if "--delta" in args.extra:  # the old way to ask for it
        args.extra.remove("--delta")
        args.delta = True
    if args.delta and args.feature:
        ap.error("--feature is for two teams, not --delta")
    if args.decision_log_dir:
        args.decision_log_dir.mkdir(parents=True, exist_ok=True)

    seeds = range(args.first, args.first + args.seeds)
    jobs = [(s, False, (), turn) for s in seeds for turn in range(3)] if args.delta \
        else [(s, sw) for s in seeds for sw in (False, True)]
    log = partial_log(args, args.out) if args.out else None
    results = []
    if log:
        log.parent.mkdir(parents=True, exist_ok=True)
        results = read_log(log)
        # A job is (seed, swapped), or (seed, False, (), turn) on The Delta.
        played = {(r["roster_seed"], r["swapped"], r.get("rotate", 0) if args.delta else 0) for r in results}
        jobs = [j for j in jobs if (j[0], j[1], j[3] if args.delta else 0) not in played]
        if results:
            print("Resuming: %d matches already played, %d to go" % (len(results), len(jobs)), flush=True)
    label = args.label or ("featured: " + args.feature if args.feature else "random rosters")
    progress = SimProgress("batch", label, total=len(jobs), jobs=args.jobs,
                           settings={"seeds": args.seeds, "first": args.first, "minutes": args.minutes,
                                     "feature": args.feature, "solo": args.solo})
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(run_one, args, *j) for j in jobs]
        for i, future in enumerate(as_completed(futures)):
            r = future.result()
            results.append(r)
            if log and "error" not in r:
                with log.open("a", encoding="utf8") as f:
                    f.write(json.dumps(r) + "\n")
            tag = "seed %d%s" % (r.get("roster_seed", -1), " swapped" if r.get("swapped") else " turn %d" % r["rotate"] if r.get("rotate") else "")
            if "error" in r:
                line = "%s: %s" % (tag, r["error"])
            else:
                line = "%s: winner %s in %.1f min" % (tag, r["winner"], r["game_minutes"])
            print("[%d/%d] %s" % (i + 1, len(jobs), line), flush=True)
            progress.game(r, line)

    decided = [r for r in results if "error" not in r and r.get("winner", -1) >= 0 and r.get("rosters")]
    side_wins = [0, 0, 0] if args.delta else [0, 0]
    stats = {}  # voyager -> {games, wins, minutes}
    for r in decided:
        side_wins[r["winner"]] += 1
        for team, roster in enumerate(r["rosters"]):
            for v in roster:
                s = stats.setdefault(v, {"games": 0, "wins": 0})
                s["games"] += 1
                s["wins"] += 1 if r["winner"] == team else 0
    n = len(decided)
    print()
    print("%d sims, %d decided (%d errors, %d hit the time cap)" % (
        len(results), n, sum(1 for r in results if "error" in r),
        sum(1 for r in results if "error" not in r and r.get("winner", -1) < 0)))
    if n:
        print("Side wins: " + ", ".join("%s %d (%.0f%%)" % (side, wins, 100.0 * wins / n)
                                        for side, wins in zip(("blue", "red", "green"), side_wins))
              + ". Each roster plays every side, so this cancels out below.")
    totals = {}
    team_games = 0
    for result in results:
        if "deaths_by" not in result:
            continue
        team_games += len(result["kills"])
        fields = {"kills": result["kills"], **result["deaths_by"], "stray_credited": result["stray_credited"]}
        for key, values in fields.items():
            totals[key] = totals.get(key, 0) + sum(values)
    means = {key: count / team_games for key, count in totals.items()}
    if means:
        print("Per team per game: " + ", ".join(f"{key} {value:.2f}" for key, value in means.items()))
    table = []
    for v, s in stats.items():
        wr = s["wins"] / s["games"]
        lo, hi = wilson(s["wins"], s["games"])
        table.append({"voyager": v, "games": s["games"], "wins": s["wins"], "win_rate": wr, "low": lo, "high": hi})
    table.sort(key=lambda row: -row["win_rate"])
    print("Ranges are 95% Wilson intervals. When a roster wins on every side, its games are really")
    print("one result, so treat each Voyager's games as about %s as many." % ("a third" if args.delta else "half"))
    print("\n%-12s %6s %6s %8s  %s" % ("Voyager", "games", "wins", "win rate", "95% range"))
    for row in table:
        print("%-12s %6d %6d %7.0f%%  %.0f-%.0f%%" % (row["voyager"], row["games"], row["wins"],
                                                    100 * row["win_rate"], 100 * row["low"], 100 * row["high"]))
    print("\nTABLE_JSON " + json.dumps(table))
    progress.finish(top=[{"voyager": r["voyager"], "games": r["games"], "win_rate": round(r["win_rate"], 3)}
                         for r in table])

    # Items: counted once per Voyager per game if it's in their final inventory.
    items = {}
    slots = 0
    for r in decided:
        for team, players in enumerate(r.get("inventories") or []):
            for pl in players:
                slots += 1
                for it in set(pl.get("items", [])):
                    s = items.setdefault(it, {"built": 0, "wins": 0})
                    s["built"] += 1
                    s["wins"] += 1 if r["winner"] == team else 0
    item_table = []
    if slots:
        for it, s in items.items():
            lo, hi = wilson(s["wins"], s["built"])
            item_table.append({"item": it, "built": s["built"], "pick_rate": s["built"] / slots,
                               "win_rate": s["wins"] / s["built"], "low": lo, "high": hi})
        item_table.sort(key=lambda row: -row["built"])
        print("\nItems in final inventories (%d Voyager-games; pick rate = share of them holding it)" % slots)
        print("%-24s %6s %6s %8s  %s" % ("Item", "built", "pick", "win rate", "95% range"))
        for row in item_table:
            print("%-24s %6d %5.0f%% %7.0f%%  %.0f-%.0f%%" % (row["item"], row["built"], 100 * row["pick_rate"],
                                                         100 * row["win_rate"], 100 * row["low"], 100 * row["high"]))
        print("\nITEMS_JSON " + json.dumps(item_table))
    if args.out:
        write(Path(args.out), json.dumps({"sims": results, "per_team_per_game": means, "side_wins": side_wins,
                                          "table": table, "items": item_table if slots else []}, indent=1))
        log.unlink(missing_ok=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
