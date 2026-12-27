"""Manager Night's rules. Run with python3 -m unittest discover -s deploy/events."""
import copy
import itertools
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from manager_night import (BUDGET, FINAL, LEAGUE, ManagerNight, NightError, check_sheet, default_sheet,  # noqa: E402
                           sheet_cost)

IDS = ["t1", "t2", "t3", "t4"]


def new_night():
    return ManagerNight([{"id": t, "name": "Team " + t} for t in IDS])


def play(night, mid, winner, kills=(10, 5), duration=1800, picks=None):
    """`kills` is the winner's first. Each side plays Voyagers named after the match unless told otherwise."""
    night.mark_started(mid)
    m = night.match(mid)
    order = 1 if m["teams"][0] == winner else -1
    night.record_result(mid, dict(winner=winner, kills=list(kills)[::order], duration=duration, decided_by=None,
                                  voyagers=picks or [[f"{t}_{mid.lower()}"] for t in m["teams"]]))


def league(night, winners, **options):
    for mid, winner in zip(LEAGUE, winners):
        play(night, mid, winner, **options.get(mid, {}))


class LeagueTest(unittest.TestCase):
    def test_schedule_is_a_fair_round_robin(self):
        night = new_night()
        games = [m for m in night.matches() if m["stage"] == "league"]
        self.assertEqual({frozenset(m["teams"]) for m in games}, {frozenset(p) for p in itertools.combinations(IDS, 2)})
        self.assertEqual(games[0]["teams"], ["t1", "t2"])
        for rnd in (1, 2, 3):
            self.assertEqual(sorted(t for m in games if m["round"] == rnd for t in m["teams"]), IDS)
        for team in IDS:
            sides = [m["teams"].index(team) for m in games if team in m["teams"]]
            self.assertIn(sum(sides), (1, 2), "nobody is on one side all night")
        for m in games:
            self.assertEqual(m["first_team"], 1, "blue has the side, red has the first pick")

    def test_phases_rounds_and_final(self):
        night = new_night()
        self.assertEqual((night.phase(), night.round()), ("setup", 1))
        self.assertEqual([m["id"] for m in night.matches() if m["status"] == "ready"], ["R1A", "R1B"])
        self.assertEqual([m["teams"] for m in night.matches() if m["stage"] == "final"], [[None, None]] * 2)
        with self.assertRaises(NightError):
            night.mark_started("R2A")
        night.mark_started("R1A")
        self.assertEqual(night.phase(), "league")
        night.void("R1A", "test")
        league(night, ["t1", "t3", "t1", "t2", "t1", "t2"])
        self.assertEqual((night.phase(), night.round()), ("final", 1))
        self.assertEqual([r["team"] for r in night.standings()], ["t1", "t2", "t3", "t4"])
        self.assertEqual(night.match("F1")["teams"], ["t1", "t2"])
        self.assertEqual(night.match("F2")["teams"], ["t2", "t1"])
        self.assertEqual([night.match(f)["status"] for f in ("F1", "F2")], ["ready", "waiting"])
        self.assertIsNone(night.next_match("t3"))

    def test_third_game_only_at_one_each(self):
        night = new_night()
        league(night, ["t1", "t3", "t1", "t2", "t1", "t2"])
        shown = lambda: [m["id"] for m in night.matches() if m["stage"] == "final"]
        self.assertEqual(shown(), FINAL[:2])
        play(night, "F1", "t1")
        self.assertEqual((shown(), night.round()), (FINAL[:2], 2))
        with self.assertRaises(NightError):
            night.mark_started("F3")
        swept = ManagerNight.from_state(night.to_state())
        play(swept, "F2", "t1")
        self.assertEqual((swept.phase(), swept.champion()), ("done", "t1"))
        self.assertNotIn("F3", [m["id"] for m in swept.matches()])
        play(night, "F2", "t2")
        self.assertEqual((shown(), night.round(), night.phase(), night.champion()), (FINAL, 3, "final", None))
        self.assertEqual(night.match("F3")["teams"], ["t1", "t2"])
        play(night, "F3", "t2")
        self.assertEqual((night.phase(), night.champion()), ("done", "t2"))
        with self.assertRaises(NightError):
            night.void("F2", "too late")
        night.void("F3", "server died")
        self.assertEqual((night.phase(), night.champion(), night.match("F3")["status"]), ("final", None, "ready"))

    def test_used_voyagers(self):
        night = new_night()
        play(night, "R1A", "t1", picks=[["a", "b"], ["c"]])
        self.assertEqual((night.used("t1"), night.used("t2"), night.used("t3")), (["a", "b"], ["c"], []))
        night.mark_started("R1B")
        self.assertEqual(night.used("t3"), [], "a live match hides its picks")
        night.void("R1A", "broken")
        self.assertEqual(night.used("t1"), [], "a voided game's picks don't count")
        play(night, "R1A", "t2", picks=[["d"], ["e"]])
        self.assertEqual(night.used("t1"), ["d"])
        night.award("R1B", "t3", "no-show")
        league_left = dict(R2A="t1", R2B="t2", R3A="t1", R3B="t2")
        for mid, winner in league_left.items():
            play(night, mid, winner)
        self.assertEqual(night.used("t1", "league"), ["d", "t1_r2a", "t1_r3a"])
        self.assertEqual(night.used("t1"), [], "the final starts with an empty list")
        play(night, "F1", "t2", picks=[["x"], ["y"]])
        self.assertEqual(night.used(night.match("F1")["teams"][0]), ["x"])

    def test_void_an_earlier_round(self):
        night = new_night()
        play(night, "R1A", "t1")
        play(night, "R1B", "t3")
        play(night, "R2A", "t3")
        night.mark_started("R2B")
        night.void("R1A", "wrong build")
        self.assertEqual(night.match("R1A")["status"], "waiting", "t2 is still playing R2B")
        night.record_result("R2B", dict(winner="t2", kills=[3, 2], duration=9, decided_by="surrender", voyagers=[[], []]))
        self.assertEqual([m["id"] for m in night.matches() if m["status"] == "ready"], ["R1A"])
        self.assertEqual(night.next_match("t1")["id"], "R1A")
        self.assertEqual(night.round(), 1)

    def test_no_league_void_once_the_final_started(self):
        night = new_night()
        league(night, ["t1", "t3", "t1", "t2", "t1", "t2"])
        night.void("R3B", "before the final")
        self.assertEqual((night.phase(), night.match("F1")["teams"]), ("league", [None, None]))
        play(night, "R3B", "t2")
        night.mark_started("F1")
        with self.assertRaisesRegex(NightError, "final has already started"):
            night.void("R3B", "after")
        self.assertEqual(night.match("F1")["status"], "live")

    def test_refusals(self):
        night = new_night()
        good = dict(winner="t1", kills=[1, 0], duration=5.0, decided_by=None, voyagers=[[], []])
        with self.assertRaises(NightError):
            night.record_result("R1A", good)  # Not started.
        night.mark_started("R1A")
        for bad in (dict(winner="t3"), dict(kills=[1]), dict(kills=[1, -1]), dict(kills=[True, 0]), dict(duration=None),
                    dict(duration=float("nan")), dict(decided_by="remake"), dict(voyagers=[[]]), dict(voyagers=[[1], []])):
            with self.subTest(bad), self.assertRaises(NightError):
                night.record_result("R1A", dict(good, **bad))
        night.record_result("R1A", good)
        with self.assertRaises(NightError):
            night.record_result("R1A", good)
        for args in (("R1B", "t1", "x"), ("R1B", "t3", " "), ("R1A", "t1", "x"), ("R2A", "t1", "x"), ("nope", "t1", "x")):
            with self.subTest(args), self.assertRaises(NightError):
                night.award(*args)
        for args in (("R1B", "x"), ("R1A", ""), ("F3", "x")):
            with self.subTest(args), self.assertRaises(NightError):
                night.void(*args)
        for teams in ([], [{"id": t, "name": "Same"} for t in IDS], [{"id": "t1", "name": t} for t in IDS], None):
            with self.subTest(teams), self.assertRaises(NightError):
                ManagerNight(teams)

    def test_state_survives_every_step(self):
        night = new_night()
        steps = [lambda n: n.mark_started("R1A"), lambda n: n.void("R1A", "x"), lambda n: play(n, "R1A", "t2"),
                 lambda n: n.award("R1B", "t4", "no-show")] + \
                [lambda n, m=mid: play(n, m, n.match(m)["teams"][0]) for mid in LEAGUE[2:] + FINAL[:2]]
        for step in steps:
            step(night)
            saved = json.loads(json.dumps(night.to_state()))
            again = ManagerNight.from_state(saved)
            for view in ("matches", "standings", "phase", "round", "champion", "to_state"):
                self.assertEqual(getattr(again, view)(), getattr(night, view)())
            night = again
        for broken in (None, {}, {"teams": [], "actions": []}, dict(saved, actions=[["start"]]),
                       dict(saved, actions=[["nope", 1]]), dict(saved, actions=saved["actions"] + [["start", "R1A"]])):
            with self.subTest(broken), self.assertRaises(NightError):
                ManagerNight.from_state(broken)


