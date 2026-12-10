import unittest
from types import SimpleNamespace
from unittest.mock import patch

import learned_ab as ab


def match(seed, side, winner):
    return dict(seed=seed, side=side, game=dict(winner=winner, kills=[3, 8],
                deaths_by={k: [1, 4] for k in ("voyager", "tower", "minion", "monster", "other")},
                deaths_outnumbered_by_team=[0, 2]))


class LearnedABTests(unittest.TestCase):
    def test_sides_capped_games_and_failed_pairs(self):
        rows = [match(1, 0, 0), match(1, 1, -1), match(2, 0, 1),
                dict(seed=2, side=1, game={"error": "timeout"})]
        result = ab.summarize(rows)
        self.assertEqual((result["games_completed"], result["games_paired"], result["decided_games"]), (3, 2, 1))
        self.assertEqual(result["learned"]["win_rate"], 1)
        self.assertEqual(result["baseline"]["win_rate"], 0)
        self.assertEqual(result["learned"]["kills"], 5.5)
        self.assertEqual(result["learned"]["deaths_outnumbered"], 1)
        self.assertEqual(result["learned"]["win_rate_ci95"], ab.wilson(1, 1))
        doc = ab.markdown(dict(policy_sha256="fixture", trials=[dict(weight=.5, **result)]))
        self.assertIn("n=1", doc)
        self.assertIn("5.50 (n=2)", doc)

    def test_no_decided_games(self):
        result = ab.summarize([match(1, 0, -1), match(1, 1, -1)])
        self.assertIsNone(result["learned"]["win_rate_ci95"])
        self.assertIsNone(result["baseline"]["win_rate"])
        self.assertIsNone(ab.summarize([])["baseline"]["kills"])

    def test_only_selected_team_gets_policy(self):
        for side in (0, 1):
            args = SimpleNamespace()
            with patch.object(ab, "run_one", return_value=dict(roster_seed=7, swapped=bool(side))) as run:
                ab.play(args, (0.5, 7, side))
            run.assert_called_once_with(args, 7, bool(side), [
                "--team-metrics", "--sim-seed=7", f"--tune-team={side}:learned_weight=0.5"])


if __name__ == "__main__":
    unittest.main()
