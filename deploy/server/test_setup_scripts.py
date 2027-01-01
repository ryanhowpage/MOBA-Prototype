"""Check deployment scripts with fixtures only. Never start a game or install a service."""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]


class ScriptTests(unittest.TestCase):
    def test_refresh_reads_only_settings_value(self):
        script = (ROOT / "deploy/server/moba-setup-refresh.sh").read_text()
        code = script[script.index("settings="):script.index("export MOBA_FILES")]
        code = code.replace("settings=/etc/moba/update.env", "settings=update.env")
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "update.env"
            path.write_text("OTHER=ignored\nMOBA_FILES=https://files.example\n", newline="\n")
            for uid, mode, ok in [(0, "640", True), (0, "660", False), (1, "600", False)]:
                stub = 'stat() { if [[ $2 == %%u ]]; then echo %s; else echo %s; fi; }\n' % (uid, mode)
                result = subprocess.run(["bash", "-eu", "-c", stub + code + 'echo "$MOBA_FILES/${OTHER-unset}"'],
                                        cwd=folder, text=True, capture_output=True)
                self.assertEqual(result.returncode == 0, ok, result.stderr)
                if ok:
                    self.assertEqual(result.stdout.strip(), "https://files.example/unset")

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

    def test_lobby_permissions(self):
        script = (ROOT / "deploy/events/install-bracket.sh").read_text()
        code = script.split("<<'PY'\n", 1)[1].split("\nbracket = Path(", 1)[0]
        lobby_call = next(line.strip() for line in script.splitlines() if line.strip().startswith("write(lobby,"))
        namespace = {}
        exec(code.replace("os, pwd,", "os,"), namespace)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "lobby.env"
            path.write_text("INST=event\n")
            path.chmod(0o640)
            old = path.stat()
            with patch.object(os, "fchown", create=True) as owner, patch.object(
                    os, "fchmod", create=True) as mode:
                exec(lobby_call, namespace, dict(lobby=path, lt=path.read_text(), shared="value"))
                owner.assert_called_once()
                self.assertEqual(owner.call_args.args[1:], (old.st_uid, old.st_gid))
                mode.assert_called_once_with(owner.call_args.args[0], old.st_mode & 0o777)
            self.assertEqual(path.read_text(), "INST=event\nLOBBY_EVENT_KEY=value\n")
            if os.name == "posix":
                path.chmod(0o640)
                namespace["write"](path, path.read_text(), {"NEW": "updated"}, preserve=True)
                self.assertEqual(path.stat().st_mode & 0o777, 0o640)


if __name__ == "__main__":
    unittest.main()
