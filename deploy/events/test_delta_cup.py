"""Run with python -m unittest discover -s deploy/events -p test_delta_cup.py."""
import itertools
import json
import unittest

if __package__:
    from .delta_cup import DeltaCup, EventError, FORMAT, ROUNDS
else:
    from delta_cup import DeltaCup, EventError, FORMAT, ROUNDS


def teams():
    return [{"id": f"T{i}", "name": f"Team {i}", "tricode": f"N{i}", "stage1_draw": i}
            for i in range(1, 13)]


class FormatTests(unittest.TestCase):
    def setUp(self):
        self.cup = DeltaCup(teams())

    def match(self, mid):
        return next(m for m in self.cup.matches() if m["id"] == mid)

    def step(self, mid, kind, choice=None):
        item = next(s for s in self.cup.pending_steps() if s["match"] == mid and s["kind"] == kind)
        values = item["options"]
        if choice is None:
            choice = values[:] if kind in ("forfeit_order", "tiebreak") else values[0]
        self.cup.apply_step(kind, mid, item["team"], choice)
        return item

    def ties(self):
        while any(s["kind"] == "tiebreak" for s in self.cup.pending_steps()):
            self.step(None, "tiebreak")

    def game(self, mid, winner=None, **stats):
        m = self.match(mid)
        if m["status"] == "ready":
            self.cup.mark_started(mid)
        ids = m["teams"]
        result = dict(key=f"{mid}-{len(m['games'])}", duration=100, winner=winner or ids[0])
        if m["map"] == "delta":
            result["placement"] = ids[:]
        result.update(stats)
        self.assertTrue(self.cup.record_game(mid, result))
        self.assertFalse(self.cup.record_game(mid, result))
        return result

    def roundtrip(self):
        state = json.loads(json.dumps(self.cup.to_state(), allow_nan=False))
        restored = DeltaCup.from_state(state)
        for method in ("phase", "to_state", "pending_steps", "matches", "standings", "ready_matches"):
            self.assertEqual(getattr(restored, method)(), getattr(self.cup, method)())
        self.cup = restored

    def early_rounds(self):
        for r in range(3):
            self.assertEqual(self.cup.phase(), f"stage1_round{r+1}")
            self.assertEqual([m["id"] for m in self.cup.ready_matches()], ROUNDS[r])
            for mid in ROUNDS[r]:
                self.game(mid)
            if r < 2:
                self.assertFalse(self.cup.pending_steps())
                self.roundtrip()

    def final_table(self, boost=False):
        self.early_rounds()
        self.ties()
        order = [row["team"] for row in self.cup.standings()]
        for i, mid in enumerate(ROUNDS[3]):
            a, b, c = order[3*i:3*i+3]
            self.assertEqual(self.step(mid, "base_pick", "green")["team"], a)
            self.assertEqual(self.step(mid, "base_pick", "red")["team"], b)
            self.assertEqual(self.match(mid)["teams"], [c, b, a])
            bonuses = {c: 10} if boost and i == 3 else {}
            if not boost and i < 3:
                bonuses = {team: 5 for team in [a, b, c]}
            self.game(mid, cores_credited=bonuses)
        self.ties()
        return [r["team"] for r in self.cup.standings()]

    def selection(self, mid, mode="side", side="blue", pick="first"):
        chooser = self.step(mid, "first_selection", mode)["team"]
        steps = [("side", side), ("pick_order", pick)]
        if mode == "pick":
            steps.reverse()
        self.assertEqual(self.step(mid, *steps[0])["team"], chooser)
        self.assertNotEqual(self.step(mid, *steps[1])["team"], chooser)
        return chooser

    def test_rotation_and_validation(self):
        pairs = []
        bases = {i: [] for i in range(1, 13)}
        for r in FORMAT["rotation"]:
            self.assertEqual(sorted(sum(r, [])), list(bases))
            for lobby in r:
                pairs.extend(tuple(sorted(pair)) for pair in itertools.combinations(lobby, 2))
                for base, team in enumerate(lobby):
                    bases[team].append(base)
        self.assertEqual(len(set(pairs)), 36)
        self.assertTrue(all(sorted(v) == [0, 1, 2] for v in bases.values()))
        for key, value in [("stage1_draw", True), ("stage1_draw", 2), ("stage1_draw", 13),
                           ("id", "T2"), ("name", "Team 2")]:
            roster = teams()
            roster[0][key] = value
            with self.assertRaises(EventError):
                DeltaCup(roster)
        with self.assertRaises(EventError):
            DeltaCup(teams()[:-1])

    def test_points_elimination_and_bonus(self):
        self.game("S1R1A", cores_credited={"T1": 2}, reactor_captures={"T1": 5, "T2": 1},
                  eliminated_at={"T2": 91, "T3": 0})
        rows = {r["team"]: r for r in self.cup.standings()}
        self.assertEqual([rows[t]["points"] for t in ["T1","T2","T3"]], [5,2,0])
        self.assertEqual([rows[t]["survived"] for t in ["T1","T2","T3"]], [100,91,0])
        self.cup = DeltaCup(teams())
        self.early_rounds()
        self.ties()
        mid = "S1R4A"
        self.step(mid, "base_pick")
        self.step(mid, "base_pick")
        a,b,c = self.match(mid)["teams"]
        self.game(mid, reactor_captures={a: 3, b: 1}, cores_credited={a: 2, c: 1})
        rows = {r["team"]: r for r in self.cup.standings()}
        self.assertEqual([rows[t]["rounds"][3] for t in [a,b,c]], [7,3,1])

    def test_tiebreak_criteria(self):
        # Equal points: a first outranks more cores. Equal points and firsts:
        # cores come before survival. Unrelated teams use survival, then tie.
        self.game("S1R1A", duration=80, cores_credited={"T2": 1})
        self.game("S1R1B", duration=100, reactor_captures={"T5": 1})
        self.game("S1R1C", duration=80)
        def places():
            return {r["team"]: r["place"] for r in self.cup.standings()}
        p = places()
        self.assertLess(p["T1"], p["T2"])
        self.assertLess(p["T2"], p["T5"])
        self.assertLess(p["T4"], p["T1"])
        self.assertEqual(p["T1"], p["T7"])
        self.game("S1R1D")
        # T1 beat T2 head to head. Give both one first, one second, and
        # equal cores over two games, but T2 survives longer.
        self.game("S1R2A", cores_credited={"T1": 1}, duration=50)
        self.game("S1R2B", winner="T2", placement=["T2","T12","T6"], duration=110)
        self.assertLess(places()["T1"], places()["T2"])

    def test_shared_games_reapplied_to_smaller_tie(self):
        placements = [
            (3, 2, 1), (6, 5, 4), (8, 9, 7), (12, 10, 11),
            (1, 10, 9), (12, 2, 6), (8, 5, 3), (4, 11, 7),
            (1, 8, 4), (7, 2, 10), (11, 3, 6), (12, 5, 9),
        ]
        for mid, order in zip(itertools.chain.from_iterable(ROUNDS[:3]), placements):
            ids = [f"T{i}" for i in order]
            self.game(mid, winner=ids[0], placement=ids)
        # T4 and T6 each beat one tied rival, T7 beat none. Re-rank T4 and
        # T6 on their own shared game: T6 beat T4 in round one.
        rows = [r for r in self.cup.standings() if r["team"] in ("T4", "T6", "T7")]
        self.assertEqual([r["team"] for r in rows], ["T6", "T4", "T7"])
        self.assertFalse(any(r["tied"] for r in rows))

    def test_referee_ties_and_round_gating(self):
        # Equal finishes and survival for the three round-one winners
        # who never met: allow referee ordering only once round 3 ends.
        for r in range(3):
            for mid in ROUNDS[r]:
                with self.assertRaises(EventError):
                    self.cup.mark_started("S1R4A")
                ids = self.match(mid)["teams"]
                self.game(mid, duration=100, eliminated_at={t: 100 for t in ids})
        unresolved = [s for s in self.cup.pending_steps() if s["kind"] == "tiebreak"]
        self.assertTrue(unresolved)
        s = unresolved[0]
        with self.assertRaises(EventError):
            self.cup.apply_step("tiebreak", None, None, s["options"][:1])
        chosen = list(reversed(s["options"]))
        self.cup.apply_step("tiebreak", None, None, chosen)
        self.ties()
        rows = self.cup.standings()
        self.assertEqual([r["team"] for r in rows if r["team"] in chosen], chosen)
        self.assertFalse(any(r["tied"] for r in rows))
        self.roundtrip()

    def test_forfeit_void_and_refusals(self):
        mid = "S1R1A"
        with self.assertRaises(EventError):
            self.cup.record_game(mid, dict(key="k", winner="T1", duration=2))
        with self.assertRaises(EventError):
            self.cup.set_series_winner("S1R2A", "T9", "referee")
        self.cup.mark_started(mid)
        for update in [{"winner": "T12"}, {"placement": ["T2","T1","T3"]},
                       {"cores_credited": {"T4": 1}}, {"duration": -1}, {"decided_by": "remake"}]:
            game = dict(key="bad", winner="T1", placement=["T1","T2","T3"], duration=1)
            game.update(update)
            with self.assertRaises(EventError):
                self.cup.record_game(mid, game)
        self.cup.set_series_winner(mid, "T2", "forfeit: team absent")
        self.step(mid, "forfeit_order", ["T3","T1"])
        self.assertEqual(self.match(mid)["placement"], ["T3","T1","T2"])
        self.assertEqual(self.match(mid)["decided_by"], "forfeit")
        self.assertEqual(next(r for r in self.cup.standings() if r["team"]=="T2")["points"], 0)
        for mid in ROUNDS[0][1:]:
            self.game(mid)
        self.cup.void_game("S1R1B", "S1R1B-0")
        self.assertEqual(self.match("S1R1B")["status"], "live")
        self.assertEqual(self.match("S1R2B")["status"], "waiting")
        self.game("S1R1B")
        self.cup.mark_started("S1R2D")
        before = self.cup.to_state()
        with self.assertRaises(EventError):
            self.cup.void_game("S1R1B", "S1R1B-0")
        self.assertEqual(before, self.cup.to_state())
        self.roundtrip()

    def test_playin_substitution_and_selection(self):
        order = self.final_table(boost=True)
        self.assertIn(self.match("S1R4D")["winner"], order[:8])
        self.assertEqual(self.match("PI")["teams"], order[7:9])
        self.assertFalse(any(s["kind"]=="seed5_pick" for s in self.cup.pending_steps()))
        self.assertEqual(self.selection("PI", "pick", "red", "first"), order[7])
        self.assertEqual(self.match("PI")["teams"], order[7:9])
        self.assertEqual(self.match("PI")["first_team"], 0)
        self.game("PI", order[7])
        self.assertEqual(self.selection("PI", "side", "blue", "second"), order[8])
        m = self.match("PI")
        self.assertEqual((m["teams"],m["wins"],m["first_team"]), (order[7:9][::-1],[0,1],0))
        self.assertEqual(m["status"], "live")
        self.game("PI", order[7])
        self.assertEqual(self.match("PI")["winner"], order[7])
        self.step("LR1a", "seed5_pick")
        self.cup.void_game("PI","PI-1")
        self.assertEqual(self.match("LR1a")["teams"], [])
        self.assertEqual(self.match("PI")["wins"], [0,1])
        self.roundtrip()

    def test_full_event(self):
        self.roundtrip()
        order = self.final_table()
        self.assertEqual(self.cup.phase(), "playin")
        challenger = self.match("S1R4D")["winner"]
        self.assertNotIn(challenger, order[:8])
        self.assertEqual(self.match("PI")["teams"], [order[7],challenger])
        self.roundtrip()
        self.step("US1","seed1_pick", order[2])
        self.assertEqual(self.match("US1")["teams"], [order[0],order[2]])
        self.cup.set_series_winner("PI", challenger, "forfeit: opposing team withdrew")
        self.assertEqual(self.cup.phase(), "stage2")
        self.step("LR1a","seed5_pick", challenger)
        self.assertEqual(self.match("LR1b")["teams"], order[5:7])
        winners = {"LR1a": challenger, "LR1b": order[5], "US1": order[0], "US2": order[1]}
        for mid, winner in winners.items():
            self.cup.set_series_winner(mid, winner, "referee ruling")
        self.assertEqual(self.match("LR2a")["teams"], [order[5],order[3]])
        self.assertEqual(self.match("LR2b")["teams"], [challenger,order[2]])
        self.roundtrip()
        for mid in ["UF","LR2a","LR2b","LS","LF"]:
            self.cup.set_series_winner(mid, self.match(mid)["teams"][0], "referee ruling")
        upper, lower = self.match("GF")["teams"]
        self.assertEqual(self.selection("GF","side","red"), upper)
        self.assertEqual(self.match("GF")["start_wins"], [0,1])
        for i in range(2):
            self.game("GF",lower)
            self.assertEqual(self.selection("GF"), upper)
        self.game("GF",lower)
        self.assertEqual(self.cup.phase(),"done")
        places = {r["team"]:r["final_place"] for r in self.cup.standings() if "final_place" in r}
        self.assertEqual(sorted(places.values()), list(range(1,9)))
        self.assertEqual((places[lower],places[upper]), (1,2))
        self.assertEqual(places[order[2]], 5)
        self.assertEqual(places[order[3]], 6)
        self.assertEqual(places[order[4]], 7)
        self.assertEqual(places[order[6]], 8)
        self.assertEqual(self.match("GF")["final_place"], {lower:1,upper:2})
        self.roundtrip()


    def test_all_matches_played_and_winner_undo(self):
        self.final_table()
        self.step("US1", "seed1_pick")
        self.selection("PI")
        winner = self.match("PI")["teams"][0]
        for i in range(2):
            self.game("PI", winner)
            if i == 0:
                self.selection("PI")
        self.step("LR1a", "seed5_pick")
        for mid in ["US1", "US2", "LR1a", "LR1b", "UF", "LR2a", "LR2b", "LS", "LF", "GF"]:
            winner = self.match(mid)["teams"][0]
            for i in range(2):
                self.selection(mid, mode="pick", side="blue", pick="second")
                self.game(mid, winner)
            self.assertEqual(self.match(mid)["winner"], winner)
        self.assertEqual(self.cup.phase(), "done")
        self.cup.void_game("GF", "GF-1")
        self.assertEqual(self.cup.phase(), "stage2")
        self.assertEqual(self.match("GF")["status"], "live")
        self.game("GF", winner)
        self.assertEqual(self.cup.phase(), "done")
        self.roundtrip()


if __name__ == "__main__":
    unittest.main()
