"""launcher_publish.py's rollback, prune and remove, against a stand-in for the storage bucket.
Run with python -m unittest discover -s tools -p test_launcher_publish.py."""
import contextlib
import datetime
import hashlib
import http.server
import io
import json
import os
import pathlib
import re
import shutil
import tempfile
import threading
import unittest
import urllib.parse
from unittest import mock
from xml.sax.saxutils import escape

import launcher_publish as publish

CODE = "tester-code"
FOLDERS = {"main": "main", "beta": "beta-" + CODE, "vtest": "vtest-" + CODE}
START = datetime.datetime(2026, 12, 1, tzinfo=datetime.timezone.utc)


def sha(text):
    return hashlib.sha256(text.encode()).hexdigest()


def key(text):
    return publish.object_key(sha(text))


class FakeBucket(http.server.ThreadingHTTPServer):
    """Just enough S3: signed GET, HEAD, PUT and DELETE, and lists 7 keys at a time."""

    def __init__(self):
        super().__init__(("127.0.0.1", 0), Handler)
        self.data = {}  # key: (bytes, uploaded)
        self.broken = set()  # keys that answer 503

    def add(self, name, body, when=START):
        self.data[name] = (body if isinstance(body, bytes) else body.encode(), when)


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def answer(self, status, body=b""):
        self.send_response(status)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def handle_any(self):
        bucket = self.server
        url = urllib.parse.urlparse(self.path)
        name = urllib.parse.unquote(url.path)[len("/relay-updates/"):]
        if "Signature=" not in self.headers.get("Authorization", ""):
            return self.answer(403)
        body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if self.command == "PUT":
            bucket.add(name, body, datetime.datetime.now(datetime.timezone.utc))
            return self.answer(200)
        if name in bucket.broken:
            return self.answer(503)
        if not name:
            return self.answer(200, self.listing(dict(urllib.parse.parse_qsl(url.query))))
        if name not in bucket.data:
            return self.answer(404)
        if self.command == "DELETE":
            del bucket.data[name]
            return self.answer(204)
        self.answer(200, bucket.data[name][0])

    do_GET = do_HEAD = do_PUT = do_DELETE = handle_any

    def listing(self, query):
        assert query["list-type"] == "2"
        after = query.get("continuation-token", "")
        names = sorted(k for k in self.server.data if k.startswith(query["prefix"]) and k > after)
        page = names[:7]
        items = "".join("<Contents><Key>%s</Key><LastModified>%s</LastModified><Size>%d</Size></Contents>" % (
            escape(k), self.server.data[k][1].strftime("%Y-%m-%dT%H:%M:%S.000Z"), len(self.server.data[k][0]))
            for k in page)
        more = len(names) > len(page)
        return ('<?xml version="1.0"?><ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">'
                "<IsTruncated>%s</IsTruncated>%s%s</ListBucketResult>" % (
                    str(more).lower(), items,
                    "<NextContinuationToken>%s</NextContinuationToken>" % page[-1] if more else "")).encode()