class StandingsTest(unittest.TestCase):
    def order(self, night):
        rows = night.standings()
        self.assertEqual([r["place"] for r in rows], [1, 2, 3, 4])
        return [r["team"] for r in rows]

    def test_two_tied_teams_compare_their_match(self):
        two = new_night()
        league(two, ["t2", "t4", "t1", "t2", "t1", "t3"], R2A=dict(kills=(40, 1)), R3A=dict(kills=(40, 1)))
        # t1 and t2 win twice, t3 and t4 once. t1 has far more kills, but t2 beat t1.
        self.assertEqual(self.order(two), ["t2", "t1", "t4", "t3"])

    def test_three_equal_teams(self):
        circle = ["t1", "t3", "t3", "t2", "t1", "t2"]  # t1 beats t2, t2 beats t3, t3 beats t1. All beat t4.
        by_kills = new_night()
        league(by_kills, circle, R1B=dict(kills=(30, 1)), R2B=dict(kills=(20, 1)))
        self.assertEqual(self.order(by_kills), ["t3", "t2", "t1", "t4"])
        # Kill difference splits off t3. The other two are level and compare their own match.
        pair = new_night()
        league(pair, circle, R1B=dict(kills=(30, 1)), R2B=dict(duration=60))
        self.assertEqual(self.order(pair), ["t3", "t1", "t2", "t4"])
        # All level on kills: less time spent in their wins.
        by_time = new_night()
        league(by_time, circle, R3B=dict(duration=1000), R3A=dict(duration=1700))
        self.assertEqual(self.order(by_time), ["t2", "t1", "t3", "t4"])
        # Level on everything: the draw order.
        level = new_night()
        league(level, circle)
        self.assertEqual(self.order(level), ["t1", "t2", "t3", "t4"])
        self.assertEqual(level.match("F1")["teams"], ["t1", "t2"])

    def test_awards_and_unplayed_matches(self):
        night = new_night()
        self.assertEqual(self.order(night), IDS)
        night.award("R1A", "t2", "t1 never came")
        rows = {r["team"]: r for r in night.standings()}
        self.assertEqual(rows["t2"], dict(team="t2", place=1, played=1, wins=1, losses=0, kill_diff=0))
        m = night.match("R1A")
        self.assertEqual((m["status"], m["decided_by"], m["kills"], m["duration"], m["voyagers"]),
                         ("done", "award", None, None, [[], []]))


