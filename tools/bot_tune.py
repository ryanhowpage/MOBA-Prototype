"""Compare sim-only bot settings in paired matches. Run from the project root."""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from copy import copy
from datetime import datetime
import hashlib
import json
import math
from pathlib import Path
import random
import re
import statistics
import subprocess
from tempfile import NamedTemporaryFile
import time

from bot_sim_batch import run_one, wilson


def baseline(settings):
    script = Path("data/bot_tuning.gd").read_text()
    resource = Path("data/bot_tuning.tres").read_text()
    values = {}
    for name in settings:
        explicit = re.search(rf"^{name}\s*=\s*(\S+)", resource, re.M)
        default = re.search(rf"\bvar {name}\s*:=\s*(\S+)", script)
        values[name] = json.loads((explicit or default)[1])
    return values


def mutate(parent, space, rng):
    child = {}
    for name, rule in space.items():
        if rule["type"] == "bool":
            child[name] = parent[name] ^ (rng.random() < 0.2)
            continue
        lo, hi = rule["min"], rule["max"]
        sigma = (hi - lo) / 5
        if rule["type"] == "int":
            sigma = max(0.75, sigma)
        value = min(hi, max(lo, rng.gauss(parent[name], sigma)))
        child[name] = round(value) if rule["type"] == "int" else round(value, 5)
    return child


def score(game, side, w):
    enemy = 1 - side

    def diff(counts):
        return counts[side] - counts[enemy]

    winner = game["winner"]
    total = (0 if winner < 0 else 1 if winner == side else -1) * w["win"]
    total += w["kills"] * diff(game["kills"])
    total -= w["structures"] * diff(game["structures_lost"])
    total += w["outnumbered"] * diff(game["deaths_outnumbered_by_team"])
    for cause in ("tower", "minion", "monster", "voyager"):
        total += w[cause] * diff(game["deaths_by"][cause])
    return total


class Games:
    def __init__(self, args, space, current):
        self.args = args
        self.weights = space["weights"]
        self.current = current
        self.deadline = time.monotonic() + args.hours * 3600
        self.path = args.out / "games.jsonl"
        self.cache = {}
        self.errors = []
        self.played = 0
        # Keep incompatible game durations, baselines and scoring experiments apart.
        manifest = {"minutes": args.minutes, "baseline": current, "space": space}
        path = args.out / "experiment.json"
        if path.exists() and json.loads(path.read_text()) != manifest:
            raise ValueError("Experiment settings changed. Choose a new output directory.")
        path.write_text(json.dumps(manifest, indent=2))
        if self.path.exists():
            with self.path.open("rb+") as f:
                while True:
                    start = f.tell()
                    line = f.readline()
                    if not line:
                        break
                    if not line.endswith(b"\n"):
                        f.truncate(start)
                        break
                    row = json.loads(line)
                    self.cache[row["candidate"], row["seed"], row["side"]] = row

    def play(self, values, seeds):
        ident = hashlib.sha256(json.dumps(values, sort_keys=True).encode()).hexdigest()
        keys = [(ident, seed, side) for seed in seeds for side in (0, 1)]

        def simulate(key):
            _, seed, side = key
            remaining = self.deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError
            args = copy(self.args)
            args.timeout = min(args.timeout, remaining)
            flags = [f"--tune-team={side}:{k}={json.dumps(v)}" for k, v in values.items()
                     if v != self.current[k]]
            game = run_one(args, seed, bool(side), ["--team-metrics", *flags])
            if "error" in game:
                raise RuntimeError(f"Seed {seed}, side {side}: {game['error']}")
            return dict(candidate=ident, values=values, seed=seed, side=side,
                        score=score(game, side, self.weights), game=game)

        with ThreadPoolExecutor(max_workers=self.args.jobs) as pool, self.path.open("a", encoding="utf8") as log:
            pending = {pool.submit(simulate, key): key for key in keys if key not in self.cache}
            expired = False
            first_error = None
            for future in as_completed(pending):
                if future.cancelled():
                    continue
                try:
                    row = future.result()
                except TimeoutError:
                    expired = True
                except Exception as exc:
                    _, seed, side = pending[future]
                    self.errors.append(f"Seed {seed}, side {side}: {exc}")
                    first_error = exc
                else:
                    log.write(json.dumps(row) + "\n")
                    log.flush()
                    self.cache[pending[future]] = row
                    self.played += 1
                if expired or first_error:
                    for remaining in pending:
                        remaining.cancel()
            if expired or (first_error and time.monotonic() >= self.deadline):
                raise TimeoutError
            if first_error:
                raise first_error
        return [self.cache[key] for key in keys]


