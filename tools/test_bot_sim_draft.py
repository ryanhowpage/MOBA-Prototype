import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import bot_sim_draft as draft


class DraftPoolTests(unittest.TestCase):
    def test_resume_refreshes_pool_and_keeps_history(self):
        state = draft.new_state(["kept", "removed"])
        state["strength"]["kept"] = 0.1
        state["totals"]["duo"]["kept|removed"] = [1, 2]
        state["totals"]["vs"]["removed|kept"] = [1, 2]
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "draft_state.json").write_text(json.dumps(state))
            with patch("sys.argv", ["draft", "--out-dir", folder, "--until", "1"]), \
                    patch.object(draft, "voyagers", return_value=["added", "kept"]), \
                    patch.object(draft, "continuous") as run:
                draft.main()
            resumed = run.call_args.args[1]
            self.assertEqual(resumed["pool"], ["added", "kept"])
            self.assertEqual(resumed["strength"]["added"], 0.0)
            self.assertEqual(resumed["strength"]["kept"], 0.1)
            draft.update(resumed)
            self.assertEqual(resumed["totals"], state["totals"])
