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

from eval_lane import PAIRS, ROSTER, load_actor
from export_lane_policy import export
from lane_env import LaneEnv, ROOT


def make_policy(env, seed, log_dir=None):
    return PPO("MlpPolicy", env, device="cpu", n_steps=250, batch_size=50, seed=seed,
               tensorboard_log=log_dir, verbose=1,
               policy_kwargs={"net_arch": [64, 32], "activation_fn": torch.nn.ReLU})


def initialize_policy(model, path):
    schema = model.lane_schema
    if path.suffix.lower() == ".json":
        actor = load_actor(path.read_bytes())
        source = actor
    else:
        saved = PPO.load(path, device="cpu")
        source = saved.lane_schema
    names = schema["obs_names"]
    previous = source["obs_names"]
    identity = {f"{side}_{voyager}" for side in ("own", "rival") for voyager in ROSTER}
    added = set(names) - set(previous)
    if (source["actions"] != schema["actions"] or
            [name for name in names if name not in added] != previous or
            not added <= identity):
        raise ValueError("Initial policy has incompatible observation or action ordering")
    columns = [i for i, name in enumerate(names) if name not in added]
    if path.suffix.lower() != ".json":
        if not added:
            model.set_parameters(saved.get_parameters())
            return
        # The wider actor and critic keep all learned inputs. A new run uses
        # a fresh optimizer because checkpoint moments also have the old width.
        params = saved.policy.state_dict()
        for key in ("mlp_extractor.policy_net.0.weight", "mlp_extractor.value_net.0.weight"):
            old = params[key]
            expanded = old.new_zeros((old.shape[0], len(names)))
            expanded[:, columns] = old
            params[key] = expanded
        model.policy.load_state_dict(params)
        return
    layers = [*model.policy.mlp_extractor.policy_net[::2], model.policy.action_net]
    with torch.no_grad():
        for index, (layer, params) in enumerate(zip(layers, actor["layers"])):
            weights, bias = params["w"], params["b"]
            if index == 0:
                weights = weights / actor["std"][:, None]
                bias = bias - actor["mean"] @ weights
                layer.weight.zero_()
                layer.weight[:, columns] = torch.as_tensor(weights.T, dtype=layer.weight.dtype)
            else:
                layer.weight.copy_(torch.as_tensor(weights.T))
            layer.bias.copy_(torch.as_tensor(bias))


class SavePool(BaseCallback):
    def __init__(self, directory, interval, warmup, save_every=0):
        super().__init__()
        self.directory = directory
        self.interval = interval
        self.warmup = warmup
        self.last = 0
        self.save_every = save_every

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
        step = self.model.num_timesteps
        if self.save_every and step // self.save_every > (step - self.training_env.num_envs) // self.save_every:
            path = self.directory / f"checkpoint-{step:012}.zip"
            temp = path.with_suffix(".writing.zip")
            self.model.save(temp)
            temp.replace(path)
        return not (self.directory / "STOP").exists()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--envs", type=int, default=4)
    parser.add_argument("--free-slots", type=int, required=True)
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--seed", type=int, default=17)
    pool = parser.add_mutually_exclusive_group()
    pool.add_argument("--matchups", nargs="+", choices=PAIRS, default=PAIRS,
                      help="Ordered blue,red pairs to sample per episode (default: all pairs)")
    pool.add_argument("--matchup", choices=PAIRS,
                      help="Use one pair and randomize its sides as in earlier runs")
    parser.add_argument("--rule-share", type=float, default=0.3,
                        help="Probability of a rule opponent when snapshots are available")
    parser.add_argument("--episode-minutes", type=float, default=10.)
    parser.add_argument("--steps", type=int, default=100_000)
    parser.add_argument("--warmup", type=int, default=10_000)
    parser.add_argument("--interval", type=int, default=10_000)
    parser.add_argument("--save-every", type=int, metavar="N",
                        help="Save a numbered PPO checkpoint every N timesteps at the next vector step")
    start = parser.add_mutually_exclusive_group()
    start.add_argument("--init", type=Path, metavar="POLICY",
                       help="Initialize a new run from a lane actor JSON or PPO ZIP")
    start.add_argument("--resume", type=Path, help="prior run directory")
    args = parser.parse_args()
    if not 1 <= args.envs <= args.free_slots or not 1 <= args.port <= 65536 - args.envs:
        parser.error("Reserve enough free Godot slots and consecutive TCP ports")
    if not math.isfinite(args.episode_minutes) or min(args.steps, args.interval, args.episode_minutes) <= 0 or args.warmup < 0 or args.seed < 0:
        parser.error("Invalid training lengths")
    if args.save_every is not None and args.save_every < 1:
        parser.error("--save-every requires a positive timestep interval")
    if not 0 <= args.rule_share <= 1:
        parser.error("--rule-share must be between 0 and 1")
    torch.set_num_threads(1)
    directory = args.resume or ROOT / ".rl-runs" / datetime.now(timezone.utc).strftime("%Y-%m-%d/%H%M%S")
    directory.mkdir(parents=True, exist_ok=bool(args.resume))
    if (directory / "STOP").exists():
        parser.error("Remove STOP before resuming")
    model = PPO.load(directory / "latest.zip", device="cpu") if args.resume else None
    offset = model.num_timesteps if model else 0
    workers = [partial(LaneEnv, args.godot, args.port + i, args.matchup or args.matchups, args.episode_minutes,
                       directory, args.warmup, args.envs, offset, rule_share=args.rule_share) for i in range(args.envs)]
    env = SubprocVecEnv(workers, start_method="spawn")
    try:
        env.seed(args.seed + offset)
        env.reset()
        schema = env.get_attr("schema")[0]
        if model is None:
            model = make_policy(env, args.seed, str(directory))
            model.lane_schema = schema
            if args.init:
                initialize_policy(model, args.init)
        else:
            if model.lane_schema != schema or model.n_envs != args.envs:
                raise ValueError("Resume with the same schema and worker count")
            model.set_env(env)
            model.tensorboard_log = str(directory)
        env.seed(args.seed + offset + args.envs)
        callback = SavePool(directory, args.interval, args.warmup, args.save_every)
        callback.last = offset
        print(f"Run directory {directory}", flush=True)
        model.learn(args.steps, callback=callback, reset_num_timesteps=False, tb_log_name="lane")
        callback.save()
    finally:
        env.close()


if __name__ == "__main__":
    main()
