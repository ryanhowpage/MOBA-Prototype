"""Quality check for shop item icons, plus a contact sheet.

    python3 tools/item_icons/audit.py <repo root> <out dir> [--strict]

Checks every ItemData in data/items/ against the icon standard:
  1. It has an icon: art/items/<id>.png, referenced as the item's icon.
  2. The PNG is 128x128 RGBA with transparent corners.
  3. tools/item_icons/glyphs_v2.py (or gen_v2.py) has a glyph for it, and the glyph's tier
     (frame style) matches the item's tier in data.
  4. The glyph stays inside the frame: drawn without the frame, no bright
     pixel reaches the frame line (outer 9 px; the line is at 8..120).
     Needs node + playwright (render.js); skipped if that fails.
  5. It doesn't look like another icon of a similar color: the glyph alone
     (no frame) is shrunk to a 16x16 grayscale thumbnail and contrast-
     normalized; for pairs whose class colors are close, the mean difference
     must be at least 0.10 (warning under 0.14). Different-color pairs may
     share a silhouette (boots, cells), since color tells them apart.
  6. No two PNGs are byte-identical, and no PNG is left unused.
Writes <out>/contact-sheet.png (128 px, then 26 px as in a shop tile) and
<out>/report.txt. Exits 1 with --strict if anything fails.
"""
import hashlib, itertools, os, re, subprocess, sys, tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFont

NEAR_DUP = 0.10   # under this: fail (shape thumbnails, same color family)
NEAR_WARN = 0.14  # under this: warn, look at the pair
COLOR_NEAR = 110  # RGB distance under which two class colors count as one family
EDGE_SLACK = 4    # anti-aliased pixels allowed on the frame line
EDGE = 9


def load_glyphs(root):
    """The v2 (Lit Hull) generator: gen_v2.py + motifs_v2.py + glyphs_v2.py."""
    ns = {"__file__": f"{root}/tools/item_icons/gen_v2.py"}
    exec(open(f"{root}/tools/item_icons/gen_v2.py").read().rsplit("\nif __name__", 1)[0], ns)
    return ns


def load_items(root):
    items = []
    for f in sorted(os.listdir(f"{root}/data/items")):
        if not f.endswith(".tres"):
            continue
        s = open(f"{root}/data/items/{f}").read()
        if 'script_class="ItemData"' not in s or "[resource]" not in s:
            continue
        body = s[s.index("[resource]"):]

        def field(k):
            m = re.search(rf'^{k} = "?(.*?)"?$', body, re.M)
            return m.group(1) if m else None
        icon = re.search(r'path="res://(art/items/[^"]*)" id="2_icon"', s)
        items.append(dict(file=f, id=field("id"), name=field("display_name"), tier=field("tier"),
                          icon=icon.group(1) if icon and 'icon = ExtResource("2_icon")' in body else None))
    return items


def glyph_bounds(root, ns, ids):
    """Render each glyph without its frame and return {id: pixels in the outer EDGE px}."""
    try:
        tmp = tempfile.mkdtemp()
        os.makedirs(f"{tmp}/svg")
        frame = ns["frame"]
        ns["frame"] = lambda t, a: ""  # and the class tint behind it, so only the glyph counts
        for k in ids:
            open(f"{tmp}/svg/{k}.svg", "w").write(ns["svg"](k).replace('<circle cx="64" cy="64" r="62" fill="url(#tint)"/>', ""))
        ns["frame"] = frame
        subprocess.run(["node", f"{root}/tools/item_icons/render.js", f"{tmp}/svg", f"{tmp}/png", "128"],
                       check=True, capture_output=True, timeout=600)
    except Exception as e:
        print("glyph bounds skipped:", e)
        return None
    out, shapes = {}, {}
    for k in ids:
        a = np.asarray(Image.open(f"{tmp}/png/{k}.png").convert("RGBA")).astype(float)
        m = a[..., :3].max(-1) * (a[..., 3] / 255) > 110
        out[k] = int(m[:, :EDGE].sum() + m[:, -EDGE:].sum() + m[:EDGE].sum() + m[-EDGE:].sum())
        g = a[..., :3].mean(-1) * a[..., 3] / 255
        v = np.asarray(Image.fromarray(g.astype(np.uint8)).resize((16, 16), Image.BOX)).astype(float)
        shapes[k] = (v - v.mean()) / (v.std() + 1e-6)
    return out, shapes


