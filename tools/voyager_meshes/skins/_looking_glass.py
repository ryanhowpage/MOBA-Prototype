"""Shared shapes of the glass and mirror Flagships (Mirror Queen, Thousand
Cuts, Twin Blades, Oasis, Silent Film): mirrors with a sky in them, cracks,
thorns, floor-length cloth and a quick way to repaint the default body.
"""

import math
import random

import bmesh
import vm
from mathutils import noise
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def mix(a, c, t):
    a, c = (rgb(q) if isinstance(q, str) else q for q in (a, c))
    return tuple(p + (q - p) * t for p, q in zip(a, c))


def ramp(stops, t):
    """Color at t of [(where, "RRGGBB")]."""
    t = max(stops[0][0], min(stops[-1][0], t))
    for (a, p), (b, q) in zip(stops, stops[1:]):
        if t <= b:
            return mix(p, q, smoothstep(a, b, t))
    return rgb(stops[-1][1])


def fade(low, high, y0, y1, axis=1):
    return lambda co: mix(low, high, smoothstep(y0, y1, co[axis]))


def put(pen, bm, color, role="rgb:FFFFFF", local=None, flat=False, ao=True):
    """Adds a piece in a role of its own ("rgb:FFFFFF+bright+ink"), painted."""
    paint = color if callable(color) else (lambda c: lambda co: c)(rgb(color))
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, role, pen.w, at=pen.at, local=local, color=paint, flat=flat, ao=ao)
    return pen


# ------------------------------------------------------------------ the default body, repainted

def repaint(main, second, dark, metal, light=None, special=None):
    """`change` for Skin.body(): every plain or painted piece by what it is.
    Hull goes to `main`, second paint to `second`, dark parts to `dark`, metal
    to `metal`, the rest to `light` (or main). `special` is piece number ->
    color, or False to leave the piece out. Lights stay as they are."""
    light = light or main

    def change(p):
        i, role = p["i"], p["role"]
        want = (special or {}).get(i)
        if want is False:
            return False
        base = role.split("+")[0]
        if want is None:
            if base in ("team", "core", "tint") or base.startswith(("var:", "glow", "ghost", "glass")):
                return True
            if base == "hull":
                want = main
            elif base == "paint2":
                want = second
            else:
                c = p["color"](p["bm"].verts[:][0].co) if p["color"] else rgb(base[4:10])
                v = max(c[:3])
                want = second + "m" if "metal" in role and .5 < v < .62 else metal + "m" if "metal" in role and v > .3 else dark if v < .38 else second if v < .62 else light
        ink = "+ink" if "+ink" in role else ""
        flags = want[6:]
        p["role"] = "rgb:FFFFFF" + ("+metal" if "m" in flags else "") + ("+bright" if "b" in flags else "") + ink
        c = rgb(want[:6])
        p["color"] = lambda co: c
        return True
    return change


# ------------------------------------------------------------------ mirrors

SKIES = {
    "dawn": [(0, "FFD9A0"), (.35, "FF9E7A"), (.65, "B873C8"), (1, "4A4FA8")],
    "noon": [(0, "DDF4FF"), (.4, "7CC8F6"), (1, "2A78D0")],
    "dusk": [(0, "F7B0D8"), (.4, "9A5CD0"), (1, "2C1E6A")],
    "night": [(0, "3E5AB0"), (.45, "1C2664"), (1, "090B28")],
    "storm": [(0, "E8E2C0"), (.3, "8A98A8"), (.7, "46526A"), (1, "222A40")],
    "silver": [(0, "B9D2E6"), (.5, "7FA3C4"), (1, "46688E")],
    "ink": [(0, "5A4678"), (.45, "35264E"), (1, "150E26")],
}


def oval(rx, ry, n=28, cy=0.0, point=0.0):
    """Outline (counter-clockwise from the right), its top drawn up by `point`."""
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        s = math.sin(a)
        out.append((rx * math.cos(a), cy + ry * s + point * max(s, 0) ** 6))
    return out


def arch(w, h, n=8):
    """A tall mirror: square foot at y 0, round top at y h."""
    top = [(w * math.cos(math.pi * i / n), h - w + w * math.sin(math.pi * i / n)) for i in range(n + 1)]
    return [(-w, 0), (w, 0)] + top[0:1] + top[1:-1] + top[-1:]


def pane(outline, rings=8, bulge=.012, mid=None):
    """A face over `outline`, facing +Z, with points enough to paint a sky on."""
    bm = bmesh.new()
    cx, cy = mid or (sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline))
    rows = []
    for j in range(rings):
        t = 1 - j / rings
        rows.append([bm.verts.new((cx + (x - cx) * t, cy + (y - cy) * t, bulge * (1 - t * t))) for x, y in outline])
    c = bm.verts.new((cx, cy, bulge))
    n = len(outline)
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            q = (i + 1) % n
            bm.faces.new((a[i], a[q], b[q], b[i]))
    for i in range(n):
        bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], c))
    bm.normal_update()
    return bm


