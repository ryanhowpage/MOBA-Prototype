"""Unit tests for the 5v5 test-match sign-ups (no Discord connection). Run from tools/relay_bot:
    python -m unittest discover -s tests
"""
import pathlib
import random
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

from relay_bot import matches as mx  # noqa: E402


def fill(st, n, start=1, now=0.0):
    for i in range(start, start + n):
        mx.join(st, i, f"P{i}", now)


class LobbyTests(unittest.TestCase):
    def test_join_waitlist_and_ready_check(self):
        st = mx.new_state()
        fill(st, 9)
        self.assertIsNone(st["lobby"]["deadline"])
        self.assertEqual(mx.join(st, 10, "P10", 100.0), "joined")
        self.assertEqual(st["lobby"]["deadline"], 100.0 + mx.READY_SECONDS)
        self.assertEqual(mx.join(st, 11, "P11", 100.0), "waitlist")
        self.assertEqual(mx.join(st, 11, "P11"), "already")

    def test_waitlist_promotion_gets_full_check(self):
        from unittest.mock import patch
        st = mx.new_state()
        fill(st, 12)
        mx.ready(st, 1)
        with patch.object(mx.time, "time", return_value=mx.READY_SECONDS - 3):
            mx.leave(st, 12)
            self.assertEqual(st["lobby"]["deadline"], mx.READY_SECONDS)
            mx.leave(st, 2)
        self.assertEqual(st["lobby"]["ready"], [1])
        self.assertEqual(st["lobby"]["deadline"], 2 * mx.READY_SECONDS - 3)

    def test_leave_promotes_waitlist(self):
        st = mx.new_state()
        fill(st, 12)
        self.assertTrue(mx.leave(st, 3))
        ids = [p[0] for p in st["lobby"]["players"]]
        self.assertEqual(len(ids), 10)
        self.assertIn(11, ids)
        self.assertEqual([p[0] for p in st["lobby"]["wait"]], [12])
        self.assertFalse(mx.leave(st, 99))

    def test_leaving_below_ten_cancels_ready_check(self):
        st = mx.new_state()
        fill(st, 10)
        mx.ready(st, 1)
        mx.leave(st, 2)
        self.assertIsNone(st["lobby"]["deadline"])
        self.assertEqual(st["lobby"]["ready"], [])

    def test_retry_after_card_failure(self):
        st = mx.new_state()
        fill(st, 10)
        for uid in range(1, 11):
            mx.ready(st, uid)
        self.assertEqual(mx.ready(st, 1), "all_ready")
        self.assertEqual(len(st["lobby"]["ready"]), 10)

    def test_ready_states(self):
        st = mx.new_state()
        fill(st, 3)
        self.assertEqual(mx.ready(st, 1), "not_checking")
        fill(st, 7, start=4)
        self.assertEqual(mx.ready(st, 42), "not_in_lobby")
        for i in range(1, 10):
            self.assertEqual(mx.ready(st, i), "ready")
        self.assertEqual(mx.ready(st, 1), "already")
        self.assertEqual(mx.ready(st, 10), "all_ready")

    def test_expiry_drops_unready_and_refills(self):
        st = mx.new_state()
        fill(st, 12, now=0.0)
        for i in range(1, 9):
            mx.ready(st, i)
        self.assertEqual(mx.expire_ready_check(st, now=10.0), [])
        dropped = mx.expire_ready_check(st, now=mx.READY_SECONDS + 1)
        self.assertEqual([p[0] for p in dropped], [9, 10])
        ids = [p[0] for p in st["lobby"]["players"]]
        self.assertEqual(ids, [1, 2, 3, 4, 5, 6, 7, 8, 11, 12])
        self.assertIsNotNone(st["lobby"]["deadline"])  # new check for the newcomers
        self.assertEqual(sorted(st["lobby"]["ready"]), list(range(1, 9)))


class MatchTests(unittest.TestCase):
    def test_start_splits_teams_and_opens_next_lobby(self):
        st = mx.new_state()
        fill(st, 12)
        m = mx.start_match(st, [1, 2, 3], random.Random(1), now=0.0)
        self.assertEqual((len(m["team1"]), len(m["team2"])), (5, 5))
        self.assertEqual({p[0] for p in m["team1"] + m["team2"]}, set(range(1, 11)))
        self.assertEqual(m["slot"], 1)
        self.assertEqual(st["lobby"]["n"], 2)
        self.assertEqual([p[0] for p in st["lobby"]["players"]], [11, 12])
        self.assertEqual(mx.join(st, 3, "P3"), "in_match")

    def test_parallel_matches_take_free_voice_pairs(self):
        st = mx.new_state()
        slots = [1, 2]
        fill(st, 10)
        a = mx.start_match(st, slots)
        fill(st, 10, start=11)
        b = mx.start_match(st, slots)
        fill(st, 10, start=21)
        c = mx.start_match(st, slots)
        self.assertEqual((a["slot"], b["slot"], c["slot"]), (1, 2, None))
        mx.end_match(st, a["n"])
        fill(st, 10, start=31)
        self.assertEqual(mx.start_match(st, slots)["slot"], 1)

    def test_early_start_uneven(self):
        st = mx.new_state()
        fill(st, 7)
        m = mx.start_match(st, [1])
        self.assertEqual(sorted([len(m["team1"]), len(m["team2"])]), [3, 4])
        st2 = mx.new_state()
        fill(st2, 1)
        with self.assertRaises(ValueError):
            mx.start_match(st2, [1])

    def test_stale_matches(self):
        st = mx.new_state()
        fill(st, 10)
        mx.start_match(st, [1], now=0.0)
        self.assertEqual(mx.stale_matches(st, now=60.0), [])
        self.assertEqual(len(mx.stale_matches(st, now=mx.MATCH_MAX_SECONDS + 1)), 1)

    def test_voice_slots_need_both_teams(self):
        names = ["Lobby", "Match 1 · Team 1", "Match 1 · Team 2", "Match 2 · Team 1", "match 3 · team 2",
                 "Match 3 · Team 1", "General"]
        self.assertEqual(mx.voice_slots(names), [1, 3])


class TextTests(unittest.TestCase):
    def test_board_and_card_say_dev_not_beta_and_never_ping(self):
        st = mx.new_state()
        mx.join(st, 1, "@everyone")
        fill(st, 9, start=2)
        line = mx.build_line("dev", "0.9.1")
        board = mx.board_text(st, line)
        self.assertIn("DEV", board)
        self.assertNotIn("BETA", board)
        self.assertIn("Ready check", board)
        self.assertNotIn("<@", board)
        m = mx.start_match(st, [])
        card = mx.match_text(m, mx.build_line("live", None))
        self.assertIn("LIVE", card)
        self.assertIn("Lobby", card)  # no free voice pair
        self.assertLessEqual(len(card), 1990)
        self.assertIn("Match 1 is over", mx.finished_text(m))


class ViewTests(unittest.IsolatedAsyncioTestCase):
    async def test_views_have_persistent_ids(self):
        from relay_bot.match_board import LobbyView, MatchView
        lv, mv = LobbyView(None), MatchView(None)
        self.assertTrue(lv.is_persistent() and mv.is_persistent())
        self.assertEqual({c.custom_id for c in lv.children},
                         {"relay:match:join", "relay:match:leave", "relay:match:ready", "relay:match:role"})


if __name__ == "__main__":
    unittest.main()
