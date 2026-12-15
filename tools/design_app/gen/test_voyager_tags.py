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
