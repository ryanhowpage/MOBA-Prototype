import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch


class CheckpointTests(unittest.TestCase):
    def test_export_fallback(self):
        from runpy import run_path
        ppo = Mock()
        with patch.dict(sys.modules, torch=Mock(), stable_baselines3=Mock(PPO=ppo), lane_env=Mock()):
            load = run_path(str(Path(__file__).with_name("export_lane_policy.py")))["load_checkpoint"]
        with tempfile.TemporaryDirectory() as folder:
            latest = Path(folder) / "latest.zip"
            previous = Path(folder) / "previous.zip"
            previous.touch()
            ppo.load.side_effect = ["new", ValueError("damaged"), "old", ValueError("damaged")]
            self.assertEqual(load(latest, previous), "new")
            self.assertEqual(load(latest, previous), "old")
            ppo.load.assert_called_with(previous, device="cpu")
            with self.assertRaises(ValueError):
                load(latest, None)
