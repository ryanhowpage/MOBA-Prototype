"""Small helpers shared by the batch of five (Sapper, Gemini, Airlock, Launchpad, Flyby).

Made by Opus 5.6 (Dec 2026): flat vertex paint, padded cloth rolls, hazard
tape and bolts, on top of vm.py and o6kit.py.
"""

import math

import vm
from vm import Vector, lerp, tr
from voyagers import o6kit as k

PAINT, PAINT_I = "rgb:FFFFFF", "rgb:FFFFFF+ink"  # colored per vertex
STEEL, STEEL_I = "rgb:A9ACAF+metal", "rgb:A9ACAF+metal+ink"
IRON, IRON_I = "rgb:55585C+metal", "rgb:55585C+metal+ink"
DARK, DARK_I = "trim", "trim+ink"
YELLOW, BLACK = "F2C230", "17161A"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def adder(b, bone, at):
    """add(bm, role, local, w=...) for one node."""
    return lambda bm, role, local=None, w=None, **kw: b.add(bm, role, bone if w is None else w, at=at, local=local, **kw)


def rolls(rings, n, puff, segs=18, cap0=None, cap1=None):
    """A padded tube: `rings` [(y, rx, rz, n[, cx, cz])] stitched into n rolls
    that bulge out by `puff` meters between the seams."""
    rings = sorted(rings, key=lambda r: -r[0])
    ys = [-r[0] for r in rings]
    import numpy as np
    full = [tuple(list(r) + [0.0] * (6 - len(r))) for r in rings]
    at = lambda y: [float(np.interp(-y, ys, [r[i] for r in full])) for i in range(1, 6)]
    top, low = rings[0][0], rings[-1][0]
    out = []
    for i in range(n):
        for t, f in ((0.0, 0.0), (.25, .92), (.75, .92)):
            y = lerp(top, low, (i + t) / n)
            rx, rz, sq, cx, cz = at(y)
            out.append((y, rx + puff * f, rz + puff * f, sq, cx, cz))
    rx, rz, sq, cx, cz = at(low)
    out.append((low, rx, rz, sq, cx, cz))
    return vm.loft(out, segs, cap0=cap0, cap1=cap1)


def hazard(skin, y0, y1, lift, n=8, a0=0.0, a1=360.0, skew=.5, thick=.006, cols=2):
    """Warning tape round a Skin from y0 to y1: (yellow stripes, black stripes)."""
    step = (a1 - a0) / (2 * n)
    sets = ([], [])
    for i in range(2 * n):
        g = []
        for c in range(cols + 1):
            t = i + c / cols
            col = []
            for y, s in ((y0, 0.0), (y1, skew)):
                a = a0 + step * (t + s * 2)
                if a1 - a0 < 359:
                    a = min(max(a, a0), a1)
                col.append(skin.around(a, y, lift)[0])
            g.append(col)
        if (g[0][0] - g[-1][0]).length + (g[0][1] - g[-1][1]).length < 1e-4:
            continue
        sets[i % 2].append(k.shell(g, thick)[0])
    return vm.merge(*sets[0]), vm.merge(*sets[1])


def tape(b, bone, at, skin, y0, y1, lift, local=None, colors=(YELLOW, BLACK), **kw):
    for bm, c in zip(hazard(skin, y0, y1, lift, **kw), colors):
        b.add(bm, PAINT, bone, at=at, local=local, color=flat(c))


def stripes(w, h, n, depth=.006, lean=.5):
    """Slanted stripes filling a w x h plate (every other one), facing +Z."""
    out = []
    p = w / n
    for i in range(0, n + 1, 2):
        x = -w / 2 + p * i - lean * h / 2
        pts = [(x, -h / 2), (x + p, -h / 2), (x + p + lean * h, h / 2), (x + lean * h, h / 2)]
        pts = [(min(max(px, -w / 2), w / 2), py) for px, py in pts]
        if pts[1][0] - pts[0][0] < .002 and pts[2][0] - pts[3][0] < .002:
            continue
        out.append(vm.slab(pts, depth, 0))
    return vm.merge(*out)


def bolts(points, r=.009, h=.007, sides=6):
    """Bolt heads as one mesh: `points` is a list of placement matrices."""
    return vm.merge(*[vm.moved(vm.cylinder(r, r * .8, h, sides), m @ vm.rot(x=90)) for m in points])


def along(pts, n):
    """n + 1 points on a smooth curve through `pts` (Catmull-Rom)."""
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(pts) - 1)
        j = min(int(t), len(pts) - 2)
        t -= j
        a, b_, c, d = p[j:j + 4]
        out.append((b_ * 2 + (c - a) * t + (a * 2 - b_ * 5 + c * 4 - d) * t ** 2 + (b_ * 3 - a - c * 3 + d) * t ** 3) * .5)
    return out
