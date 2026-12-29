"""Run with python -m unittest discover -s tools/rl -p test_eval_lane.py."""
import json
import tempfile
import unittest
import zipfile
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

import eval_lane as ev
import run_sweep
import run_training


def fixture():
    return json.dumps(dict(format=2, mean=[0], std=[1], obs_names=["x"], actions=["a", "b"],
                           layers=[dict(w=[[0]*m]*n, b=[0]*m)
                                   for n, m in ((1, 64), (64, 32), (32, 2))]))


class Bridge:
    def __init__(self, godot, port, matchup, minutes):
        self.minutes = minutes

    def begin(self, seed, rule_team):
        self.seed, self.rule = seed, rule_team
        return dict(obs_names=["x"], actions=["a", "b"], obs=[{"obs": [0]}]*2)

    def step(self, orders, order_ij):
        if self.rule != -1 and orders[self.rule] != [0]:
            raise AssertionError("Rule bot received policy order")
        teams = [dict.fromkeys(ev.METRICS, x) for x in (10, 8)]
        for team in teams:
            team["enemy_minions_10m"] = 100
        reason = {1: "tower", 2: "deaths"}.get(self.seed, "time")
        info = dict(seed=self.seed, reason=reason,
                    seconds=42 if reason != "time" else self.minutes * 60, teams=teams)
        return None, None, [True]*2, None, [info]*2

    def close(self):
        pass


