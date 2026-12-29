"""Leaves, vines, moss, flytraps, crystals and insect wings for the Wild
skins. Everything returns a bmesh or (bmesh, paint) in Godot's axes: X is the
Voyager's left, Y up, Z the front."""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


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


def bare(pen, bm, color, local=None, flat=False):
    """Adds a painted piece without the dark outline: for leaves that lie on
    leaves, where a line round every one would leave nothing but lines."""
    if isinstance(color, str):
        c = rgb(color)
        color = lambda co: c
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF", pen.w, at=pen.at, local=local, flat=flat, color=color)


def fade(low, high, a, b, axis=2):
    """Paint that goes from `low` at a to `high` at b along an axis."""
    lo, hi = rgb(low), rgb(high)
    return lambda co: blend(lo, hi, smoothstep(a, b, co[axis]))


def smooth(pts, per=4):
    """A curve through points: `per` steps for each stretch."""
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(per):
            t = j / per
            out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t
                             + (3 * p[i] - 3 * p[i + 1] + p[i + 2] - p[i - 1]) * t ** 3))
    return out + [p[-2]]


def rope(pts, r0, r1=None, segs=6, per=4):
    """A smooth vine or cable, tapering from r0 to r1."""
    q = smooth(pts, per)
    r1 = r0 if r1 is None else r1
    return vm.tube(q, r0, segs, [lerp(r0, r1, i / (len(q) - 1)) for i in range(len(q))])


def sheet(grid, toward, thick=.012):
    """A sheet from a grid of points, `thick` deep. Returns (front, back): the
    front is the side that looks toward the vector `toward` and holds the rim."""
    import numpy as np
    g = np.array([[tuple(p) for p in row] for row in grid], float)
    nu, nv = g.shape[:2]
    n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1))
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    flip = (n @ np.array(toward, float)).sum() < 0
    if flip:
        n = -n
    b = g - n * thick

    def side(a, over):
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in row] for row in a.tolist()]
        for i in range(nu - 1):
            for j in range(nv - 1):
                q = (vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1])
                bm.faces.new(tuple(reversed(q)) if over else q)
        return bm, vs
    front, vs = side(g, flip)
    back, _ = side(b, not flip)
    loop = ([(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)]
            + [(0, j) for j in range(nv - 2, 0, -1)])
    low = [front.verts.new(b[i][j]) for i, j in loop]
    for m in range(len(loop)):
        o = (m + 1) % len(loop)
        q = (vs[loop[m][0]][loop[m][1]], low[m], low[o], vs[loop[o][0]][loop[o][1]])
        front.faces.new(tuple(reversed(q)) if flip else q)
    return front, back


# ------------------------------------------------------------------ leaves

