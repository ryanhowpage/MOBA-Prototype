"""Exercise a rename through both Design Tools page generators."""
import json
from pathlib import Path
import tempfile
import unittest

from build_pages import refresh_build_creator, refresh_codex


class VoyagerTagTests(unittest.TestCase):
    def test_existing_voyager_rename_reaches_both_pages(self):
        marker = '<script id="data" type="application/json">'
        item = {"id": "shield", "st": [], "r": [], "voy": ["Old"]}
        dump = {"commit": "fixture", "items": {"shield": dict(item, category="defense")},
                "voyagers": {"tank": {"n": "New", "bl": [{"items": [["Start", "shield"]]}]}}}
        with tempfile.TemporaryDirectory() as folder:
            page = Path(folder) / "index.html"
            for creator in (True, False):
                snapshot = {"items": [item], "voy": [{"id": "tank", "n": "Old"}]}
                page.write_text(marker + json.dumps(snapshot) + "</script>", encoding="utf8")
                if creator:
                    refresh_build_creator(page, dump)
                else:
                    refresh_codex(page, "items", dump, None)
                data = json.loads(page.read_text(encoding="utf8").removeprefix(marker).removesuffix("</script>"))
                self.assertEqual(data["items"][0]["voy"], ["New"])
                if creator:
                    self.assertEqual(data["voy"][0]["n"], "New")

    def test_build_creator_follows_dev_kits_and_items(self):
        marker = '<script id="data" type="application/json">'
        old_item = {"id": "plate", "n": "Plate", "st": [["+10", "health", "d"]], "s": {"max_hp": 10}, "r": [],
                    "new": True, "chg": ["cost 1 → 2"], "voy": []}
        old_voyager = {"id": "tank", "n": "Tank", "por": "portrait", "pas": {"name": "Old", "icon": "pic"},
                       "ab": [{"key": "Q", "text": "old", "icon": "q-pic"}], "b": {"max_hp": 1}, "bl": []}

        def item(ident, **changes):
            return {"id": ident, "n": ident.title(), "t": "completed", "cost": 100, "s": {"max_hp": 20.0}, "cls": ["Tank"],
                    "st": [["+20", "health"]], "u": True, "ug": "", "ward": False, "idn": "", "buy": True, "stack": 1,
                    "body": [], "fl": "", "r": [], "category": "defense", "act": None, **changes}

        ability = {"key": "Q", "name": "Slam", "text": "new", "cd": "5", "mana": "10", "dtype": "kinetic"}
        dev = {"commit": "fixture", "items": {"plate": item("plate"), "wall": item("wall", r=["plate"], act={"cd": 30.0, "kind": "x"})},
               "voyagers": {"tank": {"n": "Tank", "cls": "Tank", "title": "", "prof": "", "b": {"max_hp": 2}, "ab": [ability],
                                     "pas": {"name": "New", "text": "", "cd": 0, "dmg": ""},
                                     "bl": [{"name": "Path", "tag": "", "items": [["Core", "wall", "Wall", "why"]]}]}}}
        live = {"items": {"plate": item("plate", cost=90)}, "voyagers": {}}
        with tempfile.TemporaryDirectory() as folder:
            page = Path(folder) / "index.html"
            page.write_text(marker + json.dumps({"items": [old_item], "voy": [old_voyager, {"id": "gone", "n": "Gone"}]}) + "</script>", encoding="utf8")
            refresh_build_creator(page, dev, live)
            data = json.loads(page.read_text(encoding="utf8").removeprefix(marker).removesuffix("</script>"))
        plate, wall = data["items"]
        self.assertEqual((plate["s"], plate["st"], plate["new"], plate["into"]), ({"max_hp": 20.0}, [["+20", "health", "d"]], False, ["wall"]))
        self.assertEqual((wall["new"], wall["act"], wall["voy"]), (True, 30.0, ["Tank"]))
        self.assertEqual((plate["chg"], wall["chg"]), (["cost"], None))
        self.assertEqual([card["id"] for card in data["voy"]], ["tank"])
        tank = data["voy"][0]
        self.assertEqual((tank["por"], tank["b"], tank["pas"]["name"], tank["pas"]["icon"]), ("portrait", {"max_hp": 2}, "New", "pic"))
        self.assertEqual(tank["ab"], [{**ability, "icon": "q-pic"}])
        self.assertEqual(tank["bl"][0]["items"], [["Core", "wall"]])


if __name__ == "__main__":
    unittest.main()