class BucketTest(unittest.TestCase):
    def setUp(self):
        self.bucket = FakeBucket()
        thread = threading.Thread(target=self.bucket.serve_forever, kwargs={"poll_interval": 0.01})
        thread.start()
        self.addCleanup(self.bucket.server_close)
        self.addCleanup(thread.join)
        self.addCleanup(self.bucket.shutdown)
        env = {"RELAY_S3_ENDPOINT": "http://127.0.0.1:%d" % self.bucket.server_port,
               "RELAY_S3_BUCKET": "relay-updates", "RELAY_S3_ACCESS_KEY": "id", "RELAY_S3_SECRET_KEY": "secret",
               "RELAY_BETA_CODE": CODE, "no_proxy": "127.0.0.1", "NO_PROXY": "127.0.0.1"}
        patch = mock.patch.dict(os.environ, env)
        patch.start()
        self.addCleanup(patch.stop)

    def run_tool(self, *args):
        """Runs a command; returns what it printed and why it stopped (or None)."""
        out, stopped = io.StringIO(), None
        with contextlib.redirect_stdout(out):
            try:
                publish.main(["--env-file", "/nowhere.env", *args])
            except SystemExit as e:
                stopped = str(e)
        return out.getvalue(), stopped

    def add_build(self, channel, version, number, files, pictures=(), when=START, record=True):
        """A published build. files are the contents of its files; the first is the exe."""
        manifest = {"format": 1, "channel": channel, "version": version, "exe": files[0], "args": [], "notes": [],
                    "published": (START + datetime.timedelta(hours=number)).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "news": {"hero": [{"name": "Kite", "image": sha(p)} for p in pictures]},
                    "files": [{"path": f, "size": len(f), "sha256": sha(f)} for f in files]}
        body = json.dumps(manifest)
        for f in [*files, *pictures]:
            if key(f) not in self.bucket.data:
                self.bucket.add(key(f), f, when)
        if record:
            self.bucket.add("channels/%s/history/%s.json" % (FOLDERS[channel], version), body, when)
        self.bucket.add("channels/%s/manifest.json" % FOLDERS[channel], body, when)

    def served(self, channel):
        return json.loads(self.bucket.data["channels/%s/manifest.json" % FOLDERS[channel]][0])["version"]


