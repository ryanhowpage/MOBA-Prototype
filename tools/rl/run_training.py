"""Unattended lane training: train, export, evaluate, publish. Safe to start again after a stop.

python tools/rl/run_training.py --godot GODOT --init ACTOR.json --work DIR --publish DIR
Create DIR/STOP in the work folder to pause. Remove it and run the same command to continue.
"""
import argparse
import json
import re
import shutil
import socket
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from queue import Queue

from eval_lane import PAIRS, markdown, rule_farming
from lane_env import ROOT

HERE = Path(__file__).resolve().parent
VALUES = re.compile(r"\|\s+(\w+)\s+\|\s+([-\d.e+]+)\s+\|")


def merge_reports(reports):
    result = dict(reports[0])
    if len({r["policy_sha256"] for r in reports}) != 1:
        raise ValueError("Evaluation parts come from different policies")
    result["games"] = [g for r in reports for g in r["games"]]
    result["groups"] = [g for r in reports for g in r["groups"]]
    result["rule_farming"] = rule_farming(result["games"])
    return result


def widen_actor(actor, names):
    """Give an older actor zero-weight inputs for the observations it never saw, as --init does."""
    old = actor["obs_names"]
    if [name for name in names if name in old] != old:
        raise ValueError("The starting policy has inputs the lane scene no longer sends")
    index = {name: i for i, name in enumerate(old)}
    first = actor["layers"][0]
    empty = [0.0] * len(first["b"])
    return dict(actor, obs_names=names,
                mean=[actor["mean"][index[n]] if n in index else 0.0 for n in names],
                std=[actor["std"][index[n]] if n in index else 1.0 for n in names],
                layers=[dict(first, w=[first["w"][index[n]] if n in index else empty for n in names]),
                        *actor["layers"][1:]])


