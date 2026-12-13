"""Compare sim-only bot settings in paired matches. Run from the project root."""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from copy import copy
from datetime import datetime
import hashlib
import json
import math
import os
from pathlib import Path
import random
import re
import shutil
import statistics
import subprocess
from tempfile import NamedTemporaryFile
import time

from bot_sim_batch import run_one, wilson
from sim_progress import SimProgress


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
    total = w["kills"] * diff(game["kills"])
    total -= w["structures"] * diff(game["structures_lost"])
    if winner < 0:
        return total
    total += (1 if winner == side else -1) * w["win"]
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
        self.progress = None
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
                    row["score"] = score(row["game"], row["side"], self.weights)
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
            # Restore the timeout type so the deadline check can distinguish
            # budget expiry from the per-game limit, even on the final job.
            if game.get("error") == "timeout":
                raise TimeoutError(game["error"])
            if "error" in game:
                raise RuntimeError(game["error"])
            return dict(candidate=ident, values=values, seed=seed, side=side,
                        score=score(game, side, self.weights), game=game)

        with ThreadPoolExecutor(max_workers=self.args.jobs) as pool, self.path.open("a", encoding="utf8") as log:
            pending = {pool.submit(simulate, key): key for key in keys if key not in self.cache}
            expired = False
            for future in as_completed(pending):
                if future.cancelled():
                    continue
                try:
                    row = future.result()
                except Exception as exc:
                    if isinstance(exc, TimeoutError) and time.monotonic() >= self.deadline:
                        expired = True
                    else:
                        _, seed, side = pending[future]
                        self.errors.append(f"Seed {seed}, side {side}: {exc}")
                        if self.progress:
                            self.progress.game({"error": str(exc)}, self.errors[-1])
                else:
                    log.write(json.dumps(row) + "\n")
                    log.flush()
                    self.cache[pending[future]] = row
                    self.played += 1
                    if self.progress:
                        g = row["game"]
                        self.progress.game(g, f"seed {row['seed']} side {row['side']}: score {row['score']:.2f}")
                if expired:
                    for remaining in pending:
                        remaining.cancel()
            if expired:
                raise TimeoutError
        return [self.cache[key] for key in keys if key in self.cache]


def complete_pairs(rows):
    pairs = {}
    for row in rows:
        pairs.setdefault(row["seed"], {})[row["side"]] = row
    return {seed: [sides[0], sides[1]] for seed, sides in pairs.items() if 0 in sides and 1 in sides}


def paired_deltas(test, control):
    left, right = complete_pairs(test), complete_pairs(control)
    return [mean(pair) - mean(right[seed]) for seed, pair in left.items() if seed in right]


def error_limit_exceeded(games, start_played, start_errors):
    errors = len(games.errors) - start_errors
    attempts = games.played - start_played + errors
    return errors * 4 > attempts


def mean(rows):
    return statistics.mean(row["score"] for row in rows)


def section(current, values, rows, label):
    lines = [f"| Setting | Current | {label} | Change |", "| --- | ---: | ---: | ---: |"]
    for k, v in values.items():
        lines.append(f"| {k} | {current[k]} | {v} | {v-current[k]:+.5g} |")
    if rows:
        wins = sum(r["game"]["winner"] == r["side"] for r in rows)
        decided = sum(r["game"]["winner"] >= 0 for r in rows)
        win_rate = f"{wins / decided:.1%}" if decided else "no decided games"
        lines.extend(["", f"{len(rows)} games. Mean score {mean(rows):.3f}. "
                      f"Win rate against baseline: {win_rate}.", "",
                      f"| Deaths per team per game | {label} | Baseline |", "| --- | ---: | ---: |"])
        for cause in rows[0]["game"]["deaths_by"]:
            rates = [statistics.mean(r["game"]["deaths_by"][cause][r["side"] ^ i] for r in rows)
                     for i in (0, 1)]
            lines.append(f"| {cause} | {rates[0]:.2f} | {rates[1]:.2f} |")
    return lines


def candidate_rows(games, values):
    """Every finished game of `values`, kept only in complete side-swapped pairs."""
    rows = [row for row in games.cache.values() if row["values"] == values]
    return [row for pair in complete_pairs(rows).values() for row in pair]


def report(out, current, best, rows, stage, games=None, promoted=None, promoted_round=None):
    """report.md. A promoted candidate (the values in best.tres-patch.txt) always leads;
    the unvalidated training leader gets its own section below it."""
    lines = ["# Bot tuning report", ""]
    if promoted:
        lines += [f"Promoted at round {promoted_round}. These values match best.tres-patch.txt.", ""]
        lines += section(current, promoted, candidate_rows(games, promoted) if games else [], "Promoted")
        if best != promoted:
            lines += ["", "## Training leader (not validated, not in best.tres-patch.txt)", "", stage, ""]
            lines += section(current, best, rows, "Leader")
        else:
            lines += ["", stage]
    else:
        lines += [stage, ""] + section(current, best, rows, "Candidate")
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


