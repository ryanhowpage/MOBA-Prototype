"""A stopped batch resumes without losing or repeating matches."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import bot_sim_batch as batch


def match(args, seed, swap):
    return dict(roster_seed=seed, swapped=swap, winner=int(swap), game_minutes=20.5,
                rosters=[["kite", "ion"], ["hush", "comet"]], kills=[3, 5],
                deaths_by={"voyager": [5, 3]}, stray_credited=[0, 1],
                inventories=[[{"items": ["nova_lattice"]}], [{"items": []}]])


class ResumeTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def run_batch(self, out, *flags, runner=match):
        argv = ["bot_sim_batch", "--seeds", "3", "--jobs", "1", "--out", str(out), *flags]
        with patch.object(sys, "argv", argv), patch.object(batch, "run_one", side_effect=runner) as run, \
                patch.object(batch, "SimProgress") as progress, patch("builtins.print"):
            batch.main()
        self.total = progress.call_args.kwargs["total"]
        return [call.args[1:] for call in run.call_args_list]

    def stop_after(self, out, count):
        def runner(args, seed, swap):
            if (seed, swap) >= (1 + count // 2, bool(count % 2)):
                raise KeyboardInterrupt
            return match(args, seed, swap)

        with self.assertRaises(KeyboardInterrupt):
            self.run_batch(out, runner=runner)
        return next(self.root.glob("*.partial.jsonl"))

    def test_resume_plays_each_match_once(self):
        self.run_batch(self.root / "full.json")
        out = self.root / "sims.json"
        log = self.stop_after(out, 3)
        self.assertFalse(out.exists())
        with log.open("ab") as f:
            f.write(b'{"roster_seed": 2, "swa')
        self.assertEqual(self.run_batch(out), [(2, True), (3, False), (3, True)])
        self.assertEqual(self.total, 3)
        self.assertEqual(out.read_bytes(), (self.root / "full.json").read_bytes())
        self.assertCountEqual(self.root.iterdir(), [out, self.root / "full.json"])
        # A finished batch starts over when it is run again.
        self.assertEqual(len(self.run_batch(out)), 6)

    def test_failed_matches_are_retried(self):
        out = self.root / "sims.json"

        def flaky(args, seed, swap):
            if seed == 3:
                raise KeyboardInterrupt
            return dict(roster_seed=seed, swapped=swap, error="timeout") if swap else match(args, seed, swap)

        with self.assertRaises(KeyboardInterrupt):
            self.run_batch(out, runner=flaky)
        self.assertEqual(self.run_batch(out), [(1, True), (2, True), (3, False), (3, True)])

    def test_delta_resumes_by_base(self):
        """On The Delta a seed is three matches, one from each base."""
        out = self.root / "sims.json"

        def three(args, seed, swap, flags, turn, stop=None):
            if (seed, turn) == stop:
                raise KeyboardInterrupt
            return dict(roster_seed=seed, swapped=swap, rotate=turn, winner=2, game_minutes=20.5,
                        rosters=[["kite"], ["hush"], ["ion"]])

        with self.assertRaises(KeyboardInterrupt):
            self.run_batch(out, "--delta", runner=lambda *job: three(*job, stop=(2, 1)))
        self.assertEqual(self.run_batch(out, "--delta", runner=three),
                         [(2, False, (), 1), (2, False, (), 2), (3, False, (), 0), (3, False, (), 1), (3, False, (), 2)])
        self.assertEqual(json.loads(out.read_text())["side_wins"], [0, 0, 9])

    def test_other_settings_start_over(self):
        out = self.root / "sims.json"
        log = self.stop_after(out, 3)
        self.assertEqual(len(self.run_batch(out, "--minutes", "28")), 6)
        self.assertEqual(len(batch.read_log(log)), 3)


if __name__ == "__main__":
    unittest.main()
