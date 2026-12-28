"""Windows cleanup must also cover children left by an exited step."""
import sys
import tempfile
import time
import unittest
from pathlib import Path

import run_tests


@unittest.skipUnless(sys.platform == "win32", "Windows job objects")
class WindowsCleanup(unittest.TestCase):
    def test_descendants_stop_with_step(self):
        for mode in ("timeout", "crash"):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                script = root / "parent.py"
                child = root / "child.py"
                child.write_text(
                    "import time, pathlib\n"
                    "pathlib.Path(__file__).with_suffix('.ready').touch()\n"
                    "time.sleep(2)\n"
                    "pathlib.Path(__file__).with_suffix('.escaped').touch()\n")
                script.write_text(
                    "import subprocess, sys, pathlib, time\n"
                    "child = pathlib.Path(__file__).with_name('child.py')\n"
                    "subprocess.Popen([sys.executable, str(child)])\n"
                    "while not child.with_suffix('.ready').exists(): time.sleep(.01)\n"
                    "if sys.argv[1] == 'timeout': time.sleep(5)\n"
                    "sys.exit(3)\n")
                ok, _, reason = run_tests.run_test("tree", [run_tests.py(str(script), mode)],
                                                   "", 0, root / "run.log", 1.0)
                self.assertFalse(ok)
                self.assertIn("timed out" if mode == "timeout" else "exit code 3", reason)
                self.assertTrue(child.with_suffix(".ready").exists())
                time.sleep(2.2)
                self.assertFalse(child.with_suffix(".escaped").exists())