def mean(rows):
    return statistics.mean(row["score"] for row in rows)


def report(out, current, best, rows, stage):
    lines = ["# Bot tuning report", "", stage, "", "| Setting | Current | Candidate | Change |",
             "| --- | ---: | ---: | ---: |"]
    for k, v in best.items():
        lines.append(f"| {k} | {current[k]} | {v} | {v-current[k]:+.5g} |")
    if rows:
        wins = sum(r["game"]["winner"] == r["side"] for r in rows)
        decided = sum(r["game"]["winner"] >= 0 for r in rows)
        win_rate = f"{wins / decided:.1%}" if decided else "no decided games"
        lines.extend(["", f"{len(rows)} games. Mean score {mean(rows):.3f}. "
                      f"Win rate against baseline: {win_rate}.", "",
                      "| Deaths per team per game | Candidate | Baseline |", "| --- | ---: | ---: |"])
        for cause in rows[0]["game"]["deaths_by"]:
            rates = [statistics.mean(r["game"]["deaths_by"][cause][r["side"] ^ i] for r in rows)
                     for i in (0, 1)]
            lines.append(f"| {cause} | {rates[0]:.2f} | {rates[1]:.2f} |")
    (out / "report.md").write_text("\n".join(lines) + "\n", encoding="utf8")


def team_metrics(rows, opponent):
    def side(row):
        return row["side"] ^ opponent

    def average(values):
        return statistics.mean(values) if rows else None

    decided = sum(r["game"]["winner"] >= 0 for r in rows)
    wins = sum(r["game"]["winner"] == side(r) for r in rows)
    return {
        "win_rate": wins / decided if decided else None,
        "kills": average(r["game"]["kills"][side(r)] for r in rows),
        "deaths": {cause: average(r["game"]["deaths_by"][cause][side(r)] for r in rows)
                   for cause in ("voyager", "tower", "minion", "monster", "other")},
        "deaths_outnumbered": average(r["game"]["deaths_outnumbered_by_team"][side(r)]
                                      for r in rows),
    }


def paired_interval(rows):
    by_seed = {}
    for row in rows:
        by_seed.setdefault(row["seed"], []).append(row)
    scores = [mean(pair) for pair in by_seed.values() if len(pair) == 2]
    if len(scores) < 2:
        return [None, None]
    # Two-sided Student t critical values, rounded up for larger sample sizes.
    critical = [12.707, 4.303, 3.183, 2.777, 2.571, 2.447, 2.365, 2.307,
                2.263, 2.229, 2.201, 2.179, 2.161, 2.145, 2.132, 2.120,
                2.110, 2.101, 2.094, 2.086, 2.080, 2.074, 2.069, 2.064,
                2.060, 2.056, 2.052, 2.049, 2.046, 2.043]
    t = critical[min(len(scores) - 2, len(critical) - 1)]
    center = statistics.mean(scores)
    margin = t * statistics.stdev(scores) / math.sqrt(len(scores))
    return [center - margin, center + margin]


