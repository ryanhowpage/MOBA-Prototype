"""Run on a dedicated training host. A STOP file pauses at the next vector step."""
import argparse
import math
import os
from datetime import datetime, timezone
from functools import partial
from pathlib import Path

import numpy as np
import torch
from stable_baselines3 import PPO
from stable_baselines3.common.callbacks import BaseCallback
from stable_baselines3.common.vec_env import SubprocVecEnv

from eval_lane import PAIRS, ROSTER, load_actor
from export_lane_policy import export
from lane_env import Falling, LaneEnv, ROOT, exit_with, hold_port


def make_policy(env, seed, log_dir=None, gamma=0.99, gae_lambda=0.95,
                lr=1e-4, lr_end=None, rollout=500, batch=250, net=(64, 32)):
    # Small batches with no limit on policy change killed every unit in the actor's
    # second layer during the 5M run of 2026-12-21, so it stopped reading the game.
    return PPO("MlpPolicy", env, device="cpu", n_steps=rollout, batch_size=batch, seed=seed,
               learning_rate=lr if lr_end is None else Falling(lr, lr_end), target_kl=0.03, gamma=gamma, gae_lambda=gae_lambda,
               tensorboard_log=log_dir, verbose=1,
               policy_kwargs={"net_arch": list(net), "activation_fn": torch.nn.ReLU})


# The older action whose odds a new one starts from, and how much rarer or more common it is
# than that. spell_hit does what last_hit does and more, so it takes over from the start.
# normal starts common enough for a trained policy to find out when the normal bot plays better.
NEW_ACTIONS = {"step_up": ("advance", -2.), "spell_hit": ("last_hit", 2.), "normal": ("spell_hit", -0.5)}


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
    added = set(names) - set(previous)
    new_actions = schema["actions"][len(source["actions"]):]
    if (source["actions"] + new_actions != schema["actions"] or
            new_actions and path.suffix.lower() != ".json" or
            [name for name in names if name not in added] != previous):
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
    layers = actor_layers(model)
    with torch.no_grad():
        for index, (layer, params) in enumerate(zip(layers, actor["layers"])):
            weights, bias = params["w"], params["b"]
            if index == 2 and new_actions:
                # A new action starts out where the policy picks the one it resembles.
                old, shift = zip(*(NEW_ACTIONS.get(name, ("last_hit", -2.)) for name in new_actions))
                like = [source["actions"].index(name if name in source["actions"] else "last_hit") for name in old]
                weights = np.hstack([weights, weights[:, like]])
                bias = np.append(bias, bias[like] + shift)
            if index == 0:
                weights = weights / actor["std"][:, None]
                bias = bias - actor["mean"] @ weights
            units = len(bias)
            if units > layer.out_features:
                raise ValueError("--net can't be smaller than the initial policy")
            # Units the initial policy lacks keep their random inputs, but nothing it had
            # listens to them yet. The larger network starts out playing the same.
            layer.weight[:units] = 0
            layer.weight[:units, columns] = torch.as_tensor(weights.T, dtype=layer.weight.dtype)
            layer.bias[:units] = torch.as_tensor(bias, dtype=layer.bias.dtype)
            columns = list(range(units))


def actor_layers(model):
    return [*model.policy.mlp_extractor.policy_net[::2], model.policy.action_net]


def networks(model):
    extractor = model.policy.mlp_extractor
    return {"actor": actor_layers(model), "critic": [*extractor.value_net[::2], model.policy.value_net]}


def active_units(layers, obs):
    """Which hidden ReLU units fire for at least one of the observations."""
    result = []
    with torch.no_grad():
        for layer in layers[:-1]:
            obs = torch.relu(layer(obs))
            result.append((obs > 0).any(0))
    return result


