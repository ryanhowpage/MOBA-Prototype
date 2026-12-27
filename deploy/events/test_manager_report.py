"""The after-match report. Run with python3 -m unittest discover -s deploy/events."""
import copy
import json
import os
import random
import re
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import dev_managers  # noqa: E402
import manager_report as report  # noqa: E402
from manager_night import default_sheet  # noqa: E402

NAMES = ["Nova Nine", "Iron Comets"]
# A result file from a real game server, to check the report against one by hand.
SAMPLE = Path(os.environ.get("MANAGERS_SAMPLE_RESULT") or "missing")


def player(seat, **fields):
    row = dict(seat=seat, name="", voyager="glass", lane="top", cs=100, kills=2, deaths=2, assists=2, gold=9000,
               damage=10000, wards=5, deaths_alone=0, fights=4, fights_behind=0, fights_behind_lost=0, from_pool=False)
    return dict(row, **fields)


def result(**log):
    block = dict(version=1, gold=[[0, 0, 0], [600, 9000, 9000], [1200, 20000, 20000]], kills=[], fights=[], objectives=[],
                 structures=[], players=[[player(s) for s in range(5)] for _ in (0, 1)])
    block.update(log)
    return dict(event_match="night1:R1A", map="prime", team_size=5, duration_seconds=2160.0, winner=1, winner_name=NAMES[1],
                teams=[dict(team=i, name=n, players=[]) for i, n in enumerate(NAMES)], managers=block)


def sheets():
    return {name: default_sheet(slot) for slot, name in enumerate(NAMES)}


