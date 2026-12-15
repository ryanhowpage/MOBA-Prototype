"""Exercise the nightly tuner with a deterministic simulation runner."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import bot_tune as tuner


def game(args, seed, side, flags):
    winner = int(side) if len(flags) > 1 else 0
    return {"winner": winner, "kills": [0, 0], "structures_lost": [0, 0],
            "deaths_outnumbered_by_team": [0, 0],
            "deaths_by": {k: [0, 0] for k in ("tower", "minion", "monster", "voyager", "other")}}


class TunerTests(unittest.TestCase):
    def run_night(self, out, rounds, *flags, simulate=game):
        argv = ["bot_tune", "--out", str(out), "--rounds", str(rounds), "--jobs", "1", *map(str, flags)]
        with patch.object(sys, "argv", argv), patch.object(tuner, "run_one", side_effect=simulate) as runner, \
                patch.object(tuner, "SimProgress"):
            tuner.main()
        return runner

    def test_resume_matches_continuous_run(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            full, first, second = (root / name for name in ("full", "first", "second"))
            self.run_night(full, 2)
            initial = self.run_night(first, 1)
            self.assertEqual(initial.call_args.args[0].minutes, 28)
            self.assertEqual(initial.call_count, 12 * (1 + 4 + 2))
            self.assertEqual(json.loads((first / "nightly.json").read_text())["promoted_at_round"], 1)
            continued = self.run_night(second, 1, "--resume", first)
            self.assertEqual(continued.call_count, 12 * (4 + 2))
            self.assertCountEqual((full / "games.jsonl").read_text().splitlines(),
                                  (second / "games.jsonl").read_text().splitlines())
            for name in ("checkpoint.json", "best.tres-patch.txt"):
                self.assertEqual((full / name).read_bytes(), (second / name).read_bytes())

    def test_resume_after_partial_round(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            original = tuner.Games.play

            def interrupt(games, values, seeds):
                result = original(games, values, seeds)
                if games.played == 12:
                    raise TimeoutError
                return result

            flags = ("--train-seeds", "3", "--candidates", "2", "--validate-every", "2")
            with patch.object(tuner.Games, "play", interrupt):
                self.run_night(root / "first", 1, *flags)
            runner = self.run_night(root / "second", 1, "--resume", root / "first", *flags)
            self.assertEqual(runner.call_count, 6)
            self.run_night(root / "full", 1, *flags)
            self.assertEqual((root / "second/checkpoint.json").read_bytes(),
                             (root / "full/checkpoint.json").read_bytes())

    def test_budget_expires_on_last_validation_game(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            full, first, resumed = (root / name for name in ("full", "first", "resumed"))
            total = self.run_night(full, 1).call_count
            remaining = total

            def expire(args, seed, side, flags):
                nonlocal remaining
                remaining -= 1
                if not remaining:
                    clock.monotonic.return_value += args.timeout
                    return {"error": "timeout"}
                return game(args, seed, side, flags)

            with patch.object(tuner, "time") as clock:
                clock.monotonic.return_value = 0
                self.run_night(first, 1, "--hours", "0.1", simulate=expire)
            self.assertEqual(json.loads((first / "checkpoint.json").read_text())["completed"], 0)
            self.assertEqual((first / "best.tres-patch.txt").read_text(), "")
            runner = self.run_night(resumed, 1, "--resume", first)
            self.assertEqual(runner.call_count, 1)
            for name in ("checkpoint.json", "best.tres-patch.txt"):
                self.assertEqual((resumed / name).read_bytes(), (full / name).read_bytes())

    def test_refuses_changed_inputs(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.run_night(root / "first", 1)
            checkpoint = root / "first/checkpoint.json"
            original = json.loads(checkpoint.read_text())
            for name in ("bot_tuning.tres", "bot_tune_space.json"):
                with self.subTest(name=name):
                    state = dict(original, settings={**original["settings"], name: "different"})
                    checkpoint.write_text(json.dumps(state))
                    with patch("sys.stderr") as stderr, self.assertRaises(SystemExit):
                        self.run_night(root / "second", 1, "--resume", root / "first")
                    self.assertIn(name + " changed", str(stderr.write.call_args_list))
                    self.assertFalse((root / "second/games.jsonl").exists())

    def test_cap_uses_kills_and_structure_losses_only(self):
        capped = {"winner": -1, "kills": [4, 2], "structures_lost": [3, 1]}
        weights = {"kills": 1, "structures": 0.5}
        self.assertEqual(tuner.score(capped, 0, weights), 1)
        self.assertEqual(tuner.score(capped, 1, weights), -1)


if __name__ == "__main__":
    unittest.main()
