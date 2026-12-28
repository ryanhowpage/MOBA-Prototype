#!/usr/bin/env python3
"""Rebuild voyagers.json for the Voyager Rework sheet from a MOBA-Prototype checkout.

Usage: python3 -I rework_build_data.py <repo checkout on beta/nebula-touched> [out.json] [--snapshot dev.json]

--snapshot adds the in-game ability and passive text (with numbers) from the
game data that gen/dump_codex.gd exports as "tips", so every Voyager gets an ability summary, not
only the ones in the docs table.

It copies every data/*.tres whose script_class is ChampionData (minus the long
lore/backstory text, which the sheet does not show) plus the Voyager
table rows from docs/design/voyagers-and-match.md (the "readme" key keeps its
name so the page reads older snapshots). All parsing happens in the page itself, so new Voyagers and new
fields appear without changing the page. Republish only voyagers.json.
"""
import json, re, sys, pathlib

args = sys.argv[1:]
voyagers = {}
if "--snapshot" in args:
    i = args.index("--snapshot"); voyagers = json.loads(pathlib.Path(args[i+1]).read_text(encoding="utf-8"))["voyagers"]; del args[i:i+2]
repo = pathlib.Path(args[0])
out = pathlib.Path(args[1] if len(args) > 1 else pathlib.Path(__file__).with_name("voyagers.json"))
files = {}
for p in sorted((repo / "data").glob("*.tres")):
    t = p.read_text(encoding="utf-8")
    if 'script_class="ChampionData"' not in t.split("\n", 1)[0]:
        continue
    # drop top-level lore/backstory (possibly multi-line strings) inside [resource]
    head, sep, res = t.partition("\n[resource]\n")
    res = re.sub(r'^(lore|backstory) = ".*?(?<!\\)"\n', "", res, flags=re.S | re.M)
    files[p.name] = head + sep + res
readme = [l for l in (repo / "docs" / "design" / "voyagers-and-match.md").read_text(encoding="utf-8").splitlines() if l.startswith("| ")]
data = {
    "source": "ryanhowpage/MOBA-Prototype@beta/nebula-touched",
    "files": files,
    "readme": readme,
}
tips = {}
for ident, card in voyagers.items():
    row = {}
    for ab in card["ab"]:
        if ab["name"] and ab["text"]:
            row[ab["name"].lower()] = ab["text"]
        alt = ab.get("alt")
        if alt and alt["name"] and alt["text"]:
            row.setdefault(alt["name"].lower(), alt["text"])
    pas = card["pas"]
    if pas and pas["name"] and pas["text"]:
        row["passive:" + pas["name"].lower()] = pas["text"]
    if row:
        tips[ident] = row
data["tips"] = tips
out.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
print(f"{len(files)} Voyagers, {len(readme)} README rows, {len(tips)} tip sets -> {out} ({out.stat().st_size//1024} KB)")
