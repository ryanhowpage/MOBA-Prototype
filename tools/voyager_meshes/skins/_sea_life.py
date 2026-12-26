"""Fins, scales, tentacles, shells, coral and other sea life for the ocean
skins. Everything returns (bmesh, paint) or a bmesh, in Godot's axes; `put`
adds one to a skin.
"""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, smoothstep
from voyagers import o6kit as k

WHITE = "rgb:FFFFFF"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def blend(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def ramp(stops, t):
    """The color at t (0..1) of a list of "RRGGBB"."""
    t = min(max(t, 0.0), 1.0) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return blend(rgb(stops[i]), rgb(stops[i + 1]), t - i)


def put(s, node, bm, paint, ink=True, metal=False, local=None, weights=None, flat=False, ao=True):
    """Adds a painted piece: `paint` is "RRGGBB" or a function of the point."""
    if isinstance(paint, str):
        c = rgb(paint)
        paint = lambda co: c
    role = WHITE + ("+metal" if metal else "") + ("+ink" if ink else "")
    s.b.add(bm, role, weights if weights is not None else s.moves(node), at=node, local=local, ao=ao, flat=flat, color=paint)


class Paint:
    """Remembers a color for each vertex of a shape made point by point."""

    def __init__(self):
        self.at = {}

    @staticmethod
    def key(co):
        return (round(co[0], 5), round(co[1], 5), round(co[2], 5))

    def vert(self, bm, co, color):
        v = bm.verts.new(co)
        self.at[self.key(v.co)] = color
        return v

    def __call__(self, co):
        c = self.at.get(self.key(co))
        if c is None and self.at:
            # A vertex that thinning the mesh has moved: the nearest one's color.
            c = self.at[min(self.at, key=lambda q: (q[0] - co[0]) ** 2 + (q[1] - co[1]) ** 2 + (q[2] - co[2]) ** 2)]
        return c or (1.0, 1.0, 1.0)


# ---------------------------------------------------------------- fins

def fin(rays, stops, curl=(0, 0, 0), nv=5, scallop=.07, ridge=.006, ruffle=.0, thick=.007, spine=None, sub=3):
    """A soft fin: a skin between `rays`, each (root, tip). Its edge dips a
    little between the tips, `curl` bends it toward its end and `ruffle` waves
    it. `stops` color it from root to tip; `spine` is the color of the rays."""
    rays = [(Vector(a), Vector(b)) for a, b in rays]
    curl = Vector(curl)
    n = len(rays)
    roots, tips = smooth([r[0] for r in rays], sub), smooth([r[1] for r in rays], sub)
    cols, tone = [], []
    for i, (a, b) in enumerate(zip(roots, tips)):
        web = math.sin(math.pi * (i % sub) / sub) ** 2
        lo, hi = max(i - 1, 0), min(i + 1, len(roots) - 1)
        across = (tips[hi] + roots[hi]) - (tips[lo] + roots[lo])
        nrm = across.cross(b - a)
        nrm = nrm.normalized() if nrm.length > 1e-6 else Vector((0, 0, 1))
        b = a + (b - a) * (1 - scallop * web)
        wave = math.sin(i / sub * math.pi * .62) * ruffle
        col = []
        for q in range(nv):
            t = q / (nv - 1)
            col.append(a.lerp(b, t) + curl * t * t + nrm * (wave * t * t + ridge * (1 - web) * (1 - .6 * t)))
        cols.append(col)
        tone.append(web > .1)
    paint, bm = Paint(), bmesh.new()
    sides = []
    for off in (0.0, thick):
        side = []
        for i, col in enumerate(cols):
            row = []
            for q, p in enumerate(col):
                t = q / (nv - 1)
                c = ramp(stops, t)
                if spine and not tone[i]:
                    c = blend(c, rgb(spine), .65 * (1 - .5 * t))
                a, b = cols[max(i - 1, 0)][q], cols[min(i + 1, len(cols) - 1)][q]
                d = col[min(q + 1, nv - 1)] - col[max(q - 1, 0)]
                m = (b - a).cross(d)
                m = m.normalized() if m.length > 1e-8 else Vector((0, 0, 1))
                row.append(paint.vert(bm, p - m * off * (1 - .55 * t), c))
            side.append(row)
        sides.append(side)
    f, g = sides
    m = len(cols)
    for i in range(m - 1):
        for q in range(nv - 1):
            bm.faces.new((f[i][q], f[i + 1][q], f[i + 1][q + 1], f[i][q + 1]))
            bm.faces.new((g[i][q], g[i][q + 1], g[i + 1][q + 1], g[i + 1][q]))
    rim = [(i, 0) for i in range(m - 1)] + [(m - 1, q) for q in range(nv - 1)] + [(i, nv - 1) for i in range(m - 1, 0, -1)] + [(0, q) for q in range(nv - 1, 0, -1)]
    for (i, q), (j, r) in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((f[i][q], g[i][q], g[j][r], f[j][r]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def fan(root, out, up, length, spread, n=6, base=.03, squash=1.0):
    """Rays for a fin that fans out of one place: `out` is its middle
    direction, `up` the way it spreads (degrees, both sides of the middle)."""
    root, out = Vector(root), Vector(out).normalized()
    up = Vector(up)
    up = (up - out * up.dot(out)).normalized()
    rays = []
    for i in range(n):
        u = -1 + 2 * i / (n - 1)
        a = math.radians(spread * u)
        ln = length(u) if callable(length) else length * (1 - .18 * u * u)
        rays.append((root + up * base * u, root + up * base * u + (out * math.cos(a) + up * math.sin(a) * squash) * ln))
    return rays


def mirrored(bm, paint):
    """The same piece on the other side (x turned round)."""
    return vm.moved(bm.copy(), vm.scl(-1, 1, 1)), lambda co: paint((-co[0], co[1], co[2]))


# ---------------------------------------------------------------- scales

def scales(spots, size, dark, light, lift=.35, seed=1):
    """Overlapping scales: `spots` are (point, normal, down), or with a fourth
    item, the (dark, light) colors of that one. Each scale is dark where the
    one above covers it and light at its rim."""
    bm, paint, rnd = bmesh.new(), Paint(), random.Random(seed)
    for spot in spots:
        p, n, down = (Vector(v) for v in spot[:3])
        d_, l_ = (rgb(h) for h in (spot[3] if len(spot) > 3 else (dark, light)))
        sz = size(p) if callable(size) else size
        n = n.normalized()
        down = (down - n * down.dot(n)).normalized()
        side = n.cross(down)
        v = .90 + .16 * rnd.random()
        dk, lt = tuple(min(c * v, 1) for c in d_), tuple(min(c * v, 1) for c in l_)
        at = lambda x, y, h, c: paint.vert(bm, p + side * x * sz + down * y * sz + n * h * sz, c)
        top = at(0, -.55, .02, dk)
        l, r = at(-.52, -.30, .02, dk), at(.52, -.30, .02, dk)
        l2, r2 = at(-.50, .22, lift * .55, blend(dk, lt, .7)), at(.50, .22, lift * .55, blend(dk, lt, .7))
        l3, r3 = at(-.27, .56, lift * .62, lt), at(.27, .56, lift * .62, lt)
        mid = at(0, .08, lift, blend(dk, lt, .45))
        loop = [top, r, r2, r3, l3, l2, l]
        for a, b in zip(loop, loop[1:] + loop[:1]):
            f = bm.faces.new((mid, a, b))
            f.normal_update()
            if f.normal.dot(n) < 0:
                f.normal_flip()
    return bm, paint


# ---------------------------------------------------------------- tentacles

def tentacle(pts, r0, r1, stops, segs=7, per=4, belly=None, face=None):
    """A tapering tentacle through `pts`. `belly` paints the side that looks
    toward `face`, where its suckers sit."""
    line = smooth([Vector(p) for p in pts], per)
    n = len(line) - 1
    radii = [lerp(r0, r1, (i / n) ** .85) for i in range(n + 1)]
    bm = vm.tube(line, r0, segs, radii)
    face = Vector(face).normalized() if face is not None else None

    def paint(co):
        best = min(range(n + 1), key=lambda i: (line[i] - co).length_squared)
        c = ramp(stops, best / n)
        if belly and face is not None:
            c = blend(c, rgb(belly), smoothstep(.1, .8, (co - line[best]).normalized().dot(face)) * .8)
        return c
    return bm, paint, line, radii


def suckers(line, radii, face, first=.15, last=.95, step=1, size=.62, segs=7):
    """Rows of suckers on the side of a tentacle that looks toward `face`."""
    out, n = [], len(line) - 1
    face = Vector(face).normalized()
    for i in range(int(n * first), int(n * last), step):
        d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
        f = face - d * face.dot(d)
        if f.length < .2:
            continue
        f.normalize()
        r = radii[i] * size
        disc = vm.lathe([(r * .55, -r * .2), (r, r * .10), (r * .72, r * .42), (r * .30, r * .16)] if segs > 6 else [(r, -r * .1), (r * .62, r * .42)], segs, False, True)
        out.append(vm.moved(disc, k.place(line[i] + f * radii[i] * .92, f) @ vm.rot(x=90)))
    return vm.merge(*out) if out else None


def smooth(pts, per=4):
    if len(pts) < 3:
        return pts
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b * 1.0 + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


# ---------------------------------------------------------------- shells and the sea floor

def scallop(r, ribs=9, spread=78, cup=.30, stops=("F7C9A8", "FFF1E2"), nv=6, thick=.010, ripple=.055):
    """A scallop shell: hinge at the origin, fanning up +Y, bulging to +Z."""
    cols = []
    m = ribs * 2 + 1
    for i in range(m):
        u = -1 + 2 * i / (m - 1)
        a = math.radians(spread * u)
        rib = i % 2
        col = []
        for q in range(nv):
            t = q / (nv - 1)
            rr = r * t * (1 - .10 * u * u) * (1 + (.035 if rib else -.02) * t)
            z = r * cup * math.sin(math.pi * min(t * .62 + .06, 1)) * (1 - .55 * u * u) + (ripple if rib else 0) * r * t
            w = max(t, .13)
            col.append(Vector((math.sin(a) * rr / max(t, .001) * w if t > 0 else math.sin(a) * r * .13, math.cos(a) * rr, z)))
        cols.append(col)
    paint, bm, sides = Paint(), bmesh.new(), []
    for off in (0.0, -thick):
        sides.append([[paint.vert(bm, p + Vector((0, 0, off)), blend(ramp(stops, q / (nv - 1)), rgb(stops[0]), .0 if i % 2 else .55))
                       for q, p in enumerate(col)] for i, col in enumerate(cols)])
    f, g = sides
    for i in range(m - 1):
        for q in range(nv - 1):
            bm.faces.new((f[i][q], f[i + 1][q], f[i + 1][q + 1], f[i][q + 1]))
            bm.faces.new((g[i][q], g[i][q + 1], g[i + 1][q + 1], g[i + 1][q]))
    rim = [(i, 0) for i in range(m - 1)] + [(m - 1, q) for q in range(nv - 1)] + [(i, nv - 1) for i in range(m - 1, 0, -1)] + [(0, q) for q in range(nv - 1, 0, -1)]
    for (i, q), (j, w) in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((f[i][q], g[i][q], g[j][w], f[j][w]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def scallop_lip(r, spread=78, cup=.30, ripple=.055, n=13, out=1.02):
    """Points along the lip of that shell, for a light or a trim."""
    pts = []
    for i in range(n):
        u = -1 + 2 * i / (n - 1)
        a, rr = math.radians(spread * u), r * out * (1 - .10 * u * u)
        pts.append(Vector((math.sin(a) * rr, math.cos(a) * rr, r * cup * math.sin(math.pi * .68) * (1 - .55 * u * u) + ripple * .5 * r)))
    return pts


def starfish(r, stops=("FFD98A", "F08A3C"), arms=5, h=.34):
    """A plump starfish lying in XY, its back to +Z."""
    bm, paint = bmesh.new(), Paint()
    n = arms * 4
    rings = []
    for q, (f, z) in enumerate(((1.0, 0.0), (.97, .10), (.62, .24), (.30, .32))):
        row = []
        for i in range(n):
            a = math.pi / 2 + 2 * math.pi * i / n
            c = .5 + .5 * math.cos(a * arms - arms * math.pi / 2)
            rr = r * lerp(.36, 1.0, c ** 1.7) if f > .5 else r * lerp(.30, .42, c)
            row.append(paint.vert(bm, (math.cos(a) * rr * (f if f > .5 else 1) , math.sin(a) * rr * (f if f > .5 else 1), z * r * h * 3 * (.55 + .45 * (1 - c * f))), ramp(stops, f * c)))
        rings.append(row)
    top = paint.vert(bm, (0, 0, r * h * 1.05), rgb(stops[0]))
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for i in range(n):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % n], top))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def barnacle(r, h=1.0, n=8):
    """A ridged little cone with a dark mouth, standing up +Y."""
    prof = [(1.0, 0.0), (.80, .45), (.52, .95), (.36, .95), (.30, .55)]
    bm, paint = bmesh.new(), Paint()
    rows = []
    for q, (f, y) in enumerate(prof):
        row = []
        for i in range(n):
            a = 2 * math.pi * i / n
            rr = r * f * (1.10 if i % 2 else .90)
            row.append(paint.vert(bm, (math.cos(a) * rr, y * r * h, math.sin(a) * rr), (ramp(["8E9A8C", "D9DECB", "F2F0DE", "4A5650", "18231F"], q / 4))))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def coral(base, up, size, stops, seed=3, levels=3, r=.026):
    """A branching coral growing from `base` toward `up`."""
    rnd = random.Random(seed)
    parts, base = [], Vector(base)

    def grow(p, d, ln, rad, lv):
        mid = p + d * ln * .5 + Vector((rnd.uniform(-1, 1), rnd.uniform(-.3, 1), rnd.uniform(-1, 1))) * ln * .10
        end = p + d * ln
        tip = rad * (.72 if lv else .55)
        parts.append(vm.tube([p, mid, end, end + d * tip * .5], rad, 6, [rad, lerp(rad, tip, .5), tip, tip * .45]))
        if lv <= 0:
            return
        side = d.cross(Vector((rnd.uniform(-1, 1), .2, rnd.uniform(-1, 1)))).normalized()
        for sgn in (1, -1):
            t = rnd.uniform(.32, .52)
            nd = (d * math.cos(t) + side * sgn * math.sin(t) + Vector((0, .12, 0))).normalized()
            grow(end - d * tip * .2, nd, ln * rnd.uniform(.66, .84), tip, lv - 1)
    grow(base, Vector(up).normalized(), size * .36, r, levels)
    return vm.merge(*parts), lambda co: ramp(stops, (co - base).length / size)
