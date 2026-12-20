"""Draws the in-game cursor set (Lit Hull style) as PNGs in art/cursors/.

Run from anywhere: python3 tools/cursors/gen_cursors.py
Needs Pillow. Each cursor is designed on a 32-unit grid and drawn 8x
supersampled, then saved at 32 px (1080p), 64 px (4K) and 128 px (the
master the game resizes from for other scales). Hotspots are listed in
core/game_cursor.gd (HOTSPOTS, in 32-unit grid coordinates).
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "cursors")
SIZES = [32, 64, 128]
SS = 8  # supersampling

# core/dark_relay.gd palette
HULL = (0x1C, 0x25, 0x38)
HULL_DARK = (0x0E, 0x14, 0x22)
HULL_LIGHT = (0x34, 0x40, 0x5C)
SIGNAL = (0xE8, 0xEC, 0xF4)
CYAN = (0x4F, 0xC3, 0xF7)
BAD = (0xFF, 0x5A, 0x52)
GOOD = (0x6B, 0xF0, 0x8A)
GOLD = (0xFF, 0xD5, 0x4F)
INK = (0x05, 0x07, 0x0D)

ARROW = [(2, 1.5), (2, 23.5), (7.6, 18.4), (11.4, 27.2), (15.2, 25.6), (11.6, 17.0), (19.2, 17.0)]


def blade_poly():
    """Kinetic blade pointer: tip at (2,2), runs down-right."""
    d = (1 / math.sqrt(2), 1 / math.sqrt(2))
    n = (-d[1], d[0])
    tip = (2.0, 2.0)

    def at(t, w):
        return (tip[0] + d[0] * t + n[0] * w, tip[1] + d[1] * t + n[1] * w)
    # blade, guard, grip, pommel (one outline)
    return [at(0, 0), at(3.4, 2.5), at(17, 2.5), at(17, 6.2), at(19.4, 6.2), at(19.4, 1.8),
            at(25.5, 1.8), at(26.2, 2.8), at(29.0, 2.8), at(30.2, 0), at(29.0, -2.8), at(26.2, -2.8),
            at(25.5, -1.8), at(19.4, -1.8), at(19.4, -6.2), at(17, -6.2), at(17, -2.5), at(3.4, -2.5)]


def blade_edge():
    d = (1 / math.sqrt(2), 1 / math.sqrt(2))
    n = (-d[1], d[0])
    return [(2 + d[0] * t + n[0] * 0.0, 2 + d[1] * t + n[1] * 0.0) for t in (1.0, 16.0)]


def S(pts, s):
    return [(x * s, y * s) for x, y in pts]


def gradient_fill(size, poly, top, bottom):
    """Polygon filled with a vertical top->bottom gradient."""
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    grad = Image.new("RGBA", (size, size))
    gd = ImageDraw.Draw(grad)
    for y in range(size):
        t = y / (size - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        gd.line([(0, y), (size, y)], fill=c)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(grad, (0, 0), mask)
    return out


def outline_layer(size, poly, color, width, closed=True):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = poly + [poly[0]] if closed else poly
    d.line(pts, fill=color + (255,), width=int(width), joint="curve")
    r = width / 2
    for x, y in pts:
        d.ellipse([x - r, y - r, x + r, y + r], fill=color + (255,))
    return img


def glow(layer, radius, strength=1.0):
    g = layer.copy()
    small = g.resize((g.width // 4, g.height // 4), Image.LANCZOS)
    small = small.filter(ImageFilter.GaussianBlur(radius / 4))
    g = small.resize(layer.size, Image.LANCZOS)
    if strength != 1.0:
        a = g.getchannel("A").point(lambda v: min(255, int(v * strength)))
        g.putalpha(a)
    return g


def hull_pointer(poly_units, rim, s, badge=None):
    size = 32 * s
    poly = S(poly_units, s)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ink = outline_layer(size, poly, INK, 3.4 * s)
    rim_l = outline_layer(size, poly, rim, 1.6 * s)
    img.alpha_composite(glow(rim_l, 3.0 * s, 0.55))
    img.alpha_composite(ink)
    img.alpha_composite(gradient_fill(size, poly, HULL_LIGHT, HULL_DARK))
    # Lit seam: a short bright line inside the leading (left) edge.
    seam = [(p[0] + 2.2 * s, p[1] + 3.6 * s) for p in poly[:1]] + [(poly[1][0] + 2.2 * s, poly[1][1] - 5.0 * s)]
    img.alpha_composite(outline_layer(size, seam, SIGNAL, 0.9 * s, closed=False))
    img.alpha_composite(rim_l)
    if badge:
        badge(img, s)
    return img


def badge_shield(color):
    def draw(img, s):
        cx, cy = 23.5, 23.5
        pts = [(cx - 5, cy - 5.5), (cx + 5, cy - 5.5), (cx + 5, cy + 0.5), (cx, cy + 6.2), (cx - 5, cy + 0.5)]
        size = img.width
        p = S(pts, s)
        img.alpha_composite(outline_layer(size, p, INK, 3.2 * s))
        img.alpha_composite(gradient_fill(size, p, HULL_LIGHT, HULL_DARK))
        ln = outline_layer(size, p, color, 1.4 * s)
        img.alpha_composite(glow(ln, 2.5 * s, 0.5))
        img.alpha_composite(ln)
        plus = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(plus)
        w = 1.5 * s
        d.line([((cx - 2.4) * s, cy * s - s * 0.6), ((cx + 2.4) * s, cy * s - s * 0.6)], fill=color + (255,), width=int(w))
        d.line([(cx * s, (cy - 3.0) * s), (cx * s, (cy + 1.8) * s)], fill=color + (255,), width=int(w))
        img.alpha_composite(plus)
    return draw


def badge_spark(color):
    def draw(img, s):
        cx, cy, r, k = 23.8, 23.8, 6.2, 1.7
        pts = []
        for i in range(8):
            a = math.pi / 4 * i - math.pi / 2
            rr = r if i % 2 == 0 else k
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        size = img.width
        p = S(pts, s)
        img.alpha_composite(outline_layer(size, p, INK, 2.6 * s))
        fill = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        ImageDraw.Draw(fill).polygon(p, fill=color + (255,))
        img.alpha_composite(glow(fill, 3.0 * s, 0.8))
        img.alpha_composite(fill)
        core = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        ImageDraw.Draw(core).ellipse([(cx - 1.1) * s, (cy - 1.1) * s, (cx + 1.1) * s, (cy + 1.1) * s], fill=SIGNAL + (255,))
        img.alpha_composite(core)
    return draw


def blade(s):
    size = 32 * s
    poly = S(blade_poly(), s)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rim = outline_layer(size, poly, BAD, 1.5 * s)
    img.alpha_composite(glow(rim, 3.5 * s, 0.75))
    img.alpha_composite(outline_layer(size, poly, INK, 3.2 * s))
    img.alpha_composite(gradient_fill(size, poly, HULL_LIGHT, HULL_DARK))
    img.alpha_composite(outline_layer(size, S(blade_edge(), s), SIGNAL, 0.9 * s, closed=False))
    img.alpha_composite(rim)
    return img


def reticle(color, s, brackets=False):
    size = 32 * s
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = 16
    lines = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    inks = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    li, ik = ImageDraw.Draw(lines), ImageDraw.Draw(inks)

    def seg(pts, w=1.6):
        ik.line(S(pts, s), fill=INK + (255,), width=int((w + 1.8) * s), joint="curve")
        li.line(S(pts, s), fill=color + (255,), width=int(w * s), joint="curve")

    def arc(r, a0, a1, w=1.6):
        box = [(c - r) * s, (c - r) * s, (c + r) * s, (c + r) * s]
        ik.arc(box, a0, a1, fill=INK + (255,), width=int((w + 1.8) * s))
        li.arc(box, a0, a1, fill=color + (255,), width=int(w * s))

    if brackets:
        # Chamfered corner brackets + inner ring: attack-move.
        for sx in (-1, 1):
            for sy in (-1, 1):
                seg([(c + sx * 13, c + sy * 6.5), (c + sx * 13, c + sy * 11), (c + sx * 11, c + sy * 13), (c + sx * 6.5, c + sy * 13)])
        for a in range(4):
            arc(6.2, a * 90 + 15, a * 90 + 75)
    else:
        for a in range(4):
            arc(10.5, a * 90 + 12, a * 90 + 78)
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            seg([(c + dx * 7.0, c + dy * 7.0), (c + dx * 13.4, c + dy * 13.4)])
    img.alpha_composite(glow(lines, 3.0 * s, 0.6))
    img.alpha_composite(inks)
    img.alpha_composite(lines)
    dot = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dot)
    r = 1.9
    dd.ellipse([(c - r - 0.9) * s, (c - r - 0.9) * s, (c + r + 0.9) * s, (c + r + 0.9) * s], fill=INK + (255,))
    dd.ellipse([(c - r) * s, (c - r) * s, (c + r) * s, (c + r) * s], fill=SIGNAL + (255,))
    img.alpha_composite(dot)
    return img


CURSORS = {
    "default": lambda s: hull_pointer(ARROW, SIGNAL, s),
    "attack": blade,
    "ally": lambda s: hull_pointer(ARROW, GOOD, s, badge_shield(GOOD)),
    "interact": lambda s: hull_pointer(ARROW, CYAN, s, badge_spark(GOLD)),
    "target": lambda s: reticle(CYAN, s),
    "attack_move": lambda s: reticle(BAD, s, brackets=True),
}


def render(name, px):
    s = px * SS // 32
    big = CURSORS[name](s)
    return big.resize((px, px), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in CURSORS:
        for px in SIZES:
            render(name, px).save(os.path.join(OUT, "%s_%d.png" % (name, px)))
    print("wrote", len(CURSORS) * len(SIZES), "files to", OUT)


if __name__ == "__main__":
    sys.exit(main())