def nightly(args, started, settings, current, best, games, rounds, promoted, notes, promoted_values=None, promoted_at_round=None):
    groups = {}
    for row in games.cache.values():
        groups.setdefault(row["candidate"], []).append(row)
    groups = {key: [row for pair in complete_pairs(group).values() for row in pair]
              for key, group in groups.items()}
    target = promoted_values or best
    rows = next((group for group in groups.values() if group and group[0]["values"] == target), [])
    leader_rows = next((group for group in groups.values() if group and group[0]["values"] == best), [])
    groups = {key: group for key, group in groups.items() if len(group) >= 6}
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
        "promoted_values": promoted_values, "promoted_at_round": promoted_at_round,
        "baseline": team_metrics(rows, 1),
        "best": dict(team_metrics(rows, 0), games=len(rows), promoted=promoted_values is not None,
                     score_mean=mean(rows) if rows else None, score_ci95=paired_interval(rows),
                     win_rate_ci95=wilson(wins, decided)),
        "changes": [{"name": k, "current": current[k], "best": v,
                     "range": [settings[k]["min"], settings[k]["max"]]}
                    for k, v in target.items() if v != current[k]],
        "leader": None if best == target else {
            "games": len(leader_rows), "score_mean": mean(leader_rows) if leader_rows else None,
            "validated": False,
            "changes": [{"name": k, "current": current[k], "best": v}
                        for k, v in best.items() if v != current[k]]},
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


def save_checkpoint(path, settings, completed, best, rng, stage, promoted, promoted_round):
    state = dict(settings=settings, completed=completed, best=best, rng=rng.getstate(),
                 stage=stage, promoted=promoted, promoted_round=promoted_round)
    with NamedTemporaryFile(mode="w", encoding="utf8", dir=path.parent, delete=False) as f:
        json.dump(state, f)
    Path(f.name).replace(path)