def revive_units(model, layers, active):
    """Give silent units fresh inputs and zero outputs, so the policy is unchanged for now."""
    state = model.policy.optimizer.state
    count = 0
    with torch.no_grad():
        for layer, following, alive in zip(layers, layers[1:], active):
            dead = ~alive
            count += int(dead.sum())
            if not dead.any():
                continue
            fresh = torch.empty_like(layer.weight)
            torch.nn.init.orthogonal_(fresh, 2 ** 0.5)
            layer.weight[dead] = fresh[dead]
            layer.bias[dead] = 0
            following.weight[:, dead] = 0
            for param, index in ((layer.weight, dead), (layer.bias, dead), (following.weight, (slice(None), dead))):
                for key in ("exp_avg", "exp_avg_sq"):
                    if key in state.get(param, {}):
                        state[param][key][index] = 0
    return count


class LiveUnits(BaseCallback):
    """Revive hidden units that stayed silent for a whole window of rollouts."""
    def __init__(self, window=20, critic_warmup=0):
        super().__init__()
        self.window = window
        self.critic_warmup = critic_warmup
        self.rollouts = 0
        self.active = {}

    def _on_training_start(self):
        self.start = self.model.num_timesteps

    def _on_rollout_end(self):
        # Runs before the update, while the buffer still holds this rollout.
        # A new critic (JSON start) learns first, so its guesses can't spoil the actor.
        learning = self.model.num_timesteps - self.start > self.critic_warmup
        for layer in actor_layers(self.model):
            layer.requires_grad_(learning)
        obs = torch.as_tensor(self.model.rollout_buffer.observations)
        obs = obs.reshape(-1, obs.shape[-1])
        self.rollouts += 1
        for name, layers in networks(self.model).items():
            now = active_units(layers, obs)
            seen = self.active.get(name)
            self.active[name] = now if seen is None else [a | b for a, b in zip(seen, now)]
            if self.rollouts % self.window == 0:
                dead = revive_units(self.model, layers, self.active.pop(name))
                self.logger.record(f"lane/{name}_units_revived", dead)

    def _on_step(self):
        return True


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
        with temp.open("rb+") as saved:
            os.fsync(saved.fileno())
        latest = self.directory / "latest.zip"
        if latest.exists():
            latest.replace(self.directory / "previous.zip")
        temp.replace(latest)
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


def load_run(directory):
    """The newest readable save. A power cut can damage the last one."""
    for path in directory.glob("snapshot-*.json"):
        try:
            load_actor(path.read_bytes())
        except Exception:
            print(f"Dropping a damaged opponent, {path.name}", flush=True)
            path.unlink()
    for name in ("latest.zip", "previous.zip"):
        try:
            return PPO.load(directory / name, device="cpu")
        except Exception as error:
            print(f"Can't read {name}: {error}", flush=True)
    raise SystemExit("This run has no readable save")


