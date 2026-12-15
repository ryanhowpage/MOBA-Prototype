"""Run on a dedicated training host. A STOP file pauses at the next vector step."""
import argparse
import math
from datetime import datetime, timezone
from functools import partial
from pathlib import Path

import torch
from stable_baselines3 import PPO
from stable_baselines3.common.callbacks import BaseCallback
from stable_baselines3.common.vec_env import SubprocVecEnv

from export_lane_policy import export
from lane_env import LaneEnv, ROOT


def make_policy(env, seed, log_dir=None):
    return PPO("MlpPolicy", env, device="cpu", n_steps=250, batch_size=50, seed=seed,
               tensorboard_log=log_dir, verbose=1,
               policy_kwargs={"net_arch": [64, 32], "activation_fn": torch.nn.ReLU})


class SavePool(BaseCallback):
    def __init__(self, directory, interval, warmup):
        super().__init__()
        self.directory = directory
        self.interval = interval
        self.warmup = warmup
        self.last = 0

    def save(self):
        step = self.model.num_timesteps
        temp = self.directory / "writing.zip"
        self.model.save(temp)
        temp.replace(self.directory / "latest.zip")
        if step >= self.warmup:
            export(self.model, self.directory / f"snapshot-{step:012}.json")
            for old in sorted(self.directory.glob("snapshot-*.json"))[:-8]:
                old.unlink(missing_ok=True)
        self.last = step

    def _on_rollout_start(self):
        # The previous rollout's optimizer update is complete here.
        step = self.model.num_timesteps
        if step and (step - self.last >= self.interval or self.last < self.warmup <= step):
            self.save()

    def _on_step(self):
        return not (self.directory / "STOP").exists()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--envs", type=int, default=4)
    parser.add_argument("--free-slots", type=int, required=True)
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--seed", type=int, default=17)
    parser.add_argument("--matchup", default="payload,rivet",
                        help="Voyager pair. Each episode randomizes their sides and the learner seat independently.",
                        choices=["payload,rivet", "rivet,payload", "rivet,rivet", "payload,payload"])
    parser.add_argument("--episode-minutes", type=float, default=10.)
    parser.add_argument("--steps", type=int, default=100_000)
    parser.add_argument("--warmup", type=int, default=10_000)
    parser.add_argument("--interval", type=int, default=10_000)
    parser.add_argument("--resume", type=Path, help="prior run directory")
    args = parser.parse_args()
    if not 1 <= args.envs <= args.free_slots or not 1 <= args.port <= 65536 - args.envs:
        parser.error("Reserve enough free Godot slots and consecutive TCP ports")
    if not math.isfinite(args.episode_minutes) or min(args.steps, args.interval, args.episode_minutes) <= 0 or args.warmup < 0 or args.seed < 0:
        parser.error("Invalid training lengths")
    torch.set_num_threads(1)
    directory = args.resume or ROOT / ".rl-runs" / datetime.now(timezone.utc).strftime("%Y-%m-%d/%H%M%S")
    directory.mkdir(parents=True, exist_ok=bool(args.resume))
    if (directory / "STOP").exists():
        parser.error("Remove STOP before resuming")
    model = PPO.load(directory / "latest.zip", device="cpu") if args.resume else None
    offset = model.num_timesteps if model else 0
    workers = [partial(LaneEnv, args.godot, args.port + i, args.matchup, args.episode_minutes,
                       directory, args.warmup, args.envs, offset) for i in range(args.envs)]
    env = SubprocVecEnv(workers, start_method="spawn")
    try:
        env.seed(args.seed + offset)
        env.reset()
        schema = env.get_attr("schema")[0]
        if model is None:
            model = make_policy(env, args.seed, str(directory))
            model.lane_schema = schema
        else:
            if model.lane_schema != schema or model.n_envs != args.envs:
                raise ValueError("Resume with the same schema and worker count")
            model.set_env(env)
            model.tensorboard_log = str(directory)
        env.seed(args.seed + offset + args.envs)
        callback = SavePool(directory, args.interval, args.warmup)
        callback.last = offset
        print(f"Run directory {directory}", flush=True)
        model.learn(args.steps, callback=callback, reset_num_timesteps=False, tb_log_name="lane")
        callback.save()
    finally:
        env.close()


if __name__ == "__main__":
    main()
