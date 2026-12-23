#!/usr/bin/env python3
"""Builds a promotion branch: DEV's exact files on top of main, minus the
Voyagers that are being held off LIVE. Nothing is pushed or published.

    python3 tools/release/promote.py --branch promote/dec28 --notes live-notes.json

What it commits, in order:
  1. A merge commit of main and DEV that takes DEV's files whole. A plain
     `git merge` is wrong here: main already "has" the held Voyagers' first
     merge, so git would quietly leave parts of DEV out.
  2. The hold. Every Voyager marked `"held": true` in
     tools/accounts/progression.json loses its data, art, sounds, models,
     effects, bonds, skins, builds and NEW badge. Shared code stays exactly as
     DEV tested it: a kit script without its data file can never be picked.
     progression.json stays too, because the account service reads DEV's copy.
  3. LIVE's own protocol number (DEV's + 1) and the LIVE patch notes.

NEVER merge the branch, or main, back into DEV: the hold would delete the
held Voyagers there. When they ship, remove their "held" marks on DEV first.

`--check` looks at the files as they are and says what a hold left behind.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROGRESSION = "tools/accounts/progression.json"
SKINS = "data/voyager_skins.json"
NEW = "data/new_content.json"
BUILDS = "data/items/champion_builds.tres"
BOT_BUILDS = "data/bot_build_candidates.json"
NOTES = "data/patch_notes.json"
SERVER = "net/dedicated_server.gd"
# Where a held Voyager's own files live. abilities/<id>_kit.gd stays: shared
# code names those classes.
FOLDERS = ["data", "art", "audio", "entities/models", "visuals/fx_kits", "tests"]


def git(*args: str) -> str:
	return subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()


def read(path: str) -> str:
	return (ROOT / path).read_text(encoding="utf-8")


def write(path: str, text: str) -> None:
	with open(ROOT / path, "w", encoding="utf-8", newline="") as f:
		f.write(text)


def held_ids() -> list[str]:
	return [v["id"] for v in json.loads(read(PROGRESSION))["voyagers"] if v.get("held")]


def own_files(ids: list[str]) -> list[str]:
	"""Files named after a held Voyager, and the bonds that need one."""
	name = re.compile(r"(^|/)(%s)([_.][^/]*)?$" % "|".join(ids))
	files = [f for f in git("ls-files", *FOLDERS).splitlines() if name.search(f)]
	data = re.compile(r'res://data/(%s)\.tres"' % "|".join(ids))
	files += [f for f in git("ls-files", "data/synergies").splitlines() if (ROOT / f).exists() and data.search(read(f))]
	return sorted(set(files))


def cut_lines(path: str, pattern: str) -> int:
	"""Removes the lines that match, and a comma left dangling at the end of a list."""
	text = read(path)
	kept = [l for l in text.splitlines(keepends=True) if not re.search(pattern, l)]
	new = re.sub(r",(\s*[\]}])", r"\1", "".join(kept)) if path.endswith(".json") else "".join(kept)
	write(path, new)
	return text.count("\n") - new.count("\n")


def cut_block(path: str, key: str) -> None:
	"""Removes a top-level `  "key": [ ... ],` block from an indented JSON file."""
	text = read(path)
	new = re.sub(r'^  "%s": \[\n.*?^  \],?\n' % re.escape(key), "", text, flags=re.S | re.M)
	write(path, re.sub(r",(\s*\}\s*)$", r"\1", new))


def display_names(ids: list[str]) -> list[str]:
	return [re.search(r'^display_name = "(.*)"', read("data/%s.tres" % i).split("[resource]")[-1], re.M).group(1) for i in ids]


def hold(ids: list[str]) -> None:
	names = display_names(ids)
	files = own_files(ids)
	git("rm", "-q", "--", *files)
	any_id = "|".join(ids)
	cut_lines(SKINS, r'"voyager": "(%s)"' % any_id)
	cut_lines(NEW, r'"kind": "voyager", "name": "(%s)"' % "|".join(map(re.escape, names)))
	cut_lines(BUILDS, r'^"(%s)": ' % any_id)
	for i in ids:
		cut_block(BOT_BUILDS, i)
	git("add", SKINS, NEW, BUILDS, BOT_BUILDS)
	print("Held %s: removed %d files and their lines in %s." % (", ".join(names), len(files), ", ".join([SKINS, NEW, BUILDS, BOT_BUILDS])))


def leftovers(ids: list[str]) -> list[str]:
	"""What would still let a held Voyager show up in the LIVE game."""
	out = ["file: " + f for f in own_files(ids)]
	for path in [SKINS, NEW, BUILDS, BOT_BUILDS]:
		if re.search(r"\b(%s)\b" % "|".join(ids), read(path), re.I):
			out.append("still named in " + path)
	for path in [SKINS, NEW, BOT_BUILDS, NOTES]:
		json.loads(read(path))
	for f in git("ls-files", "data", "map", "items", "*.tscn").splitlines():
		if f.endswith((".tres", ".tscn", ".cfg")) and (ROOT / f).exists() and re.search(r"res://[^\"]*/(%s)[_.]" % "|".join(ids), read(f)):
			out.append("loads a removed file: " + f)
	# Plain names in the newest LIVE notes: players would read about them.
	entries = json.loads(read(NOTES))["entries"]
	for e in entries:
		if e.get("patch") == entries[0].get("patch") and re.search(r"\b(%s)\b" % "|".join(ids), json.dumps(e), re.I):
			out.append("named in the LIVE notes: " + e["title"])
	return out


def set_protocol() -> int:
	text = read(SERVER)
	dev = int(re.search(r"^const PROTOCOL_VERSION := (\d+)", text, re.M).group(1))
	patch = re.search(r'^config/version="(.*)"', read("project.godot"), re.M).group(1)
	line = "## %d: Patch %s on LIVE (main only: DEV %d without the held Voyagers).\n" % (dev + 1, patch, dev)
	write(SERVER, re.sub(r"^const PROTOCOL_VERSION := \d+", line + "const PROTOCOL_VERSION := %d" % (dev + 1), text, flags=re.M))
	print("LIVE speaks protocol %d (DEV has %d; its follow-up PR must go to %d)." % (dev + 1, dev, dev + 2))
	return dev + 1


def add_notes(path: str) -> None:
	new = json.loads(Path(path).read_text(encoding="utf-8"))["entries"]
	notes = json.loads(read(NOTES))
	patch = re.search(r'^config/version="(.*)"', read("project.godot"), re.M).group(1)
	wrong = {e.get("patch") for e in new} - {patch}
	if wrong:
		sys.exit("The notes say patch %s, but this is Patch %s." % (", ".join(map(str, wrong)), patch))
	notes["entries"] = new + [e for e in notes["entries"] if e.get("patch") != patch]
	write(NOTES, json.dumps(notes, indent="\t", ensure_ascii=False) + "\n")
	print("Added %d LIVE notes entries for Patch %s." % (len(new), patch))


def main() -> None:
	p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	p.add_argument("--branch", help="branch to create (must not exist)")
	p.add_argument("--dev", default="origin/beta/nebula-touched", help="DEV commit to promote")
	p.add_argument("--main", default="origin/main")
	p.add_argument("--notes", help="JSON file with the LIVE notes entries")
	p.add_argument("--check", action="store_true", help="only look for leftovers of a hold")
	a = p.parse_args()
	if not a.check:
		if not a.branch:
			p.error("--branch is required")
		if git("status", "--porcelain", "--untracked-files=no"):
			sys.exit("There are uncommitted changes here; commit or stash them first.")
		dev, main_ = git("rev-parse", a.dev), git("rev-parse", a.main)
		patch = re.search(r'^config/version="(.*)"', git("show", dev + ":project.godot"), re.M).group(1)
		# Commits made straight on main since the last promotion must be on DEV too.
		last = git("log", "-1", "--first-parent", "--format=%H", "--grep=^Promote DEV to main", main_)
		for c in git("log", "--format=%h %s", "%s..%s" % (last, main_)).splitlines():
			print("On main since the last promotion, check DEV has it: " + c)
		merge = git("commit-tree", dev + "^{tree}", "-p", main_, "-p", dev, "-m", "Merge DEV %s into main for Patch %s" % (dev[:8], patch))
		git("checkout", "-q", "-b", a.branch, merge)
		ids = held_ids()
		if ids:
			hold(ids)
			git("commit", "-q", "-m", "Hold %s off LIVE" % ", ".join(ids))
		set_protocol()
		if a.notes:
			add_notes(a.notes)
		git("commit", "-q", "-a", "-m", "Patch %s: LIVE protocol number and notes" % patch)
	ids = held_ids()
	left = leftovers(ids) if ids else []
	for l in left:
		print("LEFT BEHIND  " + l)
	if left:
		sys.exit(1)
	print("Clean: nothing of %s is left in the game." % (", ".join(ids) or "nobody"))


if __name__ == "__main__":
	main()
