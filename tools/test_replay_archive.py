"""The replay archive's lists, against a folder standing in for the storage bucket.
Run with python -m unittest discover -s tools -p test_replay_archive.py."""
import contextlib
import hashlib
import io
import json
import os
import struct
import tempfile
import unittest
from unittest import mock

import launcher_publish as store
import replay_archive as archive


def quiet(call, *args):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        call(*args)
    return out.getvalue()


def build(version, protocol, day, channel="beta", commit="abc1234"):
    digest = hashlib.sha256((channel + version + commit).encode()).hexdigest()
    return {"channel": channel, "version": version, "commit": commit, "protocol": protocol,
            "published": "2026-12-%02dT00:00:00Z" % day, "exe": "MOBA.exe", "args": [],
            "files": [{"path": "MOBA.exe", "size": 1, "sha256": digest}]}


def packed_exe(commit):
    """An exe with a game pack at its end, laid out like Godot 4.7's."""
    info = ('[build]\n\ncommit="%s"\nnumber=4\n' % commit).encode()
    base = 112
    listing = base + len(info)
    name = b"build_info.cfg\0\0"
    names = struct.pack("<I", 1) + struct.pack("<I", len(name)) + name + struct.pack("<QQ", 0, len(info)) + bytes(20)
    head = b"GDPC" + struct.pack("<IIIIIQQ", 4, 4, 7, 1, 2, base, listing)
    pack = head + bytes(base - len(head)) + info + names
    return b"MZ program" + pack + struct.pack("<Q", len(pack)) + b"GDPC"