def sky(name, y0, y1, seed=0.0, clouds=None):
    """Paint for a pane: the sky `name` from y0 (horizon) to y1, with clouds."""
    stops = SKIES[name]
    clouds = {"dawn": .55, "noon": .9, "dusk": .5, "storm": .8, "night": .25}.get(name, 0) if clouds is None else clouds

    def fn(co):
        t = (co[1] - y0) / (y1 - y0)
        if name in ("silver", "ink"):
            t = t * .7 + .1                       # bands of light slanting across it
            c = ramp(stops, t)
            q = (co[1] + 1.3 * co[0] - (y0 + y1) / 2) / (y1 - y0)
            shine = max(1 - smoothstep(.05, .09, abs(q + .02)), .8 * (1 - smoothstep(.02, .05, abs(q - .19))))
            return mix(c, "FFFFFF" if name == "silver" else "8C76B8", shine * .85)
        c = ramp(stops, t)
        w = noise.noise(Vector((co[0] * 7 + seed, co[1] * 17, seed)))
        return mix(c, "FFFFFF" if name != "storm" else "F4F0D8", clouds * smoothstep(.10, .45, w) * (1 - .4 * t))
    return fn


def rim(outline, w, d, z=0.0):
    """A moulded frame round an outline."""
    pts = [(x, y, z) for x, y in outline]
    return k.sweep(pts, (0, 0, 1), [(d, -w * .55), (d, w * .15), (d * .35, w), (-d, w * .8), (-d, -w * .9)], close=True)


def stars(pen, m, spots, z, size=.010, color="FFFFFFg"):
    for i, (x, y) in enumerate(spots):
        r = size * (1.5 if i % 3 == 0 else .8)
        pen.add(vm.slab([(0, -r * 1.5), (r * .35, 0), (0, r * 1.5), (-r * .35, 0)], .004, 0), color, m @ tr(x, y, z))
        if i % 3 == 0:
            pen.add(vm.slab([(-r * 1.2, 0), (0, -r * .3), (r * 1.2, 0), (0, r * .3)], .004, 0), color, m @ tr(x, y, z))


def crack(hit, outline, z, seed=1, arms=8, r=.0042):
    """Lines running out from `hit` to the edge of a pane, with a ring or two."""
    rnd = random.Random(seed)
    parts, spokes = [], []
    cx, cy = hit
    n = len(outline)
    for i in range(arms):
        x, y = outline[int((i + rnd.uniform(-.25, .25)) * n / arms) % n]
        pts = []
        for t in (0, .28, .55, .8, .97):
            j = .035 * math.sin(math.pi * t)
            pts.append(Vector((lerp(cx, x, t) + rnd.uniform(-j, j), lerp(cy, y, t) + rnd.uniform(-j, j), z)))
        spokes.append(pts)
        parts.append(vm.tube(pts, r, 4, [r * 1.5, r * 1.2, r, r * .8, r * .5]))
    for q in (1, 2):
        for i in range(arms):
            if rnd.random() < .72:
                parts.append(vm.tube([spokes[i][q], spokes[(i + 1) % arms][q]], r * .7, 4))
    return vm.merge(*parts)


# ------------------------------------------------------------------ thorns

def smooth(pts, per=4):
    pts = [Vector(p) for p in pts]
    if len(pts) < 3:
        return pts
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


def briar(points, r, size=.05, every=2, seed=1, per=4, segs=5, out=None):
    """A bramble along `points`: a stem that thins to a tip, thorns all round
    it (or toward `out(p)`). One closed piece per thorn, merged."""
    rnd = random.Random(seed)
    line = smooth(points, per)
    n = len(line) - 1
    parts = [vm.tube(line, r, segs, [r * (1 - .75 * i / n) for i in range(n + 1)])]
    for i in range(1, n, every):
        run = (line[i + 1] - line[i - 1]).normalized()
        side = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
        if out:
            side = Vector(out(line[i])).normalized() + side * .45
        side = (side - run * side.dot(run)).normalized()
        s = size * (1 - .5 * i / n) * rnd.uniform(.7, 1.15)
        tip = line[i] + side * s + run * s * .45
        parts.append(vm.tube([line[i], line[i] + side * s * .5 + run * s * .1, tip], r, 4, [r * .95, r * .5, .001]))
    return vm.merge(*parts)


def coil(at, a0, a1, y0, y1, n=14):
    """Points climbing round a body: at(deg, y) -> place."""
    return [at(lerp(a0, a1, i / (n - 1)), lerp(y0, y1, i / (n - 1))) for i in range(n)]


