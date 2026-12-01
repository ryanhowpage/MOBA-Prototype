#!/usr/bin/env python3
"""Rebuilds data/patch_notes.json (the main menu's Patch Notes screen) from
the merged pull requests on main: one entry per player-facing PR, newest
first, with its number, date, merge commit and title.

    python3 tools/patch_notes_from_git.py            # rewrite the file
    python3 tools/patch_notes_from_git.py --check    # list what it would skip

Notes you wrote by hand (an entry's "notes" list) are kept when the file is
rebuilt, and so are entries with no PR number (release notes). PRs that only touch tests, tools or docs are left out (SKIP_WORDS).
Player-facing text says "Voyager", never "champion", and KIN / NRG
(Kinetic / Energy), never AD / AP (see CLAUDE.md).
Needs enough history: git fetch --depth=1000 origin main.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "patch_notes.json"
## A PR whose title has one of these is internal (tests, docs, tooling).
SKIP_WORDS = [r"\btests?\b", "smoke", "readme", "benchmark", "uid file", "in comments", "parse error",
	"retire the old root project", "is checked in", "testing setup hint in champion select",
	"uids", "remove unused code", r"combined (relay )?prime \+ delta client"]


def voyager(text: str) -> str:
	"""Player-facing wording: champion -> Voyager, Champion select -> Voyager select."""
	text = re.sub(r"\bchampions\b", "Voyagers", text, flags=re.I)
	text = re.sub(r"\bchampion\b", "Voyager", text, flags=re.I)
	text = re.sub(r"\bvoyager", "Voyager", text)
	return stat_names(text)


def stat_names(text: str) -> str:
	"""Stat names: AD -> KIN (Kinetic), AP -> NRG (Energy), after a number or alone."""
	text = re.sub(r"(?<=[0-9%] )AD\b", "KIN", text)
	text = re.sub(r"(?<=[0-9%] )AP\b", "NRG", text)
	text = re.sub(r"\bAD\b", "Kinetic", text)
	text = re.sub(r"\bAP\b", "Energy", text)
	text = re.sub(r"(?<!auto-)\battack damage\b", "Kinetic", text, flags=re.I)
	return re.sub(r"\bability power\b", "Energy", text, flags=re.I)


def merged_prs(ref: str) -> list:
	log = subprocess.run(["git", "-C", str(ROOT), "log", ref, "--merges", "--date=short",
		"--format=%h%x1f%ad%x1f%s%x1f%b%x1e"], capture_output=True, text=True, check=True).stdout
	out = []
	for rec in log.split("\x1e"):
		parts = rec.strip().split("\x1f")
		if len(parts) < 4:
			continue
		commit, date, subject, body = parts
		m = re.match(r"Merge pull request #(\d+) from \S+?/(\S+)", subject)
		if not m:
			continue
		title = body.strip().splitlines()[0].strip() if body.strip() else m.group(2).replace("-", " ")
		out.append({"pr": int(m.group(1)), "date": date, "commit": commit, "title": title, "branch": m.group(2)})
	return out


def main() -> None:
	keep = {}
	# Entries with no PR (a release's written notes, see
	# tools/patch_notes_release.py) are kept as they are.
	handwritten = []
	if OUT.exists():
		for e in json.loads(OUT.read_text(encoding="utf-8")).get("entries", []):
			if not e.get("pr"):
				handwritten.append(e)
			elif e.get("notes"):
				keep[e.get("pr")] = e["notes"]
	entries, skipped, seen = [], [], set()
	for pr in sorted(merged_prs("origin/main" if "--local" not in sys.argv else "HEAD"), key=lambda p: p["pr"]):
		low = (pr["title"] + " " + pr["branch"]).lower()
		if any(re.search(w, low) for w in SKIP_WORDS):
			skipped.append(pr)
			continue
		# The same change merged twice (once for the old 3v3v3 client): keep one.
		base = re.sub(r"\s*\((3v3v3|combined client)[^)]*\)|^(3v3v3|combined client):\s*", "", pr["title"], flags=re.I).lower()
		if base in seen:
			skipped.append(pr)
			continue
		seen.add(base)
		entries.append({"pr": pr["pr"], "date": pr["date"], "commit": pr["commit"],
			"title": voyager(pr["title"]), "notes": keep.get(pr["pr"], [])})
	entries.sort(key=lambda e: e["pr"], reverse=True)
	if "--check" in sys.argv:
		for pr in skipped:
			print("skip #%d %s" % (pr["pr"], pr["title"]))
		print("%d entries, %d skipped" % (len(entries), len(skipped)))
		return
	data = {"title": "Patch notes", "entries": handwritten + entries}
	OUT.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
	print("wrote %d entries to %s" % (len(entries), OUT.relative_to(ROOT)))


if __name__ == "__main__":
	main()
