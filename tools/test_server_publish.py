"""server_publish.py against a folder standing in for the storage bucket."""
import contextlib
import hashlib
import io
import json
import os
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import server_publish


class ServerPublish(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        env = {"RELAY_S3_ENDPOINT": self.root.as_uri(), "RELAY_S3_BUCKET": "bucket",
               "RELAY_SERVER_CODE": "", "GITHUB_ACTIONS": ""}
        patch = mock.patch.dict(os.environ, env)
        patch.start()
        self.addCleanup(patch.stop)

    def run_tool(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            server_publish.main(["--env-file", str(self.root / "none.env"), *args])
        return out.getvalue().strip()

    def folder(self):
        base = self.run_tool("base")
        self.assertTrue(base.startswith(self.root.as_uri() + "/bucket/servers/"), base)
        return self.root / "bucket" / "servers" / base.rsplit("/", 1)[1]

    def test_build_and_its_checksum(self):
        build = self.root / "MOBA.x86_64"
        build.write_bytes(b"a server build")
        self.run_tool("build", "--instance", "beta", "--file", str(build))
        out = self.folder() / "beta"
        self.assertEqual((out / "MOBA.x86_64").read_bytes(), b"a server build")
        self.assertEqual((out / "MOBA.x86_64.sha256").read_text().split(),
                         [hashlib.sha256(b"a server build").hexdigest(), "MOBA.x86_64"])

    def test_setup_has_every_file_the_scripts_download(self):
        self.run_tool("setup", "--ref", "dev")
        have = {p.name for p in (self.folder() / "setup" / "dev").iterdir()}
        need = {"update-instance.sh", "use-storage.sh", "server_capacity.sh", "cloud-init-beta.sh"}
        for script in ("cloud-init.sh", "cloud-init-beta.sh", "cloud-init-event.sh"):
            text = (pathlib.Path(server_publish.REPO) / "deploy" / "server" / script).read_text()
            loop = text.split("for f in ", 1)[1].split("; do", 1)[0].replace("\\\n", " ")
            need |= set(loop.split())
        self.assertEqual(need - have, set())
        self.assertFalse([n for n in have if n.startswith("test_")])

    def test_account_service(self):
        dist = self.root / "dist"
        dist.mkdir()
        (dist / "relay-accounts").write_bytes(b"service")
        (dist / "relay-accounts.sha256").write_text("sum")
        self.run_tool("accounts", "--dir", str(dist))
        out = self.folder() / "accounts"
        self.assertEqual((out / "relay-accounts").read_bytes(), b"service")
        self.assertFalse((out / "secrets.sealed").exists())
        for name in ("accounts.env", "relay-accounts-update.sh", "relay-accounts.service", "use-storage.sh"):
            self.assertTrue((out / name).exists(), name)

    def test_design_tools_sends_only_changed_pages(self):
        seed = self.root / "seed"
        (seed / "board").mkdir(parents=True)

        def write(**pages):
            files = {}
            for name, body in {"index.html": pages["home"], "board/index.html": pages["board"]}.items():
                (seed / name).write_text(body)
                files[name] = {"sha256": hashlib.sha256(body.encode()).hexdigest(), "size": len(body)}
            (seed / "manifest.json").write_text(json.dumps({"files": files}))

        write(home="one", board="one")
        self.assertIn("2 changed", self.run_tool("design", "--dir", str(seed)))
        write(home="one", board="two")
        self.assertIn("1 changed", self.run_tool("design", "--dir", str(seed)))
        base = self.run_tool("design-base")
        out = self.root / "bucket" / "design" / base.rstrip("/").rsplit("/", 1)[1]
        self.assertEqual((out / "board" / "index.html").read_text(), "two")
        self.assertNotIn(self.folder().name, base)

    def test_every_design_page_file_has_a_type(self):
        # Browsers refuse a stylesheet sent as plain bytes.
        pages = pathlib.Path(__file__).parent / "design_app" / "pages"
        kinds = {p.suffix for p in pages.rglob("*") if p.is_file()} | {".webmanifest", ".svg", ".jpg"}
        self.assertEqual(set(), {k for k in kinds if k not in server_publish.PAGE_TYPES})

    def test_code_is_private_and_can_be_pinned(self):
        one = server_publish.server_code({"secret": "key one"})
        self.assertEqual(one, server_publish.server_code({"secret": "key one"}))
        self.assertNotEqual(one, server_publish.server_code({"secret": "key two"}))
        with mock.patch.dict(os.environ, {"RELAY_SERVER_CODE": "0123456789abcdef0123"}):
            self.assertEqual(server_publish.server_code({"secret": "key two"}), "0123456789abcdef0123")


if __name__ == "__main__":
    unittest.main()
