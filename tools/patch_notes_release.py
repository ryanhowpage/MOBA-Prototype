#!/usr/bin/env python3
"""Copies a release's player-facing notes into data/patch_notes.json (the
main client's Patch Notes screen) and writes a Markdown copy for review.

    python3 tools/patch_notes_release.py docs/patch_notes/sunday_2026-12-06.json
    python3 tools/patch_notes_release.py docs/patch_notes/sunday_2026-12-06.json --check

The release file is {"date": "2026-12-06", "entries": [{"title", "notes"}]}.
Its entries go in at the top of data/patch_notes.json, each tagged with
"release" (the date) and "order" (its place in the release, so the screen
keeps them in the written order). Running it again replaces that release's
entries, so to add a late item, edit the release file and rerun. --check
only reports problems (BETA in player text, missing titles) and exits 1.
Standard library only.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "patch_notes.json"


def problems(release: dict) -> list:
	out = []
	if len(str(release.get("date", ""))) != 10:
		out.append("release has no yyyy-mm-dd date")
	for i, e in enumerate(release.get("entries", [])):
		if not str(e.get("title", "")).strip():
			out.append("entry %d has no title" % i)
		for text in [e.get("title", "")] + list(e.get("notes", [])):
			if "BETA" in text or "Beta" in text:
				out.append("entry %d says BETA (players see DEV): %s" % (i, text[:80]))
			if "champion" in text.lower():
				out.append("entry %d says champion (players see Voyager): %s" % (i, text[:80]))
	return out


def main() -> int:
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	if len(args) != 1:
		print(__doc__)
		return 2
	src = Path(args[0])
	release = json.loads(src.read_text(encoding="utf-8"))
	bad = problems(release)
	for b in bad:
		print("PROBLEM:", b)
	if bad or "--check" in sys.argv:
		return 1 if bad else 0
	date = release["date"]
	data = json.loads(OUT.read_text(encoding="utf-8"))
	kept = [e for e in data["entries"] if e.get("release") != date]
	new = []
	for i, e in enumerate(release["entries"]):
		new.append({"date": date, "release": date, "order": i + 1,
			"title": e["title"], "notes": list(e.get("notes", []))})
	data["entries"] = new + kept
	OUT.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")

	md = ["# Patch notes, %s" % date, ""]
	for e in new:
		md += ["## " + e["title"], ""] + ["- " + n for n in e["notes"]] + [""]
	(src.parent / ("%s.md" % date)).write_text("\n".join(md), encoding="utf-8")
	print("Wrote %d entries (%d lines) for %s into %s" % (len(new), sum(len(e["notes"]) for e in new), date, OUT.relative_to(ROOT)))
	return 0


if __name__ == "__main__":
	sys.exit(main())
