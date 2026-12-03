"""Build the offline seed and the raw-CDN distribution into a new directory."""
import argparse
import datetime
import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

APP = Path(__file__).resolve().parents[1]
ROOT = APP.parents[1]


def item_rows():
    schema = (ROOT / "items/item_data.gd").read_text(encoding="utf-8")
    stats = re.findall(r"@export var (\w+)", schema.split('@export_group("Stats")')[1].split('@export_group')[0])
    rows = []
    for path in sorted((ROOT / "data/items").glob("*.tres")):
        source = path.read_text(encoding="utf-8")
        if 'script_class="ItemData"' not in source.splitlines()[0]:
            continue
        resource = source.split("\n[resource]\n")[1]
        fields = dict(re.findall(r'^(\w+) = ("(?:\\.|[^"\\])*"|[^\n]*)', resource, re.M))
        def value(key, default=None):
            return json.loads(fields[key]) if key in fields else default
        if value("ward_slot", False) or value("tier") == "consumable":
            continue
        ability = value("effect", "none") != "none" or "active" in fields
        paragraphs = value("description", "").split("\n\n")
        description = "<br>".join(html.escape(p) for p in (paragraphs[1:] or paragraphs))
        rows.append(dict(id=value("id"), n=value("display_name"), t=value("tier", "component"),
                         c=value("cost", 0), s={k: value(k) for k in stats if value(k, 0)},
                         b=value("unique_group") == "boots", a=ability,
                         x=description if ability else ""))
    return rows


def copy_live_codices(out, live_ref):
    data = re.compile(r'<script id="data" type="application/json">.*?</script>', re.S)
    for page in ("item-codex", "voyager-codex"):
        relative = Path(page, "index.html")
        dev = (out / relative).read_text(encoding="utf-8")
        source = live_ref / "tools/design_app/pages" / relative if live_ref else None
        live = source.read_text(encoding="utf-8") if source and source.is_file() else dev
        # Older LIVE pages have the same data format but predate the channel selector.
        if 'src="../codex-channel.js"' not in live:
            payload = data.search(live)
            if payload is None:
                raise ValueError(f"Missing codex data in {source}")
            live = data.sub(lambda _: payload.group(), dev, count=1)
        destination = out / "live" / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(live.replace('src="../codex-channel.js"', 'src="../../codex-channel.js"'), encoding="utf-8")


def build(out, live_ref=None):
    shutil.copytree(APP / "pages", out)
    copy_live_codices(out, live_ref)
    subprocess.run([sys.executable, APP / "gen/rework_build_data.py", ROOT,
                    out / "rework/voyagers.json"], check=True)
    subprocess.run([sys.executable, APP / "gen/item_rework_data.py", ROOT,
                    out / "item-rework/items.json", out / "item-codex/index.html"], check=True)
    ledger = out / "ledger/index.html"
    source = ledger.read_text(encoding="utf-8")
    start = source.index("const ITEMS=") + len("const ITEMS=")
    _, end = json.JSONDecoder().raw_decode(source[start:])
    rows = json.dumps(item_rows(), separators=(",", ":")).replace("<", "\\u003c")
    ledger.write_text(source[:start] + rows + source[start+end:], encoding="utf-8")
    files = {}
    for path in sorted(out.rglob("*")):
        if path.is_file():
            data = path.read_bytes()
            files[path.relative_to(out).as_posix()] = dict(size=len(data), sha256=hashlib.sha256(data).hexdigest())
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    manifest = dict(commit=commit, built_at=datetime.datetime.now(datetime.timezone.utc).isoformat(), files=files)
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--live-ref", type=Path)
    args = parser.parse_args()
    build(args.out, args.live_ref)
