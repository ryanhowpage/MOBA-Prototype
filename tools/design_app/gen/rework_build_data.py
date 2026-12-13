#!/usr/bin/env python3
"""Rebuild voyagers.json for the Voyager Rework sheet from a MOBA-Prototype checkout.

Usage: python3 -I rework_build_data.py <repo checkout on beta/nebula-touched> [out.json] [--codex voyager-codex/index.html] [--pending BRANCH FILE.tres ...]

--codex adds the in-game ability and passive text (with numbers) from the
Voyager codex page as "tips", so every Voyager gets an ability summary, not
only the ones in the docs table.

--pending overlays a Voyager file from a branch not yet merged to DEV (fetches it
with git) and the sheet marks that Voyager "pending DEV". Drop it once merged.

It copies every data/*.tres whose script_class is ChampionData (minus the long
lore/backstory text, which the sheet does not show) plus the Voyager
table rows from docs/design/voyagers-and-match.md (the "readme" key keeps its
name so the page reads older snapshots). All parsing happens in the page itself, so new Voyagers and new
fields appear without changing the page. Republish only voyagers.json.
"""
import json, re, subprocess, sys, pathlib, datetime

args = sys.argv[1:]
pend_args = []
codex = None
if "--codex" in args:
    i = args.index("--codex"); codex = pathlib.Path(args[i+1]); del args[i:i+2]
if "--pending" in args:
    i = args.index("--pending"); pend_args = args[i+1:]; args = args[:i]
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
def git(*a):
    try: return subprocess.check_output(["git", "-C", str(repo), *a], text=True).strip()
    except Exception: return ""
pending = {}
for j in range(0, len(pend_args) - 1, 2):
    br, fn = pend_args[j], pend_args[j+1]
    subprocess.run(["git", "-C", str(repo), "fetch", "-q", "--depth", "1", "origin", br], check=True)
    t = subprocess.check_output(["git", "-C", str(repo), "show", "FETCH_HEAD:data/" + fn], text=True)
    head, sep, res = t.partition("\n[resource]\n")
    files[fn] = head + sep + re.sub(r'^(lore|backstory) = ".*?(?<!\\)"\n', "", res, flags=re.S | re.M)
    pending[fn] = {"branch": br, "commit": subprocess.check_output(["git", "-C", str(repo), "rev-parse", "--short", "FETCH_HEAD"], text=True).strip()}
data = {
    "source": "ryanhowpage/MOBA-Prototype@beta/nebula-touched",
    "commit": git("rev-parse", "--short", "HEAD"),
    "commit_date": git("log", "-1", "--format=%cI"),
    "built": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
    "files": files,
    "readme": readme,
    "pending": pending,
}
tips = {}
if codex and codex.is_file():
    m = re.search(r'<script id="data" type="application/json">(.*?)</script>', codex.read_text(encoding="utf-8"), re.S)
    for card in (json.loads(m.group(1)).get("v", []) if m else []):
        row = {}
        for ab in card.get("ab") or []:
            if ab.get("name") and ab.get("text"):
                row[ab["name"].lower()] = ab["text"]
            alt = ab.get("alt") or {}
            if alt.get("name") and alt.get("text"):
                row.setdefault(alt["name"].lower(), alt["text"])
        pas = card.get("pas") or {}
        if pas.get("name") and pas.get("text"):
            row["passive:" + pas["name"].lower()] = pas["text"]
        if row:
            tips[card["id"]] = row
data["tips"] = tips
# planned (unbuilt) Voyagers: overlay planned/*.tres, labelled by planned/planned.json
pdir = pathlib.Path(__file__).with_name("planned")
if (pdir / "planned.json").exists():
    meta = json.loads((pdir / "planned.json").read_text(encoding="utf-8"))
    for fn in meta:
        files[fn] = (pdir / fn).read_text(encoding="utf-8")
    data["planned"] = meta
out.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
print(f"{len(files)} Voyagers, {len(readme)} README rows, {len(tips)} codex tip sets, commit {data['commit']} -> {out} ({out.stat().st_size//1024} KB)")
