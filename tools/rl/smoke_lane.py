"""No training. Exercise the actual transport, reset and export on a temporary model."""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import torch
from stable_baselines3 import PPO

from export_lane_policy import export
from lane_env import ROOT, LaneEnv, exit_with, probabilities
from train_lane import initialize_policy, make_policy


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--checkpoint", type=Path)
    parser.add_argument("--parent-port", type=int, help="Stop when the job listening on this local port ends")
    args = parser.parse_args()
    if args.parent_port:
        exit_with(args.parent_port)
    torch.set_num_threads(1)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "snapshot-000000000001.json"
        fixture = Path(tmp) / "fixture.json"
        env = LaneEnv(args.godot, args.port, "payload,rivet", 0.5, tmp, 1, 1)
        try:
            assignments = set()
            for seed in range(16):
                obs, info = env.reset(seed=seed)
                seat = info["learner_side"]
                swapped = info["reverse_matchup"]
                assert info["opponent_side"] == 1 - seat
                own_range = obs[env.schema["obs_names"].index("own_range")]
                rival_range = env.other_obs[env.schema["obs_names"].index("own_range")]
                # Payload is ranged and Rivet is melee. Observe the actual assignment.
                assert bool(own_range > rival_range) == (seat == int(swapped))
                for row, payload in ((obs, own_range > rival_range), (env.other_obs, own_range < rival_range)):
                    names = env.schema["obs_names"]
                    assert [row[names.index(key)] for key in
                            ("own_payload", "own_rivet", "rival_payload", "rival_rivet")] == [
                                payload, not payload, not payload, payload]
                    assert row[names.index("own_move_speed")] > 0
                assignments.add((seat, swapped))
                if len(assignments) == 4:
                    break
            assert len(assignments) == 4
            obs, info = env.reset(seed=17)
            assert info["learner_side"] == 1 and env.opponent is None and obs.shape == (len(env.schema["obs_names"]),) and env.action_space.n == len(env.schema["actions"])
            if args.checkpoint:
                model = PPO.load(args.checkpoint, device="cpu")
                assert model.lane_schema == env.schema
            else:
                model = make_policy(env, 17)
                model.lane_schema = env.schema
                model.save(Path(tmp) / "fixture.zip")
                model = PPO.load(Path(tmp) / "fixture.zip", device="cpu")
            policy = export(model, path)
            for source in (path, args.checkpoint or Path(tmp) / "fixture.zip"):
                initialized = make_policy(env, 31)
                initialized.lane_schema = env.schema
                initialize_policy(initialized, source)
                with torch.no_grad():
                    probs = initialized.policy.get_distribution(torch.tensor(obs[None])).distribution.probs[0].numpy()
                np.testing.assert_allclose(probs, probabilities(policy, obs), atol=1e-5)
            for episode in range(2):
                for step in range(155):
                    obs, reward, ended, truncated, info = env.step(step % env.action_space.n)
                    assert np.isfinite(obs).all() and np.isfinite(reward)
                    if ended or truncated:
                        assert info["reason"] == "time" and 149 <= step <= 150
                        break
                else:
                    raise AssertionError("Missing episode boundary")
                if episode == 0:
                    obs, info = env.reset(seed=42)
                    assert info["learner_side"] == 0 and env.opponent is not None
            with torch.no_grad():
                p = model.policy.get_distribution(torch.tensor(obs[None])).distribution.probs[0].numpy()
            np.testing.assert_allclose(p, probabilities(policy, obs), atol=1e-5)
            fixture.write_text(json.dumps({"obs": obs.tolist(), "probs": p.tolist()}), encoding="utf8")
        finally:
            env.close()
        mirror = subprocess.run([args.godot, "--headless", "--path", str(ROOT),
                                 "res://tests/rl_lane_mirror_smoke.tscn"],
                                capture_output=True, timeout=45, text=True, errors="replace")
        print(mirror.stdout, mirror.stderr)
        assert mirror.returncode == 0 and "RL_MIRROR " in mirror.stdout and "SCRIPT ERROR" not in mirror.stderr
        result = subprocess.run([args.godot, "--headless", "--path", str(ROOT),
                                 "res://tests/rl_policy_parity.tscn", "--", str(path), str(fixture)],
                                capture_output=True, timeout=45, text=True, errors="replace")
        print(result.stdout, result.stderr)
        assert result.returncode == 0 and "RL_PARITY " in result.stdout


if __name__ == "__main__":
    main()
