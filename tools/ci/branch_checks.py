#!/usr/bin/env python3
"""Turns the results of a Branch checks run (.github/workflows/branch-checks.yml)
into one commit status line and a readable list of failures.

    python3 tools/ci/branch_checks.py plan "models"            # prints job settings
    python3 tools/ci/branch_checks.py report <folder> <jobs> <tests result> "<test names>"

`report` reads the results.json that tools/ci/run_tests.py wrote for each job
(<folder>/test-logs-shard-N/), checks that every job finished and every named
test ran, prints each failed test with its FAIL lines, and writes `state` and
`description` for the commit status to $GITHUB_OUTPUT.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path, PureWindowsPath

# The checks that cover every Voyager's model: mesh, body, colors, animations
# and portraits. A model thread asks for these as "models".
MODELS = [
	"sculpted_body_smoke", "voyager_colors_smoke", "voyager_anims_smoke",
	"voyager_motion_smoke", "voyager_moments_smoke",
	"voyager_cast_overlap_smoke", "light_voyagers_smoke", "portraits_smoke",
	"voyager_skins_smoke",
]
ALL_SHARDS = 6
MAX_DESCRIPTION = 140  # GitHub's limit for a commit status


def plan(request: str) -> dict[str, str]:
	"""Job settings for a request: "models", "all", or test names. `context`
	names the commit status, so a short run never overwrites a longer one's."""
	words = request.replace(",", " ").split() or ["models"]
	for word in words:
		if not re.fullmatch(r"[A-Za-z0-9_]+", word):
			raise SystemExit("Not a test name: %r" % word)
	if words == ["all"]:
		return {"only": "", "shards": json.dumps(list(range(1, ALL_SHARDS + 1))), "count": str(ALL_SHARDS),
			"context": "Branch checks (all)"}
	names: list[str] = []
	for word in words:
		if word == "all":
			raise SystemExit('"all" cannot be combined with test names')
		names += MODELS if word == "models" else [word]
	return {"only": " ".join(dict.fromkeys(names)), "shards": "[1]", "count": "1",
		"context": "Branch checks (%s)" % " ".join(words)[:100]}


def report(folder: Path, shards: int, tests_result: str, only: str) -> tuple[str, str, str]:
	"""Returns (state, one-line description, full text)."""
	results: dict[str, dict] = {}
	where: dict[str, Path] = {}
	finished = 0
	for i in range(1, shards + 1):
		f = folder / ("test-logs-shard-%d" % i) / "results.json"
		try:
			found = json.loads(f.read_text())
			for r in found.values():
				r["ok"], r["flaky"], r["attempts"][-1]["reason"], r["attempts"][-1]["log"]
		except (OSError, ValueError, KeyError, IndexError, TypeError, AttributeError):
			continue
		if found:
			finished += 1
		for name, r in found.items():
			results[name] = r
			where[name] = f.parent
	missing = sorted(set(only.split()) - set(results))
	failed = sorted(n for n, r in results.items() if not r["ok"])
	flaky = sorted(n for n, r in results.items() if r["flaky"])
	text: list[str] = []
	for name in failed:
		last = results[name]["attempts"][-1]
		text.append("FAILED %s: %s" % (name, last["reason"]))
		log = where[name] / PureWindowsPath(last["log"]).name
		if log.exists():
			lines = log.read_text(errors="replace").splitlines()
			hits = [l for l in lines if l.startswith("FAIL") or "SCRIPT ERROR" in l or "ERROR:" in l]
			text += ["    " + l for l in (hits or lines)[-30:]]
	for name in flaky:
		text.append("FLAKY %s: failed once, passed on the retry" % name)
	passed = len(results) - len(failed)
	if finished < shards or missing:
		state = "error"
		line = "Did not finish: results from %d of %d jobs" % (finished, shards)
		if failed:
			line += "; failed: " + ", ".join(failed)
		if missing:
			line += "; did not run: " + ", ".join(missing)
	elif failed:
		state = "failure"
		line = "%d passed, %d failed: %s" % (passed, len(failed), ", ".join(failed))
	elif tests_result != "success":
		state = "error"
		line = "%d passed, but a test job ended with: %s" % (passed, tests_result)
	else:
		state = "success"
		line = "%d passed" % passed
	text.append(line)
	if len(line) > MAX_DESCRIPTION:
		line = line[:MAX_DESCRIPTION - 3] + "..."
	return state, line, "\n".join(text)


def output(values: dict[str, str]) -> None:
	path = os.environ.get("GITHUB_OUTPUT")
	if path:
		with open(path, "a") as f:
			for key, value in values.items():
				f.write("%s=%s\n" % (key, value))


def main(argv: list[str]) -> int:
	if len(argv) == 2 and argv[0] == "plan":
		values = plan(argv[1])
		output(values)
		print(json.dumps(values))
		return 0
	if len(argv) == 5 and argv[0] == "report":
		state, line, text = report(Path(argv[1]), int(argv[2]), argv[3], argv[4])
		output({"state": state, "description": line})
		print(text)
		return 0
	print(__doc__)
	return 2


if __name__ == "__main__":
	sys.exit(main(sys.argv[1:]))
