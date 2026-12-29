"""Does a trained lane bot help a team win full 5v5 matches? Run from the repository root.

Every seed is one draft played three times, with the same dice: the blue team's solo
lanes (Middle and Bottom) use the policy for the first ten minutes, then the red
team's, then nobody's. The first two decide the win rate. Each solo laner is compared
with the same seat in the third game, where normal bots play on both sides.
--wins-only skips the third, for win rates from full matches in two thirds of the time.
Nothing here changes the bots players meet.

python tools/rl/match_test.py --godot GODOT --policy bot_lane_policy.json --out DIR --seeds 200 --jobs 8
The same command continues a stopped run. A STOP file in --out lets running matches finish, then stops.
"""
import argparse
import hashlib
import json
import math
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
from pathlib import Path
import statistics
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bot_sim_batch import read_log, run_one, write  # noqa: E402

METRICS = {"cs": "CS at 10 min", "gold": "Gold at 10 min", "xp": "XP at 10 min",
           "kills": "Kills at 10 min", "deaths": "Deaths at 10 min"}
TEAMS = (0, 1, -1)  # which team uses the policy, -1 for neither


def mean_ci(values):
    """Mean and the half width of its 95% interval."""
    if len(values) < 2:
        return (values[0] if values else 0.0), None
    return statistics.mean(values), 1.96 * statistics.stdev(values) / math.sqrt(len(values))


def game_version(root=Path(".")):
    """Changes with anything that can change a match."""
    digest = hashlib.sha256()
    for path in sorted(p for p in root.rglob("*") if p.suffix in (".gd", ".tres", ".tscn") or p.suffix == ".json" and p.parts[0] == "data"):
        if not any(part.startswith(".") for part in path.parts):
            digest.update(path.as_posix().encode() + path.read_bytes().replace(b"\r\n", b"\n"))
    return digest.hexdigest()[:16]


def summarize(rows):
    """Only whole seeds count: the policy on blue and on red, and on neither for the comparison by seat."""
    games = {(r["roster_seed"], r["policy_team"]): r for r in rows if "error" not in r}
    drafts = sorted({s for s, _ in games if (s, 0) in games and (s, 1) in games})
    seeds = [s for s in drafts if (s, -1) in games]
    points = []
    diffs = {m: [] for m in METRICS}
    rivals = {m: [] for m in METRICS}
    values = {m: {True: [], False: []} for m in METRICS}
    voyagers, share = {}, []
    for seed in drafts:
        pair = [games[seed, 0], games[seed, 1]]
        decided = [int(g["winner"] == g["policy_team"]) for g in pair if g["winner"] >= 0]
        if len(decided) == 2:
            points.append(sum(decided) / 2)
        share += [r["piloted"] / 3000 for g in pair for r in g["solo_lanes"] if r["policy"]]
        played = pair + ([games[seed, -1]] if (seed, -1) in games else [])
        lanes = [{(r["team"], r["lane"]): r for r in g["solo_lanes"]} for g in played]
        for key in lanes[0]:
            # In game T the policy plays team T's seats and nobody else's.
            if len({x[key]["voyager"] for x in lanes}) > 1 or any(x[key]["policy"] != (key[0] == t) for x, t in zip(lanes, TEAMS)):
                raise ValueError(f"Seed {seed}: the games don't match")
        if len(played) < 3:
            continue
        seat = {m: [] for m in METRICS}
        facing = {m: [] for m in METRICS}
        for key in lanes[0]:
            # The other team's normal bots face the policy.
            used, faced, normal = lanes[key[0]][key], lanes[1 - key[0]][key], lanes[2][key]
            for m in METRICS:
                seat[m].append(used["at_10"][m] - normal["at_10"][m])
                facing[m].append(faced["at_10"][m] - normal["at_10"][m])
                values[m][True].append(used["at_10"][m])
                values[m][False].append(normal["at_10"][m])
            voyagers.setdefault(used["voyager"], []).append((used["at_10"]["cs"], normal["at_10"]["cs"],
                                                             used["at_10"]["gold"], normal["at_10"]["gold"]))
        for m in METRICS:  # one value a seed: its four seats share a match
            diffs[m].append(statistics.mean(seat[m]))
            rivals[m].append(statistics.mean(facing[m]))
    win, win_ci = mean_ci(points)
    return dict(drafts=len(drafts), seeds=len(seeds), failed=sum("error" in r for r in rows), decided=2 * len(points), wins=round(2 * sum(points)),
                win_rate=win, win_ci=win_ci, piloted_share=statistics.mean(share) if share else 0.0,
                metrics={m: dict(policy=statistics.mean(values[m][True]), normal=statistics.mean(values[m][False]),
                                 diff=mean_ci(diffs[m])[0], ci=mean_ci(diffs[m])[1],
                                 rival_diff=mean_ci(rivals[m])[0], rival_ci=mean_ci(rivals[m])[1]) for m in METRICS} if seeds else {},
                voyagers={v: dict(seats=len(r), cs=statistics.mean(x[0] for x in r), normal_cs=statistics.mean(x[1] for x in r),
                                  gold=statistics.mean(x[2] for x in r), normal_gold=statistics.mean(x[3] for x in r))
                          for v, r in sorted(voyagers.items())})


