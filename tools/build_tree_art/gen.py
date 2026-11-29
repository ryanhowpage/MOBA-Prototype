"""Generate the shop build tree's styling pieces (Ryan's Relay neon style).

Writes tintable white-on-transparent pieces to art/ui/build_tree/:
  node_frame.png            64x64 chamfered frame, 9-slice with 12 px margins.
  node_frame_completed.png  same frame with corner brackets (completed items,
                            matching the completed-tier item icon frame).
  node_glow.png             96x96 soft glow to sit behind a node.
  connector.png             4x16 vertical strip (bright core, soft edges).
  connector_h.png           16x4 horizontal strip of the same line.
  connector_dot.png         12x12 junction dot where a line splits.

With --preview OUT.png it also draws a sample tree for every completed item
from data/items/*.tres and art/items/*.png, so the look can be reviewed
without opening Godot. Re-run any time; output is deterministic.

Usage: python3 tools/build_tree_art/gen.py [repo_root] [--preview OUT.png]
Needs Pillow.
"""
import os, re, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SS = 4  # supersampling for smooth edges
WHITE = (255, 255, 255)
# DarkRelay palette (core/dark_relay.gd), used only by the preview.
VOID, HULL, HULL_EDGE, SIGNAL, UI_LINE = "#0B0F1A", "#1C2538", "#2A3550", "#E8ECF4", "#4FC3F7"
OWNED, SELECTED = "#4FE07A", "#FFC94A"
CHAMFER = 12  # matches the 12 px 9-slice margin


def chamfer_poly(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c),
            (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def down(img, size):
    return img.resize(size, Image.LANCZOS)


def node_frame(completed=False, size=64):
    """White chamfered frame. Corners stay inside the 12 px margins so it 9-slices cleanly."""
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m, c = 3 * SS, (CHAMFER - 2) * SS
    poly = chamfer_poly(m, m, S - 1 - m, S - 1 - m, c)
    # Faint glass fill so a tinted frame reads as a panel, not just a line.
    d.polygon(poly, fill=(255, 255, 255, 28))
    # Soft outer glow.
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).line(poly + [poly[0]], fill=(255, 255, 255, 150), width=4 * SS, joint="curve")
    glow = glow.filter(ImageFilter.GaussianBlur(2.2 * SS))
    img = Image.alpha_composite(glow, img)
    d = ImageDraw.Draw(img)
    d.line(poly + [poly[0]], fill=(255, 255, 255, 235), width=int(1.75 * SS), joint="curve")
    # Inner hairline for depth.
    inner = chamfer_poly(m + 3 * SS, m + 3 * SS, S - 1 - m - 3 * SS, S - 1 - m - 3 * SS, c - SS)
    d.line(inner + [inner[0]], fill=(255, 255, 255, 60), width=SS, joint="curve")
    if completed:
        # Bright corner brackets on the straight edges next to each chamfer, like the completed icon frame.
        L, w = 7 * SS, int(2.5 * SS)
        lo, hi = m, S - 1 - m
        for (x, y, dx, dy) in ((lo, lo, 1, 1), (hi, lo, -1, 1), (hi, hi, -1, -1), (lo, hi, 1, -1)):
            d.line([(x + dx * c, y), (x + dx * (c + L), y)], fill=WHITE + (255,), width=w)
            d.line([(x, y + dy * c), (x, y + dy * (c + L))], fill=WHITE + (255,), width=w)
    return down(img, (size, size))


def node_glow(size=96):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    r = S * 0.30
    ImageDraw.Draw(img).ellipse([S / 2 - r, S / 2 - r, S / 2 + r, S / 2 + r], fill=(255, 255, 255, 200))
    img = img.filter(ImageFilter.GaussianBlur(S * 0.09))
    return down(img, (size, size))


def connector(vertical=True):
    """A line with a bright 2 px core and 1 px soft edges, white for tinting."""
    prof = [90, 255, 255, 90]
    if vertical:
        img = Image.new("RGBA", (4, 16))
        for x, a in enumerate(prof):
            for y in range(16):
                img.putpixel((x, y), (255, 255, 255, a))
    else:
        img = Image.new("RGBA", (16, 4))
        for y, a in enumerate(prof):
            for x in range(16):
                img.putpixel((x, y), (255, 255, 255, a))
    return img


def connector_dot(size=12):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([S * .15, S * .15, S * .85, S * .85], fill=(255, 255, 255, 140))
    img = Image.alpha_composite(img, g.filter(ImageFilter.GaussianBlur(S * .08)))
    ImageDraw.Draw(img).ellipse([S * .32, S * .32, S * .68, S * .68], fill=(255, 255, 255, 255))
    return down(img, (size, size))


