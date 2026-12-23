"""Runs accounts-mode.sh on a made-up box: python3 deploy/server/test_accounts_mode.py"""
import fcntl
import json
import os
import subprocess
import tempfile
import threading
import time
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("accounts-mode.sh")
OLD = "# a note\nACCOUNTS_MODE=off\nPORT=7777\nMAP=prime\nEXTRA_ARGS=--a --b"

# Each restart starts a "server" that reads main.env, unless the test broke that mode.
SYSTEMCTL = """#!/usr/bin/env bash
cd "$MOBA_ROOT"
case "$1" in
    show) [[ "$*" == *MainPID* ]] && echo 42 || cat invocation;;
    is-active) exit 0;;
    list-units) cat matches 2>/dev/null || true;;
    restart)
        echo "$(($(cat invocation) + 1))" > invocation
        mode=$(sed -n 's/^ACCOUNTS_MODE=//p' etc/moba/main.env)
        printf 'PORT=7777\\0ACCOUNTS_MODE=%s\\0' "$mode" > proc/42/environ
        if [[ "$(cat broken 2>/dev/null)" == "$mode" ]]; then cat broken.log > log
        else echo "DedicatedServer: listening on UDP 7777, up to 10 players" > log; fi;;
esac
"""


class AccountsModeTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        for folder in ("etc/moba", "run/moba", "proc/42", "opt/moba/main", "bin"):
            (self.root / folder).mkdir(parents=True)
        self.env = self.root / "etc/moba/main.env"
        self.env.write_text(OLD)
        self.write("invocation", "1")
        self.write("proc/42/environ", "ACCOUNTS_MODE=off\0")
        self.status()
        for name, text in (("systemctl", SYSTEMCTL), ("journalctl", '#!/bin/sh\ncat "$MOBA_ROOT/log"\n')):
            self.write("bin/" + name, text)
            (self.root / "bin" / name).chmod(0o755)

    def write(self, name, text):
        (self.root / name).write_text(text)

    def status(self, players=0, spectators=0, age=0):
        self.write("run/moba/7777.json", json.dumps(
            {"players": players, "spectators": spectators, "updated": int(time.time()) - age}))

    def run_script(self, *args):
        env = {**os.environ, "MOBA_ROOT": str(self.root), "MOBA_WAIT": "2",
               "PATH": f"{self.root / 'bin'}:{os.environ['PATH']}"}
        done = subprocess.run(["bash", str(SCRIPT), *args], env=env, capture_output=True, text=True, timeout=60)
        return done.returncode, done.stdout + done.stderr

    def refused(self, *args):
        code, text = self.run_script(*(args or ("optional",)))
        self.assertEqual(code, 1, text)
        self.assertIn("Nothing changed", text)
        self.assertEqual(self.env.read_text(), OLD)
        self.assertEqual((self.root / "invocation").read_text(), "1")

    def test_on_and_back(self):
        for mode in ("optional", "required", "optional", "off"):
            code, text = self.run_script(mode)
            self.assertEqual(code, 0, text)
            lines = self.env.read_text().splitlines()
            self.assertEqual(sorted(lines), sorted(["# a note", f"ACCOUNTS_MODE={mode}", "PORT=7777", "MAP=prime",
                "EXTRA_ARGS=--a --b", "ACCOUNTS_INSTANCE=main", "ACCOUNTS_AUDIENCE=149.28.122.181"]))
            self.assertIn(f"are {mode} on the running server and {mode} in", self.run_script()[1])
        before = (self.root / "invocation").read_text()
        self.assertIn("already off", self.run_script("off")[1])
        self.assertEqual((self.root / "invocation").read_text(), before)

    def test_keeps_its_audience(self):
        self.env.write_text(OLD + "\nACCOUNTS_AUDIENCE=play.example\n")
        self.assertEqual(self.run_script("optional")[0], 0)
        self.assertEqual(self.env.read_text().count("ACCOUNTS_AUDIENCE"), 1)

    def test_refuses_while_someone_is_on(self):
        self.status(players=1)
        self.refused()
        self.status(spectators=1)
        self.refused()

    def test_refuses_when_unsure(self):
        self.status(age=60)
        self.refused()
        (self.root / "run/moba/7777.json").unlink()
        self.refused()

    def test_refuses_during_another_match_or_a_deploy(self):
        self.write("matches", "moba-match@7780.service loaded active running\n")
        self.refused()
        (self.root / "matches").unlink()
        self.write("opt/moba/main/pending.sha256", "x")
        self.refused()

    def test_refuses_a_deploy_that_starts_while_it_waits(self):
        lock = open(self.root / "run/moba/allocate.lock", "w")
        self.addCleanup(lock.close)
        fcntl.flock(lock, fcntl.LOCK_EX)

        def deploy():
            self.write("opt/moba/main/pending.sha256", "x")
            fcntl.flock(lock, fcntl.LOCK_UN)

        timer = threading.Timer(1, deploy)
        timer.start()
        self.refused()
        timer.join()

    def test_bad_word_and_wrong_box(self):
        self.assertIn("Usage", self.run_script("on")[1])
        self.env.unlink()
        self.assertIn("not the LIVE server", self.run_script("optional")[1])

    def test_puts_the_old_settings_back(self):
        for mode, log in (("required", "Accounts required but no verification keys could be loaded\n"),
                ("optional", "Running with accounts off.\nDedicatedServer: listening on UDP 7777, up\n")):
            self.write("broken", mode)
            self.write("broken.log", log)
            code, text = self.run_script(mode)
            self.assertEqual(code, 1)
            self.assertIn("The old settings are back", text)
            self.assertEqual(self.env.read_text(), OLD)


if __name__ == "__main__":
    unittest.main()
