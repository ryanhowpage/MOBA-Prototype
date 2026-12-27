"""Build the offline seed and the raw-CDN distribution into a new directory."""
import argparse
import base64
import datetime
import functools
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


def copy_live_codices(out, live_ref, refresh_live_items=False):
    data = re.compile(r'<script id="data" type="application/json">.*?</script>', re.S)
    for page in ("item-codex", "voyager-codex"):
        relative = Path(page, "index.html")
        dev = (out / relative).read_text(encoding="utf-8")
        source = live_ref / "tools/design_app/pages" / relative if live_ref else None
        live = source.read_text(encoding="utf-8") if source and source.is_file() else dev
        # Use the current item footer when rendering snapshot metadata from LIVE.
        if (page == "item-codex" and refresh_live_items) or 'src="../codex-channel.js"' not in live:
            payload = data.search(live)
            if payload is None:
                raise ValueError(f"Missing codex data in {source}")
            live = data.sub(lambda _: payload.group(), dev, count=1)
        destination = out / "live" / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        for script in ("codex-channel.js", "theme/build.js"):
            live = live.replace(f'src="../{script}"', f'src="../../{script}"')
        destination.write_text(live, encoding="utf-8")


def merge_voyager(card, row):
    card.update({key: row[key] for key in ("n", "st", "tal", "title", "desc", "lore", "back",
                                           "role", "col", "cls", "fac", "prof")})
    passive = row["pas"]
    card["pas"] = {**(card.get("pas") or {}), **passive} if passive else None
    old = {a["key"]: a for a in card.get("ab", [])}
    card["ab"] = []
    for ability in row["ab"]:
        merged = old.get(ability["key"], {}).copy()
        alt = merged.pop("alt", {})
        merged.update(ability)
        if "alt" in ability:
            merged["alt"] = {**alt, **ability["alt"]}
        card["ab"].append(merged)


# Embedded art sizes (px). Pages ship every picture inline, so keep them small.
PORTRAIT_SIZE = {"voyager-codex": 128, "build-creator": 72}
ABILITY_SIZE = 64
ITEM_SIZE = 80


@functools.cache  # Several pages use the same pictures.
def encode_png(path, size):
    """PNG as a data URI, shrunk to size px WebP when Pillow is installed (raw PNG otherwise)."""
    raw = path.read_bytes()
    try:
        from PIL import Image
        import io
        image = Image.open(io.BytesIO(raw))
        image = image.convert("RGBA" if "A" in image.getbands() or "transparency" in image.info else "RGB")
        image.thumbnail((size, size), Image.LANCZOS)
        buffer = io.BytesIO()
        image.save(buffer, "WEBP", quality=82, method=6)
        return "data:image/webp;base64," + base64.b64encode(buffer.getvalue()).decode()
    except ImportError:
        return "data:image/png;base64," + base64.b64encode(raw).decode()


def art_uri(*names, size=128):
    """First existing PNG under art/ as a data URI, or "" when none exists."""
    for name in names:
        path = ROOT / "art" / f"{name}.png"
        if path.is_file():
            return encode_png(path, size)
    return ""


def fill_voyager_art(card, portrait_size=128, replace=True):
    """Portrait, passive and ability icons from the DEV art folders.

    replace=True swaps in DEV's file even over an embedded copy, so redrawn art
    (the Lit Hull portraits and icons) reaches the DEV pages; replace=False only
    fills pictures a card lacks (LIVE codex copies keep their own art). A picture
    with no DEV file keeps its embedded copy either way."""
    ident = card["id"]

    def pick(old, *names, size):
        return old if old and not replace else (art_uri(*names, size=size) or old or "")

    card["por"] = pick(card.get("por"), f"portraits/{ident}", f"portraits_broadcast/{ident}", size=portrait_size)
    if card.get("pas"):
        card["pas"]["icon"] = pick(card["pas"].get("icon"), f"abilities/{ident}_passive", size=ABILITY_SIZE)
    for ability in card.get("ab", []):
        key = str(ability.get("key", "")).lower()
        if key:
            ability["icon"] = pick(ability.get("icon"), f"abilities/{ident}_{key}", f"abilities/{ident}_{key}1",
                                   size=ABILITY_SIZE)