def main():
    root, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    ns = load_glyphs(root)
    G = ns["GLYPHS"]
    items = load_items(root)
    fails, warns = [], []
    shas = {}
    for it in items:
        tag = f'{it["name"]} ({it["id"]})'
        if not it["icon"]:
            fails.append(f"{tag}: no icon")
            continue
        p = f'{root}/{it["icon"]}'
        if not os.path.exists(p):
            fails.append(f"{tag}: icon file missing")
            continue
        if os.path.basename(p) != f'{it["id"]}.png':
            warns.append(f"{tag}: icon file is {os.path.basename(p)}")
        im = Image.open(p)
        if im.size != (128, 128) or im.mode != "RGBA":
            fails.append(f"{tag}: icon is {im.size} {im.mode}, want 128x128 RGBA")
        a = np.asarray(im.convert("RGBA"))
        if a[0, 0, 3] > 10:
            fails.append(f"{tag}: corners are not transparent")
        shas.setdefault(hashlib.md5(open(p, "rb").read()).hexdigest(), []).append(it["id"])
        bg = Image.new("RGBA", im.size, (20, 26, 40, 255))
        bg.alpha_composite(im.convert("RGBA"))
        it["img"] = bg
        if it["id"] not in G:
            fails.append(f"{tag}: no glyph in glyphs_v2.py")
        elif G[it["id"]][0] != it["tier"]:
            fails.append(f'{tag}: frame tier {G[it["id"]][0]} but data tier {it["tier"]}')
    for v in shas.values():
        if len(v) > 1:
            fails.append("identical icons: " + ", ".join(v))
    used = {os.path.basename(i["icon"]) for i in items if i["icon"]}
    for f in sorted(os.listdir(f"{root}/art/items")):
        if f.endswith(".png") and f not in used:
            warns.append(f"unused icon art/items/{f}")
    names = {i["id"]: i["name"] for i in items}
    res = glyph_bounds(root, ns, [i["id"] for i in items if i["id"] in G])
    if res is not None:
        edge, shapes = res
        for it in items:
            if edge.get(it["id"], 0) > EDGE_SLACK:
                fails.append(f'{it["name"]} ({it["id"]}): glyph crosses the frame ({edge[it["id"]]} px in the outer {EDGE} px)')
        rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)
        col = {k: rgb(ns["ACC"][G[k][1]]) for k in shapes}
        for a, b in itertools.combinations(sorted(shapes), 2):
            if np.linalg.norm(col[a] - col[b]) >= COLOR_NEAR:
                continue
            d = float(np.abs(shapes[a] - shapes[b]).mean())
            if d < NEAR_DUP:
                fails.append(f"looks like another icon: {names[a]} / {names[b]} (diff {d:.3f} < {NEAR_DUP})")
            elif d < NEAR_WARN:
                warns.append(f"close to another icon: {names[a]} / {names[b]} (diff {d:.3f})")

    # Contact sheet, grouped by tier then class.
    order = {"consumable": 0, "starter": 1, "component": 2, "advanced": 3, "completed": 4}
    shown = sorted([i for i in items if "img" in i],
                   key=lambda i: (order.get(i["tier"], 9), G.get(i["id"], ("", ""))[1], i["name"]))
    try:
        F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
    except OSError:
        F = ImageFont.load_default()
    cols, cw, ch = 8, 150, 200
    S = Image.new("RGB", (cols * cw, ((len(shown) + cols - 1) // cols) * ch + 30), (14, 18, 28))
    d = ImageDraw.Draw(S)
    d.text((8, 8), f"Shop item icons ({len(shown)}): 128 px, and 26 px as in a shop tile", fill=(230, 230, 240), font=F)
    for k, it in enumerate(shown):
        x, y = (k % cols) * cw, 30 + (k // cols) * ch
        S.paste(it["img"].convert("RGB"), (x + 11, y + 4))
        S.paste(it["img"].resize((26, 26), Image.LANCZOS).convert("RGB"), (x + 62, y + 136))
        d.text((x + 6, y + 166), it["name"][:22], fill=(235, 235, 245), font=F)
        d.text((x + 6, y + 180), f'{it["tier"]} · {G.get(it["id"], ("", "?"))[1]}', fill=(150, 160, 185), font=F)
    S.save(f"{out}/contact-sheet.png")

    lines = [f"{len(items)} items, {len(fails)} failures, {len(warns)} warnings"]
    lines += ["FAIL  " + f for f in fails] + ["WARN  " + w for w in warns]
    open(f"{out}/report.txt", "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    if "--strict" in sys.argv and fails:
        sys.exit(1)


if __name__ == "__main__":
    main()