class ReportTest(unittest.TestCase):
    def text(self, key, side=0, **fields):
        """The line about one setting of Moth's, with these numbers in the log."""
        data = result()
        data["managers"]["players"][side][1].update(fields)
        ours = sheets()
        moth = ours[NAMES[side]]["players"][1]
        if key == "style":
            moth["style"] = 5
        else:
            moth["skills"][key] = 5
        return report.build(data, ours, side, {})["settings"][0]["text"]

    def test_farming(self):
        self.assertEqual(self.text("farming", cs=131), "Moth killed 131 minions and monsters, the most in the match.")
        self.assertEqual(self.text("farming", cs=1), "Moth killed 1 minion or monster, the fewest in the match.")
        self.assertEqual(self.text("farming", cs=0), "Moth killed no minions or monsters.")
        self.assertIn("killed 1,100 minions and monsters", self.text("farming", cs=1100))
        self.assertEqual(self.text("farming", cs=100),
                         "Moth killed 100 minions and monsters. The average in the match was 100.")

    def test_reactions(self):
        self.assertEqual(self.text("reactions", damage=0, kills=0, deaths=1),
                         "Moth dealt no damage to Voyagers and finished with no kills and 1 death.")
        self.assertEqual(self.text("reactions", damage=10000, kills=1, deaths=0),
                         "Moth dealt 10,000 damage to Voyagers, 20% of the team's total, and finished with 1 kill and no deaths.")

    def test_fight_sense(self):
        behind = "with the odds clearly against the team"
        for (fights, against, lost), text in {
                (0, 0, 0): "Moth joined no team fights.",
                (1, 0, 0): "Moth joined 1 team fight, and the odds were not clearly against the team.",
                (1, 1, 1): "Moth joined 1 team fight. The odds were clearly against the team, and the team lost it.",
                (1, 1, 0): "Moth joined 1 team fight. The odds were clearly against the team, and the team did not lose it.",
                (4, 0, 0): f"Moth joined 4 team fights, none of them {behind}.",
                (4, 1, 1): f"Moth joined 4 team fights, 1 of them {behind}. The team lost that one.",
                (4, 1, 0): f"Moth joined 4 team fights, 1 of them {behind}. The team did not lose that one.",
                (4, 2, 2): f"Moth joined 4 team fights, 2 of them {behind}. The team lost both of those.",
                (4, 3, 3): f"Moth joined 4 team fights, 3 of them {behind}. The team lost all 3 of those.",
                (4, 4, 0): f"Moth joined 4 team fights, all of them {behind}. The team lost none of those 4.",
                (9, 3, 2): f"Moth joined 9 team fights, 3 of them {behind}. The team lost 2 of those 3."}.items():
            with self.subTest(text):
                self.assertEqual(self.text("fight_sense", fights=fights, fights_behind=against, fights_behind_lost=lost), text)

    def test_map_sense(self):
        for (wards, deaths, alone), text in {
                (0, 0, 0): "Moth placed no wards and never died.",
                (1, 1, 1): "Moth placed 1 ward. The only death came with no ally nearby.",
                (6, 1, 0): "Moth placed 6 wards. The only death came with an ally nearby.",
                (6, 2, 0): "Moth placed 6 wards. An ally was nearby for both deaths.",
                (6, 3, 0): "Moth placed 6 wards. An ally was nearby for all 3 deaths.",
                (6, 2, 2): "Moth placed 6 wards, and both deaths came with no ally nearby.",
                (6, 5, 5): "Moth placed 6 wards, and all 5 deaths came with no ally nearby.",
                (6, 5, 1): "Moth placed 6 wards, and 1 of the 5 deaths came with no ally nearby."}.items():
            with self.subTest(text):
                self.assertEqual(self.text("map_sense", wards=wards, deaths=deaths, deaths_alone=alone), text)

    def test_style(self):
        self.assertEqual(self.text("style", deaths=7, kills=1, assists=0),
                         "Moth died 7 times, the most in the match, and finished with 1 kill and no assists.")
        self.assertEqual(self.text("style", deaths=0), "Moth never died and finished with 2 kills and 2 assists.")
        self.assertEqual(self.text("style", deaths=1), "Moth died once, the fewest in the match, and finished with 2 kills and 2 assists.")
        self.assertEqual(self.text("style"), "Moth died twice and finished with 2 kills and 2 assists.")

    def test_two_settings_of_one_player_combine(self):
        ours = sheets()
        ours[NAMES[0]]["players"][1].update(style=5, skills=dict(farming=3, reactions=3, fight_sense=1, map_sense=3))
        data = result()
        data["managers"]["players"][0][1].update(deaths=7, fights=6, fights_behind=4, fights_behind_lost=3)
        line = report.build(data, ours, 0, {})["settings"][0]
        self.assertEqual(line["label"], "Moth, Fight Sense 1 and Bold")
        self.assertEqual(line["text"], "Moth joined 6 team fights, 4 of them with the odds clearly against the team. The team lost "
                         "3 of those 4. Moth died 7 times, the most in the match, and finished with 2 kills and 2 assists.")

    def test_one_setting_does_not_fill_the_report(self):
        ours = sheets()
        for p in ours[NAMES[0]]["players"]:
            p.update(style=1, skills=dict(farming=5, reactions=3, fight_sense=1, map_sense=3))
        labels = [r["label"] for r in report.build(result(), ours, 0, {})["settings"]]
        self.assertEqual(sum("Fight Sense" in label for label in labels), 2)
        self.assertEqual(sum("Farming" in label for label in labels), 2)

    def test_pool_line(self):
        ours = sheets()
        ours[NAMES[0]]["players"][1]["pool"] = ["hush"]
        data = result()
        lines = {r["label"]: r["text"] for r in report.build(data, ours, 0, {"glass": "Glass"})["settings"]}
        self.assertEqual(lines["Moth, Voyager Pool"], "Moth played Glass, which is not in the pool.")
        data["managers"]["players"][0][1].update(voyager="hush", from_pool=True)
        self.assertNotIn("Moth, Voyager Pool", [r["label"] for r in report.build(data, ours, 0, {})["settings"]])

    def plan(self, key, **log):
        ours = sheets()
        ours[NAMES[0]]["plan"][key] = 5
        first = report.build(result(**log), ours, 0, {})["settings"][0]
        self.assertTrue(first["label"].startswith("Team Plan, "))
        return first["text"]

    def test_plan(self):
        fight = lambda t, ours: dict(start=t, end=t + 9, teams=[list(range(ours)), [0, 1]], deaths=[0, 0], odds=[1, 1], objective="")
        self.assertEqual(self.plan("group_up"), "There were no team fights in this match.")
        self.assertEqual(self.plan("group_up", fights=[fight(300, 3)]), "The only team fight had fewer than 4 of our players in it.")
        self.assertEqual(self.plan("group_up", fights=[fight(300, 3), fight(400, 2)]),
                         "None of the match's 2 team fights had 4 or more of our players in it.")
        self.assertEqual(self.plan("group_up", fights=[fight(300, 3), fight(645, 4), fight(700, 5)]),
                         "The first team fight with 4 or more of our players in it was at 10:45. "
                         "The match had 3 team fights, 2 of them with that many.")
        thing = lambda winner, ours, kind="drones": dict(t=900, kind=kind, winner=winner, present=[ours, True])
        self.assertEqual(self.plan("objectives"), "No big objective was fought over or taken in this match.")
        self.assertEqual(self.plan("objectives", objectives=[thing(0, True, "koi")]),
                         "No big objective was fought over or taken in this match.")
        self.assertEqual(self.plan("objectives", objectives=[thing(1, False)]),
                         "The other team took the only big objective of the match, the Salvage drones, and none of our players was nearby.")
        self.assertEqual(self.plan("objectives", objectives=[thing(0, True), thing(None, False), thing(1, False, "gate")]),
                         "Our team took 1 of the match's 3 big objectives (the Salvage drones and the Relay gate) and had a "
                         "player nearby for 1.")
        self.assertEqual(self.plan("objectives", objectives=[thing(1, False), thing(1, False)]),
                         "Our team took none of the match's 2 big objectives (the Salvage drones) and had a player nearby for none.")
        tower = lambda t, owner: dict(t=t, owner=owner, kind="tower", lane="mid")
        self.assertEqual(self.plan("towers"), "Our team destroyed no towers and lost none.")
        self.assertEqual(self.plan("towers", structures=[tower(485, 1), dict(tower(9, 1), kind="gate"), tower(500, 0)]),
                         "Our team destroyed 1 tower at 8:05, and lost 1.")
        self.assertEqual(self.plan("towers", structures=[tower(700, 1), tower(485, 1)]),
                         "Our team destroyed 2 towers, the first at 8:05, and lost none.")

    def test_turning_point(self):
        gold = [[t * 30, 1000 * t, 1000 * t - (0 if t < 36 else -3000)] for t in range(60)]  # Red pulls ahead from 18:00.
        fight = dict(start=1090.4, end=1101, teams=[[1, 2, 3, 4], [0, 1, 2, 3]], deaths=[4, 1], odds=[.7, 1.4], objective="")
        kill = dict(t=1085.0, killer=[1, 2], victim=[0, 1], alone=True)
        log = dict(gold=gold, fights=[fight], kills=[kill])
        data = result(**log)
        data["managers"]["players"][0][1]["name"] = "Moth"
        gold[37][2] = gold[36][2] = 1000 * 36  # The swing is right after the fight.
        turn = lambda side=0: report.build(data, sheets(), side, {})["turning_point"]
        self.assertEqual(turn(), {"t": 1090, "text": "18:10, Moth caught alone, team fight lost 1 for 4"})
        self.assertEqual(turn(1), {"t": 1090, "text": "18:10, Moth caught alone, team fight won 4 for 1"})
        fight["objective"] = "gate"
        kill["alone"] = False
        self.assertEqual(turn()["text"], "18:10, team fight lost 1 for 4 near the Relay gate")
        # The lead came back later, so it was no turning point.
        gold[50][1] += 9000
        self.assertIsNone(turn())
        gold[50][1] -= 9000
        # The losers of the fight can't be the ones it turned for.
        fight["deaths"] = [1, 4]
        self.assertIsNone(turn())
        # A kill streak outside any fight.
        data["managers"].update(fights=[], kills=[dict(t=1085.0 + 20 * i, killer=[1, 0], victim=[0, i], alone=False) for i in range(3)])
        self.assertEqual(turn(), {"t": 1085, "text": "18:05, 3 kills in a row for Iron Comets"})
        data["managers"]["kills"][1]["victim"] = [1, 0]
        self.assertIsNone(turn())

    def test_opponent_summary(self):
        sheet = default_sheet()
        self.assertEqual(report.opponent_summary(sheet),
                         "Neither bold nor cautious in any lane, with an average team plan. Skills even across the team.")
        for p in sheet["players"]:
            p["style"] = 1
            p["skills"].update(map_sense=4, reactions=2)
        sheet["plan"] = dict(group_up=5, objectives=1, towers=3)
        self.assertEqual(report.opponent_summary(sheet), "Cautious in every lane, grouping up early and giving up objectives. "
                         "Strongest in Map Sense, weakest in Reactions.")
        for p, style in zip(sheet["players"], (5, 4, 1, 5, 1)):
            p["style"] = style
        self.assertTrue(report.opponent_summary(sheet).startswith("Bold in top and the jungle, cautious in mid, grouping"))

    def test_shape_sides_and_titles(self):
        blue, red = (report.build(result(gold=[[0, 0, 0], [30, 610, 595]]), sheets(), side, {}) for side in (0, 1))
        self.assertEqual((blue["title"], red["title"]), ("Nova Nine Lost To Iron Comets", "Iron Comets Beat Nova Nine"))
        self.assertEqual((blue["won"], red["won"]), (False, True))
        self.assertEqual((blue["gold"], red["gold"]), ([[0, 0], [30, 15]], [[0, 0], [30, -15]]))
        self.assertEqual((blue["match"], blue["summary"]), ("R1A", "10 kills to 10, 36 minutes, Relay Prime 5v5"))
        self.assertEqual(set(blue), {"match", "title", "won", "summary", "gold", "turning_point", "settings", "opponent",
                                     "players", "replay"})
        self.assertEqual(blue["opponent"]["sheet"], sheets()["Iron Comets"])
        self.assertEqual(blue["players"], red["players"][::-1])
        short = dict(result(), duration_seconds=62, decided_by="surrender")
        short["managers"]["players"][0][0]["kills"] = 1
        for p in short["managers"]["players"][0][1:]:
            p["kills"] = 0
        self.assertEqual(report.build(short, sheets(), 0, {})["summary"],
                         "1 kill to 10, 1 minute, Relay Prime 5v5, ended by surrender")

    def test_without_a_log(self):
        old = result()
        del old["managers"]
        old["teams"][0]["players"] = [dict(name="Moth", champion="res://data/glass.tres", kills=3, deaths=1, assists=4, cs=80,
                                           monsters=7, gold_earned=9000, wards_placed=2, damage_to_champions=[100.0, 50.0])]
        award = dict(old, teams=[dict(team=i, name=n, players=[]) for i, n in enumerate(NAMES)], duration_seconds=None,
                     decided_by="award", winner=0)
        for data in (old, dict(old, managers=None), dict(old, managers={"version": 1, "players": [[], []]}), award):
            for side in (0, 1):
                built = report.build(data, sheets(), side, {})
                self.assertEqual((built["gold"], built["settings"], built["turning_point"]), ([], [], None))
                self.assertEqual(built["opponent"]["sheet"], sheets()[NAMES[1 - side]])
        self.assertEqual(built["title"], "Nova Nine Awarded The Win Over Iron Comets")
        self.assertEqual(built["summary"], "Decided by the tournament desk")
        row = report.build(old, sheets(), 0, {})["players"][0][0]
        self.assertEqual((row["name"], row["voyager_name"], row["cs"], row["damage"]), ("Moth", "Glass", 87, 150))

    def check_writing(self, built):
        lines = built["settings"]
        self.assertTrue(5 <= len(lines) <= 8, len(lines))
        self.assertEqual(len({r["label"] for r in lines}), len(lines))
        texts = [r["text"] for r in lines] + [built["opponent"]["summary"]]
        for text in texts:
            self.assertRegex(text, r"^[A-Z].*\.$")
        turn = [built["turning_point"]["text"]] if built["turning_point"] else []
        for text in texts + turn + [built["title"], built["summary"]] + [r["label"] for r in lines]:
            self.assertNotRegex(text, r"[\u2013\u2014]|champion|Champion|None|nan|  |because|thanks to|caused")
            self.assertNotRegex(text, r"\b1 (kills|deaths|assists|wards|towers|minutes|times|team fights)\b")
            self.assertNotRegex(text, r"\b0 (kill|death|assist|ward|tower|minion|team)")

    def test_many_matches_read_well(self):
        for seed in range(150):
            rng = random.Random(seed)
            both = [dev_managers.random_sheet(rng, slot) if seed % 5 else default_sheet(slot) for slot in (0, 1)]
            data = dev_managers.fake_result(dict(team_names=NAMES, event_match="x:R1A"), both, rng)
            before = copy.deepcopy((data, both))
            for side in (0, 1):
                with self.subTest(seed=seed, side=side):
                    built = report.build(data, dict(zip(NAMES, both)), side)
                    self.check_writing(built)
                    self.assertEqual(built, report.build(data, dict(zip(NAMES, both)), side))
                    self.assertEqual(json.loads(json.dumps(built)), built)
            self.assertEqual(before, (data, both), "the report changes nothing it was given")

    def test_voyager_names(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "voyagers.json"
            self.assertEqual(report.voyager_names(path), {})
            path.write_text('[{"id": "drone_druid", "name": "Thrum", "class": "Enchanter"}, {"id": "null"}]')
            self.assertEqual(report.voyager_names(path), {"drone_druid": "Thrum", "null": "Null"})
            path.write_text("[{]")
            self.assertEqual(report.voyager_names(path), {})
        self.assertEqual(report.title("drone_druid"), "Drone Druid")

    @unittest.skipUnless(SAMPLE.is_file(), "Set MANAGERS_SAMPLE_RESULT to a real result file")
    def test_a_real_result(self):
        data = json.loads(SAMPLE.read_text(encoding="utf-8"))
        names = [r["name"] for r in sorted(data["teams"], key=lambda r: r["team"])]
        for side in (0, 1):
            built = report.build(data, {n: default_sheet(i) for i, n in enumerate(names)}, side)
            self.check_writing(built)
            self.assertTrue(re.fullmatch(r"[RF][1-3][AB]?|", built["match"]))
            self.assertGreater(len(built["gold"]), 2)


if __name__ == "__main__":
    unittest.main()