class Runner:
    def __init__(self, args):
        self.args = args
        self.work = args.work.resolve()
        self.work.mkdir(parents=True, exist_ok=True)
        self.state_path = self.work / "state.json"
        self.state = json.loads(self.state_path.read_text()) if self.state_path.exists() else {}
        self.stop = self.work / "STOP"

    def save(self, **values):
        self.state.update(values)
        temp = self.state_path.with_suffix(".tmp")
        temp.write_text(json.dumps(self.state, indent=1))
        temp.replace(self.state_path)

    def publish(self, stage, **values):
        self.args.publish.mkdir(parents=True, exist_ok=True)
        status = dict(stage=stage, at=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"), **values)
        print(json.dumps(status), flush=True)
        temp = self.args.publish / "status.tmp"
        temp.write_text(json.dumps(status, indent=1))
        temp.replace(self.args.publish / "status.json")

    def paused(self):
        if self.stop.exists():
            self.publish("paused", steps=self.steps())
            sys.exit(0)

    def steps(self):
        """Steps held by the last saved checkpoint of the training run."""
        run = Path(self.state.get("run", ""))
        saved = sorted(run.glob("snapshot-*.json")) if self.state.get("run") else []
        return int(saved[-1].stem.split("-")[1]) if saved else 0

    def python(self, script, *extra):
        return [sys.executable, str(HERE / script), *map(str, extra)]

    def smoke(self):
        if not self.state.get("smoke"):
            subprocess.run(self.python("smoke_lane.py", "--godot", self.args.godot, "--port", self.args.port),
                           cwd=ROOT, check=True)
            self.save(smoke=True)

    def train(self):
        a = self.args
        log = self.work / "train.log"
        failures = 0
        while not self.state.get("trained"):
            self.paused()
            done = self.steps()
            left = a.steps - done
            if left <= 0:
                self.save(trained=True)
                break
            envs = self.state.get("envs") if done else a.workers
            command = self.python("train_lane.py", "--godot", a.godot, "--envs", envs, "--free-slots", envs,
                                  "--port", a.port, "--steps", left, "--rule-share", a.rule_share,
                                  "--save-every", 500_000, "--seed", a.seed)
            command += ["--resume", self.state["run"]] if done else [
                "--init", a.init.resolve(), "--critic-warmup", a.critic_warmup]
            with log.open("a", encoding="utf8") as out:
                offset = out.tell()
                process = subprocess.Popen(list(map(str, command)), cwd=ROOT, stdout=out, stderr=subprocess.STDOUT)
                told = 0.
                while process.poll() is None:
                    time.sleep(5)
                    text = self.tail(log, offset)
                    found = re.findall(r"^Run directory (.+)$", text, re.M)
                    if found and not done:
                        self.save(run=found[-1].strip(), envs=envs)
                    if self.stop.exists() and self.state.get("run"):
                        (Path(self.state["run"]) / "STOP").touch()
                    if time.time() - told > a.status_minutes * 60 and VALUES.search(text):
                        told = time.time()
                        self.publish("training", workers=envs, target=a.steps, **dict(VALUES.findall(text)))
            if self.state.get("run"):
                (Path(self.state["run"]) / "STOP").unlink(missing_ok=True)
            self.paused()
            if self.steps() > done:
                failures = 0
            if process.returncode or self.steps() <= done:
                failures += 1
                self.publish("failed", part="training", steps=self.steps(), code=process.returncode, tries=failures)
                if failures == 3:
                    raise SystemExit("Training stopped early three times, see train.log")
                time.sleep(30)

    @staticmethod
    def tail(path, offset, size=20_000):
        with path.open("rb") as source:
            head = b""
            source.seek(offset)
            head = source.read(4000)
            end = source.seek(0, 2)
            source.seek(max(offset, end - size))
            return (head + b"\n" + source.read()).decode("utf8", "replace")

    def evaluate(self, name, policy, seeds):
        out = self.work / f"eval-{name}"
        ports = Queue()
        for i in range(self.args.workers):
            ports.put(self.args.port + 20 + i)

        def one(pair):
            folder = out / pair.replace(",", "-")
            if (folder / "eval.json").exists() or self.stop.exists():
                return
            port = ports.get()
            try:
                subprocess.run(self.python("eval_lane.py", "--godot", self.args.godot, "--policy", policy,
                                           "--seeds", seeds, "--port", port, "--pairs", pair,
                                           "--minutes", self.args.eval_minutes, "--out", folder),
                               cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
            finally:
                ports.put(port)

        self.publish(f"evaluating {name}")
        with ThreadPoolExecutor(self.args.workers) as pool:
            list(pool.map(one, self.args.pairs))
        self.paused()
        report = merge_reports([json.loads((out / p.replace(",", "-") / "eval.json").read_text())
                                for p in self.args.pairs])
        (self.args.publish / f"eval-{name}.json").write_text(json.dumps(report))
        (self.args.publish / f"eval-{name}.md").write_text(markdown(report), encoding="utf8")
        return report["rule_farming"]["Overall"]["policy"]

    def run(self):
        # Held until this process ends, so a second start can't share the run or its ports.
        self.lock = socket.socket()
        try:
            self.lock.bind(("127.0.0.1", self.args.port + 19))
            self.lock.listen(1)
        except OSError:
            raise SystemExit("This training job is already running")
        self.paused()
        self.smoke()
        self.train()
        run = Path(self.state["run"])
        policy = self.work / "bot_lane_policy.json"
        if not policy.exists():
            subprocess.run(self.python("export_lane_policy.py", run / "latest.zip", "--output", policy),
                           cwd=ROOT, check=True)
        self.args.publish.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(policy, self.args.publish / policy.name)
        after = self.evaluate("trained", policy, self.args.seeds)
        start = self.work / "start_policy.json"
        if not start.exists():
            names = json.loads(policy.read_text())["obs_names"]
            start.write_text(json.dumps(widen_actor(json.loads(self.args.init.read_text()), names)))
        before = self.evaluate("start", start, self.args.start_seeds)
        self.publish("done", cs_per_min=after, start_cs_per_min=before, steps=self.steps())


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--init", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--publish", type=Path, required=True)
    parser.add_argument("--workers", type=int, default=2)
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--steps", type=int, default=3_000_000)
    parser.add_argument("--seed", type=int, default=29)
    parser.add_argument("--rule-share", type=float, default=0.6)
    parser.add_argument("--critic-warmup", type=int, default=50_000)
    parser.add_argument("--seeds", type=int, default=10)
    parser.add_argument("--start-seeds", type=int, default=3)
    parser.add_argument("--eval-minutes", type=float, default=10)
    parser.add_argument("--status-minutes", type=float, default=30)
    parser.add_argument("--pairs", nargs="+", choices=PAIRS, default=PAIRS)
    Runner(parser.parse_args()).run()


if __name__ == "__main__":
    main()