def load_checkpoint(args, settings):
    source = args.resume or args.out
    checkpoint = source / "checkpoint.json"
    if not checkpoint.is_file():
        if args.resume:
            raise ValueError(f"No tuner checkpoint in {source}. Start a new run without --resume.")
        return None
    state = json.loads(checkpoint.read_text(encoding="utf8"))
    for key, value in settings.items():
        if state["settings"].get(key) != value:
            raise ValueError(f"Cannot resume: {key} changed. Start a new output directory.")
    if args.resume and source.resolve() != args.out.resolve():
        files = ("experiment.json", "games.jsonl", "checkpoint.json")
        if any((args.out / name).exists() for name in (*files, "best.tres-patch.txt", "nightly.json")):
            raise ValueError("Resume destination already contains tuner data. Choose a fresh --out.")
        # A brand-new checkpoint may precede the first game log.
        for name in files:
            if name != "games.jsonl" or (source / name).exists():
                shutil.copyfile(source / name, args.out / name)
    return state


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot", default="godot")
    p.add_argument("--jobs", type=int, default=3)
    p.add_argument("--hours", type=float, default=8)
    p.add_argument("--rounds", type=int)
    p.add_argument("--minutes", type=float, default=28)
    p.add_argument("--candidates", type=int, default=4)
    p.add_argument("--train-seeds", type=int, default=6)
    p.add_argument("--validate-every", type=int, default=1)
    p.add_argument("--resume", type=Path)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--publish-dir", type=Path, help="Publish a dated copy of nightly.json here")
    args = p.parse_args()
    if os.name == "nt":
        # SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX, inherited
        # by every Godot child, so a crashed sim exits instead of waiting on a dialog.
        import ctypes
        ctypes.windll.kernel32.SetErrorMode(0x8003)
    started = datetime.now().astimezone()
    if not all(map(math.isfinite, (args.hours, args.minutes))) or min(args.jobs, args.hours, args.minutes) <= 0 or (args.rounds is not None and args.rounds < 1):
        p.error("Budgets and job count must be positive.")
    if args.candidates < 1 or args.train_seeds < 3 or args.validate_every < 1:
        p.error("Use at least three training seeds, one candidate and a positive validation interval.")
    args.feature, args.timeout = "", 1800
    args.out.mkdir(parents=True, exist_ok=True)
    space = json.loads(Path(__file__).with_name("bot_tune_space.json").read_text())
    current = baseline(space["settings"])
    def fingerprint(path):
        # Git checkouts may use CRLF on one PC and LF on another.
        return hashlib.sha256(path.read_bytes().replace(b"\r\n", b"\n")).hexdigest()

    settings = {"bot_tuning.tres": fingerprint(Path("data/bot_tuning.tres")),
                "bot_tune_space.json": fingerprint(Path(__file__).with_name("bot_tune_space.json")),
                "minutes": args.minutes, "baseline": current, "train_seeds": args.train_seeds}
    try:
        state = load_checkpoint(args, settings)
        games = Games(args, space, current)
    except (OSError, ValueError) as exc:
        p.error(str(exc))
    games.progress = SimProgress("tuner", f"bot tuner -> {args.out.name}", jobs=args.jobs,
                                 deadline_hours=args.hours,
                                 settings={"hours": args.hours, "rounds": args.rounds, "minutes": args.minutes})
    best = current
    rng = random.Random(1)
    stage = "Baseline. No candidate has passed validation."
    # Only a candidate that clears fresh paired validation may produce paste-ready settings.
    patch = args.out / "best.tres-patch.txt"
    patch.touch(exist_ok=True)
    completed = 0
    promoted = dict(line.split(" = ", 1) for line in patch.read_text().splitlines() if line.strip())
    promoted = {k: json.loads(v) for k, v in promoted.items()} or None
    previous_digest = args.out / "nightly.json"
    previous = json.loads(previous_digest.read_text()) if previous_digest.exists() else {}
    promoted_round = previous.get("promoted_at_round") if previous.get("promoted_values") == promoted else None
    if state:
        completed, best, stage = state["completed"], state["best"], state["stage"]
        version, internal, gaussian = state["rng"]
        rng.setstate((version, tuple(internal), gaussian))
        promoted, promoted_round = state["promoted"], state["promoted_round"]
        patch.write_text("".join(f"{k} = {json.dumps(v)}\n" for k, v in (promoted or {}).items()))
    checkpoint = args.out / "checkpoint.json"
    save_checkpoint(checkpoint, settings, completed, best, rng, stage, promoted, promoted_round)
    train_seeds = range(1, 1 + args.train_seeds)
    notes = []
    try:
        start_played, start_errors = games.played, len(games.errors)
        rows = games.play(best, train_seeds)
        report(args.out, current, best, rows, stage, games, promoted, promoted_round)
        n = completed
        last_round = completed + args.rounds if args.rounds is not None else None
        while last_round is None or n < last_round:
            n += 1
            games.progress.set(round=n, rounds=last_round, stage=stage)
            if n > 1 and len(rows) < 2 * args.train_seeds:
                rows = games.play(best, train_seeds)
            candidates = [mutate(best, space["settings"], rng) for _ in range(args.candidates)]
            leader, leader_rows = best, rows
            for candidate in candidates:
                result = games.play(candidate, train_seeds)
                delta = paired_deltas(result, leader_rows)
                if len(delta) >= 3 and statistics.mean(delta) > 0:
                    leader, leader_rows = candidate, result
            test = control = None
            if n % args.validate_every == 0:
                first = max(1000, args.train_seeds + 1) + n * 6
                seeds = range(first, first + 6)
                test = games.play(leader, seeds)
                control = games.play(current, seeds)
            if error_limit_exceeded(games, start_played, start_errors):
                notes.append(f"Round {n} aborted: more than 25% of attempted games errored.")
                print(notes[-1], flush=True)
                break
            best, rows = leader, leader_rows
            report_rows = [row for pair in complete_pairs(rows).values() for row in pair]
            report(args.out, current, best, report_rows, f"Round {n}, training results. {stage}",
                   games, promoted, promoted_round)
            if test is not None:
                delta = paired_deltas(test, control)
                if len(delta) < 3:
                    stage = f"Round {n}: fewer than three complete validation pairs."
                else:
                    critical = {3: 4.303, 4: 3.183, 5: 2.777, 6: 2.571}[len(delta)]
                    margin = critical * statistics.stdev(delta) / math.sqrt(len(delta))
                    lo, hi = statistics.mean(delta) - margin, statistics.mean(delta) + margin
                    outcome = "Promoted" if lo > 0 else "Did not promote"
                    stage = f"{outcome} at round {n}. Paired 95% interval [{lo:.3f}, {hi:.3f}]."
                    if lo > 0:
                        patch.write_text("".join(f"{k} = {json.dumps(v)}\n" for k, v in best.items()))
                        promoted, promoted_round = best.copy(), n
                print(stage, flush=True)
                games.progress.set(stage=stage)
                valid_control = complete_pairs(control)
                matched = [row for seed, pair in complete_pairs(test).items() if seed in valid_control for row in pair]
                report(args.out, current, best, matched, stage, games, promoted, promoted_round)
            completed = n
            save_checkpoint(checkpoint, settings, completed, best, rng, stage, promoted, promoted_round)
            start_played, start_errors = games.played, len(games.errors)
    except TimeoutError:
        notes.append("Time budget reached.")
        if not (args.out / "report.md").exists():
            report(args.out, current, current, [], "Budget expired before the baseline completed.")
        print("Time budget reached. Completed games are saved.")
    finally:
        games.progress.finish(stage=stage, rounds_completed=completed, notes=notes,
                              promoted=bool(promoted and promoted == best))
        nightly(args, started, space["settings"], current, best, games, completed,
                promoted == best, notes, promoted, promoted_round)


if __name__ == "__main__":
    main()