class ReplayArchive(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.cfg = {"endpoint": "file:///x", "bucket": "b", "local": folder.name, "beta_code": "tester-code"}

    def versions(self, channel="beta"):
        index = store.get_json(self.cfg, archive.index_key(self.cfg, channel))
        return [b["version"] for b in index["builds"]]

    def test_dev_lists_stay_behind_the_tester_code(self):
        self.assertEqual(archive.index_key(self.cfg, "main"), "channels/archive/index.json")
        self.assertEqual(archive.index_key(self.cfg, "beta"), "channels/archive-beta-tester-code/index.json")

    def test_dev_keeps_the_newest_build_of_each_protocol(self):
        archive.write(self.cfg, "beta", [build("0.18.1", 148, 1), build("0.18.2", 149, 2)])
        quiet(archive.add, self.cfg, build("0.18.3", 149, 3))
        self.assertEqual(self.versions(), ["0.18.3", "0.18.1"])

    def test_a_kept_build_is_never_replaced(self):
        archive.write(self.cfg, "beta", [{**build("0.18.90", 149, 2), "keep": True}])
        quiet(archive.add, self.cfg, build("0.18.93", 149, 3))
        quiet(archive.add, self.cfg, build("0.18.94", 149, 4))
        self.assertEqual(self.versions(), ["0.18.94", "0.18.90"])

    def test_live_keeps_every_build(self):
        archive.write(self.cfg, "main", [build("0.18", 150, 1, "main", "aaaaaaa")])
        quiet(archive.add, self.cfg, build("0.18", 150, 2, "main", "bbbbbbb"))
        self.assertEqual(self.versions("main"), ["0.18", "0.18"])

    def test_publishing_never_starts_a_list(self):
        self.assertIn("run replay_archive.py rebuild", quiet(archive.add, self.cfg, build("0.18.1", 149, 1)))
        self.assertIsNone(store.get_json(self.cfg, archive.index_key(self.cfg, "beta")))

    def test_rebuild_finds_the_protocol_of_builds_from_before_the_archive(self):
        exe = packed_exe("abc1234-dirty")
        digest = hashlib.sha256(exe).hexdigest()
        store.put(self.cfg, store.object_key(digest), exe, "x")
        old = build("0.16.4", 0, 1)
        old["files"] = [{"path": "MOBA.exe", "size": len(exe), "sha256": digest}]
        del old["protocol"], old["commit"]
        folder = "channels/%s/history/" % store.channel_path(self.cfg, "beta")
        store.put(self.cfg, folder + "0.16.4.json", json.dumps(old).encode(), "x")
        new = build("0.18.9", 149, 9)
        store.put(self.cfg, folder + "0.18.9.json", json.dumps(new).encode(), "x")
        store.put(self.cfg, store.object_key(new["files"][0]["sha256"]), b"x", "x")
        asked = []

        def git(_repo, *args):
            asked.append(args)
            return "const PROTOCOL_VERSION := 126\n"
        with mock.patch.object(archive, "git", git):
            quiet(archive.cmd_rebuild, mock.Mock(channel="beta", repo=".", dry_run=False), self.cfg)
        self.assertEqual(asked, [("show", "abc1234:net/dedicated_server.gd")])
        index = store.get_json(self.cfg, archive.index_key(self.cfg, "beta"))
        self.assertEqual([(b["version"], b["protocol"]) for b in index["builds"]], [("0.18.9", 149), ("0.16.4", 126)])

    def test_rebuild_leaves_out_builds_the_clean_up_deleted(self):
        folder = "channels/%s/history/" % store.channel_path(self.cfg, "beta")
        old, stamped = build("0.16.4", 0, 1), build("0.18.1", 148, 2)
        del old["protocol"], old["commit"]
        here = build("0.18.9", 149, 9)
        for b in (old, stamped, here):
            store.put(self.cfg, folder + b["version"] + ".json", json.dumps(b).encode(), "x")
        store.put(self.cfg, store.object_key(here["files"][0]["sha256"]), b"x", "x")
        said = quiet(archive.cmd_rebuild, mock.Mock(channel="beta", repo=".", dry_run=False), self.cfg)
        self.assertIn("left out 0.16.4", said)
        self.assertEqual(self.versions(), ["0.18.9"])

    def test_split_build_needs_every_object_and_reads_the_game_pack(self):
        m = build("0.18.8", 148, 1)
        m["files"] = []
        for path, data in [("MOBA.exe", b"MZ" + bytes(100)),
                           ("MOBA.pck", packed_exe("abc1234")[10:-12]),
                           ("packs/music.pck", b"music")]:
            sha = hashlib.sha256(data).hexdigest()
            m["files"].append({"path": path, "sha256": sha, "size": len(data)})
            self.assertIsNone(archive.identify(self.cfg, ".", m))
            store.put(self.cfg, store.object_key(sha), data, "x")
        self.assertEqual(archive.identify(self.cfg, ".", m), m)
        del m["commit"], m["protocol"]
        with mock.patch.object(archive, "git", return_value="const PROTOCOL_VERSION := 148") as git:
            found = archive.identify(self.cfg, ".", m)
            self.assertEqual((found["commit"], found["protocol"]), ("abc1234", 148))
            git.assert_called_once_with(".", "show", "abc1234:net/dedicated_server.gd")

    def test_a_publish_goes_on_without_git(self):
        with tempfile.TemporaryDirectory() as game:
            with open(os.path.join(game, "MOBA.exe"), "wb") as f:
                f.write(b"game")
            args = mock.Mock(channel="beta", dir=game, exe="MOBA.exe", version="0.18.9", notes=None, exclude=[], dry_run=False)
            with mock.patch.object(archive, "git", side_effect=FileNotFoundError("git")), \
                    mock.patch.dict(os.environ, {"RELAY_BUILD_COMMIT": ""}):
                said = quiet(store.cmd_build, args, self.cfg)
        self.assertIn("warning: this build's protocol is unknown", said)
        self.assertIn("Published 0.18.9", said)

    def test_the_clean_up_keeps_archived_builds(self):
        old = [build("0.18.%d" % i, 100 + i, 1 + i) for i in range(store.KEEP_BUILDS + 2)]
        archived = old[0]
        for name in ("main", "beta"):
            path = store.channel_path(self.cfg, name)
            rows = old if name == "beta" else [build("0.18", 150, 1, "main")]
            for b in rows:
                store.put(self.cfg, "channels/%s/history/%s.json" % (path, b["version"]), json.dumps(b).encode(), "x")
                store.put(self.cfg, store.object_key(b["files"][0]["sha256"]), b"x", "x")
            store.put(self.cfg, "channels/%s/manifest.json" % path, json.dumps(rows[-1]).encode(), "x")
        archive.write(self.cfg, "beta", [archived])
        stored, records = store.list_store(self.cfg)
        going, _ = store.plan_prune(self.cfg, stored, records)
        self.assertEqual({v for v, _ in going.values()}, {old[1]["version"]})

    def test_this_checkout_has_a_protocol(self):
        self.assertGreater(archive.source_protocol(store.REPO), 150)
        with mock.patch.dict(os.environ, {"RELAY_BUILD_COMMIT": "abc1234"}):
            self.assertEqual(archive.stamp(store.REPO)["commit"], "abc1234")


if __name__ == "__main__":
    unittest.main()
