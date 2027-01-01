"""Runs cloud-init-extra.sh against stand-ins for curl, ip, systemctl and setup-vps.sh."""
import os
import pathlib
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
CURL = """#!/bin/bash
# curl -fsSL --retry 5 -o NAME ADDRESS/NAME
[[ "$6" == "https://files.example/setup/dev/$5" ]] || exit 22
if [[ "$5" == setup-vps.sh ]]; then
	echo 'echo "env=$MOBA_ENV_FROM_REPO files=$MOBA_FILES instance=$2" > setup.ran' > "$5"
else
	cp "%s/$5" "$5"
fi
""" % HERE


class CloudInitExtra(unittest.TestCase):
    def run_script(self, instance, route="1.1.1.1 via 203.0.113.1 dev enp1s0 src 203.0.113.7 uid 0"):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = pathlib.Path(tmp.name)
        (root / "bin").mkdir()
        for name, text in {"curl": CURL, "ip": "#!/bin/bash\necho '%s'\n" % route,
                           "systemctl": "#!/bin/bash\necho \"$@\" >> '%s/systemctl.log'\n" % root}.items():
            (root / "bin" / name).write_text(text)
            (root / "bin" / name).chmod(0o755)
        env = dict(os.environ, PATH="%s:%s" % (root / "bin", os.environ["PATH"]), MOBA_INSTANCE=instance,
                   MOBA_SETUP="https://files.example/setup/dev", MOBA_FILES="https://files.example",
                   MOBA_SETUP_DIR=str(root / "setup"), MOBA_LOG=str(root / "log"))
        done = subprocess.run(["bash", str(HERE / "cloud-init-extra.sh")], env=env, capture_output=True, text=True)
        return done, root

    def test_settings(self):
        for instance, port in (("beta", "7778"), ("main", "7777")):
            done, root = self.run_script(instance)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            rows = [r for r in (root / "setup" / (instance + ".env")).read_text().splitlines() if r and r[0] != "#"]
            keys = [r.split("=")[0] for r in rows]
            self.assertEqual(len(keys), len(set(keys)), rows)
            for row in ("ACCOUNTS_MODE=required", "ACCOUNTS_AUDIENCE=203.0.113.7", "ACCOUNTS_INSTANCE=" + instance, "PORT=" + port):
                self.assertIn(row, rows)
            self.assertNotIn("EXTRA_ARGS", keys)
            self.assertEqual("ACCOUNTS_REQUIRE_DEV=true" in rows, instance == "beta")
            self.assertEqual((root / "setup" / "setup.ran").read_text().strip(), "env=1 files=https://files.example instance=" + instance)
            self.assertIn("start --no-block moba-update@%s.service" % instance, (root / "systemctl.log").read_text())

    def test_refuses(self):
        done, root = self.run_script("event")
        self.assertNotEqual(done.returncode, 0)
        done, root = self.run_script("beta", route="")
        self.assertNotEqual(done.returncode, 0)
        self.assertFalse((root / "setup" / "setup.ran").exists())


if __name__ == "__main__":
    unittest.main()
