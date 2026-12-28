"""Deterministic runner coverage for paired learning and interrupted batches."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import bot_builds as builds


class BuildTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.out = Path(temp.name)
        self.catalog = json.loads((builds.DATA / builds.CATALOG).read_text(encoding="utf8"))
        self.seen = []

    def run_game(self, args, seed, swap, flags):
        side = int(swap)
        self.assertIn(f"--tune-team={side}:learned_builds=true", flags)
        self.assertIn(f"--tune-team={1-side}:learned_builds=false", flags)
        self.assertIn(f"--sim-seed={seed}", flags)
        path = Path(next(f.split("=", 1)[1] for f in flags if f.startswith("--build-weights=")))
        weights = json.loads(path.read_text())
        self.seen.append((seed, side, weights["games"]))
        teams = [[], []]
        for v, options in list(self.catalog.items())[:5]:
            teams[side].append(dict(voyager=v, build_id=options[side]["id"], gold=100, damage_to_voyagers=200))
        return dict(winner=1, inventories=teams)

    def train(self, count, *extra, runner=None):
        argv = ["bot_builds", "learn", "--hours", "1", "--batch", "1", "--jobs", "1",
                "--out", str(self.out), "--batches", str(count), *extra]
        with patch.object(sys, "argv", argv), patch.object(builds, "run_one", side_effect=runner or self.run_game):
            builds.main()

    def test_candidates(self):
        # Not assertEqual: its diff of the whole catalog hides what to do.
        self.assertTrue(builds.candidates() == self.catalog,
                        "the items or shop builds changed: run python tools/bot_builds.py candidates --out data")
        items = {}
        for path in (builds.DATA / "items").glob("*.tres"):
            item = builds.fields(path)
            if "id" in item:
                items[item["id"]] = item
        for voyager, options in self.catalog.items():
            self.assertTrue(options[0]["recommended"])
            self.assertEqual(len({c["id"] for c in options}), len(options))
            originals = [c["items"] for c in options if c["recommended"]]
            swaps = options[len(originals):]
            if voyager in builds.PASSIVE_PATHS:
                self.assertEqual(swaps.pop()["items"], builds.PASSIVE_PATHS[voyager].split())
            self.assertLessEqual(len(swaps), 4)
            for c in swaps:
                def valid_swap(old):
                    changes = [(a, b) for a, b in zip(old, c["items"]) if a != b]
                    if len(old) != len(c["items"]) or len(changes) != 1:
                        return False
                    a, b = changes[0]
                    return (items[a]["tier"] == items[b]["tier"] == "completed"
                            and items[b].get("purchasable") != "false"
                            and any(float(items[b].get(k, 0)) > 0 for k in builds.scaling(voyager)))
                self.assertTrue(any(valid_swap(old) for old in originals), voyager)

    def test_scores_and_resume(self):
        self.train(1)
        self.train(2, "--resume")
        self.assertEqual(self.seen, [(1, 0, 0), (1, 1, 0), (2, 0, 2), (2, 1, 2)])
        weights = json.loads((self.out / builds.WEIGHTS).read_text())
        self.assertEqual(weights["games"], 4)
        v = next(iter(self.catalog))
        first, second = self.catalog[v][:2]
        scores = weights["scores"][v]
        self.assertLess(scores[first["id"]], 0)
        self.assertGreater(scores[second["id"]], 0)
        self.assertGreater(scores[second["id"]] + scores[first["id"]], 0)
        report = (self.out / "builds_report.md").read_text(encoding="utf8")
        self.assertIn(f'{second["id"]} | 2 | 100.0% (34.2%–100.0%)', report)
        self.assertIn(f'{first["id"]} | 2 | 0.0%', report)
        self.assertIn("→", report)
        with self.assertRaises(ValueError):
            self.train(2, "--resume", "--first", "42")

    def test_partial_pair(self):
        def interrupted(args, seed, swap, flags):
            return {"error": "timeout"} if swap else self.run_game(args, seed, swap, flags)

        with self.assertRaises(RuntimeError):
            self.train(1, runner=interrupted)
        self.assertEqual(json.loads((self.out / builds.WEIGHTS).read_text())["games"], 0)
        with (self.out / "games.jsonl").open("ab") as log:
            log.write(b'{"seed":')
        self.train(1, "--resume")
        self.assertEqual(self.seen, [(1, 0, 0), (1, 1, 0)])
        self.assertEqual(json.loads((self.out / builds.WEIGHTS).read_text())["games"], 2)


if __name__ == "__main__":
    unittest.main()