def leaf(length, width, droop=.3, fold=.25, n=5, full=.85, thick=.006, teeth=0.0):
    """A leaf from the origin along +Z, its face up (+Y): a midrib with two
    halves folded up from it, bending down toward the tip. `teeth` cuts its
    edge into points."""
    bm = bmesh.new()

    def at(t):
        return -droop * length * t * t, length * t * (1 - .18 * droop * t)
    base = bm.verts.new((0, 0, 0))
    rows = []
    for i in range(1, n):
        t = i / n
        w = width * .5 * math.sin(math.pi * t ** full) ** .8 * (1 + (teeth if i % 2 else -teeth))
        y, z = at(t)
        rows.append([bm.verts.new(p) for p in ((w, y + fold * w, z), (0, y, z), (-w, y + fold * w, z), (0, y - thick, z))])
    y, z = at(1)
    tip = bm.verts.new((0, y, z))
    for j in range(4):
        m = (j + 1) % 4
        bm.faces.new((base, rows[0][j], rows[0][m]))
        for a, b in zip(rows, rows[1:]):
            bm.faces.new((a[j], b[j], b[m], a[m]))
        bm.faces.new((tip, rows[-1][m], rows[-1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def leaf_paint(low, high, length, rib="", width=1.0):
    """Dark at the stem, bright at the tip, with a pale midrib."""
    lo, hi, mid = rgb(low), rgb(high), rgb(rib or high)

    def color(co):
        c = blend(lo, hi, co[2] / length)
        return blend(mid, c, .35 + abs(co[0]) / (.18 * width)) if rib else c
    return color


def leafy(points, r, size, seed=1, every=.09, tip=.35):
    """A hanging vine: (stem, leaves), its leaves turning round it."""
    rng = random.Random(seed)
    q = smooth(points, 4)
    stem = vm.tube(q, r, 5, [lerp(r, r * tip, i / (len(q) - 1)) for i in range(len(q))])
    leaves, run = [], every * .5
    for a, b in zip(q, q[1:]):
        run += (b - a).length
        if run >= every:
            run = 0
            s = size * rng.uniform(.75, 1.15)
            yaw = rng.uniform(-75, 75)
            leaves.append(vm.moved(leaf(s, s * .72, .35, .2, 4, .62), tr(*b) @ rot(y=yaw) @ rot(x=rng.uniform(25, 65))))
    return stem, vm.merge(*leaves)


def flower(r, petals=5, cup=-18):
    """An open blossom facing +Y."""
    return vm.merge(*[vm.moved(leaf(r, r * .85, -.3, .18, 4, .6), rot(y=360 / petals * i) @ rot(x=cup)) for i in range(petals)])


def moss(rx, ry, rz, seed=1, n=9):
    """A lumpy cushion of moss, its flat side down at y 0."""
    rng = random.Random(seed)
    w = [(rng.uniform(4, 9), rng.uniform(0, 6), rng.uniform(4, 9), rng.uniform(0, 6)) for _ in range(3)]

    def f(co):
        x, y, z = co[0] / rx, co[1] / ry, co[2] / rz
        a = 1 + .16 * sum(math.sin(q[0] * x * .5 + q[1]) * math.sin(q[2] * z * .5 + q[3]) for q in w)
        return Vector((co[0] * a, max(co[1], -.25 * ry) * (1 + .4 * (a - 1)), co[2] * a))
    return vm.deform(vm.ellipsoid(rx, ry, rz, n + 3, n - 3), f)


def moss_paint(dark="33591F", light="8CC24A"):
    lo, hi = rgb(dark), rgb(light)
    return lambda co: blend(lo, hi, .5 + .5 * math.sin(co[0] * 47 + co[2] * 31) * math.cos(co[2] * 53 - co[0] * 19 + co[1] * 40))


def drape(points, drop, seed=1, normal=(0, 0, 1)):
    """Moss hanging in ragged strands from an edge."""
    rng = random.Random(seed)
    q = smooth(points, 3)
    n = Vector(normal)
    out = []
    for a, b in zip(q, q[1:]):
        h = drop * rng.uniform(.45, 1.1)
        side = (b - a) * .62
        m = (a + b) * .5
        out.append(k.shard([tuple(m + side * s + n * z + Vector((0, y, 0))) for s, z, y in
                            ((-1, 0, 0), (1, 0, 0), (-.9, .035, -.01), (.9, .035, -.01), (-.55, .03, -h * .6), (.5, .028, -h * .7), (rng.uniform(-.3, .3), .012, -h))], 0))
    return vm.merge(*out)


# ------------------------------------------------------------------ the flytrap

def trap(width, height, side=1, cup=.30, teeth=9, bite=.20, nu=9, nv=15):
    """One lobe of a flytrap: hinged along Y at x 0, reaching to `side` X,
    its red inside facing +Z. Returns (inside, outside, teeth, hairs, rim)."""
    def at(u, v, lift=0.0):
        """u 0..1 out from the hinge, v -1..1 up it."""
        full = (1 - abs(v) ** 2.6) ** .5
        x = width * u * (.05 + .95 * full)
        y = height * .5 * v * lerp(.50, 1, math.sin(math.pi * .5 * min(u * 1.25, 1)))
        z = -cup * width * math.sin(math.pi * min(u, 1) * .82) * full + .16 * width * u ** 4 * full
        return Vector((x * side, y, z + lift))
    vs = [math.sin(math.pi * .5 * (-1 + 2 * j / (nv - 1))) * .995 for j in range(nv)]
    grid = [[at(i / (nu - 1), v) for v in vs] for i in range(nu)]
    inside, outside = sheet(grid, (0, 0, 1), .034 * width / .7)
    edge = [at(1, v) for v in vs]
    rim = vm.tube(edge, .02 * width / .7, 6)
    spikes = []
    for i in range(teeth):
        v = math.sin(math.pi * .5 * lerp(-.80, .80, i / (teeth - 1)))
        p = at(1, v)
        out = Vector((side * (.35 + .65 * (1 - v * v)), v * .95, 0)).normalized()
        # Each tooth leaves the rim outward and curls in over the open mouth.
        l = bite * (1 - .30 * abs(v))
        a, b, c = p, p + out * l * .55 + Vector((0, 0, l * .30)), p + out * l * .80 + Vector((0, 0, l * .95))
        r = .017 * bite / .2
        spikes.append(vm.tube(smooth([a, b, c], 3), r, 5, [r * w for w in (1.25, 1.2, 1.05, .88, .66, .42, .10)]))
    hairs = []
    for u, v in ((.40, .28), (.40, -.30), (.62, 0)):
        p = at(u, v)
        hairs.append(vm.tube([p, p + Vector((side * .01, .02, .10 * width / .7))], .006, 4, [.008, .004]))
        hairs.append(vm.moved(vm.ellipsoid(.017, .017, .017, 6, 4), tr(*(p + Vector((side * .01, .02, .11 * width / .7))))))
    return inside, outside, vm.merge(*spikes), vm.merge(*hairs), rim


def trap_paint(width, stops=("7A1030", "D81E4C", "F2607E", "C8D85A")):
    """Deep red at the hinge, hot pink in the bowl, a green lip, thin veins."""
    vein = rgb("A01238")

    def color(co):
        u = abs(co[0]) / width
        c = ramp(stops, u ** .8)
        return blend(vein, c, .30 + 6 * abs(math.sin(co[1] * 21 / width + u * 3)))
    return color


# ------------------------------------------------------------------ crystals

def spikes(list_, sides=5, flat_root=True):
    """Crystals along +Y: (x, z, lean x, lean z, length, radius) each."""
    return vm.merge(*[vm.moved(k.crystal(l, r, sides, w=0), tr(x, 0, z) @ rot(x=lz, z=-lx) @ rot(x=-90)) for x, z, lx, lz, l, r in list_])


def aim(p, d):
    """A place at p whose +Z runs along d."""
    return tr(*p) @ Vector(d).to_track_quat('Z', 'Y').to_matrix().to_4x4()


def gem_path(points, radii, sides=5, twist=0.0):
    """A cut crystal branch: straight facets between points, sharp at its end."""
    pts = [Vector(p) for p in points]
    return k.sweep([tuple(p) for p in pts], (.3, .2, 1), [[(r * math.cos(2 * math.pi * (i + .5) / sides + twist * j), r * math.sin(2 * math.pi * (i + .5) / sides + twist * j)) for i in range(sides)] for j, r in enumerate(radii)])


# ------------------------------------------------------------------ insects

def wing(length, chord, side=1, sweep=.0, n=10):
    """A dragonfly's wing from the root along `side` X, flat to Z. Returns
    (membrane, veins, stigma, tip)."""
    def lead(t):
        return chord * (.26 + .30 * math.sin(math.pi * min(t * 1.02, 1) ** .8)) * smoothstep(1.05, .86, t) + chord * .02 + sweep * t * t

    def trail(t):
        return -chord * (.12 + .62 * math.sin(math.pi * t ** .72) ** .8) * smoothstep(1.06, .80, t) + sweep * t * t

    def at(t, w, z=0.0):
        a, b = lead(t), trail(t)
        return Vector((side * length * t, lerp(b, a, w), z + .10 * length * t * t - .012 * math.cos(w * math.pi * 3)))
    ts = [i / n for i in range(n + 1)]
    front, back = sheet([[at(t, w) for w in (0, .33, .66, 1)] for t in ts], (0, 0, 1), .008)
    veins = [vm.tube([at(t, 1, .002) for t in ts], .012, 4, [lerp(.022, .009, t) for t in ts]),
             vm.tube([at(t, .72, -.001) for t in ts], .007, 3, [lerp(.013, .005, t) for t in ts]),
             vm.tube([at(t, .40, -.001) for t in ts[:-2]], .006, 3, [lerp(.011, .004, t) for t in ts[:-2]]),
             vm.tube([at(t, 0, 0) for t in ts], .005, 3)]
    for i in range(2, n):
        t = (i + .4) / n
        veins.append(vm.tube([at(t, 1), at(t - .03, .50, -.002), at(t + .01, 0)], .0036, 3))
    a, b = .80, .90
    st = vm.ribbon([at(lerp(a, b, i / 3), .90, .012) for i in range(4)], [(0, 0, 1)] * 4, chord * .11, .024)
    tip, tipb = sheet([[at(lerp(.88, 1.0, i / 3), w, .005) for w in (0, .33, .66, 1)] for i in range(4)], (0, 0, 1), .018)
    return vm.merge(front, back), vm.merge(*veins), st, vm.merge(tip, tipb)