# ---------------------------------------------------------------- import files

IMPORT_TMPL = """[remap]

importer="texture"
type="CompressedTexture2D"
path="res://.godot/imported/{name}-{md5}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{res}"
dest_files=["res://.godot/imported/{name}-{md5}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


def write_import(root, path):
    """Godot's import sidecar (lossless, no mipmaps), so the pieces load before
    an editor reimport. Godot adds a uid the first time it opens the project."""
    import hashlib
    imp = path + ".import"
    if os.path.exists(imp):
        return  # keep the uid Godot gave it
    res = "res://" + os.path.relpath(path, root).replace(os.sep, "/")
    with open(imp, "w", newline="\n") as f:
        f.write(IMPORT_TMPL.format(name=os.path.basename(path), md5=hashlib.md5(res.encode()).hexdigest(), res=res))


# ---------------------------------------------------------------- item data

def load_items(root):
    items = {}
    d = os.path.join(root, "data", "items")
    for f in sorted(os.listdir(d)):
        if not f.endswith(".tres"):
            continue
        s = open(os.path.join(d, f), encoding="utf-8").read()
        if 'script_class="ItemData"' not in s:
            continue
        body = s[s.index("[resource]"):]  # skip an active's sub-resource fields
        g = lambda k, dflt="": (re.search(rf'^{k} = (.*)$', body, re.M) or [None, dflt])[1]
        iid = g("id").strip('"')
        items[iid] = {
            "id": iid,
            "name": g("display_name", '"?"').strip('"'),
            "tier": g("tier", '"component"').strip('"'),
            "cost": int(g("cost", "0")),
            "recipe": re.findall(r'"([^"]+)"', g("recipe", "[]")),
            "purchasable": g("purchasable", "true") != "false",
        }
    for it in items.values():
        it["into"] = sorted({o["id"] for o in items.values() if it["id"] in o["recipe"]})
    return items


# ---------------------------------------------------------------- preview

def font(size):
    for p in ("/usr/share/fonts/opentype/inter/Inter-SemiBold.otf", "C:/Windows/Fonts/segoeuib.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    return ImageFont.load_default()


def tint(img, col, alpha=1.0):
    r, g, b = Image.new("RGB", (1, 1), col).getpixel((0, 0))
    a = img.getchannel("A").point(lambda v: int(v * alpha))
    out = Image.new("RGBA", img.size, (r, g, b, 0))
    out.putalpha(a)
    return out


def draw_preview(root, items, pieces, out):
    """One card per completed item: builds-into row, the item, its recipe tree.
    Mimics the shop slot (300 px wide, 40 px icons). Owned parts are faked
    (the first leaf of each tree) to show the owned tint."""
    NODE, GAP, ROW = 40, 8, 76
    f_small, f_title = font(11), font(13)
    icons = {}

    def icon(iid):
        if iid not in icons:
            p = os.path.join(root, "art", "items", iid + ".png")
            icons[iid] = Image.open(p).convert("RGBA").resize((NODE - 8, NODE - 8), Image.LANCZOS) if os.path.exists(p) else None
        return icons[iid]

    def width(iid, depth=0):
        r = items.get(iid, {}).get("recipe", []) if depth < 4 else []
        return max(NODE + GAP, sum(width(c, depth + 1) for c in r))

    def depth_of(iid):
        r = items.get(iid, {}).get("recipe", [])
        return 1 + max((depth_of(c) for c in r), default=0)

    frame = pieces["node_frame.png"]
    frame_c = pieces["node_frame_completed.png"]
    glow = pieces["node_glow.png"]

    def node(card, d, iid, cx, y, col, size=NODE):
        it = items.get(iid, {"tier": "component", "cost": 0, "name": iid})
        fr = (frame_c if it["tier"] == "completed" else frame).resize((size + 8, size + 8), Image.LANCZOS)
        if col == SELECTED:
            g = tint(glow, col, 0.7).resize((size * 2, size * 2), Image.LANCZOS)
            card.alpha_composite(g, (int(cx - size), int(y + size / 2 - size)))
        ic = icon(iid)
        if ic is not None:
            ic = ic.resize((size - 8, size - 8), Image.LANCZOS)
            card.alpha_composite(ic, (int(cx - ic.width / 2), int(y + 4)))
        card.alpha_composite(tint(fr, col), (int(cx - fr.width / 2), int(y - 4)))
        t = str(it["cost"])
        d.text((cx, y + size + 6), t, fill=SELECTED if col == SELECTED else SIGNAL, font=f_small, anchor="mt")

    def line(card, x0, y0, x1, y1, col):
        if x0 == x1:
            s = tint(pieces["connector.png"], col).resize((3, max(1, int(abs(y1 - y0)))), Image.LANCZOS)
            card.alpha_composite(s, (int(x0 - 1), int(min(y0, y1))))
        else:
            s = tint(pieces["connector_h.png"], col).resize((max(1, int(abs(x1 - x0))), 3), Image.LANCZOS)
            card.alpha_composite(s, (int(min(x0, x1)), int(y0 - 1)))

    owned_mark = {"done": False}

    def tree(card, d, iid, x0, y, depth=0):
        w = width(iid, depth)
        cx = x0 + w / 2
        rec = items.get(iid, {}).get("recipe", [])
        if depth == 0:
            col = SELECTED
        elif not rec and not owned_mark["done"]:
            col, owned_mark["done"] = OWNED, True
        else:
            col = SIGNAL
        node(card, d, iid, cx, y, col)
        if rec and depth < 4:
            ymid = y + NODE + 30
            line(card, cx, y + NODE + 20, cx, ymid, UI_LINE)
            xs, x = [], x0
            for c in rec:
                cw = width(c, depth + 1)
                xs.append(x + cw / 2)
                x += cw
            if len(xs) > 1:
                line(card, xs[0], ymid, xs[-1], ymid, UI_LINE)
                dot = tint(pieces["connector_dot.png"], UI_LINE)
                card.alpha_composite(dot, (int(cx - 6), int(ymid - 6)))
            x = x0
            for c, ccx in zip(rec, xs):
                line(card, ccx, ymid, ccx, y + ROW - 4, UI_LINE)
                tree(card, d, c, x, y + ROW, depth + 1)
                x += width(c, depth + 1)

    cards = []
    for it in sorted((i for i in items.values() if i["tier"] == "completed"), key=lambda i: i["name"]):
        owned_mark["done"] = False
        W = 300
        top = 44 if it["into"] else 0
        H = 30 + top + depth_of(it["id"]) * ROW + 6
        card = Image.new("RGBA", (W, H), VOID)
        d = ImageDraw.Draw(card)
        d.polygon(chamfer_poly(1, 1, W - 2, H - 2, 8), fill=HULL, outline=HULL_EDGE)
        d.text((10, 8), it["name"], fill=SIGNAL, font=f_title)
        y = 30
        if it["into"]:
            d.text((10, y + 8), "Builds into", fill="#8A93A8", font=f_small)
            for k, o in enumerate(it["into"]):
                node(card, d, o, 110 + k * 36, y, SIGNAL, size=28)
            y += top
        tw = width(it["id"])
        tree(card, d, it["id"], (W - tw) / 2, y)
        cards.append(card)
    cols = 4
    cw = 300 + 12
    rows = [cards[i:i + cols] for i in range(0, len(cards), cols)]
    heights = [max(c.height for c in r) + 12 for r in rows]
    sheet = Image.new("RGBA", (cols * cw + 12, sum(heights) + 12), VOID)
    y = 12
    for r, h in zip(rows, heights):
        for k, c in enumerate(r):
            sheet.alpha_composite(c, (12 + k * cw, y))
        y += h
    sheet.convert("RGB").save(out)
    print("preview ->", out, f"({len(cards)} completed items)")


def main():
    args = sys.argv[1:]
    preview = None
    if "--preview" in args:
        i = args.index("--preview")
        preview = args[i + 1]
        del args[i:i + 2]
    root = os.path.abspath(args[0] if args else os.path.join(os.path.dirname(__file__), "..", ".."))
    out_dir = os.path.join(root, "art", "ui", "build_tree")
    os.makedirs(out_dir, exist_ok=True)
    pieces = {
        "node_frame.png": node_frame(False),
        "node_frame_completed.png": node_frame(True),
        "node_glow.png": node_glow(),
        "connector.png": connector(True),
        "connector_h.png": connector(False),
        "connector_dot.png": connector_dot(),
    }
    for name, img in pieces.items():
        p = os.path.join(out_dir, name)
        img.save(p, optimize=True)
        write_import(root, p)
        print("wrote", os.path.relpath(p, root), img.size)
    if preview:
        draw_preview(root, load_items(root), pieces, preview)


if __name__ == "__main__":
    main()