# ------------------------------------------------------------------ cloth

def gown_rule(b, top=.0, low=-.62, share=.72, across=.13, sides=("_gown_l", "_gown_r")):
    """Weights for a floor-length skirt in hips space: the waist stays, the
    hem goes with the two pivots `sides`, which hang on the thighs."""
    waist, left, right = b.bone("hips"), b.bone(sides[0]), b.bone(sides[1])

    def rule(co):
        w = smoothstep(top, low, co[1]) * share * (1 - .3 * smoothstep(.0, -.2, co[2]))
        side = smoothstep(-across, across, co[0])
        return {q: v for q, v in {waist: 1 - w, left: w * side, right: w * (1 - side)}.items() if v > 0}
    return rule


class Gown:
    """A skirt round Y: rings [(y, rx, rz)] from the waist to the hem."""

    def __init__(self, rings, folds=9, deep=.05, train=0.0):
        self.rings, self.folds, self.deep, self.train = rings, folds, deep, train

    def at(self, deg, t, lift=0.0):
        x = max(0.0, min(t, 1.0)) * (len(self.rings) - 1)
        i = min(int(x), len(self.rings) - 2)
        y, rx, rz = (lerp(p, q, x - i) for p, q in zip(self.rings[i], self.rings[i + 1]))
        a = math.radians(deg)
        f = 1 + self.deep * smoothstep(0, .8, t) * math.cos(a * self.folds)
        z = math.cos(a) * rz * f
        if z < 0:
            z *= 1 + self.train * smoothstep(.45, 1, t)
        p = Vector((math.sin(a) * rx * f, y, z))
        n = Vector((math.sin(a) / rx, .12, math.cos(a) / rz)).normalized()
        return p + n * lift

    def cloth(self, a0=0, a1=360, t0=0.0, t1=1.0, cols=None, rows=6, lift=0.0, thick=.012, hem=None):
        cols = cols or max(4, int(max(self.folds * 4, 28) * abs(a1 - a0) / 360))
        g = []
        for i in range(cols + 1):
            d = lerp(a0, a1, i / cols)
            end = t1 * (hem(i / cols) if hem else 1)
            g.append([self.at(d, lerp(t0, end, j / rows), lift) for j in range(rows + 1)])
        return k.shell(g, thick)

    def strip(self, t0, t1, a0=0, a1=360, lift=.008, thick=.010, n=None):
        """A band lying on the cloth."""
        n = n or max(4, int(max(self.folds * 4, 28) * abs(a1 - a0) / 360))
        full = abs(a1 - a0) >= 360
        pts = [(self.at(lerp(a0, a1, i / n), t0, lift), self.at(lerp(a0, a1, i / n), t1, lift)) for i in range(n if full else n + 1)]
        bm = bmesh.new()
        rows = []
        for p, q in pts:
            o = Vector((p.x, 0, p.z)).normalized() * thick
            rows.append([bm.verts.new(v) for v in (p, p + o, q + o, q)])
        for a, c in zip(rows, rows[1:] + (rows[:1] if full else [])):
            for i in range(4):
                j = (i + 1) % 4
                bm.faces.new((a[i], a[j], c[j], c[i]))
        if not full:
            bm.faces.new(rows[0])
            bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm

    def pin(self, deg, t, lift=.012):
        p = self.at(deg, t, lift)
        return k.place(p, Vector((p.x, .1, p.z)))


def sheet(at, nu, nv, thick=.010):
    """(outside, lining) of a surface at(u, v), u and v from 0 to 1."""
    return k.shell([[at(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], thick)


def band_on(at, u0, u1, v0, v1, n=16, out=(0, 0, -1), lift=.008, thick=.010):
    """A band on a surface at(u, v), standing off it toward `out`."""
    o = Vector(out)
    bm, rows = bmesh.new(), []
    for i in range(n + 1):
        u = lerp(u0, u1, i / n)
        p, q = Vector(at(u, v0)) + o * lift, Vector(at(u, v1)) + o * lift
        rows.append([bm.verts.new(v) for v in (p, p + o * thick, q + o * thick, q)])
    for a, c in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def splinter(length, w, d=.012, lean=0.0):
    """A long broken piece of glass along +Y from the origin, facing +Z."""
    o = [(-w * .5, 0), (w * .35, length * .04), (w, length * .34), (w * .45 + lean, length * .80), (lean, length), (-w * .55 + lean * .6, length * .70), (-w, length * .26)]
    return k.shard([(x, y, 0) for x, y in o] + [(x * .45, y * .86 + length * .05, d) for x, y in o] + [(x * .45, y * .86 + length * .05, -d) for x, y in o], 0)
