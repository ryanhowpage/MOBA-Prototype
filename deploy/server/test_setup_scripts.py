"""Check deployment scripts with fixtures only. Never start a game or install a service."""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]


class ScriptTests(unittest.TestCase):
    def test_capacity(self):
        script = (ROOT / "tools/loadtest/server_capacity.sh").read_text()
        launch = script.split("launch([", 1)[1].split("], log)", 1)[0]
        self.assertIn('"--tick-rate=60"', launch)
        check = next(line for line in script.splitlines() if "passed = passed and" in line)
        expression = check.split("=", 1)[1].strip()
        for p99, expected in [(12.5, True), (12.51, False)]:
            self.assertEqual(eval(expression, dict(passed=True, p99=[p99], slow_pct=0)), expected)


if __name__ == "__main__":
    unittest.main()