# Added to --port: held for as long as a trainer runs, so two can't share a run folder.
LOCK_OFFSET = 18


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--envs", type=int, default=4)
    parser.add_argument("--free-slots", type=int, required=True)
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--seed", type=int, default=17)
    pool = parser.add_mutually_exclusive_group()
    pool.add_argument("--matchups", nargs="+", choices=PAIRS, default=PAIRS, metavar="BLUE,RED",
                      help="Ordered blue,red pairs to sample per episode (default: all pairs)")
    pool.add_argument("--matchup", choices=PAIRS, metavar="BLUE,RED",
                      help="Use one pair and randomize its sides as in earlier runs")
    parser.add_argument("--rule-share", type=float, default=0.3,
                        help="Probability of a rule opponent when snapshots are available")
    parser.add_argument("--focus", nargs="+", choices=ROSTER, default=[], metavar="VOYAGER",
                        help="Give the learner one of these in half of the episodes")
    parser.add_argument("--reward", type=Path, help="Reward weights to use instead of lane_reward.json")
    parser.add_argument("--gamma", type=float, default=0.99,
                        help="How much a reward one decision (0.2 s) later counts. 0.99 looks about 20 s ahead")
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--lr", type=float, default=1e-4, help="Learning rate")
    parser.add_argument("--lr-end", type=float, help="Lower the learning rate evenly to this by the last step")
    parser.add_argument("--rollout", type=int, default=500, help="Steps per worker between updates")
    parser.add_argument("--batch", type=int, default=250, help="Steps per gradient step")
    parser.add_argument("--net", type=int, nargs=2, default=(64, 32), metavar="UNITS",
                        help="Hidden units per layer. A JSON --init with fewer keeps its play and grows")
    parser.add_argument("--episode-minutes", type=float, default=10.)
    parser.add_argument("--steps", type=int, default=100_000)
    parser.add_argument("--warmup", type=int, default=10_000)
    parser.add_argument("--interval", type=int, default=10_000)
    parser.add_argument("--save-every", type=int, metavar="N",
                        help="Save a numbered PPO checkpoint every N timesteps at the next vector step")
    parser.add_argument("--critic-warmup", type=int, default=0, metavar="N",
                        help="Train only the critic for the first N steps (use with a JSON --init)")
    parser.add_argument("--parent-port", type=int, help="Stop when the job listening on this local port ends")
    start = parser.add_mutually_exclusive_group()
    start.add_argument("--init", type=Path, metavar="POLICY",
                       help="Initialize a new run from a lane actor JSON or PPO ZIP")
    start.add_argument("--resume", type=Path, help="prior run directory")
    args = parser.parse_args()
    if not 1 <= args.envs <= min(args.free_slots, LOCK_OFFSET) or not 1 <= args.port <= 65535 - LOCK_OFFSET:
        parser.error("Reserve enough free Godot slots and consecutive TCP ports")
    if not math.isfinite(args.episode_minutes) or min(args.steps, args.interval, args.episode_minutes) <= 0 or args.warmup < 0 or args.seed < 0:
        parser.error("Invalid training lengths")
    if args.critic_warmup < 0:
        parser.error("--critic-warmup can't be negative")
    if args.save_every is not None and args.save_every < 1:
        parser.error("--save-every requires a positive timestep interval")
    if not 0 <= args.rule_share <= 1:
        parser.error("--rule-share must be between 0 and 1")
    if not 0 < args.gamma < 1 or not 0 <= args.gae_lambda <= 1:
        parser.error("--gamma must be between 0 and 1")
    if min(args.lr, args.rollout) <= 0 or (args.lr_end or 0) < 0 or not 1 < args.batch <= args.rollout * args.envs:
        parser.error("Invalid learning rate, rollout or batch size")
    if min(args.net) < 1:
        parser.error("--net needs at least one unit per layer")
    if args.focus and (args.matchup or any(not any(pair.split(",")[side] in args.focus for pair in args.matchups)
                                           for side in (0, 1))):
        parser.error("--focus needs --matchups that hold its Voyagers on both sides")
    if args.parent_port:
        exit_with(args.parent_port)
    try:
        lock = hold_port(args.port + LOCK_OFFSET)
    except OSError:
        raise SystemExit("Another trainer is still running on these ports")
    torch.set_num_threads(1)
    directory = args.resume or ROOT / ".rl-runs" / datetime.now(timezone.utc).strftime(f"%Y-%m-%d/%H%M%S-{args.port}")
    directory.mkdir(parents=True, exist_ok=bool(args.resume))
    if (directory / "STOP").exists():
        parser.error("Remove STOP before resuming")
    model = load_run(directory) if args.resume else None
    offset = model.num_timesteps if model else 0
    workers = [partial(LaneEnv, args.godot, args.port + i, args.matchup or args.matchups, args.episode_minutes,
                       directory, args.warmup, args.envs, offset, rule_share=args.rule_share,
                       focus=args.focus, reward=args.reward) for i in range(args.envs)]
    env = SubprocVecEnv(workers, start_method="spawn")
    try:
        env.seed(args.seed + offset)
        env.reset()
        schema = env.get_attr("schema")[0]
        if model is None:
            model = make_policy(env, args.seed, str(directory), args.gamma, args.gae_lambda,
                                args.lr, args.lr_end, args.rollout, args.batch, args.net)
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
        model.learn(args.steps, callback=[callback, LiveUnits(critic_warmup=args.critic_warmup)], reset_num_timesteps=False, tb_log_name="lane")
        callback.save()
    except BaseException:
        # A polite close waits for a reply that a broken worker may never send.
        # Each Godot quits by itself when its worker's connection drops.
        for process in env.processes:
            process.terminate()
        raise
    env.close()
    lock.close()


if __name__ == "__main__":
    main()
