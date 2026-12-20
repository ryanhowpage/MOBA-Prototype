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
            for name in ("portraits/tank", "abilities/tank_q", "abilities/tank_passive", "items/shield"):
                path = root / "art" / f"{name}.png"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(png)
            voyager = {"id": "tank", "por": OLD, "pas": {"icon": OLD}, "ab": [{"key": "Q", "icon": OLD}, {"key": "W", "icon": OLD}]}
            pages = {"voyager-codex": {"v": [voyager]},
                     "build-creator": {"voy": [voyager], "icons": {"shield": OLD, "gone": OLD}},
                     "item-codex": {"icons": {"shield": OLD}}}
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


if __name__ == "__main__":
    unittest.main()
