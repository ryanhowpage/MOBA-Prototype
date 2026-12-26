"""Shapes and paint shared by the Myths From Home flagships: chain, cut rock,
pleated cloth, laurel, cloud scrolls, thread."""

import math

import numpy as np
import vm
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF+ink"
METAL = "rgb:FFFFFF+metal+ink"
BRIGHT = "rgb:FFFFFF+bright+ink"


# ------------------------------------------------------------------ paint

def rock(low, high, vein=None, size=9.0, seed=0.0):
    """Weathered stone: two grays, darker below, with an odd pale vein."""
    a, c = f.rgb(low), f.rgb(high)
    v = f.rgb(vein) if vein else None

    def fn(co):
        t = f.noise(co, size, seed)
        out = f.blend(a, c, smoothstep(.25, .8, t))
        if v is not None:
            q = 1 - min(abs(f.noise(co, size * .55, seed + 5.0) - .5) * 16, 1)
            out = f.blend(out, v, .55 * q * q)
        return out
    return fn


def repaint(p, fn, metal=False, bright=False):
    """Paints one of the Voyager's own pieces with `fn` of its place in the
    standing model (for Skin.body's `change`)."""
    place = p["place"].copy()
    p["role"] = METAL if metal else BRIGHT if bright else INK
    p["color"] = lambda co: fn(place @ co)
    return True


def lit(role):
    """A piece that shines or shows the team: these are never repainted."""
    return role in ("team", "tint", "core") or role.split(":")[0] in ("var", "glow", "ghost", "glass")


def plain(pen, bm, paint, local=None, flat=False, bright=False, ink=False):
    """Adds a painted piece without the dark outline (small leaves, feathers),
    or with `bright` paint that stays clear on a dark map."""
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    if isinstance(paint, str):
        c = f.rgb(paint)
        paint = lambda co: c
    pen.b.add(bm, "rgb:FFFFFF" + ("+bright" if bright else "") + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, flat=flat, color=paint)


# ------------------------------------------------------------------ chain

def link(size, r, long=1.45, segs=8, sides=4):
    """One chain link in the XY plane, longest along Y."""
    bm = vm.torus(size, r, segs, sides)
    return vm.moved(bm, vm.scl(1, long, 1) @ rot(x=90))


def links(line, size, long=1.45, turn=0.0):
    """Places for links along `line`, each turned a quarter from the last."""
    pts = [Vector(p) for p in line]
    run = [0.0]
    for a, c in zip(pts, pts[1:]):
        run.append(run[-1] + (c - a).length)
    step = size * long * 1.42
    n = max(1, int(run[-1] / step))
    out, i = [], 0
    for q in range(n):
        at = (q + .5) / n * run[-1]
        while run[i + 1] < at:
            i += 1
        d = (pts[i + 1] - pts[i]).normalized()
        p = pts[i].lerp(pts[i + 1], (at - run[i]) / max(run[i + 1] - run[i], 1e-6))
        out.append(f.aim(p, d, turn + 90 * (q % 2)))
    return out


def chain(pen, line, size, r, color, long=1.45, segs=8, turn=0.0, smooth=6):
    """A chain of links along a smooth line through `line`."""
    pts = f.spline(line, smooth) if len(line) > 2 else line
    for m in links(pts, size, long, turn):
        pen.add(link(size, r, long, segs), color, m)


def broken(pen, at, size, r, color, gap=70):
    """A link that has been pulled open."""
    pts = [(math.sin(math.radians(a)) * size, math.cos(math.radians(a)) * size * 1.4, .012 * math.sin(math.radians(a))) for a in np.linspace(gap / 2, 360 - gap / 2, 11)]
    pen.add(vm.tube(pts, r, 5), color, at)


# ------------------------------------------------------------------ rock

def boulder(seed, r, planes=16, rough=.16, k_=.014, cols=12, rows=8):
    """A faceted stone with radii `r`, for flat shading."""
    field = k.cut_stone(seed, planes, r, rough, k_)
    return k.sculpt(field, (0, 0, 0), [360 * i / cols for i in range(cols)], list(np.linspace(-78, 78, rows)), max(r) * 1.7)


def crag(seed, r, n=16, w=.014, jitter=.22):
    """A block split off a mountain: crisp flat faces, radii `r`."""
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996 + rng.uniform(-jitter, jitter) * 2
        q = math.sqrt(1 - y * y)
        s = 1 + rng.uniform(-jitter, jitter * .3)
        pts.append((math.cos(a) * q * r[0] * s, y * r[1] * s, math.sin(a) * q * r[2] * s))
    return k.shard(pts, w)


