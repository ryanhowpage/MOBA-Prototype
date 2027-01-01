import json
import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import promote


class HoldTests(unittest.TestCase):
	def test_exact_skin_keys(self):
		skins = {"comet_red": {"voyager": "comet"}, "comet_run": {"voyager": "runner"}}
		pattern = promote.cosmetic_pattern(["comet"], json.dumps({"skins": skins}))
		with tempfile.TemporaryDirectory() as folder, patch.object(promote, "ROOT", Path(folder)):
			path = Path(folder) / "styles.json"
			path.write_text(json.dumps({"titles": {"comet_red": 1, "comet_run": 2}}, indent=2))
			self.assertRegex(path.read_text(), re.compile(pattern, re.M))
			self.assertEqual(promote.cut_lines(path.name, pattern), 1)
			self.assertEqual(json.loads(path.read_text()), {"titles": {"comet_run": 2}})
			self.assertNotRegex(path.read_text(), re.compile(pattern, re.M))
