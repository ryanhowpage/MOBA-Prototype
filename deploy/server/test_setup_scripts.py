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

    def test_net_bytes(self):
        script = (ROOT / "deploy/server/playtest-monitor.sh").read_text()
        func = next(line for line in script.splitlines() if line.startswith("net_bytes()"))
        rows = ["header", "header"]
        for name in ("    lo", "  eth0", "enp1s0"):
            rows.append(f"{name}: 5000000 4000 0 0 0 0 0 0 9000000 7000 0 0 0 0 0 0")
        result = subprocess.run(["bash", "-c", func.replace("/proc/net/dev", "") + "\nnet_bytes"],
                                input="\n".join(rows) + "\n", text=True, capture_output=True, check=True)
        self.assertEqual(result.stdout.split(), ["10000000", "18000000"])


if __name__ == "__main__":
    unittest.main()
