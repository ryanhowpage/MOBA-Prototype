"""Redrawn DEV art replaces the pictures embedded in the Design Tools pages."""
import base64
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import build_pages

MARKER = '<script id="data" type="application/json">'
PNG = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
OLD = "data:image/png;base64,b2xk"


class ArtRefreshTests(unittest.TestCase):
    def test_portraits_and_icons_come_from_art(self):
        png = base64.b64decode(PNG)
        with tempfile.TemporaryDirectory() as folder:
            root, out = Path(folder, "repo"), Path(folder, "out")
            for name in ("portraits/tank", "abilities/tank_q", "abilities/tank_passive", "items/shield", "items/sword"):
                path = root / "art" / f"{name}.png"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(png)
            voyager = {"id": "tank", "por": OLD, "pas": {"icon": OLD}, "ab": [{"key": "Q", "icon": OLD}, {"key": "W", "icon": OLD}]}
            data = {"voy": [voyager], "icons": {"shield": OLD, "gone": OLD}, "items": [{"id": "shield"}, {"id": "sword"}]}
            page = out / "build-creator/index.html"
            page.parent.mkdir(parents=True)
            page.write_text(MARKER + json.dumps(data) + "</script>", encoding="utf8")
            build_pages.ROOT, saved = root, build_pages.ROOT
            try:
                build_pages.refresh_art(out)
            finally:
                build_pages.ROOT = saved
            data = json.loads(page.read_text(encoding="utf8").removeprefix(MARKER).removesuffix("</script>"))
            card = data["voy"][0]
            self.assertNotEqual(card["por"], OLD)
            self.assertNotEqual(card["pas"]["icon"], OLD)
            self.assertNotEqual(card["ab"][0]["icon"], OLD)
            self.assertEqual(card["ab"][1]["icon"], OLD)  # no DEV art: keep the old copy
            self.assertNotEqual(data["icons"]["shield"], OLD)
            self.assertEqual(data["icons"]["gone"], OLD)
            self.assertIn("sword", data["icons"])  # item added from a snapshot

    def test_review_icons_and_art_files(self):
        png = base64.b64decode(PNG)
        with tempfile.TemporaryDirectory() as folder:
            root, out = Path(folder, "repo"), Path(folder, "out")
            for name in ("portraits/tank.png", "abilities/tank_q.png", "items/shield.png", "splash/tank.jpg"):
                path = root / "art" / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(png)
            (out / "review").mkdir(parents=True)
            page = out / "review/index.html"
            page.write_text(MARKER + json.dumps({"v": [{"id": "tank", "por": OLD, "ab": [{"key": "Q"}]}]}) + "</script>", encoding="utf8")
            build_pages.ROOT, saved = root, build_pages.ROOT
            try:
                build_pages.refresh_review_art(out)
                build_pages.copy_art(out)
            finally:
                build_pages.ROOT = saved
            card = json.loads(page.read_text(encoding="utf8").removeprefix(MARKER).removesuffix("</script>"))["v"][0]
            self.assertEqual(card["por"], OLD)  # the weekly rebuild picks this one
            self.assertTrue(card["ab"][0]["icon"].startswith("data:image/"))
            for name in ("splash/tank.jpg", "portraits/tank.webp", "items/shield.webp"):
                self.assertTrue((out / "art" / name).is_file(), name)

    def test_build_stamp_names_the_commit(self):
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder)
            (out / "theme").mkdir()
            head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=build_pages.ROOT, text=True).strip()
            build_pages.write_build_stamp(out, head)
            stamp = json.loads((out / "theme/build.js").read_text(encoding="utf8").removeprefix("window.BUILD = ").rstrip(";\n"))
            self.assertEqual(stamp["commit"], head[:8])
            self.assertIn("T", stamp["commit_date"])

    def test_old_apps_still_find_their_retired_tabs(self):
        """A Windows app from before 2026-12-12 stops its Sync when a tab's page is missing."""
        with tempfile.TemporaryDirectory() as folder:
            build_pages.write_retired_pages(Path(folder))
            for page in ("voyager-codex", "item-codex"):
                text = (Path(folder) / page / "index.html").read_text(encoding="utf8")
                self.assertIn("This page is retired", text)
                self.assertLess(len(text), 1000)

    def test_rework_sheets_get_tips_and_icons(self):
        png = base64.b64decode(PNG)
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, text in {"data/tank.tres": '[gd_resource script_class="ChampionData"]\n[resource]\n',
                               "data/items/shield.tres": '[gd_resource script_class="ItemData"]\n[resource]\nid = "shield"\n',
                               "docs/design/voyagers-and-match.md": "| Tank | Slam: Hits |\n"}.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(text, encoding="utf8")
            (root / "art/items").mkdir(parents=True)
            (root / "art/items/shield.png").write_bytes(png)
            slam = {"name": "Slam", "text": "Hits hard", "alt": {"name": "Slam", "text": "Other form"}}
            snapshot = {"voyagers": {"tank": {"ab": [slam], "pas": {"name": "Bulk", "text": "Is big"}},
                                     "plain": {"ab": [{"name": "Empty", "text": ""}], "pas": None}}}
            (root / "dev.json").write_text(json.dumps(snapshot), encoding="utf8")
            gen = Path(build_pages.__file__).parent
            for args in (["rework_build_data.py", root, root / "v.json", "--snapshot", root / "dev.json"],
                         ["rework_build_data.py", root, root / "plain.json"],
                         ["item_rework_data.py", root, root / "i.json"]):
                subprocess.run([sys.executable, gen / args[0], *args[1:]], check=True, capture_output=True)
            read = lambda name: json.loads((root / name).read_text(encoding="utf8"))
            self.assertEqual(read("v.json")["tips"], {"tank": {"slam": "Hits hard", "passive:bulk": "Is big"}})
            self.assertEqual(read("plain.json")["tips"], {})
            self.assertTrue(read("i.json")["icons"]["shield"].startswith("data:image/"))


if __name__ == "__main__":
    unittest.main()
