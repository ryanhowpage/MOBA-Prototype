"""Run with python -m unittest discover -s tools -p test_launcher_news.py."""
import hashlib
import json
import os
import pathlib
import shutil
import tempfile
import unittest
from unittest.mock import patch

import launcher_news as news
import launcher_publish as publish

REPO = pathlib.Path(__file__).resolve().parent.parent


class LauncherNews(unittest.TestCase):
    def test_launcher_requires_version(self):
        with patch.object(publish, "load_config") as config, patch.object(publish, "cmd_launcher"):
            with self.assertRaises(SystemExit) as failure:
                publish.main(["launcher", "--file", __file__])
            self.assertEqual(failure.exception.code, 2)
            config.assert_not_called()

    def test_invalid_first_app_version(self):
        from types import SimpleNamespace
        with patch.object(publish, "get_json", return_value=None), \
                patch.object(publish, "upload_objects") as upload, patch.object(publish, "put") as put:
            for app in ("launcher", "spectator"):
                for version in ("", " ", "1", "1..0", "1.-2", "v1.0", "1.0 "):
                    args = SimpleNamespace(app=app, file=__file__, dry_run=False, version=version)
                    with self.subTest(app=app, version=version), self.assertRaises(SystemExit):
                        publish.cmd_launcher(args, {"endpoint": "local", "bucket": "test"})
            upload.assert_not_called()
            put.assert_not_called()

    def test_app_versions(self):
        from types import SimpleNamespace
        args = SimpleNamespace(app="launcher", file=__file__, dry_run=False,
                               version="1.0.11", skip_if_same=True, rollback=False)
        other = b"the app that is already published"
        published = {"version": "1.1.0", "file": "app.exe", "sha256": hashlib.sha256(other).hexdigest()}
        with patch.object(publish, "get_json", return_value=published) as manifest, \
                patch.object(publish, "s3_request", return_value=(200, other)) as stored, \
                patch.object(publish, "upload_objects") as upload, patch.object(publish, "put"):
            cfg = {"endpoint": "local", "bucket": "test"}
            with self.assertRaisesRegex(SystemExit, "--rollback"):
                publish.cmd_launcher(args, cfg)
            args.rollback = True
            publish.cmd_launcher(args, cfg)
            args.version = "1.1.0"
            publish.cmd_launcher(args, cfg)
            args.skip_if_same = False
            with self.assertRaisesRegex(SystemExit, "different"):
                publish.cmd_launcher(args, cfg)
            manifest.return_value["sha256"] = publish.sha256_file(args.file)
            stored.return_value = (200, pathlib.Path(args.file).read_bytes())
            publish.cmd_launcher(args, cfg)
            upload.assert_called_once()
            args.rollback, args.version = False, "1.10.0"
            publish.cmd_launcher(args, cfg)
            self.assertEqual(upload.call_count, 2)

    def test_manifest_read_error(self):
        with patch.object(publish, "s3_request", side_effect=[(404, b""), (503, b"")]):
            self.assertIsNone(publish.get_json({}, "manifest"))
            with self.assertRaisesRegex(SystemExit, "503"):
                publish.get_json({}, "manifest")

    def test_dev_feature_labels(self):
        notes = ["New: skins", "Fixed: recall", "Bug fix: late game", "Balance: changes", "Kite: New look."]
        self.assertEqual(news.features([{"notes": notes}]), [{"title": "Kite", "text": "New look."}])

    def test_headline(self):
        self.assertEqual(news.headline({"headline": "Mine", "heading": "No"}), "Mine")
        self.assertEqual(news.headline({"heading": "The Reactor", "title": "New: The Reactor"}), "The Reactor")
        self.assertEqual(news.headline({"title": "Fixes for the new look: warnings, shields"}), "Fixes for the new look")
        self.assertEqual(news.headline({"title": "word " * 20}), "What's New")
        self.assertEqual(news.headline({}), "What's New")
        self.assertEqual(news.headline({"headline": 5}), "5")  # a number would break the manifest

    def test_shorten(self):
        self.assertEqual(news.shorten("One thing. Another thing.", 110), "One thing.")
        long = "New models for every Voyager, minion and structure: " + "smooth bodies " * 9
        self.assertEqual(news.shorten(long, 110), "New models for every Voyager, minion and structure.")
        self.assertLessEqual(len(news.shorten("word " * 60, 110)), 110)

    def test_features_only_from_latest_patch(self):
        entries = [
            {"patch": "2", "date": "2026-12-22", "heading": "New", "notes": ["Fresh change."]},
            {"patch": "1", "date": "2026-12-22", "heading": "Old", "notes": ["Older patch."]},
            {"patch": "2", "date": "2026-12-21", "heading": "Earlier", "notes": ["Older day."]},
        ]
        with tempfile.TemporaryDirectory() as d:
            path = pathlib.Path(d, "notes.json")
            path.write_text(json.dumps({"entries": entries}), encoding="utf-8")
            page, _ = news.build_news(path, str(REPO))
        self.assertEqual([f["title"] for f in page["features"]], ["New"])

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

    def test_failed_picture_upload_drops_the_news_only(self):
        put = publish.put

        def no_pictures(cfg, key, body, content_type, **kw):
            if content_type == "image/jpeg":
                raise SystemExit("HTTP 503")
            put(cfg, key, body, content_type, **kw)

        with patch.object(publish, "put", no_pictures):
            root, manifest = self.publish_build()
        self.assertNotIn("news", manifest)
        self.assertTrue(manifest["notes"])

    def test_published_build(self):
        root, manifest = self.publish_build()
        self.assertEqual([f["path"] for f in manifest["files"]], ["Game.exe"])  # art isn't installed
        # The Spectator app opens DEV builds, and not Main yet.
        self.assertEqual(manifest["features"], [])
        self.assertEqual(publish.build_features(str(REPO), "beta"), ["spectator"])
        for v in manifest["news"]["hero"] + manifest["news"]["voyagers"]:
            data = (root / "objects" / v["image"][:2] / v["image"]).read_bytes()
            self.assertEqual(data[:2], b"\xff\xd8")

    def publish_build(self):
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d)
        game, bucket = os.path.join(d, "game"), pathlib.Path(d, "bucket")
        os.mkdir(game)
        pathlib.Path(game, "Game.exe").write_bytes(b"game")
        with patch.dict(os.environ, RELAY_S3_ENDPOINT=bucket.as_uri(), RELAY_S3_BUCKET="relay-updates"):
            publish.main(["--env-file", os.path.join(d, "none.env"), "build", "--channel", "main", "--live-approved",
                          "--dir", game, "--exe", "Game.exe", "--notes", str(REPO / "data" / "patch_notes.json")])
        root = bucket / "relay-updates"
        return root, json.loads((root / "channels/main/manifest.json").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
