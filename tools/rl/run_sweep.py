"""Run several training variants side by side and rank them. Safe to start again after a stop.

python tools/rl/run_sweep.py --godot GODOT --init ACTOR.json --work DIR --publish DIR --jobs 1
Each variant in sweep.json changes the reward or the settings of one run_training.py job.
Write a number into DIR/jobs.txt to change how many run at once. DIR/STOP pauses them all.
"""
import argparse
import json
import subprocess
import sys
import threading
import time
from pathlib import Path

from eval_lane import ROSTER
from lane_env import ROOT, hold_port
from run_training import write

HERE = Path(__file__).resolve().parent
PORTS = 40  # run_training.py uses up to 30 above its --port
TRIES = 3
MARK = "sweep"  # in the sweep's own STOP files, to tell them from ones made by hand


def load_variants(path, only=None):
    variants = json.loads(Path(path).read_text(encoding="utf8"))
    default = json.loads((HERE / "lane_reward.json").read_text(encoding="utf8"))
    names = [v["name"] for v in variants]
    if len(set(names)) != len(names) or set(only or []) - set(names):
        raise SystemExit("Variant names must be unique and --only must use them")
    for i, variant in enumerate(variants):
        unknown = set(variant.get("reward", {})) - set(default)
        if unknown:
            raise SystemExit(f"{variant['name']}: unknown reward {', '.join(sorted(unknown))}")
        variant["index"] = i  # keeps its ports and seed whatever else runs
        variant["weights"] = {**default, **variant.get("reward", {})}
    return [v for v in variants if not only or v["name"] in only]


def tower_lost(game):
    return game["reason"] == "tower" and game["rival"]["tower_damage"] > game["policy"]["tower_damage"]


def summary(name, report):
    """One leaderboard row from the evaluation of a finished variant."""
    games = [g for g in report["games"] if g["opponent"] == "rule"]
    farming = report["rule_farming"]
    return dict(name=name, games=len(games), cs_per_min=farming["Overall"]["policy"],
                rule_cs_per_min=farming["Overall"]["rival"],
                gold_lead=sum(g["policy"]["gold"] - g["rival"]["gold"] for g in games) / len(games),
                kills=sum(g["policy"]["kills"] for g in games) / len(games),
                deaths=sum(g["policy"]["deaths"] for g in games) / len(games),
                tower_losses=sum(map(tower_lost, games)) / len(games),
                voyagers={v: farming[v]["policy"] for v in ROSTER if v in farming})


def leaderboard(rows):
    small = len(ROSTER) <= 8
    columns = [v.capitalize() for v in ROSTER] if small else ["Lowest five"]
    lines = ["| Variant | CS/min | Rule bot CS/min | Gold lead | Kills | Deaths | Towers lost | Games | "
             + " | ".join(columns) + " |", "|---|" + "---:|" * (7 + len(columns))]
    for r in rows:
        if small:
            voyagers = [f"{r['voyagers'][v]:.2f}" if v in r["voyagers"] else "n/a" for v in ROSTER]
        else:
            lowest = sorted(r["voyagers"].items(), key=lambda item: item[1])[:5]
            voyagers = [", ".join(f"{v.capitalize()} {cs:.2f}" for v, cs in lowest)]
        lines.append(f"| {r['name']} | {r['cs_per_min']:.2f} | {r['rule_cs_per_min']:.2f} | {r['gold_lead']:+.0f} | {r['kills']:.2f} | {r['deaths']:.2f} | "
                     f"{r['tower_losses']:.0%} | {r['games']} | " + " | ".join(voyagers) + " |")
    return "\n".join(lines) + "\n"