class EvaluationTests(unittest.TestCase):

    @patch("lane_env.LaneBridge")
    def test_training_episode_pool(self, mock_bridge):
        from lane_env import LaneEnv

        bridge = mock_bridge.return_value
        bridge.observation_space = {"obs": SimpleNamespace(shape=(1,))}
        bridge.action_spaces = [{"order": object()}]
        bridge.begin.return_value = dict(obs_names=["x"], actions=["a", "b"], obs=[{"obs": [0]}]*2)
        pairs = [f"{blue},{red}" for blue in ev.ROSTER[:6] for red in ev.ROSTER[:6]]
        with tempfile.TemporaryDirectory() as directory:
            (Path(directory) / "snapshot-1.json").write_text(fixture(), encoding="utf8")
            for share in (0., 0.3, 1.):
                env = LaneEnv(None, None, pairs, 10, directory, 0, 1, rule_share=share)
                seen = set()
                rule_games = 0
                for seed in range(360):
                    _, info = env.reset(seed=seed)
                    args, kwargs = bridge.begin.call_args
                    self.assertFalse(kwargs["reverse_matchup"])
                    seen.add(kwargs["matchup"])
                    if args[1] != -1:
                        self.assertEqual(args[1], 1 - info["learner_side"])
                        rule_games += 1
                self.assertEqual(seen, set(pairs))
                if share in (0., 1.):
                    self.assertEqual(rule_games, int(share * 360))
                else:
                    self.assertLess(abs(rule_games / 360 - share), 0.1)
                env.close()

    def test_initialize_smaller_roster(self):
        import gymnasium as gym
        import numpy as np
        import torch
        from export_lane_policy import export
        from train_lane import initialize_policy, make_policy

        def model_for(names, seed):
            env = gym.Env()
            env.observation_space = gym.spaces.Box(-1., 1., (len(names),), np.float32)
            env.action_space = gym.spaces.Discrete(2)
            model = make_policy(env, seed)
            model.lane_schema = dict(obs_names=names, actions=["a", "b"])
            return model

        small = ["x", "x", "own_payload", "rival_payload", "own_move_speed"]
        wide = ["x", "x", "own_payload", "own_comet", "rival_payload", "rival_comet", "own_move_speed"]
        source = model_for(small, 11)
        old_obs = torch.tensor([[0.4, 0.2, 1., 1., 0.7]])
        new_obs = torch.tensor([[0.4, 0.2, 1., 5., 1., 9., 0.7]])
        with tempfile.TemporaryDirectory() as directory:
            checkpoint = Path(directory) / "small.zip"
            actor = checkpoint.with_suffix(".json")
            source.save(checkpoint)
            export(source, actor)
            for path in (actor, checkpoint):
                target = model_for(wide, 12)
                initialize_policy(target, path)
                first = target.policy.mlp_extractor.policy_net[0].weight
                self.assertEqual(first[:, [3, 5]].count_nonzero().item(), 0)
                torch.testing.assert_close(target.policy.get_distribution(new_obs).distribution.probs,
                                           source.policy.get_distribution(old_obs).distribution.probs)
                if path == checkpoint:
                    torch.testing.assert_close(target.policy.predict_values(new_obs),
                                               source.policy.predict_values(old_obs))

    def test_initialize_new_actions(self):
        import gymnasium as gym
        import numpy as np
        import torch
        from export_lane_policy import export
        from train_lane import initialize_policy, make_policy

        def model_for(names, actions):
            env = gym.Env()
            env.observation_space = gym.spaces.Box(-1., 1., (len(names),), np.float32)
            env.action_space = gym.spaces.Discrete(len(actions))
            model = make_policy(env, 5)
            model.lane_schema = dict(obs_names=names, actions=actions)
            return model

        source = model_for(["x", "y"], ["advance", "last_hit"])
        target = model_for(["x", "y", "attack_cd"], ["advance", "last_hit", "hit_low", "step_up", "spell_hit"])
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "old.json"
            export(source, path)
            initialize_policy(target, path)
        old = source.policy.get_distribution(torch.tensor([[0.4, 0.2]])).distribution.logits[0]
        new = target.policy.get_distribution(torch.tensor([[0.4, 0.2, 9.]])).distribution.logits[0]
        self.assertAlmostEqual((new[1] - new[0]).item(), (old[1] - old[0]).item(), places=5)
        self.assertAlmostEqual((new[2] - new[1]).item(), -2., places=5)
        self.assertAlmostEqual((new[3] - new[0]).item(), -2., places=5)
        self.assertAlmostEqual((new[4] - new[1]).item(), 2., places=5)

    def test_initialize_larger_network(self):
        import gymnasium as gym
        import numpy as np
        import torch
        from export_lane_policy import export
        from train_lane import initialize_policy, make_policy

        def model_for(names, actions, net):
            env = gym.Env()
            env.observation_space = gym.spaces.Box(-1., 1., (len(names),), np.float32)
            env.action_space = gym.spaces.Discrete(len(actions))
            model = make_policy(env, 5, net=net)
            model.lane_schema = dict(obs_names=names, actions=actions)
            return model

        names, actions = ["x", "y", "z"], ["hold", "last_hit"]
        source = model_for(names, actions, (64, 32))
        torch.nn.init.normal_(source.policy.action_net.weight)
        target = model_for(["x", "new", "y", "z"], actions, (128, 48))
        obs = torch.rand(200, 3) * 2 - 1
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "small.json"
            export(source, path)
            initialize_policy(target, path)
            export(target, Path(directory) / "large.json")
            large = ev.load_actor((Path(directory) / "large.json").read_bytes())
            initialize_policy(model_for(["x", "new", "y", "z"], actions, (128, 48)), Path(directory) / "large.json")
            with self.assertRaisesRegex(ValueError, "smaller"):
                initialize_policy(model_for(["x", "new", "y", "z"], actions, (64, 32)), Path(directory) / "large.json")
        self.assertEqual([len(layer["b"]) for layer in large["layers"]], [128, 48, 2])
        wide = torch.cat([obs[:, :1], torch.rand(200, 1), obs[:, 1:]], 1)
        probs = target.policy.get_distribution(wide).distribution.probs
        torch.testing.assert_close(probs, source.policy.get_distribution(obs).distribution.probs)
        # The new units of both layers can learn at once.
        torch.log(probs[:, 0]).sum().backward()
        first, second, last = [*target.policy.mlp_extractor.policy_net[::2], target.policy.action_net]
        self.assertGreater(float(second.weight.grad[:32, 64:].abs().sum()), 0)
        self.assertGreater(float(last.weight.grad[:, 32:].abs().sum()), 0)

    def test_falling_learning_rate(self):
        import gymnasium as gym
        import numpy as np
        from stable_baselines3 import PPO
        from train_lane import make_policy

        env = gym.Env()
        env.observation_space = gym.spaces.Box(-1., 1., (2,), np.float32)
        env.action_space = gym.spaces.Discrete(2)
        model = make_policy(env, 5, lr=3e-4, lr_end=1e-5, rollout=1000, batch=500)
        with tempfile.TemporaryDirectory() as directory:
            model.save(Path(directory) / "run.zip")
            model = PPO.load(Path(directory) / "run.zip", device="cpu")
        self.assertAlmostEqual(model.lr_schedule(1.), 3e-4)
        self.assertAlmostEqual(model.lr_schedule(0.), 1e-5)
        self.assertEqual((model.n_steps, model.batch_size), (1000, 500))

    def test_widen_actor_keeps_old_inputs(self):
        actor = {"obs_names": ["a", "b", "a"], "mean": [1, 2, 7], "std": [3, 4, 8],
                 "layers": [{"w": [[1, 2], [3, 4], [5, 6]], "b": [5, 6]}, {"w": [[1], [1]], "b": [0]}]}
        wide = run_training.widen_actor(actor, ["a", "new", "b", "a"])
        self.assertEqual(wide["mean"], [1, 0, 2, 7])
        self.assertEqual(wide["std"], [3, 1, 4, 8])
        self.assertEqual(wide["layers"][0]["w"], [[1, 2], [0, 0], [3, 4], [5, 6]])
        self.assertEqual(run_training.widen_actor(actor, actor["obs_names"]), actor)
        with self.assertRaises(ValueError):
            run_training.widen_actor(actor, ["b", "a", "a"])
        old = json.loads(fixture())
        more = run_training.widen_actor(old, ["x"], ["a", "b", "c"])
        self.assertEqual(more["layers"][-1]["b"], [0, 0, -1e6])
        self.assertEqual(len(more["layers"][-1]["w"][0]), 3)
        ev.load_actor(json.dumps(more))

    def test_revive_silent_units(self):
        import gymnasium as gym
        import numpy as np
        import torch
        from train_lane import active_units, actor_layers, make_policy, networks, revive_units

        env = gym.Env()
        env.observation_space = gym.spaces.Box(-1., 1., (6,), np.float32)
        env.action_space = gym.spaces.Discrete(4)
        model = make_policy(env, 3)
        layers = actor_layers(model)
        obs = torch.rand(500, 6)
        with torch.no_grad():
            layers[1].bias[:] = -100.
        before = model.policy.get_distribution(obs).distribution.probs
        self.assertEqual(int(active_units(layers, obs)[1].sum()), 0)
        self.assertGreaterEqual(revive_units(model, layers, active_units(layers, obs)), 32)
        # Nothing changes at once, but the second layer can learn again.
        torch.testing.assert_close(model.policy.get_distribution(obs).distribution.probs, before)
        self.assertGreater(int(active_units(layers, obs)[1].sum()), 24)
        loss = model.policy.get_distribution(obs).distribution.logits[:, 0].mean()
        loss.backward()
        self.assertGreater(float(layers[2].weight.grad.abs().sum()), 0)
        self.assertEqual(set(networks(model)), {"actor", "critic"})

    def test_pre_warmup_checkpoint(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            runner = run_training.Runner(SimpleNamespace(work=work, steps=700))
            runner.save(run=tmp, envs=2)
            with zipfile.ZipFile(work / "latest.zip", "w") as save:
                save.writestr("data", json.dumps(dict(num_timesteps=700)))
            with patch.object(run_training.subprocess, "Popen") as launch:
                runner.train()
                launch.assert_not_called()
            self.assertTrue(runner.state["trained"])
            (work / "latest.zip").replace(work / "previous.zip")
            (work / "latest.zip").write_bytes(b"truncated")
            self.assertEqual(runner.steps(), 700)

    def test_report_retries_bad_eval_and_skips_unchanged(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            sweep = run_sweep.Sweep(SimpleNamespace(work=work, publish=work, jobs=1, only=None,
                                                    variants=run_sweep.HERE / "sweep.json"))
            sweep.variants = [dict(name="a"), dict(name="b")]
            data = json.dumps(dict(games=[dict(opponent="rule", reason="limit", policy=dict(deaths=0, kills=1, gold=9),
                                               rival=dict(gold=4))],
                                   rule_farming=dict(Overall=dict(policy=2, rival=1))))
            for name in ("a", "b"):
                (work / name).mkdir()
                (work / name / "status.json").write_text('{"stage":"done"}')
                (work / name / "eval-trained.json").write_text(data if name == "a" else "{")
            board = work / "leaderboard.json"
            with patch.object(run_sweep, "summary", wraps=run_sweep.summary) as summarize:
                sweep.report({})
                self.assertEqual(len(json.loads(board.read_text())["rows"]), 1)
                (work / "b/eval-trained.json").write_text(data)
                sweep.report({})
                self.assertEqual(len(json.loads(board.read_text())["rows"]), 2)
                sweep.report({})
                self.assertEqual(summarize.call_count, 2)

    def test_sweep_variants(self):
        variants = run_sweep.load_variants(run_sweep.HERE / "sweep.json")
        with tempfile.TemporaryDirectory() as tmp:
            sweep = run_sweep.Sweep(SimpleNamespace(work=Path(tmp), publish=Path(tmp) / "out", jobs=1, only=None,
                                                    variants=run_sweep.HERE / "sweep.json"))
            sweep.args.__dict__.update(godot="godot", init=Path("a.json"), workers=2, port=12000, steps=1, seed=41,
                                       seeds=3, eval_minutes=10, status_minutes=30, pairs=None)
            ports = set()
            for variant in variants:
                command = sweep.command(variant)
                base = int(command[command.index("--port") + 1])
                self.assertFalse(ports & set(range(base, base + 31)))
                ports |= set(range(base, base + 31))
                weights = json.loads((Path(tmp) / variant["name"] / "reward.json").read_text())
                self.assertEqual(weights["own_tower"], variant.get("reward", {}).get("own_tower", 0.0))
            self.assertNotIn(12000, ports)
            self.assertEqual(sweep.ready({}), variants[0])
            by_hand, by_sweep = (Path(tmp) / v["name"] / "STOP" for v in variants[:2])
            by_hand.touch()
            self.assertEqual(sweep.ready({}), variants[1])
            (Path(tmp) / "jobs.txt").write_text("4")
            self.assertEqual(sweep.jobs(), 4)
            (Path(tmp) / "jobs.txt").write_bytes("3\r\n".encode("utf-16"))
            self.assertEqual(sweep.jobs(), 3)
            by_sweep.write_text(run_sweep.MARK)
            sweep.release()
            self.assertFalse(by_sweep.exists())
            self.assertTrue(by_hand.exists())
            bad = Path(tmp) / "bad.json"
            bad.write_text('[{"name": "x", "reward": {"towr": 1}}]')
            with self.assertRaises(SystemExit):
                run_sweep.load_variants(bad)

    def test_default_pairs_cover_the_roster(self):
        self.assertLessEqual(len(ev.EVAL_PAIRS), 78)
        for side in (0, 1):
            self.assertEqual({pair.split(",")[side] for pair in ev.EVAL_PAIRS}, set(ev.ROSTER))

    def test_farming_rates(self):
        def row(side, seconds, cs, enemy_cs):
            return dict(side=side, seconds=seconds, blue="rivet", red="payload", opponent="rule",
                        policy=dict.fromkeys(ev.METRICS, cs) | {"enemy_minions_10m": 100, "no_effect": {"Q": 2}},
                        rival=dict.fromkeys(ev.METRICS, enemy_cs))

        rows = [row("blue", 600, 90, 60), row("red", 60, 1, 2)]
        rates = ev.summarize(rows)["cs_per_min"]
        self.assertAlmostEqual(rates["policy"], 91 / 11)
        self.assertAlmostEqual(rates["rival"], 62 / 11)
        self.assertEqual(rates["leads"], 1)
        stats = ev.rule_farming(rows + [dict(rows[0], opponent="self")])
        self.assertEqual(stats["Overall"]["no_effect"]["Q"], 4)
        self.assertEqual(stats["Overall"]["full_games"], 1)
        self.assertAlmostEqual(stats["Overall"]["target_share"], 0.85)
        self.assertEqual(stats["rivet"]["policy"], 9)
        self.assertIsNone(stats["payload"]["enemy_minions_10m"])

    def test_wilson(self):
        lo, hi = ev.wilson(5, 10)
        self.assertAlmostEqual(lo, 0.236593, places=6)
        self.assertAlmostEqual(hi, 0.763407, places=6)
        self.assertAlmostEqual(ev.wilson(0, 1)[0], 0)
        self.assertAlmostEqual(ev.wilson(1, 1)[1], 1)

    def test_invalid_export(self):
        actor = json.loads(fixture())
        actor["std"] = [0]
        with self.assertRaises(ValueError):
            ev.load_actor(json.dumps(actor))
        actor = ev.load_actor(fixture())
        actor["actions"].reverse()
        with self.assertRaisesRegex(ValueError, "schema"):
            ev.play(Bridge(None, None, None, 10), actor, 1, 0, "self", 10)

    @patch("eval_lane.LaneBridge", Bridge)
    def test_schedule_reports_and_early_stops(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fixture.json"
            path.write_text(fixture(), encoding="utf8")
            pairs = [f"{blue},{red}" for blue in ev.ROSTER[:6] for red in ev.ROSTER[:6]]
            args = SimpleNamespace(pairs=pairs, policy=path, seed=1, seeds=3, minutes=10, godot=None, port=None)
            report = ev.evaluate(args)
            args.seeds = 1
            args.pairs = ["rivet,rivet", "payload,rivet"]
            early = ev.evaluate(args)
            self.assertEqual(len(early["games"]), 6)
            self.assertEqual({(g["blue"], g["red"]) for g in early["games"]},
                             {("rivet", "rivet"), ("payload", "rivet")})
        self.assertIn("No finishers", ev.markdown(early))
        self.assertIn("At 10 minutes", ev.markdown(report))
        expected = 3 * 2 * (36 + 6)
        self.assertTrue(all(g["blue"] == g["red"] for g in report["games"] if g["opponent"] == "self"))
        self.assertEqual(len(report["games"]), expected)
        self.assertEqual(len({(g["blue"], g["red"], g["side"], g["opponent"], g["seed"])
                              for g in report["games"]}), expected)
        for group in report["groups"]:
            self.assertEqual(group["horizon"]["cs"]["games"], 1)
            self.assertEqual(group["terminal"]["cs"]["games"], 3)
            self.assertEqual(sum(group["action_counts"].values()), 3)
            blue = group["side"] == "blue"
            self.assertEqual(group["horizon"]["gold"]["diff"], 2 if blue else -2)
            self.assertEqual(group["terminal"]["deaths"]["leads"], 0 if blue else 3)
        self.assertEqual(report["actions"], ["a", "b"])
        markdown = ev.markdown(report)
        self.assertIn("## Policy action counts", markdown)
        for row in json.loads(json.dumps(report))["games"]:
            self.assertEqual(sum(row["action_counts"].values()), 1)
            reason = {1: "tower", 2: "deaths", 3: "time"}[row["seed"]]
            self.assertEqual(row["reason"], reason)
            self.assertIn(f"| {row['blue']} / {row['red']} | {row['side']} | {row['opponent']} | "
                          f"{row['seed']} | {row['seconds']:.2f} | {reason} |", markdown)
        row = report["games"][0]
        tie = ev.summarize([dict(row, policy=row["rival"])])["xp"]
        self.assertEqual((tie["ties"], tie["leads"]), (1, 0))
