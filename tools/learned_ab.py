"""Compare a trained fight policy against the unchanged bots on both sides of each seed.

From the project root after installing the trained data/bot_fight_policy.json:
  python tools/learned_ab.py --godot /path/to/godot --seeds 60 --jobs 2 --out results
Run the same command again after a stop to play only the missing trials.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import subprocess
import sys

from bot_sim_batch import partial_log, read_log, run_one, wilson
from bot_tune import complete_pairs, team_metrics


def play(args, trial):
    weight, seed, side = trial
    flags = ["--team-metrics", f"--sim-seed={seed}", f"--tune-team={side}:learned_weight={weight}"]
    game = run_one(args, seed, bool(side), flags)
    if "error" not in game and (game.get("roster_seed") != seed or game.get("swapped") != bool(side)):
        game = {"error": "sim returned a different seed or side"}
    return dict(weight=weight, seed=seed, side=side, game=game)


def draft_games(rows):
    """Keep the compact match records that aggregate trial statistics lose."""
    return [dict(seed=row["seed"], side=row["side"], rosters=row["game"]["rosters"],
                 winner=row["game"]["winner"])
            for row in rows if "error" not in row["game"] and "rosters" in row["game"]
            and row["game"].get("winner") in (0, 1)]


def summarize(games):
    successful = [r for r in games if "error" not in r["game"]]
    rows = [r for pair in complete_pairs(successful).values() for r in pair]
    decided = [r for r in rows if r["game"]["winner"] in (0, 1)]
    result = dict(games_attempted=len(games), games_completed=len(successful),
                  games_paired=len(rows), decided_games=len(decided))
    for name, opponent in (("learned", 0), ("baseline", 1)):
        wins = sum(row["game"]["winner"] == (row["side"] ^ opponent) for row in decided)
        result[name] = dict(team_metrics(rows, opponent), games=len(rows), wins=wins,
                            decided_games=len(decided), win_rate_ci95=wilson(wins, len(decided)) if decided else None)
    return result


def markdown(report):
    lines = ["# Learned fight policy A/B", "", f"Policy SHA-256: `{report['policy_sha256']}`.",
             "", "Combat averages include capped matches in completed side-swapped pairs. "
             "Win rates use decided games in those pairs and 95% Wilson intervals."]
    for trial in report["trials"]:
        lines += ["", f"## Weight {trial['weight']}", "",
                  f"{trial['games_completed']} of {trial['games_attempted']} games completed. "
                  f"{trial['games_paired']} games belong to complete pairs.", "",
                  "| Metric | Learned | Baseline |", "|---|---:|---:|"]
        columns = [trial[key] for key in ("learned", "baseline")]
        rates = []
        for team in columns:
            ci = team["win_rate_ci95"]
            rates.append(f"{team['win_rate']:.1%} ({ci[0]:.1%}–{ci[1]:.1%}, n={team['decided_games']})"
                         if ci else "n/a (n=0)")
        lines.append("| Win rate | " + " | ".join(rates) + " |")
        metrics = [("Kills", "kills"), ("Outnumbered deaths", "deaths_outnumbered")]
        metrics += [(f"Deaths to {cause}", cause) for cause in columns[0]["deaths"]]
        for label, key in metrics:
            cells = []
            for team in columns:
                val = team[key] if key in team else team["deaths"][key]
                cells.append(f"{val:.2f} (n={team['games']})" if val is not None else "n/a (n=0)")
            lines.append("| " + " | ".join([label, *cells]) + " |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--seeds", type=int, default=60)
    parser.add_argument("--first", type=int, default=1)
    parser.add_argument("--jobs", type=int, default=1)
    parser.add_argument("--minutes", type=float, default=55.0)
    parser.add_argument("--timeout", type=int, default=3000)
    parser.add_argument("--out", type=Path, default=Path("learned-ab"))
    args = parser.parse_args()
    if min(args.seeds, args.jobs, args.minutes, args.timeout) <= 0 or args.first < 0:
        parser.error("provide positive trial settings and a nonnegative first seed")
    args.feature = ""
    # Check the same loader and baseline tuning that the sim will actually use.
    check = subprocess.run([args.godot, "--headless", "--path", ".", "res://tools/learned_ab_check.tscn"],
                           capture_output=True, text=True, timeout=args.timeout)
    if check.returncode or "AB_POLICY_READY" not in check.stdout.splitlines():
        parser.exit(1, "Cannot compare bots. Verify the installed policy and the zero-weight baseline.\n"
                    + check.stdout[-500:] + check.stderr[-500:])
    model = Path("data/bot_fight_policy.json")
    fingerprint = hashlib.sha256(model.read_bytes()).hexdigest()
    trials = [(weight, seed, side) for weight in (0.5, 1.0)
              for seed in range(args.first, args.first + args.seeds) for side in (0, 1)]
    args.out.mkdir(parents=True, exist_ok=True)
    log = partial_log(args, args.out / "ab")
    rows = read_log(log)
    played = {(r["weight"], r["seed"], r["side"]) for r in rows}
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(play, args, trial) for trial in trials if trial not in played]
        for future in as_completed(futures):
            row = future.result()
            rows.append(row)
            if "error" not in row["game"]:
                with log.open("a", encoding="utf8") as f:
                    f.write(json.dumps(row) + "\n")
    rows.sort(key=lambda r: (r["weight"], r["seed"], r["side"]))
    if hashlib.sha256(model.read_bytes()).hexdigest() != fingerprint:
        log.unlink(missing_ok=True)
        parser.exit(1, "The installed model changed during the sweep; discard these trials.\n")
    report = dict(games=draft_games(rows), generated_at_utc=datetime.now(timezone.utc).isoformat(),
                  policy_sha256=fingerprint, first_seed=args.first, seeds=args.seeds, minutes_cap=args.minutes,
                  trials=[dict(weight=w, **summarize([r for r in rows if r["weight"] == w])) for w in (0.5, 1.0)],
                  errors=[dict(weight=r["weight"], seed=r["seed"], side=r["side"], error=r["game"]["error"])
                          for r in rows if "error" in r["game"]])
    (args.out / "ab.json").write_text(json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf8")
    (args.out / "ab_report.md").write_text(markdown(report), encoding="utf8")
    if not report["errors"]:
        log.unlink(missing_ok=True)
    return int(bool(report["errors"]))


if __name__ == "__main__":
    sys.exit(main())