class SheetTest(unittest.TestCase):
    def refuse(self, change, message, known=None):
        sheet = default_sheet()
        change(sheet)
        with self.assertRaises(NightError) as caught:
            check_sheet(sheet, known)
        self.assertEqual(str(caught.exception), message)

    def test_default_and_copy(self):
        for slot in range(4):
            sheet = default_sheet(slot)
            self.assertEqual(sheet_cost(sheet), BUDGET)
            clean = check_sheet(sheet)
            self.assertEqual(clean, sheet)
            clean["players"][0]["skills"]["farming"] = 1
            self.assertEqual(sheet["players"][0]["skills"]["farming"], 3)
        names = [p["name"] for slot in range(4) for p in default_sheet(slot)["players"]]
        self.assertEqual(len(set(names)), 20)

    def test_full_sheet(self):
        sheet = default_sheet()
        sheet["players"][0].update(name=" Dr. O'Neil & Co ", pool=["dozer", "rivet", "bastion"], style=5)
        sheet["players"][1]["pool"] = ["dozer"]  # Two players may share one.
        sheet["bans"] = ["quasar", "glass", "dozer", "hush", "ion"]  # Its own pool Voyager is allowed.
        clean = check_sheet(sheet)
        self.assertEqual(clean["players"][0]["name"], "Dr. O'Neil & Co")
        self.assertEqual(clean["bans"], sheet["bans"])

    def test_messages(self):
        def player(seat=1, **fields):
            return lambda s: s["players"][seat].update(fields)

        def skill(value, key="farming"):
            return lambda s: s["players"][1]["skills"].update({key: value})
        for value in (0, 6, 3.0, "3", True, None):
            self.refuse(skill(value), "Moth: Farming must be 1 to 5.")
        self.refuse(skill(9, "fight_sense"), "Moth: Fight Sense must be 1 to 5.")
        self.refuse(skill(3, "luck"), "Moth's skills: unknown setting luck.")
        self.refuse(lambda s: s["players"][1]["skills"].pop("reactions"), "Moth's skills: reactions is missing.")

        def costly(s):
            s["players"][0]["skills"]["farming"] = 5
            s["players"][1]["skills"]["farming"] = 2
        self.refuse(costly, "Your skills cost 43 points. The limit is 40.")
        self.refuse(player(style=6), "Moth: Style must be 1 to 5.")
        self.refuse(player(lane="mid"), "Moth: the lane must be jungle.")
        self.refuse(player(name=""), "Player 2 needs a name.")
        self.refuse(player(name="A" * 17), "Player 2's name is too long. The limit is 16 characters.")
        for name in ("Mo<b>", "Mo\nth", "Mo,th", "Möth", 'Mo"th'):
            self.refuse(player(name=name), "Player 2's name can only use letters, numbers, spaces and . _ ' & -")
        self.refuse(player(name="Halyard"), "Two players are named Halyard. Each name must be different.")
        self.refuse(player(pool=["a", "b", "c", "d"]), "Moth's pool can have at most 3 Voyagers.")
        self.refuse(player(pool=["glass", "glass"]), "Moth's pool lists glass twice.")
        self.refuse(player(pool=["glass", "glass"]), "Moth's pool lists Glass twice.", {"glass": "Glass"})
        self.refuse(player(pool=["glas"]), "Moth's pool has an unknown Voyager: glas.", {"glass": "Glass"})
        for bad in ("../x", "Glass", "", 5, None, "a" * 41, "glass\n"):
            with self.assertRaisesRegex(NightError, "Moth's pool has an unknown Voyager"):
                sheet = default_sheet()
                sheet["players"][1]["pool"] = [bad]
                check_sheet(sheet)
        self.refuse(player(pool="glass"), "Moth's pool must be a list of Voyagers.")
        self.refuse(player(nick="x"), "Player 2: unknown setting nick.")
        self.refuse(lambda s: s["plan"].update(towers=0), "Team plan: Towers must be 1 to 5.")
        self.refuse(lambda s: s.update(bans=list("abcdef")), "The ban list can have at most 5 Voyagers.")
        self.refuse(lambda s: s["players"].pop(), "A team needs exactly 5 players.")
        self.refuse(lambda s: s.update(version=2), "This team sheet is from another version. Reload the page.")
        self.refuse(lambda s: s.update(extra=1), "The team sheet: unknown setting extra.")

    def test_never_crashes_on_junk(self):
        """Any value in any place is accepted or refused, never a crash."""
        def places(node, path=()):
            yield path
            for key in (node if isinstance(node, dict) else range(len(node)) if isinstance(node, list) else ()):
                yield from places(node[key], path + (key,))
        for path in places(default_sheet()):
            for junk in (None, True, -1, 1e999, "x", [], {}, [[]], [{}], {"a": 1}, "\ud800"):
                sheet = copy.deepcopy(default_sheet())
                if path:
                    node = sheet
                    for key in path[:-1]:
                        node = node[key]
                    node[path[-1]] = junk
                else:
                    sheet = junk
                try:
                    check_sheet(sheet)
                except NightError:
                    pass


if __name__ == "__main__":
    unittest.main()
