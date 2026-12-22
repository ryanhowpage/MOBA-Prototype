"""Run with python -m unittest discover -s tools -p test_launcher_news.py."""
import json
import os
import pathlib
import tempfile
import unittest

import launcher_news as news
import launcher_publish as publish

REPO = pathlib.Path(__file__).resolve().parent.parent


class LauncherNews(unittest.TestCase):
    def test_headline(self):
        self.assertEqual(news.headline({"headline": "Mine", "heading": "No"}), "Mine")
        self.assertEqual(news.headline({"heading": "The Reactor", "title": "New: The Reactor"}), "The Reactor")
        self.assertEqual(news.headline({"title": "Fixes for the new look: warnings, shields"}), "Fixes for the new look")
        self.assertEqual(news.headline({"title": "word " * 20}), "What's New")
        self.assertEqual(news.headline({}), "What's New")

    def test_shorten(self):
        self.assertEqual(news.shorten("One thing. Another thing.", 110), "One thing.")
        long = "New models for every Voyager, minion and structure: " + "smooth bodies " * 9
        self.assertEqual(news.shorten(long, 110), "New models for every Voyager, minion and structure.")
        self.assertLessEqual(len(news.shorten("word " * 60, 110)), 110)

    def test_real_notes(self):
        for name in ("patch_notes.json", "patch_notes_beta.json"):
            page, pictures = news.build_news(str(REPO / "data" / name), str(REPO))
            self.assertTrue(page["headline"])
            self.assertEqual(len(page["hero"]), news.HERO_COUNT)
            for v in page["hero"] + page["voyagers"]:
                self.assertTrue(os.path.isfile(pictures[v["image"]]))
            for f in page["features"]:
                self.assertLessEqual(len(f["text"]), news.TEXT_MAX)

    def test_bad_notes_never_stop_a_publish(self):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "data", "notes.json")
            os.mkdir(os.path.dirname(path))
            for text in ('{"entries": [{"notes": 5}]}', '{"entries": []}', "{}"):
                pathlib.Path(path).write_text(text, encoding="utf-8")
                self.assertEqual(publish.read_news(path), (None, []))

    def test_published_build(self):
        with tempfile.TemporaryDirectory() as d:
            game, bucket = os.path.join(d, "game"), pathlib.Path(d, "bucket")
            os.mkdir(game)
            pathlib.Path(game, "Game.exe").write_bytes(b"game")
            env = {k: os.environ.get(k) for k in ("RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET")}
            os.environ.update(RELAY_S3_ENDPOINT=bucket.as_uri(), RELAY_S3_BUCKET="relay-updates")
            try:
                publish.main(["--env-file", os.path.join(d, "none.env"), "build", "--channel", "main", "--live-approved",
                              "--dir", game, "--exe", "Game.exe", "--notes", str(REPO / "data" / "patch_notes.json")])
            finally:
                for k, v in env.items():
                    os.environ.pop(k) if v is None else os.environ.__setitem__(k, v)
            root = bucket / "relay-updates"
            manifest = json.loads((root / "channels/main/manifest.json").read_text(encoding="utf-8"))
            self.assertEqual([f["path"] for f in manifest["files"]], ["Game.exe"])  # art isn't installed
            for v in manifest["news"]["hero"] + manifest["news"]["voyagers"]:
                data = (root / "objects" / v["image"][:2] / v["image"]).read_bytes()
                self.assertEqual(data[:2], b"\xff\xd8")


if __name__ == "__main__":
    unittest.main()
