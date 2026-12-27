"""Shared pieces of the five Orbit flagships (Chain Reaction, Still Point,
Galaxy Eater, Black Heart, One Giant Leap): repainting a Voyager's own body,
curved armor, sealed helmets, rings and small worlds."""

import math

import bmesh
import numpy as np
import skinkit
import vm
from mathutils import noise
from skinkit import rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins._court import around, blend, sheet


# ------------------------------------------------------------------ paint

def dress(table, rest=None, only=None):
    """change() for Skin.body(): paints each of the Voyager's own pieces anew.
    `table` goes from a piece's role ("hull", "trim", "paint2", "accent",
    "tint", "core", "var:_x") or its own color ("B4BAC0") or number to a color
    as the pens take it, to None (drop it) or to True (leave it). A function
    gets the point on the standing Voyager. `rest` is for all others."""
    def change(p):
        role = p["role"].split("+")[0]
        own = ""
        if role == "rgb:FFFFFF" and p["color"] is not None:
            own = "%02X%02X%02X" % tuple(int(round(x * 255)) for x in p["color"](p["bm"].verts[:][0].co))
        elif role.startswith("rgb:"):
            own = role[4:]
        c = True
        for key in (p["i"], own, role):
            if key in table:
                c = table[key]
                break
        else:
            c = rest if role != "team" and rest is not None else True
        if c is True:
            return True
        if c is None:
            return False
        if callable(c):
            at = p["place"].copy()
            p["color"] = lambda co: c(at @ co)
            p["role"] = "rgb:FFFFFF+ink"
        else:
            p["role"], p["color"] = skinkit.look(c)
            if p["color"] is None and not p["role"].startswith(("glow", "ghost", "glass")):
                p["color"] = None
        return True
    return change


def speckle(a, c, size=6.0, seed=0.0, bias=0.0):
    """Paint in clouds of `a` and `c` ("RRGGBB")."""
    x, y = rgb(a), rgb(c)

    def fn(w):
        q = Vector((w.x, w.y, w.z)) * size + Vector((seed, 3 * seed, 0))
        t = .5 + .6 * noise.noise(q) + .4 * noise.noise(q * 2.7) + bias
        return blend(x, y, t)
    return fn


def upward(stops, y0, y1):
    """Paint that runs through `stops` from y0 up to y1."""
    cs = [rgb(h) for h in stops]

    def fn(w):
        t = min(max((w.y - y0) / (y1 - y0), 0), 1) * (len(cs) - 1)
        i = min(int(t), len(cs) - 2)
        return blend(cs[i], cs[i + 1], t - i)
    return fn


# ------------------------------------------------------------------ shapes

def wrap(d0, d1, rows, thick=.016, cols=8, cz=0.0, cut=None):
    """Armor curved round a limb from angle d0 to d1 (0 in front, 90 left):
    `rows` are (y, rx, rz) from top to bottom. `cut(u, v)` moves a point's
    height: u 0..1 round, v 0..1 down."""
    grid = []
    for i in range(cols + 1):
        u = i / cols
        col = []
        for j, (y, rx, rz) in enumerate(rows):
            v = j / (len(rows) - 1)
            col.append(around(lerp(d0, d1, u), rx, rz, y + (cut(u, v) if cut else 0), cz))
        grid.append(col)
    return sheet(grid, thick)


def jagged(seed, deep, cols, v0=.5):
    """cut() for wrap(): a torn lower edge."""
    r = np.random.default_rng(seed).uniform(-1, 1, cols + 1)
    return lambda u, v: float(r[int(round(u * cols))]) * deep * max(0, (v - v0) / (1 - v0))


def arc(r, a0, a1, wide, high, n=12, lift=0.0, squash=1.0):
    """A piece of a flat ring round Y, its section a box: `wide` across,
    `high` tall. Angles in degrees, 0 along +X."""
    pts, side = [], []
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n))
        pts.append((math.cos(a) * r, lift, math.sin(a) * r * squash))
        side.append((math.cos(a), 0, math.sin(a)))
    w, h = wide / 2, high / 2
    bm, rows = bmesh.new(), []
    for p, s in zip(pts, side):
        p, s = Vector(p), Vector(s)
        rows.append([bm.verts.new(p + s * x + Vector((0, y, 0))) for x, y in ((-w, -h), (w, -h), (w, h), (-w, h))])
    for a, c in zip(rows, rows[1:]):
        for q in range(4):
            bm.faces.new((a[q], a[(q + 1) % 4], c[(q + 1) % 4], c[q]))
    if abs(a1 - a0) >= 360:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    else:
        bm.faces.new(rows[0])
        bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def on_ring(a, r, y=0.0):
    """The place at angle a (degrees) on a ring: +Z looks out, +Y up."""
    q = math.radians(a)
    return tr(math.cos(q) * r, y, math.sin(q) * r) @ rot(y=90 - a)