class Prune(BucketTest):
    def setUp(self):
        super().setUp()
        for n in range(1, 31):  # more LIVE builds than DEV keeps
            self.add_build("main", "0.%d" % n, n, ["live exe %d" % n, "engine"])
        for n in range(1, 26):
            files = ["dev exe %d" % n, "dev art %d" % (n // 10), "engine"]  # several files, some shared
            if n == 2:
                files.append("live exe 3")
            if n == 3:
                files.append("test exe 9")
            if n == 4:
                files.append("launcher exe")
            self.add_build("beta", "0.16.%d" % n, n, files, ["dev picture %d" % n])
        for n in range(1, 24):
            self.add_build("vtest", "vtest-%07x" % n, n, ["test exe %d" % n, "engine"])
        self.bucket.add("launcher/latest.json", json.dumps({"version": "1.1.0", "sha256": sha("launcher exe")}))
        self.bucket.add("spectator/latest.json", json.dumps({"version": "1.0.0", "sha256": sha("spectator exe")}))
        for name in ("launcher exe", "spectator exe", "a file no build lists"):
            self.bucket.add(key(name), name)
        self.bucket.add("servers/code/beta/MOBA.x86_64", "server")
        self.bucket.add("design/code/index.html", "design")
        # Old: DEV 1 to 5 (keeping 6 to 25) and Voyager Test 1 to 3. DEV 1 to 5
        # share "dev art 0" with 6 to 9, and some files with other kept builds.
        self.old = {key("dev exe %d" % n) for n in range(1, 6)} | {key("test exe %d" % n) for n in range(1, 4)}

    def prune(self, *args):
        before = set(self.bucket.data)
        out, stopped = self.run_tool("prune", *args)
        return before - set(self.bucket.data), out, stopped

    def test_dry_run_is_the_default(self):
        gone, out, stopped = self.prune()
        self.assertEqual((gone, stopped), (set(), None))
        self.assertIn("Would delete %d of" % len(self.old), out)
        self.assertIn("GB", out)
        self.assertIn("LIVE: 30 builds, keeping 30", out)
        self.assertIn("DEV: 25 builds, keeping 20", out)
        self.assertIn("Voyager Test: 23 builds, keeping 20", out)
        self.assertIn("nothing was deleted", out)

    def test_deletes_only_what_no_kept_build_uses(self):
        gone, out, stopped = self.prune("--delete")
        self.assertIsNone(stopped)
        self.assertEqual(gone, self.old)
        # Every file of every kept build is still there.
        for channel, first in (("main", 1), ("beta", 6), ("vtest", 4)):
            for name, (body, _) in self.bucket.data.items():
                if not name.startswith("channels/%s/history/" % FOLDERS[channel]):
                    continue
                m = json.loads(body)
                n = int(m["version"].rsplit("-", 1)[1], 16) if channel == "vtest" else int(m["version"].split(".")[-1])
                if n >= first:
                    for f in m["files"]:
                        self.assertIn(publish.object_key(f["sha256"]), self.bucket.data)
        self.assertEqual(self.prune("--delete")[::2], (set(), None))  # nothing left to do

    def test_nothing_private_is_printed(self):
        for args in ((), ("--delete",)):
            out = self.prune(*args)[1]
            self.assertNotIn(CODE, out)
            self.assertIsNone(re.search("[0-9a-f]{12}", out))

    def test_rollback_after_a_prune(self):
        self.prune("--delete")
        self.assertIsNone(self.run_tool("rollback", "--channel", "beta", "--version", "0.16.6")[1])
        self.assertEqual(self.served("beta"), "0.16.6")
        out, stopped = self.run_tool("rollback", "--channel", "beta", "--version", "0.16.5")
        self.assertIn("no longer has dev exe 5", stopped)
        self.assertEqual(self.served("beta"), "0.16.6")

    def test_keeps_an_old_build_the_channel_serves(self):
        name = "channels/%s/" % FOLDERS["beta"]
        self.bucket.data[name + "manifest.json"] = self.bucket.data[name + "history/0.16.1.json"]
        gone, out, _ = self.prune("--delete")
        self.assertEqual(gone, self.old - {key("dev exe 1")})
        self.assertIn("DEV: 25 builds, keeping 21", out)

    def test_keeps_builds_at_addresses_it_does_not_know(self):
        m = self.bucket.data["channels/%s/history/0.16.1.json" % FOLDERS["beta"]]
        self.bucket.data["channels/beta-old-code/manifest.json"] = m
        gone, out, _ = self.prune("--delete")
        self.assertEqual(gone, self.old - {key("dev exe 1")})
        self.assertNotIn("old-code", out)

    def test_keeps_a_hash_in_any_field_of_a_kept_build(self):
        name = "channels/%s/history/0.16.25.json" % FOLDERS["beta"]
        m = json.loads(self.bucket.data[name][0])
        m["later"] = {"parts": [sha("dev exe 2")]}
        self.bucket.add(name, json.dumps(m))
        self.assertEqual(self.prune("--delete")[0], self.old - {key("dev exe 2")})

    def test_stops_when_a_record_cannot_be_read(self):
        dev = "channels/%s/" % FOLDERS["beta"]
        for name in ("channels/main/manifest.json", "channels/main/history/0.1.json", dev + "manifest.json",
                     dev + "history/0.16.25.json", "launcher/latest.json"):
            self.bucket.broken = {name}
            for args in ((), ("--delete",)):
                gone, _, stopped = self.prune(*args)
                self.assertEqual(gone, set(), name)
                self.assertIn("nothing deleted", stopped)
                self.assertNotIn(CODE, stopped)
        self.bucket.broken = set()
        for body in ("{", "{}", '{"published": "2026-12-01T00:00:00Z", "files": []}',
                     '{"published": "yesterday", "files": [{"sha256": "%s"}]}' % sha("x")):
            self.bucket.add(dev + "history/0.16.25.json", body)
            gone, _, stopped = self.prune("--delete")
            self.assertEqual(gone, set())
            self.assertIn("not a readable build record", stopped)

    def test_stops_when_a_channel_serves_nothing(self):
        for channel in FOLDERS.values():
            saved = self.bucket.data.pop("channels/%s/manifest.json" % channel)
            gone, _, stopped = self.prune("--delete")
            self.assertEqual(gone, set())
            self.assertIn("no current build", stopped)
            self.bucket.data["channels/%s/manifest.json" % channel] = saved

    def test_a_channel_never_published_is_fine(self):
        for name in [k for k in self.bucket.data if k.startswith("channels/vtest-")]:
            del self.bucket.data[name]
        gone, _, stopped = self.prune("--delete")
        self.assertIsNone(stopped)
        # No build lists the Voyager Test files now, so they are left alone,
        # but for the one an old DEV build lists.
        self.assertEqual(gone, {key("dev exe %d" % n) for n in range(1, 6)} | {key("test exe 9")})

    def test_stops_at_a_large_share(self):
        with mock.patch.object(publish, "MAX_SHARE", 0.05):
            gone, _, stopped = self.prune("--delete")
            self.assertEqual(gone, set())
            self.assertIn("--allow-large", stopped)
            self.assertIn("--allow-large", self.prune()[1])
            self.assertEqual(self.prune("--delete", "--allow-large")[0], self.old)

    def test_stops_while_a_publish_may_be_running(self):
        now = datetime.datetime.now(datetime.timezone.utc)
        self.add_build("beta", "0.16.26", 26, ["dev exe 26", "engine"], ["dev picture 26"], when=now)
        self.old.add(key("dev exe 6"))
        gone, _, stopped = self.prune("--delete", "--allow-large")
        self.assertEqual(gone, set())
        self.assertIn("less than an hour old", stopped)
        # Another channel's upload, not finished: still stops after a DEV publish.
        self.bucket.add(key("half a build"), "half a build", now)
        gone, _, stopped = self.prune("--delete", "--after-publish", "beta")
        self.assertEqual(gone, set())
        self.assertIn("1 files are less", stopped)
        del self.bucket.data[key("half a build")]
        gone, _, stopped = self.prune("--delete", "--after-publish", "beta")
        self.assertEqual((gone, stopped), (self.old, None))

    def test_stops_when_a_publish_lands_meanwhile(self):
        real = publish.plan_prune

        def slow(*args):
            plan = real(*args)
            self.add_build("beta", "0.16.26", 26, ["dev exe 1"])
            return plan

        with mock.patch.object(publish, "plan_prune", slow):
            gone, _, stopped = self.prune("--delete")
        self.assertEqual(gone, set())
        self.assertIn("published just now", stopped)


    def test_a_dead_publish_keeps_its_files(self):
        self.bucket.add("channels/%s/publishing.json" % FOLDERS["main"], json.dumps({"files": [sha("dev exe 1")]}))
        gone, _, stopped = self.prune("--delete")
        self.assertEqual((gone, stopped), (self.old - {key("dev exe 1")}, None))

    def test_a_publish_waits_for_a_prune(self):
        """A LIVE rollback that starts while prune deletes, and needs one of its files."""
        self.add_build("main", "0.31", 31, ["live exe 31", "dev exe 1"], record=True)
        self.add_build("main", "0.32", 32, ["live exe 32"])
        del self.bucket.data["channels/main/history/0.31.json"]  # so prune doesn't know it
        real, started = publish.plan_prune, []

        def plan(*args):
            result = real(*args)
            self.add_build("main", "0.31", 31, ["live exe 31", "dev exe 1"])
            self.add_build("main", "0.32", 32, ["live exe 32"])
            started.append(threading.Thread(target=lambda: started.append(self.rollback_quietly("0.31"))))
            started[0].start()
            return result

        waits = threading.Event()
        with mock.patch.object(publish, "plan_prune", plan), \
                mock.patch.object(publish.time, "sleep", lambda s: waits.wait(0.05)), \
                mock.patch.object(publish, "list_store", self.same_store(publish.list_store)):
            gone, _, stopped = self.prune("--delete")
            started[0].join(10)
        self.assertIsNone(stopped)
        self.assertIn(key("dev exe 1"), gone)
        self.assertIn("no longer has dev exe 1", started[1])  # it saw the deletion, so LIVE never served it
        self.assertEqual(self.served("main"), "0.32")

    def rollback_quietly(self, version):
        try:
            publish.main(["--env-file", "/nowhere.env", "rollback", "--channel", "main", "--version", version, "--live-approved"])
        except SystemExit as e:
            return str(e)

    @staticmethod
    def same_store(real):
        """The second look sees what the first did, as if the publish began just after it."""
        seen = []

        def once(cfg):
            seen.append(seen[0] if seen else real(cfg))
            return seen[0]
        return once

    def test_notes_are_cleared(self):
        self.prune("--delete")
        self.assertIsNone(self.run_tool("rollback", "--channel", "beta", "--version", "0.16.20")[1])
        self.assertEqual([k for k in self.bucket.data if "pruning" in k or "publishing" in k], [])

    def test_one_prune_at_a_time(self):
        now = datetime.datetime.now(datetime.timezone.utc)
        for minutes, expected in ((5, set()), (20, self.old)):  # the older one died
            since = (now - datetime.timedelta(minutes=minutes)).strftime("%Y-%m-%dT%H:%M:%SZ")
            self.bucket.add(publish.PRUNING, json.dumps({"since": since}))
            gone, _, _ = self.prune("--delete")
            self.assertEqual(gone - {publish.PRUNING}, expected)


class Rollback(BucketTest):
    def test_every_channel(self):
        for channel in FOLDERS:
            for n in (1, 2):
                self.add_build(channel, "%s.%d" % (channel, n), n, ["%s exe %d" % (channel, n)])
            args = ["rollback", "--channel", channel, "--version", channel + ".1"]
            if channel == "main":
                self.assertIn("--live-approved", self.run_tool(*args)[1])
                self.assertEqual(self.served(channel), "main.2")
                args.append("--live-approved")
            self.assertIsNone(self.run_tool(*args)[1])
            self.assertEqual(self.served(channel), channel + ".1")
            history = self.bucket.data["channels/%s/history/%s.1.json" % (FOLDERS[channel], channel)][0]
            current = self.bucket.data["channels/%s/manifest.json" % FOLDERS[channel]][0]
            self.assertEqual(json.loads(history), json.loads(current))

    def test_unknown_version_lists_the_newest(self):
        for n in (1, 2):
            self.add_build("beta", "0.16.%d" % n, n, ["dev exe"], when=START + datetime.timedelta(hours=n))
        for version in ("", "0.99"):
            stopped = self.run_tool("rollback", "--channel", "beta", "--version", version)[1]
            self.assertIn("0.16.2, 0.16.1", stopped)
            self.assertNotIn(CODE, stopped)
        self.assertEqual(self.served("beta"), "0.16.2")

    def test_next_build_stops_when_the_storage_is_unsure(self):
        self.add_build("beta", "0.16.4", 4, ["exe"])
        self.bucket.broken.add("channels/%s/history/0.16.5.json" % FOLDERS["beta"])
        out, stopped = self.run_tool("next-build", "--channel", "beta", "--patch", "0.16")
        self.assertEqual(out, "")
        self.assertIn("HTTP 503", stopped)

    def test_next_build_after_a_rollback_is_a_new_number(self):
        for n in (1, 2, 3):
            self.add_build("beta", "0.16.%d" % n, n, ["dev exe %d" % n])
        self.assertEqual(self.run_tool("next-build", "--channel", "beta", "--patch", "0.16")[0], "4\n")
        self.run_tool("rollback", "--channel", "beta", "--version", "0.16.1")
        self.assertEqual(self.run_tool("next-build", "--channel", "beta", "--patch", "0.16")[0], "4\n")
        self.assertEqual(self.run_tool("next-build", "--channel", "beta", "--patch", "0.17")[0], "1\n")


class Remove(BucketTest):
    def test_only_records_at_old_addresses(self):
        self.add_build("beta", "0.16.1", 1, ["dev exe"])
        self.bucket.add("channels/beta-old-code/manifest.json", "{}")
        for name in (key("dev exe"), "channels/%s/manifest.json" % FOLDERS["beta"], "channels/main/manifest.json",
                     "channels/beta-old-code/../main/manifest.json"):
            out, stopped = self.run_tool("remove", "channels/beta-old-code/manifest.json", name)
            self.assertIn("Only records", stopped)
        self.assertIn("channels/beta-old-code/manifest.json", self.bucket.data)
        self.assertIsNone(self.run_tool("remove", "channels/beta-old-code/manifest.json")[1])
        self.assertNotIn("channels/beta-old-code/manifest.json", self.bucket.data)


class LocalFolder(unittest.TestCase):
    """The file:/// stand-in the docs offer for trying things out."""

    def test_publish_prune_and_rollback(self):
        root = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, root)
        game = root / "game"
        game.mkdir()
        env = {"RELAY_S3_ENDPOINT": root.as_uri(), "RELAY_S3_BUCKET": "bucket", "RELAY_BETA_CODE": CODE}

        def run(*args):
            publish.main(["--env-file", str(root / "none.env"), *args])

        with mock.patch.dict(os.environ, env), contextlib.redirect_stdout(io.StringIO()), \
                mock.patch.object(publish, "KEEP_BUILDS", 1):
            for channel, version in (("main", "0.15"), ("beta", "0.16.1"), ("beta", "0.16.2")):
                (game / "Game.exe").write_text(version)
                (game / "art.pck").write_text("shared")
                with mock.patch.object(publish.datetime, "datetime", wraps=datetime.datetime) as clock:
                    clock.now.return_value = START + datetime.timedelta(minutes=int(version[-1]))
                    run("build", "--channel", channel, "--dir", str(game), "--exe", "Game.exe", "--version", version,
                        "--live-approved")
            for f in (root / "bucket").rglob("*"):
                os.utime(f, (START.timestamp(), START.timestamp()))
            run("prune", "--delete")
            left = {f.name for f in (root / "bucket" / "objects").rglob("*") if f.is_file()}
            self.assertEqual(left, {sha(t) for t in ("0.15", "0.16.2", "shared")})
            with self.assertRaisesRegex(SystemExit, "no longer has Game.exe"):
                run("rollback", "--channel", "beta", "--version", "0.16.1")


class Signature(unittest.TestCase):
    """The expected signatures were computed by botocore's S3SigV4Auth for the same requests."""

    def sign(self, method, name, **kw):
        cfg = {"endpoint": "https://ewr1.vultrobjects.com", "bucket": "relay-updates", "access": "AKIDEXAMPLE",
               "secret": "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY", "region": "us-east-1"}
        with mock.patch.object(publish.urllib.request, "urlopen") as sent, \
                mock.patch.object(publish.datetime, "datetime", wraps=datetime.datetime) as clock:
            clock.now.return_value = datetime.datetime(2026, 11, 30, 19, tzinfo=datetime.timezone.utc)
            sent.return_value.__enter__.return_value.status = 200
            publish.s3_request(cfg, method, name, **kw)
        request = sent.call_args[0][0]
        return request.full_url, request.get_header("Authorization").rsplit("Signature=", 1)[1]

    def test_matches_botocore(self):
        self.assertEqual(self.sign("PUT", "channels/beta/manifest.json", body=b'{"hello": "world"}', headers={
            "content-type": "application/json", "x-amz-acl": "public-read", "cache-control": "no-cache, max-age=0"})[1],
            "9e1366a80307b2d4835614f64fa35763ff27fada2cf80837b6890404801dab1c")
        self.assertEqual(self.sign("GET", "", query={"prefix": "objects/", "list-type": "2",
                                                     "continuation-token": "a/b+="}),
                         ("https://ewr1.vultrobjects.com/relay-updates/"
                          "?continuation-token=a%2Fb%2B%3D&list-type=2&prefix=objects%2F",
                          "b88f787cc82dcce004ae10dad7bfc96d93fcce686c38f8313b368f2f909e6e6b"))
        self.assertEqual(self.sign("DELETE", "objects/ab/abcd")[1],
                         "2c558af097a4a85990f458d7aedfc864849f28a0cb057c7165bec846baf632cb")


if __name__ == "__main__":
    unittest.main()