def nightly(args, started, settings, current, best, games, rounds, promoted, notes):
    groups = {}
    for row in games.cache.values():
        groups.setdefault(row["candidate"], []).append(row)
    rows = next((group for group in groups.values() if group[0]["values"] == best), [])
    decided = sum(r["game"]["winner"] >= 0 for r in rows)
    wins = sum(r["game"]["winner"] == r["side"] for r in rows)
    ranking = sorted(groups.items(), key=lambda item: (-mean(item[1]), item[0]))
    revision = subprocess.run(["git", "rev-parse", "--short", "HEAD"],
                              capture_output=True, text=True)
    digest = {
        "date": started.date().isoformat(), "started_at": started.isoformat(),
        "ended_at": datetime.now().astimezone().isoformat(),
        "git_commit": revision.stdout.strip() or None,
        "games_played": games.played, "games_errored": len(games.errors),
        "rounds": rounds, "jobs": args.jobs, "minutes_cap": args.minutes,
        "baseline": team_metrics(rows, 1),
        "best": dict(team_metrics(rows, 0), games=len(rows), promoted=promoted,
                     score_mean=mean(rows) if rows else None, score_ci95=paired_interval(rows),
                     win_rate_ci95=wilson(wins, decided)),
        "changes": [{"name": k, "current": current[k], "best": v,
                     "range": [settings[k]["min"], settings[k]["max"]]}
                    for k, v in best.items() if v != current[k]],
        "top_candidates": [{"id": ident, "games": len(group), "score_mean": mean(group),
                            "values": group[0]["values"]} for ident, group in ranking[:5]],
        "notes": notes + games.errors,
    }
    destinations = [args.out / "nightly.json"]
    if args.publish_dir:
        destinations.append(args.publish_dir / f"{started:%Y%m%d}.json")
    payload = json.dumps(digest, indent=2, allow_nan=False) + "\n"
    for path in destinations:
        path.parent.mkdir(parents=True, exist_ok=True)
        with NamedTemporaryFile(mode="w", encoding="utf8", dir=path.parent, delete=False) as f:
            temp = Path(f.name)
            f.write(payload)
        try:
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot", default="godot")
    p.add_argument("--jobs", type=int, default=3)
    p.add_argument("--hours", type=float, default=8)
    p.add_argument("--rounds", type=int)
    p.add_argument("--minutes", type=float, default=35)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--publish-dir", type=Path, help="Publish a dated copy of nightly.json here")
    args = p.parse_args()
    started = datetime.now().astimezone()
    if not all(map(math.isfinite, (args.hours, args.minutes))) or min(args.jobs, args.hours, args.minutes) <= 0 or (args.rounds is not None and args.rounds < 1):
        p.error("Budgets and job count must be positive.")
    args.feature, args.timeout = "", 1800
    args.out.mkdir(parents=True, exist_ok=True)
    space = json.loads(Path(__file__).with_name("bot_tune_space.json").read_text())
    current = baseline(space["settings"])
    games = Games(args, space, current)
    best = current
    rng = random.Random(1)
    stage = "Baseline. No candidate has passed validation."
    # Only a candidate that clears fresh paired validation may produce paste-ready settings.
    patch = args.out / "best.tres-patch.txt"
    patch.touch(exist_ok=True)
    completed = 0
    promoted = None
    notes = []
    try:
        rows = games.play(best, range(1, 5))
        report(args.out, current, best, rows, stage)
        n = 0
        while args.rounds is None or n < args.rounds:
            n += 1
            candidates = [mutate(best, space["settings"], rng) for _ in range(6)]
            for candidate in candidates:
                result = games.play(candidate, range(1, 5))
                if mean(result) > mean(rows):
                    best, rows = candidate, result
            report(args.out, current, best, rows, f"Round {n}, training results. {stage}")
            if n % 3 == 0:
                seeds = range(1000 + n * 6, 1006 + n * 6)
                test = games.play(best, seeds)
                control = games.play(current, seeds)
                # Each roster is one independent observation (two swapped games).
                delta = [mean(test[i:i+2]) - mean(control[i:i+2]) for i in range(0, 12, 2)]
                margin = 2.571 * statistics.stdev(delta) / math.sqrt(len(delta))
                lo, hi = statistics.mean(delta) - margin, statistics.mean(delta) + margin
                outcome = "Promoted" if lo > 0 else "Did not promote"
                stage = f"{outcome} at round {n}. Paired 95% interval [{lo:.3f}, {hi:.3f}]."
                print(stage, flush=True)
                promoted = best if lo > 0 else None
                if lo > 0:
                    patch.write_text("".join(f"{k} = {json.dumps(v)}\n" for k, v in best.items()))
                report(args.out, current, best, test, stage)
            completed = n
    except TimeoutError:
        notes.append("Time budget reached.")
        if not (args.out / "report.md").exists():
            report(args.out, current, current, [], "Budget expired before the baseline completed.")
        print("Time budget reached. Completed games are saved.")
    finally:
        nightly(args, started, space["settings"], current, best, games, completed,
                promoted == best, notes)


if __name__ == "__main__":
    main()