def peak(seed, r, height, ridges=5, cols=20, rows=8, deep=.26, lean=(0, 0)):
    """A mountain standing on Y=0: ridges run down from a sharp top."""
    rng = np.random.default_rng(seed)
    ph, amp = rng.uniform(0, 6.28, 3), rng.uniform(.6, 1, 3)
    rings = []
    for j in range(rows + 1):
        t = j / rows
        w = (1 - t) ** 1.12
        ring = []
        for i in range(cols):
            a = 2 * math.pi * i / cols
            saw = abs(((a * ridges / (2 * math.pi) + .10 * math.sin(5 * t + ph[0])) % 1) * 2 - 1)
            q = 1 - deep * saw * (1 - .4 * t) + .07 * amp[0] * math.sin(3 * a + ph[1] + 4 * t) + .05 * amp[1] * math.sin(7 * a + ph[2] - 6 * t)
            y = height * (t + .035 * math.sin(4 * a + ph[1]) * (1 - t) * t * 4)
            ring.append((math.cos(a) * r[0] * w * q + lean[0] * t, y, math.sin(a) * r[1] * w * q + lean[1] * t))
        rings.append(ring)
    return rings


def skinned(rings, cap=True):
    """A skin over closed rings of points (the last one may be a tip)."""
    import bmesh
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(loops[0])
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    if cap:
        bm.faces.new(loops[0])
        bm.faces.new(loops[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ cloth

def skirt(rings, folds, deep, a0=0.0, a1=360.0, cols=None, rows=5, thick=.010, hem=0.0, sharp=.6):
    """Pleated cloth round the hips. `rings` are (y, rx, rz) from the waist down;
    the pleats open toward the hem. Returns (outside, lining)."""
    whole = a1 - a0 >= 359.9
    cols = cols or folds * 4
    g = []
    for i in range(cols + 1):
        a = math.radians(lerp(a0, a1, i / cols))
        w = math.sin(a * folds)
        w = math.copysign(abs(w) ** sharp, w)
        col = []
        for j in range(rows + 1):
            t = j / rows
            x = t * (len(rings) - 1)
            q = min(int(x), len(rings) - 2)
            y, rx, rz = (lerp(u, v, x - q) for u, v in zip(rings[q], rings[q + 1]))
            d = deep * (.25 + .75 * t) * w
            col.append((math.sin(a) * (rx + d), y + hem * t * w, math.cos(a) * (rz + d)))
        g.append(col)
    return k.shell(g, thick)


# ------------------------------------------------------------------ laurel, cloud, thread

def leaf(length, wide, bend=.25, thick=.008):
    """A laurel leaf along +Y from the origin, its ridge toward +Z."""
    rows, n = [], 5
    for j in range(n + 1):
        t = j / n
        w = wide * math.sin(math.pi * min(.97, .10 + .87 * t)) ** .8
        z = bend * length * t * t
        rows.append([(-w, t * length, z - thick * .4), (0, t * length, z + thick), (w, t * length, z - thick * .4), (0, t * length, z - thick * 1.1)])
    return skinned(rows)


def scroll(r, turns=1.5, w=.34, segs=22, start=0.0, hand=1, sides=6):
    """A cloud curl in the XY plane: a rolled band that thins toward its heart."""
    pts, radii = [], []
    for i in range(segs + 1):
        t = i / segs
        a = start + hand * 2 * math.pi * turns * t
        q = r * (1 - .80 * t)
        pts.append((math.cos(a) * q, math.sin(a) * q, 0))
        radii.append(r * w * .5 * (1 - .45 * t))
    return vm.tube(pts, r * .1, sides, radii)


def star(r, inner=.42, points=4, thick=.3):
    """A small star that reads from any side: two pyramids back to back."""
    import bmesh
    bm = bmesh.new()
    ring = [bm.verts.new((math.sin(math.pi * i / points) * (r if i % 2 == 0 else r * inner), math.cos(math.pi * i / points) * (r if i % 2 == 0 else r * inner), 0)) for i in range(points * 2)]
    for z in (r * thick, -r * thick):
        tip = bm.verts.new((0, 0, z))
        for i in range(points * 2):
            bm.faces.new((ring[i], ring[(i + 1) % (points * 2)], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def bolts(pen, spots, r, color, high=.6):
    for m in spots:
        pen.add(vm.ellipsoid(r, r, r * high, 7, 4), color, m)
