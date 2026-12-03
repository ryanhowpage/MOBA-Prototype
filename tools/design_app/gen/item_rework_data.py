#!/usr/bin/env python3
"""Build items.json for the Item Rework sheet from a MOBA-Prototype checkout.

Usage: python3 -I item_rework_data.py <repo checkout> [out.json] [item-codex index.html for icons]
Copies every data/items/*.tres (ItemData) as text; the page parses them itself,
so new items and new fields show up without changing the page.
"""
import json, re, subprocess, sys, pathlib

repo = pathlib.Path(sys.argv[1])
out = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path(__file__).with_name("items.json")
files = {}
for p in sorted((repo / "data" / "items").glob("*.tres")):
    t = p.read_text(encoding="utf-8")
    if 'script_class="ItemData"' in t.split("\n", 1)[0]:
        files[p.name] = t
icons = {}
if len(sys.argv) > 3:
    s = pathlib.Path(sys.argv[3]).read_text(encoding="utf-8")
    m = re.search(r'<script id="data" type="application/json">(.*?)</script>', s, re.S)
    if m:
        icons = json.loads(m.group(1)).get("icons", {})
def git(*a):
    try: return subprocess.check_output(["git", "-C", str(repo), *a], text=True).strip()
    except Exception: return ""
data = {"commit": git("rev-parse", "--short=8", "HEAD"), "commit_date": git("log", "-1", "--format=%cI"),
        "files": files, "icons": icons}
out.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
print(f"{len(files)} items, {len(icons)} icons -> {out}")
