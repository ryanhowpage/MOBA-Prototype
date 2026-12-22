"""Tests update_dev.sh against a stand-in for gh. Run: python3 tools/ci/test_update_dev.py"""
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
SERVER, LAUNCHER = "deploy-beta-server.yml", "publish-launcher.yml"

# Each started build stays "running" for two looks at the run list, then
# finishes. DEV can move to a new commit after a given number of starts.
FAKE_GH = '''#!%s
import json, os, sys
path = os.environ["FAKE_STATE"]
s = json.load(open(path))
a = " ".join(sys.argv[1:])
wf = next((w for w in ("%s", "%s") if w in a), None)
out = ""
if "/dispatches" in a:
    s["starts"].append([wf, s["head"]])
    s["running"][wf] = [2, s["head"]]
    if len(s["starts"]) == s["move_after"]:
        s["head"] = "b" * 40
elif "/branches/" in a:
    out = s["head"]
elif "commits/server-beta" in a:
    out = s["last"]["%s"]
elif "status=success" in a:
    out = s["last"]["%s"]
elif "status=in_progress" in a:
    out = "0"
    if wf in s["running"]:
        out = "1"
        s["running"][wf][0] -= 1
        if s["running"][wf][0] <= 0:
            sha = s["running"].pop(wf)[1]
            if wf not in s["broken"]:
                s["last"][wf] = sha
else:
    out = "0"
json.dump(s, open(path, "w"))
print(out)
''' % (sys.executable, SERVER, LAUNCHER, SERVER, LAUNCHER)


class UpdateDevTests(unittest.TestCase):
    def run_script(self, force=False, **state):
        a = "a" * 40
        s = {"head": a, "last": {SERVER: "0" * 40, LAUNCHER: "0" * 40}, "running": {}, "starts": [],
             "move_after": 0, "broken": []} | state
        with tempfile.TemporaryDirectory() as d:
            d = pathlib.Path(d)
            (d / "gh").write_text(FAKE_GH)
            (d / "gh").chmod(0o755)
            (d / "state.json").write_text(json.dumps(s))
            env = os.environ | {"PATH": f"{d}:{os.environ['PATH']}", "FAKE_STATE": str(d / "state.json"),
                                "GITHUB_REPOSITORY": "o/r", "POLL_SECONDS": "0", "FORCE": str(force).lower()}
            r = subprocess.run(["bash", str(HERE / "update_dev.sh")], env=env, capture_output=True, text=True, timeout=60)
            return r, json.loads((d / "state.json").read_text())

    def test_publishes_both(self):
        r, s = self.run_script()
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(s["starts"], [[SERVER, "a" * 40], [LAUNCHER, "a" * 40]])

    def test_nothing_new(self):
        done = {SERVER: "a" * 40, LAUNCHER: "a" * 40}
        self.assertEqual(self.run_script(last=done)[1]["starts"], [])
        self.assertEqual(len(self.run_script(last=done, force=True)[1]["starts"]), 2)

    def test_merge_during_an_update_goes_out_on_both(self):
        for after in (1, 2):
            r, s = self.run_script(move_after=after)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(set(s["last"].values()), {"b" * 40})

    def test_waits_for_a_build_already_running(self):
        r, s = self.run_script(running={SERVER: [3, "a" * 40]})
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(s["starts"], [[LAUNCHER, "a" * 40]])

    def test_failed_build_is_retried_once_then_reported(self):
        r, s = self.run_script(broken=[LAUNCHER])
        self.assertEqual(r.returncode, 1)
        self.assertIn("failed twice", r.stdout)
        self.assertEqual([w for w, _ in s["starts"]].count(LAUNCHER), 2)
        self.assertEqual([w for w, _ in s["starts"]].count(SERVER), 1)


if __name__ == "__main__":
    unittest.main()
