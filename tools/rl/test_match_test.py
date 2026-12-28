"""Run with python -m unittest discover -s tools/rl -p test_match_test.py."""
import unittest

import match_test as mt


def game(seed, team, winner=-1, trained_cs=70, faced_cs=40, normal_cs=50):
    lanes = [dict(team=t, lane=lane, voyager=f"v{t}{lane}", policy=t == team, piloted=1500 if t == team else 0,
                  at_10=dict(cs=normal_cs if team < 0 else trained_cs if t == team else faced_cs, gold=1000, xp=1, kills=0, deaths=0))
             for t in (0, 1) for lane in ("Middle", "Bottom")]
    return dict(roster_seed=seed, policy_team=team, winner=winner, solo_lanes=lanes)


class MatchTest(unittest.TestCase):
    def test_compares_with_a_match_without_the_policy(self):
        rows = [game(1, 0, 0), game(1, 1, 1), game(1, -1), game(2, 0, 1), game(2, 1, -1), game(2, -1), game(3, 0, 0),
                game(3, -1), dict(roster_seed=3, policy_team=1, error="timeout")]
        s = mt.summarize(rows)
        self.assertEqual((s["seeds"], s["decided"], s["wins"], s["failed"]), (2, 2, 2, 1))
        self.assertEqual(s["win_rate"], 1)
        # 70 against 50 with normal bots on both sides, not against the 40 of the bot that faced it.
        self.assertEqual((s["metrics"]["cs"]["diff"], s["metrics"]["cs"]["rival_diff"]), (20, -10))
        self.assertEqual(s["piloted_share"], 0.5)
        self.assertIn("won 2 of 2 games", mt.report(s))

    def test_wins_only(self):
        s = mt.summarize([game(1, 0, 0), game(1, 1, 1), game(2, 0, 0), game(2, 1, 0)])
        self.assertEqual((s["drafts"], s["seeds"], s["wins"], s["decided"], s["metrics"]), (2, 0, 3, 4, {}))
        self.assertIn("won 3 of 4 games: 75.0%", mt.report(s))

    def test_a_side_that_always_wins_is_no_effect(self):
        s = mt.summarize([game(n, t, 0) for n in range(4) for t in mt.TEAMS])
        self.assertEqual((s["win_rate"], s["win_ci"]), (0.5, 0))

    def test_refuses_games_that_do_not_match(self):
        other = game(1, 1, 0)
        other["solo_lanes"][0]["voyager"] = "someone"
        with self.assertRaises(ValueError):
            mt.summarize([game(1, 0, 0), other, game(1, -1)])
        with self.assertRaises(ValueError):
            mt.summarize([game(1, 0, 0), other])


if __name__ == "__main__":
    unittest.main()
