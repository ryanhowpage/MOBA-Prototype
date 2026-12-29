"""Run with python tools/ability_icons/test_icon_ids.py from any directory."""
import json
from pathlib import Path
import subprocess
import sys
import unittest

from gen import champion_id, read_data

ROOT = Path(__file__).resolve().parents[2]


class IconIds(unittest.TestCase):
    def test_special_slots(self):
        self.assertEqual(champion_id("a", "P", ""), "a_passive")
        self.assertEqual(champion_id("a", "Q", "brood_slot = 0"), "a_q")
        for kind in ("wick", "seep", "crystallize", "chomp", "thrash", "deep_dive", "last_bite"):
            sub = f'kind = "{kind}"\nbrood_slot = 2'
            self.assertEqual(champion_id("a", "W", sub), "a_cw2")

    def test_contact_sheet(self):
        info = read_data(ROOT)
        for icon in ("drone_druid_r1", "drone_druid_r2", "drone_druid_r3",
                     "zerus_q", "zerus_cq", "sharkbite_cr"):
            self.assertIn(icon, info)
        self.assertNotIn("drone_druid_r", info)
        art = ROOT / "art/abilities"
        rows = json.loads(subprocess.check_output([
            sys.executable, "-X", "utf8", str(Path(__file__).with_name("labels.py")), ROOT, art]))
        files = [item["file"] for row in rows for item in row["items"]]
        self.assertCountEqual(files, [f"{key}.png" for key in info if (art / f"{key}.png").exists()])


if __name__ == "__main__":
    unittest.main()
