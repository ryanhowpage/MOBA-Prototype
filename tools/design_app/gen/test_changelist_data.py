import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from design_app.gen import changelist_data as data


class Changelist(unittest.TestCase):
    def test_reworded_live_and_held(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "data").mkdir()
            dev = json.dumps({"entries": [{"date": "2026-12-20", "title": "Changes",
                                         "notes": ["Kite improved.", "Torque improved."]}]})
            (root / "data/patch_notes_beta.json").write_text(dev)
            (root / "data/patch_notes.json").write_text('{"entries":[]}')
            champs = {v: {"file": v, "abil": []} for v in ("Kite", "Torque")}
            def git(repo, *args):
                return dev if args == ("show", "release:data/patch_notes_beta.json") else ""
            out = root / "out.json"
            with patch.object(data, "git", git), patch.object(data, "champions", return_value=champs), \
                    patch.object(data, "main_roster", return_value={"Kite"}):
                data.build(root, out, "release", None)
            rows = json.loads(out.read_text())["rows"]
            self.assertEqual({r["v"]: r["status"] for r in rows}, {"Kite": "LIVE", "Torque": "DEV"})