def spike(r, length, sides=5):
    """A thin spire on +Y."""
    return vm.lathe([(r, 0), (r * .7, length * .5), (.0015, length)], sides)


def bolt(size=1.0):
    """Her bolt, head up, `size` of a hand long: (head, shaft with threads)."""
    head = vm.merge(vm.moved(vm.cylinder(.030 * size, .030 * size, .022 * size, 6, .004 * size), tr(0, .034 * size, 0)),
                    vm.moved(vm.cylinder(.034 * size, .034 * size, .006 * size, 14, .001), tr(0, .020 * size, 0)))
    turns = [(.0135 if i % 2 else .0170, .018 - i * .0062) for i in range(14)]
    shaft = vm.lathe([(r * size, y * size) for r, y in turns] + [(.009 * size, -.076 * size)], 10)
    return head, shaft


def pane(w, h):
    """A flat, one-sided piece of light facing +Z: two triangles."""
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((x * w / 2, y * h / 2, 0)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    return bm


# ------------------------------------------------------------------ worlds

def world(r, kind, seed=1.0, segs=16, rings=10):
    """(a ball, its paint) for a small planet: `kind` a list of "RRGGBB" for
    bands, or ("land", sea, land, snow) for a world with coasts."""
    bm = vm.ellipsoid(r, r, r, segs, rings)
    if kind[0] == "land":
        sea, land, snow = (rgb(h) for h in kind[1:4])

        def fn(co):
            n = noise.noise(Vector(co) / r * 1.5 + Vector((seed, 2, seed)))
            c = blend(sea, land, smoothstep(.02, .10, n))
            return blend(c, snow, smoothstep(.72, .84, abs(co[1]) / r + n * .2))
        return bm, fn
    cs = [rgb(h) for h in kind]

    def bands(co):
        t = (co[1] / r * .5 + .5) * (len(cs) * 1.6) + .5 * noise.noise(Vector(co) / r * 2 + Vector((seed, 0, 0)))
        i = int(math.floor(t))
        return blend(cs[i % len(cs)], cs[(i + 1) % len(cs)], smoothstep(.55, .95, t - i))
    return bm, bands


def helmet(s, paint, visor, r=.186, brow=.100, wide=.128, seal="4A5070", rim=None, at=(0, .015, 0), deep="000000", cols=28):
    """A closed helmet: a smooth shell with a window for the visor, and the seal
    at the neck. `visor` is (dark, light) for glass that brightens upward."""
    c = np.array(at)

    def field(p):
        d = k.ell(p, tuple(c), (r, r * 1.02, r))
        return k.ss(d, k.ell(p, (0, at[1] - .008, r + .012), (wide, brow * .88, .100)), .012)
    yaws = k.dense_front(int(cols * .6), cols - int(cols * .6))
    bm = k.sculpt(field, tuple(c), yaws, [-72, -50, -36, -25, -15, -6, 3, 12, 22, 34, 47, 60, 74], .4)
    s.on("head").add(bm, paint)
    lo, hi = rgb(visor[0]), rgb(visor[1])
    glass = vm.sphere_patch(r - .010, -56, 56, -31, 31, 14, 7, center=(0, at[1] - .004, -.003))
    s.on("head").add(glass, visor[0] + "mn" if lo == hi else lambda co: blend(lo, hi, smoothstep(-.05, .09, co[1])))
    s.on("head").add(vm.torus(.118, .024, 18, 6), seal + "m", local=tr(0, -.150, 0))
    if rim:
        pts = []
        for i in range(26):
            a = 2 * math.pi * i / 25
            x, y = wide * .98 * math.cos(a), at[1] - .008 + brow * .82 * math.sin(a)
            z = math.sqrt(max((r + .001) ** 2 - x * x - (y - at[1]) ** 2, .0004))
            pts.append(Vector((x, y, z)))
        s.on("head").add(vm.tube(pts, .008, 5), rim)


def glints(s, node, spots, color, r=.176, lift=.004, at=(0, .012, -.003)):
    """Small lights on the visor: (yaw, pitch, size)."""
    out = []
    for yaw, up, size in spots:
        a, e = math.radians(yaw), math.radians(up)
        d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        out.append(vm.moved(vm.ellipsoid(size, size, .003, 6, 3), k.place(Vector(at) + d * (r + lift), d)))
    s.on(node).add(vm.merge(*out), color)


def visor_line(s, yaw0, yaw1, up, color, r=.177, w=.006, bow=0.0, at=(0, .012, -.003)):
    """A line of light across the visor."""
    pts = []
    for i in range(11):
        t = i / 10
        a, e = math.radians(lerp(yaw0, yaw1, t)), math.radians(up + bow * math.sin(math.pi * t))
        pts.append(Vector(at) + Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))) * r)
    s.on("head").add(vm.tube(pts, w, 5, [w * (.4 if i in (0, 10) else 1) for i in range(11)]), color)


