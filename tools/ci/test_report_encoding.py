import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

from ci import run_tests as runner


class ReportEncoding(unittest.TestCase):
    def test_windows_retry(self):
        with tempfile.TemporaryDirectory() as folder:
            summary = Path(folder) / "summary"
            def attempt(name, steps, godot, port, log, timeout):
                return "retry" in log.name, 1, "bad byte " + chr(0xfffd)
            with patch.dict(os.environ, GITHUB_STEP_SUMMARY=str(summary)), \
                    patch.object(sys, "argv", ["runner", "--logs", folder]), \
                    patch.object(runner, "all_tests", return_value={"sample": []}), \
                    patch.object(runner, "run_test", attempt), patch.object(runner, "print_skips"), \
                    patch.object(runner, "open", side_effect=lambda *a, **kw: open(*a, **{"encoding": "cp1252", **kw})):
                self.assertEqual(runner.main(), 0)
            self.assertIn("bad byte " + chr(0xfffd), summary.read_text(encoding="utf-8"))