class Sweep:
    def __init__(self, args):
        self.args = args
        self.work = args.work.resolve()
        self.publish = args.publish.resolve()
        self.work.mkdir(parents=True, exist_ok=True)
        self.stop = self.work / "STOP"
        self.variants = load_variants(args.variants, args.only)
        self.tries = {}
        self.retry_at = {}
        self.reported = None
        self.evaluations = {}

    def jobs(self):
        try:
            raw = (self.work / "jobs.txt").read_bytes()
            # Windows PowerShell 5 writes UTF-16 with "echo 1 > jobs.txt".
            return max(0, int(raw.decode("utf-16" if raw[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig")))
        except (OSError, ValueError):
            return self.args.jobs

    def stage(self, name):
        try:
            return json.loads((self.publish / name / "status.json").read_text(encoding="utf8"))["stage"]
        except (OSError, ValueError, KeyError):
            return "waiting"

    def command(self, variant):
        a, name = self.args, variant["name"]
        reward = self.work / name / "reward.json"
        write(reward, json.dumps(variant["weights"]))
        command = [sys.executable, HERE / "run_training.py", "--godot", a.godot, "--init", a.init.resolve(),
                   "--work", self.work / name, "--publish", self.publish / name, "--reward", reward,
                   "--workers", a.workers, "--port", a.port + 1 + PORTS * variant["index"], "--steps", a.steps,
                   "--seed", a.seed + variant["index"], "--seeds", a.seeds, "--start-seeds", 0,
                   "--eval-minutes", a.eval_minutes, "--status-minutes", a.status_minutes, "--parent-port", a.port]
        if a.pairs:
            command += ["--pairs", *a.pairs]
        for key, value in variant.get("args", {}).items():
            command += [f"--{key}", *(value if isinstance(value, list) else [value])]
        return list(map(str, command))

    def start(self, variant):
        folder = self.work / variant["name"]
        command = self.command(variant)
        with (folder / "run.log").open("a", encoding="utf8") as log:
            return subprocess.Popen(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)

    def report(self, running):
        stages = {v["name"]: self.stage(v["name"]) for v in self.variants}
        for name in self.tries:
            if self.tries[name] >= TRIES:
                stages[name] = "failed"
        state = dict(stages=stages, running=sorted(running), jobs=self.jobs(), paused=self.stop.exists())
        if state == self.reported:
            return
        rows = []
        self.evaluations = {k: v for k, v in self.evaluations.items() if stages.get(k) == "done"}
        complete = True
        for name, stage in stages.items():
            if stage == "done":
                try:
                    if name not in self.evaluations:
                        data = (self.publish / name / "eval-trained.json").read_text(encoding="utf8")
                        row = summary(name, json.loads(data))
                        leaderboard([row])  # Validate numeric fields before sorting.
                        self.evaluations[name] = row
                    rows.append(self.evaluations[name])
                except (OSError, ValueError, KeyError, TypeError, ZeroDivisionError) as error:
                    print(f"Skipping evaluation for {name}: {error}", flush=True)
                    complete = False
        rows.sort(key=lambda r: -r["cs_per_min"])
        try:
            write(self.publish / "leaderboard.json", json.dumps(dict(state, rows=rows), indent=1))
            write(self.publish / "leaderboard.md", leaderboard(rows))
            self.reported = state if complete else None
        except OSError as error:
            print(f"Could not write the leaderboard: {error}", flush=True)
        print(json.dumps(state), flush=True)

    def ready(self, running):
        for variant in self.variants:
            name = variant["name"]
            if (name not in running and self.stage(name) != "done" and self.tries.get(name, 0) < TRIES
                    and time.time() >= self.retry_at.get(name, 0) and not (self.work / name / "STOP").exists()):
                return variant

    def release(self):
        """Take back the sweep's own STOP files once the main one is gone."""
        for variant in self.variants:
            stop = self.work / variant["name"] / "STOP"
            if stop.exists() and stop.read_bytes().strip() == MARK.encode():
                stop.unlink()

    def open(self):
        """Whether a variant is still to finish, not counting one that failed or was paused by hand."""
        return any(self.stage(v["name"]) != "done" and self.tries.get(v["name"], 0) < TRIES
                   and not (self.work / v["name"] / "STOP").exists() for v in self.variants)

    def run(self):
        # Held until this process ends. Every job connects to it and stops when it goes away.
        try:
            lock = hold_port(self.args.port)
        except OSError:
            raise SystemExit("This sweep is already running")
        links = []

        def accept():
            while True:
                links.append(lock.accept()[0])
        threading.Thread(target=accept, daemon=True).start()
        running = {}
        while True:
            for name, process in list(running.items()):
                if process.poll() is None:
                    continue
                del running[name]
                if process.returncode:
                    self.tries[name] = self.tries.get(name, 0) + 1
                    self.retry_at[name] = time.time() + self.args.retry_seconds
            if not self.stop.exists():
                self.release()
            if self.stop.exists():
                for name in running:
                    stop = self.work / name / "STOP"
                    if not stop.exists():
                        stop.write_text(MARK)
                if not running:
                    self.report(running)
                    return
            elif len(running) < self.jobs() and (variant := self.ready(running)):
                running[variant["name"]] = self.start(variant)
            elif not running and not self.open():
                self.report(running)
                return
            self.report(running)
            time.sleep(self.args.poll_seconds)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--init", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--publish", type=Path, required=True)
    parser.add_argument("--variants", type=Path, default=HERE / "sweep.json")
    parser.add_argument("--only", nargs="+", metavar="NAME", help="Run just these, for a list shared by two PCs")
    parser.add_argument("--jobs", type=int, default=1, help="Variants at once, until jobs.txt says otherwise")
    parser.add_argument("--workers", type=int, default=2, help="Godots per variant")
    parser.add_argument("--port", type=int, default=12000)
    parser.add_argument("--steps", type=int, default=3_000_000)
    parser.add_argument("--seed", type=int, default=41)
    parser.add_argument("--seeds", type=int, default=3, help="Evaluation seeds, two games per pair each against the rule bot")
    parser.add_argument("--eval-minutes", type=float, default=10)
    parser.add_argument("--status-minutes", type=float, default=30)
    parser.add_argument("--pairs", nargs="+", help="Evaluate only these pairs (for a short test)")
    parser.add_argument("--retry-seconds", type=float, default=60)
    parser.add_argument("--poll-seconds", type=float, default=5)
    Sweep(parser.parse_args()).run()


if __name__ == "__main__":
    main()