def page_data(path):
    source = path.read_text(encoding="utf-8")
    marker = '<script id="data" type="application/json">'
    start = source.index(marker) + len(marker)
    end = source.index("</script>", start)
    return source, start, end, json.loads(source[start:end])


def save_page_data(path, source, start, end, page):
    data = json.dumps(page, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    path.write_text(source[:start] + data + source[end:], encoding="utf-8")


def refresh_art(out):
    """Voyager Codex, Item Codex and Build Creator: swap in the current DEV portraits and icons.

    Runs on every build (with or without game-data snapshots). The LIVE codex copies under
    live/ keep their own art."""
    for page, key in (("voyager-codex", "v"), ("build-creator", "voy")):
        path = out / page / "index.html"
        source, start, end, data = page_data(path)
        for card in data[key]:
            fill_voyager_art(card, PORTRAIT_SIZE[page])
        if "icons" in data:
            refresh_item_icons(data["icons"], data.get("items", []))
        save_page_data(path, source, start, end, data)
    path = out / "item-codex" / "index.html"
    source, start, end, data = page_data(path)
    refresh_item_icons(data["icons"], data.get("items", []))
    save_page_data(path, source, start, end, data)


def refresh_review_art(out):
    """Voyager And Item Review: the ability icons of every kit."""
    path = out / "review" / "index.html"
    source, start, end, data = page_data(path)
    for card in data["v"]:
        portrait = card.get("por")
        fill_voyager_art(card)
        card["por"] = portrait  # The weekly rebuild already picked it.
    save_page_data(path, source, start, end, data)


def rework_icons(path):
    """Voyager Rework Sheet: passive and ability icons next to voyagers.json, by "<Voyager file>_<key>".

    A file of its own, so a Sync only downloads it again when the art changes."""
    icons = {}
    for name in json.loads(path.read_text(encoding="utf-8"))["files"]:
        ident = name.removesuffix(".tres")
        for key in ("passive", "q", "w", "e", "r"):
            uri = art_uri(f"abilities/{ident}_{key}", f"abilities/{ident}_{key}1", size=ABILITY_SIZE)
            if uri:
                icons[f"{ident}_{key}"] = uri
    path.with_name("icons.json").write_text(json.dumps(icons), encoding="utf-8")


ART_FILES = (  # folder, source type, name in the pages, format, size, quality
    ("splash", ".jpg", ".jpg", "JPEG", (960, 540), 80),
    ("portraits", ".png", ".webp", "WEBP", (96, 96), 82),
    ("items", ".png", ".webp", "WEBP", (80, 80), 82),
)


def copy_art(out):
    """Pictures the pages load as files: art/<folder>/<id>, shrunk when Pillow is installed (as they are otherwise)."""
    for name, source, target, kind, size, quality in ART_FILES:
        folder = out / "art" / name
        folder.mkdir(parents=True, exist_ok=True)
        for path in sorted((ROOT / "art" / name).glob("*" + source)):
            destination = folder / (path.stem + target)
            try:
                from PIL import Image
                image = Image.open(path).convert("RGB" if kind == "JPEG" else "RGBA")
                image.thumbnail(size, Image.LANCZOS)
                image.save(destination, kind, quality=quality)
            except ImportError:
                shutil.copyfile(path, destination)


def refresh_item_icons(icons, items=(), replace=True):
    """Item icons from DEV art/items/ for every icon key and every listed item
    (items added from a snapshot get one too). replace=False only fills gaps."""
    for ident in dict.fromkeys([*icons, *(item["id"] for item in items)]):
        if icons.get(ident) and not replace:
            continue
        uri = art_uri(f"items/{ident}", size=ITEM_SIZE)
        if uri:
            icons[ident] = uri


def refresh_item_voyagers(items, voyagers):
    """Tag recommended items with the Voyager names from this channel's build paths."""
    if any("bl" not in row for row in voyagers.values()):
        return  # Older dumps omit build paths. Keep their snapshot tags.
    names = {}
    for row in voyagers.values():
        for build in row["bl"]:
            for _, ident, *_ in build["items"]:
                names.setdefault(ident, set()).add(row["n"])
    for item in items:
        item["voy"] = sorted(names.get(item["id"], ()))


CHANGE_LABELS = {"n": "name", "st": "stats", "tal": "talents", "ab": "abilities",
                 "pas": "passive", "desc": "description", "col": "color", "cls": "class",
                 "fac": "faction", "prof": "damage profile", "back": "backstory",
                 "r": "recipe", "t": "tier", "idn": "identity", "fl": "flavor text",
                 "act": "active", "eff": "effect", "u": "unique", "ug": "unique group",
                 "buy": "purchasable", "up": "upgrade", "body": "description",
                 "b": "base stats", "bl": "recommended builds"}


def changed_fields(before, after):
    """Plain names of the fields that differ between LIVE and DEV, or None."""
    return [CHANGE_LABELS.get(key, key) for key in sorted(after)
            if key != "s" and before.get(key) != after[key]] or None


def refresh_codex(path, group, dev, live):
    source = path.read_text(encoding="utf-8")
    marker = '<script id="data" type="application/json">'
    start = source.index(marker) + len(marker)
    end = source.index("</script>", start)
    page = json.loads(source[start:end])
    cards = page["v" if group == "voyagers" else "items"]
    if dev is not None:
        rows = dev[group]
        existing = {card["id"]: card for card in cards}
        cards[:] = [card for card in cards if card["id"] in rows]
        colors = {label: color for card in cards for _, label, color in card["st"]} if group == "items" else {}
        for ident, row in rows.items():
            card = existing.get(ident)
            if card is None:
                if group == "voyagers":
                    card = dict(id=ident, por="", bl=[])
                else:
                    card = dict(id=ident, cls=[], voy=[])
                cards.append(card)
            if group == "voyagers":
                merge_voyager(card, row)
                if not card.get("bl") and row.get("bl"):
                    card["bl"] = row["bl"]
                fill_voyager_art(card, replace=False)
            else:
                card.update(row)
                card.setdefault("c", card.pop("category"))
                card["into"] = []
                card["st"] = []
                for value, label in row["st"]:
                    label = label.replace("heal and shield power", "heal & shield power")
                    card["st"].append([value, label, colors.get(label, "u")])
        page["dev"] = dev["commit"]
        if group == "items":
            refresh_item_icons(page.setdefault("icons", {}), cards, replace=False)
            refresh_item_voyagers(cards, dev["voyagers"])
            page["dev_count"] = len(rows)
            by_id = {card["id"]: card for card in cards}
            for card in cards:
                for part in dict.fromkeys(card["r"]):
                    if part in by_id:
                        by_id[part]["into"].append(card["id"])
    if live is not None:
        page["main"] = live["commit"]
        page["main_count"] = len(live[group])
        for card in cards:
            ident = card["id"]
            card["new"] = ident not in live[group]
            card["chg"] = None
            if dev is not None and not card["new"]:
                card["chg"] = changed_fields(live[group][ident], dev[group][ident])
    data = json.dumps(page, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    path.write_text(source[:start] + data + source[end:], encoding="utf-8")


def build_creator_voyager(card, row):
    """Bring one Build Creator Voyager card up to DEV. Pictures stay; refresh_art() swaps those."""
    card.update({key: row[key] for key in ("n", "cls", "title", "prof", "b")})
    card["pas"] = {**(card.get("pas") or {}), **row["pas"]} if row["pas"] else None
    icons = {a["key"]: a["icon"] for a in card.get("ab", []) if a.get("icon")}
    card["ab"] = []
    for ability in row["ab"]:
        fresh = {key: ability[key] for key in ("key", "name", "text", "cd", "mana", "dtype")}
        if "alt" in ability:
            fresh["alt"] = {key: ability["alt"][key] for key in ("name", "text", "cd", "mana")}
        if ability["key"] in icons:
            fresh["icon"] = icons[ability["key"]]
        card["ab"].append(fresh)
    card["bl"] = [dict(name=build["name"], tag=build["tag"], items=[pick[:2] for pick in build["items"]])
                  for build in row.get("bl", [])]


def build_creator_items(items, rows, live_rows):
    """Bring the Build Creator's shop up to DEV: new items, stats, costs, text, recipes and class tags."""
    colors = {label: color for card in items for _, label, color in card["st"]}
    existing = {card["id"]: card for card in items}
    items[:] = [existing.get(ident) or dict(id=ident) for ident in rows]
    for card in items:
        row = rows[card["id"]]
        card.update({key: row[key] for key in ("n", "t", "cost", "s", "cls", "u", "ug", "ward", "idn",
                                               "buy", "stack", "body", "fl", "r")})
        card["c"] = row["category"]
        card["st"] = []
        for value, label in row["st"]:
            label = label.replace("heal and shield power", "heal & shield power")
            card["st"].append([value, label, colors.get(label, "u")])
        card["act"] = row["act"]["cd"] if row["act"] else None
        card["noslot"] = row["ward"] or card["id"] == "forge_core"
        before = None if live_rows is None else live_rows.get(card["id"])
        card["new"] = live_rows is not None and before is None
        card["chg"] = changed_fields(before, row) if before else None
        card["into"] = []
    by_id = {card["id"]: card for card in items}
    for card in items:
        for part in dict.fromkeys(card["r"]):
            if part in by_id:
                by_id[part]["into"].append(card["id"])


def refresh_build_creator(path, dev, live=None):
    """Rebuild every Voyager kit and shop item on the Build Creator from DEV."""
    source, start, end, page = page_data(path)
    if all("s" in row for row in dev["items"].values()):  # Older dumps lack raw stats: keep the snapshot.
        build_creator_items(page["items"], dev["items"], live and live["items"])
    refresh_item_voyagers(page["items"], dev["voyagers"])
    page["voy"] = [card for card in page["voy"] if card["id"] in dev["voyagers"]]
    have = {card["id"]: card for card in page["voy"]}
    for ident, row in sorted(dev["voyagers"].items()):
        if "b" not in row:  # Older dumps lack base stats: only the name can change.
            if ident in have:
                have[ident]["n"] = row["n"]
            continue
        if ident not in have:
            have[ident] = dict(id=ident, por="")
            page["voy"].append(have[ident])
        build_creator_voyager(have[ident], row)
    page["voy"].sort(key=lambda card: card["n"].lower())
    page["dev"] = dev["commit"]
    save_page_data(path, source, start, end, page)


def add_web_shell(out):
    """iPad / browser version: web shell, install manifest, icons and offline service worker.

    The tab list comes from app/tabs.json, the same file the Windows app embeds."""
    shutil.copytree(APP / "web", out, dirs_exist_ok=True)
    (out / "theme").mkdir(exist_ok=True)
    shutil.copyfile(APP / "app/logo.svg", out / "theme/logo.svg")  # The Windows app embeds the same file.
    tabs = json.loads((APP / "app/tabs.json").read_text(encoding="utf-8"))
    shell = out / "index.html"
    source = shell.read_text(encoding="utf-8")
    rows = json.dumps(tabs, separators=(",", ":")).replace("<", "\\u003c")
    shell.write_text(source.replace("/*TABS*/[]", rows, 1), encoding="utf-8")


def refresh_class_counts(path):
    """New Voyager form: keep the "N Voyagers in this class" counts in step with data/*.tres."""
    counts = {}
    for tres in (ROOT / "data").glob("*.tres"):
        source = tres.read_text(encoding="utf-8")
        if 'script_class="ChampionData"' not in source.split("\n", 1)[0]:
            continue
        m = re.search(r'^champion_class = "([^"]+)"', source.partition("\n[resource]\n")[2], re.M)
        if m:
            counts[m.group(1)] = counts.get(m.group(1), 0) + 1
    page = path.read_text(encoding="utf-8")
    start = page.index("const CLASSES=[")
    end = page.index("]];", start)
    block = re.sub(r'\["(\w+)",\d+,', lambda m: f'["{m.group(1)}",{counts.get(m.group(1), 0)},', page[start:end])
    page = page[:start] + block + page[end:]
    page = re.sub(r"Class counts and theme examples come from the \d+ Voyagers on the DEV build as of [^.]*\.",
                  f"Class counts come from the {sum(counts.values())} Voyagers on DEV and refresh with every DEV build; theme examples date from Dec 23, 2026.", page)
    path.write_text(page, encoding="utf-8")


def write_build_stamp(out, commit):
    """theme/build.js: the DEV commit the pages name.

    Only this small file changes on every push, so a Sync skips pages with the same content.
    A page whose data carries its own commit (committed snapshots, LIVE codex copies) shows that one."""
    date = subprocess.check_output(["git", "log", "-1", "--format=%cI", commit], cwd=ROOT, text=True).strip()
    stamp = json.dumps(dict(commit=commit[:8], commit_date=date))
    (out / "theme/build.js").write_text(f"window.BUILD = {stamp};\n", encoding="utf-8")


def build(out, live_ref=None, codex_data=None, live_codex_data=None):
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    shutil.copytree(APP / "pages", out)
    write_build_stamp(out, commit)
    copy_live_codices(out, live_ref, refresh_live_items=live_codex_data is not None)
    # Voyager Changelist: rebuilt from the patch notes; keeps the committed copy if that fails.
    changelist = out / "changelist/changes.json"
    result = subprocess.run([sys.executable, APP / "gen/changelist_data.py", ROOT, changelist,
                             "--main-ref", "origin/main", "--fallback", APP / "pages/changelist/changes.json"])
    if result.returncode != 0:
        print("changelist: generator failed, keeping the committed changes.json", file=sys.stderr)
        shutil.copyfile(APP / "pages/changelist/changes.json", changelist)
    ledger = out / "ledger/index.html"
    source = ledger.read_text(encoding="utf-8")
    start = source.index("const ITEMS=") + len("const ITEMS=")
    _, end = json.JSONDecoder().raw_decode(source[start:])
    rows = json.dumps(item_rows(), separators=(",", ":")).replace("<", "\\u003c")
    ledger.write_text(source[:start] + rows + source[start+end:], encoding="utf-8")
    if codex_data or live_codex_data:
        def read_dump(path):
            return json.loads(path.read_text(encoding="utf-8")) if path else None
        dev, live = read_dump(codex_data), read_dump(live_codex_data)
        if dev is not None and commit.startswith(dev["commit"]):
            dev["commit"] = None  # theme/build.js has it.
        for directory, group in (("voyager-codex", "voyagers"), ("item-codex", "items")):
            refresh_codex(out / directory / "index.html", group, dev, live)
            if live is not None:
                refresh_codex(out / "live" / directory / "index.html", group, live, live)
        if dev is not None:
            refresh_build_creator(out / "build-creator" / "index.html", dev, live)
    refresh_art(out)
    refresh_review_art(out)
    copy_art(out)
    # Rework sheets: after the codex refresh, so they pick up the fresh ability text and item icons.
    subprocess.run([sys.executable, APP / "gen/rework_build_data.py", ROOT,
                    out / "rework/voyagers.json", "--codex", out / "voyager-codex/index.html"], check=True)
    rework_icons(out / "rework/voyagers.json")
    subprocess.run([sys.executable, APP / "gen/item_rework_data.py", ROOT,
                    out / "item-rework/items.json", out / "item-codex/index.html"], check=True)
    refresh_class_counts(out / "new-voyager/index.html")
    add_web_shell(out)
    files = {}
    for path in sorted(out.rglob("*")):
        if path.is_file():
            data = path.read_bytes()
            files[path.relative_to(out).as_posix()] = dict(size=len(data), sha256=hashlib.sha256(data).hexdigest())
    manifest = dict(commit=commit, built_at=datetime.datetime.now(datetime.timezone.utc).isoformat(), files=files)
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    # GitHub Pages serves the branch as-is (no Jekyll), so the iPad web app works from it.
    (out / ".nojekyll").write_text("", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--live-ref", type=Path)
    parser.add_argument("--codex-data", type=Path)
    parser.add_argument("--live-codex-data", type=Path)
    args = parser.parse_args()
    build(args.out, args.live_ref, args.codex_data, args.live_codex_data)
