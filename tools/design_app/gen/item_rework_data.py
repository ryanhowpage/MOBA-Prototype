#!/usr/bin/env python3
"""Build items.json for the Item Rework sheet from a MOBA-Prototype checkout.

Usage: python3 -I item_rework_data.py <repo checkout> [out.json] [item-codex index.html for icons]
Copies every data/items/*.tres (ItemData) and data/relics/*.tres (RelicData,
keyed "relics/<file>") as text; the page parses them itself, so new items,
relics and fields show up without changing the page. Relic icons come from
art/relics/<id>.png (shrunk to 80 px WebP when Pillow is installed).
"""
import base64, io, json, re, subprocess, sys, pathlib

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

def icon_uri(png):
    raw = png.read_bytes()
    try:
        from PIL import Image
        im = Image.open(io.BytesIO(raw)).convert("RGBA")
        im.thumbnail((80, 80))
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=82)
        return "data:image/webp;base64," + base64.b64encode(buf.getvalue()).decode()
    except Exception:
        return "data:image/png;base64," + base64.b64encode(raw).decode()

for name, text in files.items():  # items the codex has no card for yet
    m = re.search(r'^id = "([^"]+)"', text, re.M)
    ident = m.group(1) if m else name.removesuffix(".tres")
    png = repo / "art" / "items" / (ident + ".png")
    if ident not in icons and png.exists():
        icons[ident] = icon_uri(png)

relics = 0
for p in sorted((repo / "data" / "relics").glob("*.tres")):
    t = p.read_text(encoding="utf-8")
    if 'script_class="RelicData"' not in t.split("\n", 1)[0]:
        continue
    files["relics/" + p.name] = t
    relics += 1
    m = re.search(r'^id = "([^"]+)"', t, re.M)
    rid = m.group(1) if m else p.stem
    png = repo / "art" / "relics" / (rid + ".png")
    if png.exists():
        icons["relic:" + rid] = icon_uri(png)

def git(*a):
    try: return subprocess.check_output(["git", "-C", str(repo), *a], text=True).strip()
    except Exception: return ""
data = {"commit": git("rev-parse", "--short=8", "HEAD"), "commit_date": git("log", "-1", "--format=%cI"),
        "files": files, "icons": icons}
out.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
print(f"{len(files) - relics} items, {relics} relics, {len(icons)} icons -> {out}")
