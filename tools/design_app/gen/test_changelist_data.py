import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import changelist_data as data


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

    @patch.object(data, "git", return_value=None)
    def test_dotted_names_and_fallback_roster(self, _git):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            folder = repo / "data"
            folder.mkdir()
            for name in ("Keel", "Q.U.I.N.N."):
                (folder / (name.replace(".", "") + ".tres")).write_text(
                    f'champion_data.gd\ndisplay_name = "{name}"')
            notes = ["New Voyager: Q.U.I.N.N., with Keel as an ally.",
                     "Keel and Q.U.I.N.N. now work together.", "Q.U.I.N.N.extra"]
            entry = dict(date="2026-12-28", title="Changes", notes=notes)
            (folder / "patch_notes.json").write_text(json.dumps(dict(entries=[])))
            (folder / "patch_notes_beta.json").write_text(json.dumps(dict(entries=[entry])))
            old = repo / "old.json"
            old.write_text(json.dumps(dict(mainroster=["Keel"], rows=[
                dict(note=n, status="LIVE") for n in notes])))
            out = repo / "out.json"
            data.build(repo, out, "missing", old)
            rows = json.loads(out.read_text())["rows"]
            self.assertCountEqual([(r["note"], r["v"], r["status"]) for r in rows], [
                (notes[0], "Q.U.I.N.N.", "DEV"), (notes[1], "Q.U.I.N.N.", "DEV"),
                (notes[1], "Keel", "LIVE")])
