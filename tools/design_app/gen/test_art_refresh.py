"""Redrawn DEV art replaces the pictures embedded in the Design Tools pages."""
import base64
import json
from pathlib import Path
import tempfile
import unittest

import build_pages

MARKER = '<script id="data" type="application/json">'
OLD = "data:image/png;base64,b2xk"


class ArtRefreshTests(unittest.TestCase):
    def test_portraits_and_icons_come_from_art(self):
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")
        with tempfile.TemporaryDirectory() as folder:
            root, out = Path(folder, "repo"), Path(folder, "out")
            for name in ("portraits/tank", "abilities/tank_q", "abilities/tank_passive", "items/shield", "items/sword"):
                path = root / "art" / f"{name}.png"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(png)
            voyager = {"id": "tank", "por": OLD, "pas": {"icon": OLD}, "ab": [{"key": "Q", "icon": OLD}, {"key": "W", "icon": OLD}]}
            pages = {"voyager-codex": {"v": [voyager]},
                     "build-creator": {"voy": [voyager], "icons": {"shield": OLD, "gone": OLD}},
                     "item-codex": {"icons": {"shield": OLD}, "items": [{"id": "shield"}, {"id": "sword"}]}}
            for page, data in pages.items():
                (out / page).mkdir(parents=True)
                (out / page / "index.html").write_text(MARKER + json.dumps(data) + "</script>", encoding="utf8")
            build_pages.ROOT, saved = root, build_pages.ROOT
            try:
                build_pages.refresh_art(out)
            finally:
                build_pages.ROOT = saved
            def read(page):
                return json.loads((out / page / "index.html").read_text(encoding="utf8").removeprefix(MARKER).removesuffix("</script>"))
            for page, key in (("voyager-codex", "v"), ("build-creator", "voy")):
                card = read(page)[key][0]
                self.assertNotEqual(card["por"], OLD)
                self.assertNotEqual(card["pas"]["icon"], OLD)
                self.assertNotEqual(card["ab"][0]["icon"], OLD)
                self.assertEqual(card["ab"][1]["icon"], OLD)  # no DEV art: keep the old copy
            self.assertNotEqual(read("item-codex")["icons"]["shield"], OLD)
            self.assertEqual(read("build-creator")["icons"]["gone"], OLD)
            self.assertIn("sword", read("item-codex")["icons"])  # item added from a snapshot

    def test_review_icons_and_art_files(self):
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")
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

    def test_fill_only_keeps_embedded_art(self):
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name in ("portraits/tank", "abilities/tank_q", "items/shield"):
                path = root / "art" / f"{name}.png"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(png)
            build_pages.ROOT, saved = root, build_pages.ROOT
            try:
                kept = {"id": "tank", "por": OLD, "ab": [{"key": "Q", "icon": OLD}]}
                build_pages.fill_voyager_art(kept, replace=False)
                added = {"id": "tank", "por": "", "ab": [{"key": "Q"}]}  # a LIVE Voyager new to the template
                build_pages.fill_voyager_art(added, replace=False)
                icons = {"shield": OLD}
                build_pages.refresh_item_icons(icons, [{"id": "shield"}], replace=False)
            finally:
                build_pages.ROOT = saved
            self.assertEqual(kept["por"], OLD)
            self.assertEqual(kept["ab"][0]["icon"], OLD)
            self.assertTrue(added["por"].startswith("data:image/"))
            self.assertTrue(added["ab"][0]["icon"].startswith("data:image/"))
            self.assertEqual(icons["shield"], OLD)


if __name__ == "__main__":
    unittest.main()
