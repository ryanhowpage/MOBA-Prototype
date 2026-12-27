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

# Each started build stays "in_progress" for two looks, then finishes. DEV can
# move to a new commit after a given number of starts. The list of what is
# already out never updates, as if GitHub were slow to refresh it. The launcher
# builds the commit of the server-beta tag, which each finished server build moves.
FAKE_GH = '''#!%s
import json, os, sys
path = os.environ["FAKE_STATE"]
s = json.load(open(path))
a = " ".join(sys.argv[1:])
wf = next((w for w in ("%s", "%s") if w in a), None)
out = "0"
if "/dispatches" in a:
    if len(s["starts"]) == s["move_before"]:
        s["head"] = "b" * 40
    ref = a.split("inputs[ref]=")[1].split()[0] if "inputs[ref]=" in a else s["tag"] if "ref=server-beta" in a else s["head"]
    s["starts"].append([wf, ref])
    s["runs"].append([wf, s["head"] if "inputs[ref]=" in a else ref, 2])
    if wf == "%s" and wf not in s["broken"]:
        s["old_tag"], s["tag"], s["tag_lag"] = s["tag"], ref, 3
    if len(s["starts"]) == s["move_after"]:
        s["head"] = "b" * 40
elif "/actions/runs/" in a:
    r = s["runs"][int(a.split("/actions/runs/")[1].split()[0]) - 1]
    r[2] -= 1
    done = "failure" if r[0] in s["broken"] else "success"
    out = "in_progress none " + r[1] if r[2] > 0 else "completed %%s %%s" %% (done, r[1])
elif "/branches/" in a:
    out = s["head"]
elif "commits/server-beta" in a:
    # A recreated tag shows its old commit for a few looks.
    out = s["old_tag"] if s["tag_lag"] > 0 else s["tag"]
    s["tag_lag"] -= 1
elif "status=success" in a:
    out = s["last"][wf]
elif "status=in_progress" in a:
    if s["busy"].get(wf):
        s["busy"][wf] -= 1
        out = "1"
        if not s["busy"][wf]:
            s["last"][wf] = s["head"]
elif "per_page=20 " in a:
    out = str(max([i + 1 for i, r in enumerate(s["runs"]) if r[0] == wf], default=0))
json.dump(s, open(path, "w"))
print(out)
''' % (sys.executable, SERVER, LAUNCHER, SERVER)


class UpdateDevTests(unittest.TestCase):
    def run_script(self, force=False, **state):
        a = "a" * 40
        s = {"head": a, "last": {SERVER: "0" * 40, LAUNCHER: "0" * 40}, "busy": {}, "runs": [], "starts": [],
             "move_after": 0, "move_before": -1, "tag_lag": 0, "broken": []} | state
        s.setdefault("tag", s["last"][SERVER])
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
        # Right before or right after each start.
        for move in ({"move_before": 0}, {"move_after": 1}, {"move_before": 1}, {"move_after": 2}):
            r, s = self.run_script(**move)
            self.assertEqual(r.returncode, 0, r.stderr)
            # Never a launcher build of a commit the server isn't on.
            self.assertEqual(s["starts"], [[w, c * 40] for c in "ab" for w in (SERVER, LAUNCHER)])

    def test_waits_for_a_build_already_running(self):
        r, s = self.run_script(busy={SERVER: 3}, tag="a" * 40)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(s["starts"], [[LAUNCHER, "a" * 40]])

    def test_failed_launcher_is_retried_once_then_reported(self):
        r, s = self.run_script(broken=[LAUNCHER])
        self.assertEqual(r.returncode, 1)
        self.assertIn("failed twice", r.stdout)
        self.assertEqual([w for w, _ in s["starts"]], [SERVER, LAUNCHER, LAUNCHER])

    def test_failed_server_holds_the_launcher_back(self):
        r, s = self.run_script(broken=[SERVER])
        self.assertEqual(r.returncode, 1)
        self.assertEqual([w for w, _ in s["starts"]], [SERVER, SERVER])

    def test_forced_run_reports_a_failure(self):
        r, _ = self.run_script(force=True, last={SERVER: "a" * 40, LAUNCHER: "a" * 40}, broken=[LAUNCHER])
        self.assertEqual(r.returncode, 1)


if __name__ == "__main__":
    unittest.main()