def interval(value, spec):
    return f"±{value:{spec}}" if value is not None else "n/a"


def report(s):
    won = (f"Teams with the trained laners won {s['wins']} of {s['decided']} games: {s['win_rate']:.1%} {interval(s['win_ci'], '.1%')} "
           "(50% means no effect, only drafts with a winner on both sides count). ") if s["decided"] else "No draft has a winner in both games. "
    lines = ["# Trained lane bots in full matches", "",
             f"{s['drafts']} drafts, each played with the policy on blue and on red, {s['seeds']} of them also on neither team. {won}The policy made "
             f"{s['piloted_share']:.0%} of its laners' decisions in the first ten minutes. {s['failed']} games failed."]
    if not s["metrics"]:
        return "\n".join(lines) + "\n"
    lines += ["", "| Solo laners | Trained | Same seat, no policy in the match | Difference | 95% | Change for the normal bot facing it | 95% |",
             "|---|---:|---:|---:|---:|---:|---:|"]
    for m, r in s["metrics"].items():
        lines.append(f"| {METRICS[m]} | {r['policy']:.1f} | {r['normal']:.1f} | {r['diff']:+.1f} | {interval(r['ci'], '.1f')} | {r['rival_diff']:+.1f} | {interval(r['rival_ci'], '.1f')} |")
    lines += ["", "| Voyager | Seats | CS trained | CS normal | Gold trained | Gold normal |", "|---|---:|---:|---:|---:|---:|"]
    for v, r in s["voyagers"].items():
        lines.append(f"| {v} | {r['seats']} | {r['cs']:.1f} | {r['normal_cs']:.1f} | {r['gold']:.0f} | {r['normal_gold']:.0f} |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--policy", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--seeds", type=int, default=200)
    parser.add_argument("--first", type=int, default=1)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--minutes", type=float, default=55)
    parser.add_argument("--timeout", type=float, default=7200, help="Seconds a match may take")
    parser.add_argument("--wins-only", action="store_true", help="Skip the match without the policy")
    args = parser.parse_args()
    args.feature = ""
    args.policy = args.policy.resolve()
    args.out.mkdir(parents=True, exist_ok=True)
    log, stop, settings = args.out / "games.jsonl", args.out / "STOP", args.out / "settings.json"
    ours = dict(policy=hashlib.sha256(args.policy.read_bytes()).hexdigest(), minutes=args.minutes, game=game_version())
    if settings.exists() and json.loads(settings.read_text(encoding="utf8")) != ours:
        parser.error("--out holds a run with another policy, match length or version of the game")
    write(settings, json.dumps(ours))
    rows = read_log(log)
    # A failed match is tried again on the next start.
    played = {(r["roster_seed"], r["policy_team"]) for r in rows if "error" not in r}
    rows = [r for r in rows if "error" not in r]
    todo = [(s, t) for s in range(args.first, args.first + args.seeds) for t in TEAMS[:2 if args.wins_only else 3] if (s, t) not in played]

    def play(seed, team):
        row = run_one(args, seed, False, [f"--sim-seed={seed}", f"--lane-policy={args.policy}", f"--lane-policy-team={team}"])
        return dict(row, roster_seed=seed, policy_team=team)

    with ThreadPoolExecutor(max_workers=args.jobs) as pool, log.open("a", encoding="utf8") as f:
        running = set()
        while todo or running:
            while todo and len(running) < args.jobs and not stop.exists():
                running.add(pool.submit(play, *todo.pop(0)))
            if not running:
                break
            done, running = wait(running, return_when=FIRST_COMPLETED)
            for future in done:
                row = future.result()
                rows.append(row)
                f.write(json.dumps(row) + "\n")
                f.flush()
                print(f"seed {row['roster_seed']} team {row['policy_team']}: {row.get('error', 'winner %s' % row.get('winner'))}", flush=True)
            result = summarize(rows)
            write(args.out / "result.json", json.dumps(result, indent=1, allow_nan=False))
            if result["drafts"]:
                write(args.out / "report.md", report(result))
    print("Paused by STOP" if todo else "Done", flush=True)


if __name__ == "__main__":
    main()
