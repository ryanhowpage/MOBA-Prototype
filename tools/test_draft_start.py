import tempfile
import unittest
from types import SimpleNamespace

import bot_sim_draft


class DraftStart(unittest.TestCase):
    def test_empty_history(self):
        with tempfile.TemporaryDirectory() as folder:
            args = SimpleNamespace(out_dir=folder, drafts=1, seed=1, jobs=1, until=0, last_start=0)
            self.assertEqual(bot_sim_draft.continuous(args, {}, None), 0)
