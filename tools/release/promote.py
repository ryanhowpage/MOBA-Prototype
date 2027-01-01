#!/usr/bin/env python3
"""Builds a promotion branch: DEV's exact files on top of main, minus the
Voyagers that are being held off LIVE. Nothing is pushed or published.

    python3 tools/release/promote.py --branch promote/dec28 --notes live-notes.json --leave-out 1215 1220

What it commits, in order:
  1. A merge commit of main and DEV that takes DEV's files whole. A plain
     `git merge` is wrong here: main already "has" the held Voyagers' first
     merge, so git would quietly leave parts of DEV out.
  2. One revert for each DEV pull request named with --leave-out: work that is
     on DEV but not meant for this patch. The next promotion takes DEV's files
     whole again, so it brings that work along by itself.
  3. The hold. Every Voyager marked `"held": true` in
     tools/accounts/progression.json loses its data, art, sounds, models,
     effects, bonds, skins, builds and NEW badge. Shared code stays exactly as
     DEV tested it: a kit script without its data file can never be picked.
     progression.json stays too, because the account service reads DEV's copy.
  4. LIVE's own protocol number (DEV's + 1) and the LIVE patch notes.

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
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROGRESSION = "tools/accounts/progression.json"
SKINS = "data/voyager_skins.json"
COSMETICS = "data/cosmetics.json"  # titles, banners and wards that come with a skin
NEW = "data/new_content.json"
BUILDS = "data/items/champion_builds.tres"
BOT_BUILDS = "data/bot_build_candidates.json"
TALENTS = "data/recommended_talents.json"
NOTES = "data/patch_notes.json"
BETA_NOTES = "data/patch_notes_beta.json"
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


def cosmetic_pattern(ids: list[str], source: str) -> str:
	skins = json.loads(source)["skins"]
	keys = [re.escape(k) for k, v in skins.items() if v["voyager"] in ids]
	return r'^\s*"(?:%s)":' % "|".join(keys) if keys else r"(?!)"


def hold(ids: list[str]) -> str:
	cosmetics = cosmetic_pattern(ids, read(SKINS))
	names = display_names(ids)
	files = own_files(ids)
	git("rm", "-q", "--", *files)
	any_id = "|".join(ids)
	cut_lines(SKINS, r'"voyager": "(%s)"' % any_id)
	cut_lines(COSMETICS, cosmetics)
	cut_lines(NEW, r'"kind": "voyager", "name": "(%s)"' % "|".join(map(re.escape, names)))
	cut_lines(BUILDS, r'^"(%s)": ' % any_id)
	for i in ids:
		cut_block(BOT_BUILDS, i)
	if (ROOT / TALENTS).exists():
		cut_lines(TALENTS, r'^\s*"(%s)": ' % any_id)
	git("add", *named_in())
	print("Held %s: removed %d files and their lines in %s." % (", ".join(names), len(files), ", ".join(named_in())))
	# An id that starts another file's name ("ion" and "ion_lance") would show up here.
	for folder, count in sorted(Counter(str(Path(f).parent) for f in files).items()):
		print("  %4d in %s" % (count, folder))
	return cosmetics


def named_in() -> list[str]:
	"""The shared data files with a line for each Voyager."""
	return [p for p in [SKINS, COSMETICS, NEW, BUILDS, BOT_BUILDS, TALENTS] if (ROOT / p).exists()]


def missing_on_dev() -> list[str]:
	"""Held Voyagers without their data. DEV must have them all: a missing one
	means main or a promotion branch was merged back into DEV."""
	return [i for i in held_ids() if not (ROOT / ("data/%s.tres" % i)).exists()]


def leftovers(ids: list[str], cosmetics: str) -> list[str]:
	"""What would still let a held Voyager show up in the LIVE game."""
	out = ["file: " + f for f in own_files(ids)]
	for path in named_in():
		pattern = cosmetics if path == COSMETICS else r"\b(%s)\b" % "|".join(ids)
		if re.search(pattern, read(path), re.I | re.M):
			out.append("still named in " + path)
	for path in [p for p in named_in() if p.endswith(".json")] + [NOTES]:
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


def commits_of(prs: list[int], dev: str, last: str) -> list[tuple[list[str], str]]:
	"""The commits (with their parents) and titles of these pull requests on DEV, newest first."""
	todo, found = [], set()
	for line in git("log", "--first-parent", "--format=%H %P\t%s", "%s..%s" % (last, dev)).splitlines():
		hashes, title = line.split("\t", 1)
		number = re.search(r"\(#(\d+)\)$|^Merge pull request #(\d+) ", title)
		if number and int(number[1] or number[2]) in prs:
			todo.append((hashes.split(), title))
			found.add(int(number[1] or number[2]))
	missing = set(prs) - found
	if missing:
		sys.exit("Not on DEV since the last promotion, so there is nothing to leave out: %s" % sorted(missing))
	return todo


def leave_out(todo: list[tuple[list[str], str]]) -> None:
	for hashes, title in todo:
		parent = ["-m", "1"] if len(hashes) > 2 else []
		subprocess.run(["git", "revert", "--no-commit", *parent, hashes[0]], cwd=ROOT, capture_output=True)
		for path in git("diff", "--name-only", "--diff-filter=U").splitlines():
			# LIVE never shows DEV's notes, and set_protocol() writes the number.
			if path == BETA_NOTES:
				git("checkout", "--ours", "--", path)
				git("add", path)
			elif path == SERVER and only_protocol_clashes():
				write(path, re.sub(r"^<<<<<<< .*?\n(.*?)^(?:\|{7} .*?^)?=======\n.*?^>>>>>>> .*?\n", r"\1", read(path), flags=re.S | re.M))
				git("add", path)
		clash = git("diff", "--name-only", "--diff-filter=U")
		if clash:
			sys.exit("Can't leave out \"%s\": later work on DEV changed the same lines in\n%s\nIf that work belongs with it, "
				"leave it out too (--leave-out takes several numbers). Start over with a new branch name after `git reset --hard`." % (title, clash))
		git("commit", "-q", "-m", "Leave out of LIVE: %s" % title)
		print("Left out: " + title)


def only_protocol_clashes() -> bool:
	"""True when nothing but the protocol number and its history clashes."""
	inside = False
	for line in read(SERVER).splitlines():
		if line.startswith(("<<<<<<< ", ">>>>>>> ")):
			inside = line.startswith("<")
		elif inside and not re.match(r"=======$|\|{7}|## |const PROTOCOL_VERSION := \d+$", line):
			return False
	return True


def set_protocol(dev: int) -> int:
	text = read(SERVER)
	patch = re.search(r'^config/version="(.*)"', read("project.godot"), re.M).group(1)
	line = "## %d: Patch %s on LIVE (main only: DEV %d minus what is held).\n" % (dev + 1, patch, dev)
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
	p.add_argument("--leave-out", nargs="+", type=int, default=[], metavar="PR", help="DEV pull requests that wait for a later patch")
	p.add_argument("--check", action="store_true", help="only look for leftovers of a hold")
	p.add_argument("--check-dev", action="store_true", help="fail if DEV lost a held Voyager (runs on pull requests to DEV)")
	a = p.parse_args()
	if a.check_dev:
		gone = missing_on_dev()
		if gone:
			sys.exit("DEV lost held Voyagers: %s. Was main or a promotion branch merged into DEV? Tests skip them, so this is the only warning." % ", ".join(gone))
		print("DEV has every held Voyager: %s." % (", ".join(held_ids()) or "none held"))
		return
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
		waiting = commits_of(a.leave_out, dev, last)
		git("checkout", "-q", "-b", a.branch, merge)
		dev_protocol = int(re.search(r"^const PROTOCOL_VERSION := (\d+)", read(SERVER), re.M).group(1))
		leave_out(waiting)
		ids = held_ids()
		if ids:
			cosmetics = hold(ids)
			git("commit", "-q", "-m", "Hold %s off LIVE" % ", ".join(ids))
		set_protocol(dev_protocol)
		if a.notes:
			add_notes(a.notes)
		git("commit", "-q", "-a", "-m", "Patch %s: LIVE protocol number and notes" % patch)
	ids = held_ids()
	if ids and a.check:
		# The held skins are already absent from this tree.
		source = subprocess.check_output(["git", "show", a.dev + ":" + SKINS], cwd=ROOT)
		cosmetics = cosmetic_pattern(ids, source.decode("utf-8"))
	left = leftovers(ids, cosmetics) if ids else []
	for l in left:
		print("LEFT BEHIND  " + l)
	if left:
		sys.exit(1)
	print("Clean: nothing of %s is left in the game." % (", ".join(ids) or "nobody"))


if __name__ == "__main__":
	main()
