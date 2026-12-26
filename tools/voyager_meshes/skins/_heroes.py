"""Shared shapes of the Small Heroes set (Moon Landing, Last Campfire, Sky
Whale, Best Friend, Wish): cloth that carries emblems, things cut from paper and
card, crumpled foil, small stars and the lines between them, craters, and fur or
hide sculpted over a distance field. Godot's axes, like everything here.
"""

import math
import random

import bmesh
import numpy as np
import vm
from mathutils import noise
from skinkit import curve, rgb
from skins._night_wings import spots
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def mix(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def ramp(stops, t):
    """The color at t (0 to 1) of a list of "RRGGBB"."""
    t = min(max(t, 0.0), 1.0) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return mix(rgb(stops[i]), rgb(stops[i + 1]), t - i)


def fade(stops, a, b, axis=1):
    return lambda co: ramp(stops, (co[axis] - a) / (b - a))


def bright(pen, bm, color, local=None, flat=False, ink=True):
    """Paint with light in it. `color` is a hex or a function of the point."""
    paint = color if callable(color) else (lambda c: lambda co: c)(rgb(color))
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF+bright" + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, color=paint, flat=flat)


# ------------------------------------------------------------------ cloth

def cloth(pen, at, us, ts, paint, lining=None, thick=.012, lit=False):
    """A sheet through at(u, t), painted by paint(u, t) -> (r, g, b)."""
    rows = [[Vector(at(u, t)) for t in ts] for u in us]
    out, back = k.shell(rows, thick)
    flat = [p for r in rows for p in r]
    look = spots(flat, [paint(u, t) for u in us for t in ts])
    (bright if lit else lambda p, *a: p.add(*a))(pen, out, look)
    pen.add(back, lining or look)


def wrap(at, bm, u, t, su, st, side=-1, lift=.006):
    """Lays a flat piece (drawn in XY, facing +Z) on the sheet at(u, t): x runs
    along u (su per meter), y up along -t (st per meter). `side` -1 is its back."""
    e = 1e-3

    def fn(co):
        a, b = u - side * -1 * co.x * su * -1, t - co.y * st
        p = Vector(at(a, b))
        n = (Vector(at(a + e, b)) - p).cross(Vector(at(a, b + e)) - p)
        n.normalize()
        if n.z * side < 0:
            n = -n
        return p + n * (lift + co.z)
    out = vm.deform(bm, fn)
    bmesh.ops.recalc_face_normals(out, faces=out.faces)
    return out


def star(points, outer, inner, thick, spin=0.0, puff=0.0):
    """A cut star facing +Z. `puff` raises a ridge along each ray on both sides."""
    bm, rim, n = bmesh.new(), [], points * 2
    for i in range(n):
        r, a = (outer, inner)[i % 2], math.pi / 2 + math.pi * i / points + math.radians(spin)
        rim.append((r * math.cos(a), r * math.sin(a)))
    f = [bm.verts.new((x, y, thick / 2)) for x, y in rim]
    b = [bm.verts.new((x, y, -thick / 2)) for x, y in rim]
    c, d = bm.verts.new((0, 0, thick / 2 + puff)), bm.verts.new((0, 0, -thick / 2 - puff))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((f[i], f[j], c))
        bm.faces.new((b[j], b[i], d))
        bm.faces.new((b[i], b[j], f[j], f[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def crescent(r, thick, bite=.80, shift=.36, n=18, spin=0.0):
    """A crescent moon facing +Z, its back to -X before `spin`."""
    a0 = math.acos(max(-1, min(1, (r * r + (shift * r) ** 2 - (bite * r) ** 2) / (2 * r * r * shift))))
    out = [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(a0, 2 * math.pi - a0, n)]
    tip = Vector((out[-1][0] - shift * r, out[-1][1]))
    b0 = math.atan2(-tip.y, tip.x)
    inn = [(shift * r + bite * r * math.cos(b), bite * r * math.sin(b)) for b in np.linspace(-b0, -(2 * math.pi - b0), n)][1:-1]
    bm = bmesh.new()
    m = Matrix.Rotation(math.radians(spin), 4, "Z")
    loops = []
    for z in (thick / 2, -thick / 2):
        loops.append(([bm.verts.new(m @ Vector((*p, z))) for p in out], [bm.verts.new(m @ Vector((*p, z))) for p in inn]))
    for o, i in loops:
        i = i[::-1]
        for q in range(len(o) - 1):
            a, b = (i[max(q - 1, 0)], i[min(q, len(i) - 1)])
            vs = [o[q], o[q + 1], b] + ([a] if a is not b else [])
            bm.faces.new(vs)
    (o, i), (p, j) = loops
    for a, b in ((o, p), (i, j)):
        for q in range(len(a) - 1):
            bm.faces.new((a[q], a[q + 1], b[q + 1], b[q]))
    for x, y in ((0, -1), (-1, 0)):
        bm.faces.new((o[x], i[y], j[y], p[x]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ foil, stone, light

def crumple(bm, much=.006, size=16.0, seed=0.0):
    """Dents a surface like foil that has been used before."""
    bm.normal_update()
    move = [(v, v.normal * noise.noise(v.co * size + Vector((seed, 3, 7))) * much * 2) for v in bm.verts]
    for v, d in move:
        v.co += d
    return bm


def duct(pts, r, n, segs=14, deep=.12, r1=None):
    """A ribbed foil tube through `pts`, `n` ribs along it."""
    line = curve([Vector(p) for p in pts], 8) if len(pts) > 2 else [Vector(p) for p in pts]
    long = [0.0]
    for a, b in zip(line, line[1:]):
        long.append(long[-1] + (b - a).length)
    at, rad = [], []
    for i in range(n * 2 + 1):
        d = long[-1] * i / (n * 2)
        j = max(q for q in range(len(line) - 1) if long[q] <= d + 1e-9)
        at.append(line[j].lerp(line[j + 1], (d - long[j]) / max(long[j + 1] - long[j], 1e-9)))
        rad.append(lerp(r, r1 if r1 is not None else r, i / (n * 2)) * (1 + (deep / 2 if i % 2 else -deep / 2)))
    return vm.tube(at, r, segs, rad)


def pitted(center, r, pits, rough=.0):
    """The field of a round moon: pits are (direction, size, depth)."""
    c = np.array(center, float)
    rows = [(np.array(Vector(d).normalized()), s, h) for d, s, h in pits]

    def field(p):
        q = p - c
        ln = np.linalg.norm(q, axis=1) + 1e-9
        d = ln - r
        for n, s, h in rows:
            x = np.linalg.norm(q / ln[:, None] - n, axis=1) / s
            d = d + h * np.where(x < 1, 1 - x ** 3, 0) - h * .55 * np.exp(-((x - 1.12) / .16) ** 2)
        return d
    return field


def dots(spots_, r=.016, points=4):
    """Little cut lights at [(place, normal[, size])]."""
    parts = []
    for row in spots_:
        p, n = row[:2]
        q = r * (row[2] if len(row) > 2 else 1)
        parts.append(vm.moved(star(points, q, q * .34, .002, puff=.003), k.place(Vector(p), Vector(n))))
    return vm.merge(*parts)


def lines(pairs, r=.005, segs=4):
    return vm.merge(*[vm.tube([Vector(a), (Vector(a) + Vector(b)) / 2, Vector(b)], r, segs) for a, b in pairs])


# ------------------------------------------------------------------ night

def night(low="0B1030", mid="1E2A6E", violet="4A2F92", teal="1D5C8C", size=2.6, seed=0.0):
    """The night sky as paint: blue with clouds of violet and teal."""
    a, b, c, d = (rgb(h) for h in (low, mid, violet, teal))

    def fn(w):
        w = Vector(w)
        x = .5 + .5 * noise.noise(w * size + Vector((3 + seed, 1, 7)))
        y = noise.noise(w * size * 1.4 + Vector((11, 4 + seed, 2)))
        o = mix(a, b, smoothstep(.25, .75, x))
        o = mix(o, c, smoothstep(.10, .5, y) * .85)
        return mix(o, d, smoothstep(.12, .5, -y) * .75)
    return fn


def aim(p, d, roll=0.0):
    """A place at `p` whose +Z looks along `d`."""
    return k.place(Vector(p), Vector(d)) @ rot(z=roll)


def locks(rng, spots_, low, high, flat=.42, segs=5, droop=.0, lit=False):
    """Locks of hair: [(root, direction, length, radius)]. Returns (bmesh, paint)."""
    parts, pts, cols = [], [], []
    a, b = rgb(low), rgb(high)
    for p, d, ln, r in spots_:
        p, d = Vector(p), Vector(d).normalized()
        side = d.orthogonal().normalized() * rng.uniform(-.18, .18) * ln
        line = [p, p + d * ln * .38 + side * .6, p + d * ln * .74 + side + Vector((0, -droop * ln * .5, 0)), p + d * ln + side * .3 + Vector((0, -droop * ln, 0))]
        bm = vm.tube(line, r, segs, [r * .7, r, r * .66, r * .05])
        parts.append(bm)
        for i, q in enumerate(line):
            pts.append(q)
            cols.append(mix(a, b, i / 3 + rng.uniform(-.12, .12)))
    return vm.merge(*parts), spots(pts, cols)


def rng(seed):
    return random.Random(seed)


# ---------------------------------------------------------------- animals

def along(rings, n=20, power=2.0, cap0=.5, cap1=.6):
    """A body lying along Z (+Z its front) through rings (z, half width, half
    height, y of the middle), in rising z."""
    bm = vm.loft([(z, rx, ry, power, 0, -y) for z, rx, ry, y in rings], n, cap0=cap0, cap1=cap1)
    return vm.moved(bm, rot(x=90))


def limb(pts, radii, n=12, per=3, flat=1.0):
    """A smooth leg or neck through `pts`; `flat` squeezes it along X."""
    from skinkit import curve
    c = curve([Vector(p) for p in pts], per)
    k = len(radii) - 1
    r = []
    for i in range(len(c)):
        t = i / (len(c) - 1) * k
        j = min(int(t), k - 1)
        r.append(lerp(radii[j], radii[j + 1], smoothstep(0, 1, t - j) * .5 + (t - j) * .5))
    bm = vm.tube(c, r[0], n, r)
    if flat != 1.0:
        x = sum(p[0] for p in pts) / len(pts)
        vm.deform(bm, lambda q: Vector((x + (q.x - x) * flat, q.y, q.z)))
    return bm


def ear(pts, wide, thick=.012):
    """A pointed ear or horn plate through `pts`, `wide` at each, cupped forward."""
    rows = [[Vector(p) + Vector((w * u, 0, -abs(u) * w * .5)) for u in (-1, -.5, 0, .5, 1)] for p, w in zip(pts, wide)]
    from voyagers import o6kit as k
    a, b = k.shell(rows, thick)
    return vm.merge(a, b)