def counts(b):
    """Triangles so far (before the outline)."""
    return sum(sum(len(f.verts) - 2 for f in p["bm"].faces) for p in b.pieces)


# ------------------------------------------------------------------ cloth

def robe(rows, folds=9, deep=.016, d0=-180, d1=180, cols=40, thick=.012, hem=None, cz=0.0, seed=0.0):
    """Cloth hanging round the body: `rows` are (y, rx, rz) from the top down,
    folded deeper toward the hem. `hem(d)` moves the lower edge."""
    n = len(rows) - 1
    grid = []
    for i in range(cols + 1):
        d = lerp(d0, d1, i / cols)
        a = math.radians(d)
        col = []
        for j, (y, rx, rz) in enumerate(rows):
            v = j / n
            f = deep * v ** .8 * (math.sin(a * folds + seed) + .45 * math.sin(a * (folds * 2 - 3) + 1.3 + seed))
            q = around(d, rx + f, rz + f, y, cz)
            if hem is not None:
                q.y += hem(d) * v ** 3
            col.append(q)
        grid.append(col)
    return sheet(grid, thick)


def edge_line(rows, j, out=.004, d0=-180, d1=180, cols=40, folds=9, deep=.016, hem=None, cz=0.0, seed=0.0):
    """The points of row j of the robe() with the same numbers, `out` in front."""
    n = len(rows) - 1
    y, rx, rz = rows[j]
    v = j / n
    pts = []
    for i in range(cols + 1):
        d = lerp(d0, d1, i / cols)
        a = math.radians(d)
        f = deep * v ** .8 * (math.sin(a * folds + seed) + .45 * math.sin(a * (folds * 2 - 3) + 1.3 + seed)) + out
        q = around(d, rx + f, rz + f, y, cz)
        if hem is not None:
            q.y += hem(d) * v ** 3
        pts.append(q)
    return pts


def sleeve(s, node, paint, trim, lining, y0=.0, y1=-.40, r0=.105, r1=.150, drop=.10, cuff=.010, like=None):
    """A wide sleeve down an arm, longer at the back. Bends with the elbow."""
    rows = [(lerp(y0, y1, t), lerp(r0, r1, t ** 1.6), lerp(r0, r1, t ** 1.6) * 1.06) for t in (0, .2, .4, .6, .8, 1)]
    hem = lambda d: -drop * (.5 - .5 * math.cos(math.radians(d)))
    pen = s.on(node, like=like)
    pen.add(robe(rows, 5, .008, cols=18, hem=hem), paint)
    pen.add(vm.tube(edge_line(rows, 5, .001, cols=18, folds=5, deep=.008, hem=hem), cuff, 5), trim)
    y = lerp(y0, y1, .82)
    pen.add(vm.moved(vm.cylinder(r1 * .86, r1 * .86, .006, 16), tr(0, y, 0)), lining)


def specks(s, node, points, color, sizes=(.006, .009, .014), seed=1, like=None):
    """Four-pointed stars laid on (place, normal)s, as one light piece."""
    rnd = np.random.default_rng(seed)
    out = []
    for p, n in points:
        r = float(rnd.choice(sizes, p=[.5, .33, .17]))
        bm = bmesh.new()
        ring = [bm.verts.new(((r if q % 2 == 0 else r * .3) * math.cos(math.pi * q / 4), (r * 1.3 if q % 2 == 0 else r * .3) * math.sin(math.pi * q / 4), 0)) for q in range(8)]
        bm.faces.new(ring)
        out.append(vm.moved(bm, k.place(Vector(p) + Vector(n).normalized() * .004, n)))
    s.on(node, like=like).add(vm.merge(*out), color)
