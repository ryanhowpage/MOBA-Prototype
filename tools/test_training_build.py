"""Local regression checks. No Godot, training processes or remote storage."""
import json
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch

import bot_sim_batch
import bot_sim_draft as draft
from ci import branch_checks, run_tests
import launcher_publish as publish
import learned_ab
from rl import match_test


class TrainingBuildTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)

    def test_cutoff_with_swap_queued(self):
        args = SimpleNamespace(out_dir=self.root, jobs=1, until=10, last_start=0, seed=1, drafts=2)
        with patch.object(draft, "time", Mock(time=Mock(side_effect=[0, 1, 11]))), \
                patch.object(draft, "draft", return_value=([], [])), \
                patch.object(draft, "run_one", return_value={"winner": 0}), \
                patch.object(draft, "record_game", return_value=0), patch.object(draft, "end_batch") as end:
            draft.continuous(args, {"batches": 0}, self.root / "state")
            end.assert_called_once()
            self.assertEqual(end.call_args.args[3], [{"winner": 0}])

    def test_failed_trial_only_is_replayed(self):
        log = self.root / "partial.jsonl"
        calls = []

        def play(args, trial):
            calls.append(trial)
            game = {"error": "timeout"} if len(calls) == 1 else {}
            return dict(weight=trial[0], seed=trial[1], side=trial[2], game=game)

        with patch.object(sys, "argv", ["ab", "--seeds", "1", "--out", str(self.root)]), \
                patch.object(learned_ab.subprocess, "run", return_value=SimpleNamespace(
                    returncode=0, stdout="AB_POLICY_READY")), \
                patch.object(learned_ab, "partial_log", return_value=log), \
                patch.object(learned_ab, "play", play), patch.object(Path, "read_bytes", return_value=b"model"), \
                patch.object(learned_ab, "summarize", return_value={}), \
                patch.object(learned_ab, "markdown", return_value=""):
            self.assertEqual(learned_ab.main(), 1)
            self.assertEqual(len(log.read_text().splitlines()), 3)
            self.assertEqual(learned_ab.main(), 0)
            self.assertEqual(calls[4:], calls[:1])
            self.assertFalse(log.exists())

    def test_log_names(self):
        stem = bot_sim_batch.decision_log_stem
        self.assertEqual([stem(4, False, i) for i in range(3)], ["seed4", "seed4_turn1", "seed4_turn2"])
        self.assertEqual(stem(4, True), "seed4_swap")

    def test_small_samples(self):
        self.assertIsNone(match_test.mean_ci([])[1])
        self.assertEqual(match_test.mean_ci([1, 1]), (1, 0))
        rows = [dict(roster_seed=1, policy_team=t, winner=0, solo_lanes=[
            dict(team=0, lane=1, voyager="v", policy=t == 0, piloted=1,
                 at_10=dict.fromkeys(match_test.METRICS, 1))]) for t in match_test.TEAMS]
        result = match_test.summarize(rows)
        self.assertIsNone(result["win_ci"])
        self.assertIn("n/a", match_test.report(result))
        json.dumps(result, allow_nan=False)

    def test_windows_shard_log(self):
        shard = self.root / "test-logs-shard-1"
        shard.mkdir()
        last = dict(log=r"C:\logs\test.log", reason="exit")
        (shard / "results.json").write_text(json.dumps(dict(test=dict(ok=False, flaky=False, attempts=[last]))))
        (shard / "test.log").write_text("FAIL last line")
        self.assertIn("FAIL last line", branch_checks.report(self.root, 1, "failure", "test")[2])

    def test_exit_between_read_and_poll(self):
        def start(*args, stdout, **kwargs):
            proc = Mock(returncode=0)
            def exit_now():
                Path(stdout.name).write_text("ServerMain: maps warmed up\nready")
                return 0
            proc.poll.side_effect = exit_now
            return proc

        with patch.object(run_tests, "WINDOWS", False), patch.object(run_tests, "_stop"), \
                patch.object(run_tests.subprocess, "Popen", start):
            for kind in ("server", "bg"):
                steps = [dict(kind=kind, scene="fake", args=[])]
                if kind == "bg":
                    steps.append(dict(kind="wait", pattern="ready"))
                ok, _, reason = run_tests.run_test("race", steps, "fake", 0, self.root / "log", 1)
                self.assertTrue(ok, reason)

    def test_failed_publish_and_legacy_retry(self):
        exe = self.root / "app.exe"
        exe.write_bytes(b"original")
        args = SimpleNamespace(file=exe, version="1.0", app="launcher", dry_run=False, skip_if_same=True)
        cfg = dict(local=str(self.root), endpoint="file://", bucket="fake")
        stable = self.root / "launcher/app.exe"
        latest = stable.with_name("latest.json")
        real_put = publish.put

        def fail_link(cfg, key, *args, **kwargs):
            if key == "launcher/app.exe":
                raise OSError("interrupted")
            return real_put(cfg, key, *args, **kwargs)

        with patch.object(publish, "put", fail_link), self.assertRaises(OSError):
            publish.cmd_launcher(args, cfg)
        self.assertFalse(latest.exists())
        publish.cmd_launcher(args, cfg)
        original = latest.read_bytes()
        stable.write_bytes(b"older")
        exe.write_bytes(b"different rebuild")
        publish.cmd_launcher(args, cfg)
        self.assertEqual(stable.read_bytes(), b"original")
        self.assertEqual(latest.read_bytes(), original)
        stable.unlink()
        publish.cmd_launcher(args, cfg)
        self.assertEqual(stable.read_bytes(), b"original")
