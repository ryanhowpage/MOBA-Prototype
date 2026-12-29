"""Unattended lane training: train, export, evaluate, publish. Safe to start again after a stop.

python tools/rl/run_training.py --godot GODOT --init ACTOR.json --work DIR --publish DIR
Create DIR/STOP in the work folder to pause. Remove it and run the same command to continue.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import threading
import time
import zipfile
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from queue import Queue

from eval_lane import EVAL_PAIRS, PAIRS, ROSTER, markdown, rule_farming
from lane_env import ROOT, exit_with, hold_port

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


def widen_actor(actor, names, actions=None):
    """Fit an older actor to the lane scene: zero-weight inputs for the observations it never
    saw, as --init does, and later actions it never picks."""
    old = actor["obs_names"]
    if [name for name in names if name in old] != old:
        raise ValueError("The starting policy has inputs the lane scene no longer sends")
    first = actor["layers"][0]
    last = actor["layers"][-1]
    extra = len(actions) - len(actor["actions"]) if actions else 0
    if extra:
        if actions[:-extra] != actor["actions"]:
            raise ValueError("The starting policy has other actions than the lane scene")
        last = dict(last, w=[row + [0.0] * extra for row in last["w"]], b=last["b"] + [-1e6] * extra)
        actor = dict(actor, actions=actions)

    def fill(values, empty):
        # Some names appear twice, so inputs are matched by order, never looked up by name.
        kept = iter(values)
        return [next(kept) if name in old else empty for name in names]
    return dict(actor, obs_names=names, mean=fill(actor["mean"], 0.0), std=fill(actor["std"], 1.0),
                layers=[dict(first, w=fill(first["w"], [0.0] * len(first["b"]))), *actor["layers"][1:-1], last])


def write(path, text, tries=5):
    """Replace a file in one step. On Windows a sync or virus scan can hold it for a moment."""
    temp = path.with_name(path.name + ".tmp")
    for left in reversed(range(tries)):
        try:
            path.parent.mkdir(parents=True, exist_ok=True)
            with temp.open("w", encoding="utf8") as out:
                out.write(text)
                out.flush()
                os.fsync(out.fileno())  # a power cut must not leave an empty file
            temp.replace(path)
            return
        except OSError:
            if not left:
                raise
            time.sleep(1)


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
        write(self.state_path, json.dumps(self.state, indent=1))

    def publish(self, stage, **values):
        status = dict(stage=stage, at=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"), **values)
        print(json.dumps(status), flush=True)
        try:
            write(self.args.publish / "status.json", json.dumps(status, indent=1))
        except OSError as error:
            # Only a report: the next one tries again.
            print(f"Could not write status.json: {error}", flush=True)

    def paused(self):
        if self.stop.exists():
            self.publish("paused", steps=self.steps())
            sys.exit(0)

    def steps(self):
        """Steps held by the last saved checkpoint of the training run."""
        run = Path(self.state.get("run", ""))
        if not self.state.get("run"):
            return 0
        # SavePool writes the PPO archive even before opponent snapshots start.
        # Read only its JSON metadata, in the same order as train_lane.load_run.
        for name in ("latest.zip", "previous.zip"):
            try:
                with zipfile.ZipFile(run / name) as archive:
                    return int(json.loads(archive.read("data"))["num_timesteps"])
            except (OSError, zipfile.BadZipFile, KeyError, ValueError, TypeError):
                continue
        saved = sorted(run.glob("snapshot-*.json"))
        return int(saved[-1].stem.split("-")[1]) if saved else 0

    def python(self, script, *extra):
        return [sys.executable, str(HERE / script), *map(str, extra)]

    def smoke(self):
        if not self.state.get("smoke"):
            subprocess.run(self.python("smoke_lane.py", "--godot", self.args.godot, "--port", self.args.port,
                                       "--parent-port", self.args.port + 19),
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
                                  "--save-every", 500_000, "--seed", a.seed, "--parent-port", a.port + 19,
                                  "--critic-warmup", max(0, a.critic_warmup - done),
                                  "--gamma", a.gamma, "--gae-lambda", a.gae_lambda,
                                  "--lr", a.lr, "--rollout", a.rollout, "--batch", a.batch, "--net", *a.net)
            command += ["--lr-end", a.lr_end] if a.lr_end is not None else []
            command += ["--reward", a.reward.resolve()] if a.reward else []
            command += ["--focus", *a.focus] if a.focus else []
            command += ["--resume", self.state["run"]] if done else ["--init", a.init.resolve()]
            if done:
                (Path(self.state["run"]) / "STOP").unlink(missing_ok=True)
            with log.open("a", encoding="utf8") as out:
                offset = out.tell()
                process = subprocess.Popen(list(map(str, command)), cwd=ROOT, stdout=out, stderr=subprocess.STDOUT)
                try:
                    self.watch(process, log, offset, done, envs)
                finally:
                    if process.poll() is None:
                        process.kill()
                    process.wait()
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

    def watch(self, process, log, offset, done, envs):
        """Follow one trainer until it ends. A log that stands still means it hangs."""
        told = 0.
        size, grew = 0, time.time()
        while process.poll() is None:
            time.sleep(5)
            if log.stat().st_size != size:
                size, grew = log.stat().st_size, time.time()
            elif time.time() - grew > self.args.hang_minutes * 60:
                self.publish("restarting", part="training", steps=self.steps(), reason="no progress")
                process.kill()
                return
            text = self.tail(log, offset)
            found = re.findall(r"^Run directory (.+)$", text, re.M)
            if found and not done and self.state.get("run") != found[-1].strip():
                self.save(run=found[-1].strip(), envs=envs)
            if self.stop.exists() and self.state.get("run"):
                (Path(self.state["run"]) / "STOP").touch()
            if time.time() - told > self.args.status_minutes * 60 and VALUES.search(text):
                told = time.time()
                self.publish("training", workers=envs, target=self.args.steps, **dict(VALUES.findall(text)))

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
                                           "--parent-port", self.args.port + 19,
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
        write(self.args.publish / f"eval-{name}.json", json.dumps(report))
        write(self.args.publish / f"eval-{name}.md", markdown(report))
        return report["rule_farming"]["Overall"]["policy"]

    def run(self):
        if self.args.parent_port:
            exit_with(self.args.parent_port)
        # Held until this process ends, so a second start can't share the run or its ports.
        # Trainers connect to it and stop when it goes away.
        try:
            lock = hold_port(self.args.port + 19)
        except OSError:
            raise SystemExit("This training job is already running")
        trainers = []

        def accept():
            while True:
                trainers.append(lock.accept()[0])
        threading.Thread(target=accept, daemon=True).start()
        try:
            self.job()
        except Exception as error:
            self.publish("failed", steps=self.steps(), reason=f"{type(error).__name__}: {error}"[:500])
            raise

    def job(self):
        self.paused()
        self.smoke()
        self.train()
        run = Path(self.state["run"])
        policy = self.work / "bot_lane_policy.json"
        if not policy.exists():
            subprocess.run(self.python("export_lane_policy.py", run / "latest.zip", "--fallback", run / "previous.zip",
                                       "--output", policy),
                           cwd=ROOT, check=True)
        write(self.args.publish / policy.name, policy.read_text())
        after = self.evaluate("trained", policy, self.args.seeds)
        if not self.args.start_seeds:
            self.publish("done", cs_per_min=after, steps=self.steps())
            return
        start = self.work / "start_policy.json"
        if not start.exists():
            schema = json.loads(policy.read_text())
            write(start, json.dumps(widen_actor(json.loads(self.args.init.read_text()), schema["obs_names"], schema["actions"])))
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
    parser.add_argument("--focus", nargs="+", choices=ROSTER, default=[], metavar="VOYAGER")
    parser.add_argument("--reward", type=Path)
    parser.add_argument("--gamma", type=float, default=0.99)
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--lr", type=float, default=1e-4)
    parser.add_argument("--lr-end", type=float)
    parser.add_argument("--rollout", type=int, default=500)
    parser.add_argument("--batch", type=int, default=250)
    parser.add_argument("--net", type=int, nargs=2, default=(64, 32), metavar="UNITS")
    parser.add_argument("--parent-port", type=int, help="Stop when the job listening on this local port ends")
    parser.add_argument("--seeds", type=int, default=10)
    parser.add_argument("--start-seeds", type=int, default=3, help="0 skips the starting policy")
    parser.add_argument("--eval-minutes", type=float, default=10)
    parser.add_argument("--status-minutes", type=float, default=30)
    parser.add_argument("--hang-minutes", type=float, default=10, help="Restart a trainer whose log stands still")
    parser.add_argument("--pairs", nargs="+", choices=PAIRS, default=EVAL_PAIRS, metavar="BLUE,RED")
    Runner(parser.parse_args()).run()


if __name__ == "__main__":
    main()
