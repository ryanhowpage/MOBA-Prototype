"""Fur for higher tier skins: shaggy locks laid in rows over a body, thick
curved horns and tusks, and a sculpted head painted by the point. Used by
Mountain Yak and Mammoth."""

import math
import random

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, tr
from voyagers import o6kit as k

from skins._sea_life import Paint, blend, put, ramp, rgb, smooth


def locks(spots, stops, seed=1, thick=.24, curl=.34, rings=4, vary=.16):
    """Locks of hair. `spots`: (root, normal, down, length, width[, lift]).
    Each one swells away from the body, sweeps a little to one side and ends
    in a point; `stops` color it from root to tip, its middle ridge lighter.
    Returns (bmesh, paint)."""
    bm, paint, rnd = bmesh.new(), Paint(), random.Random(seed)
    for spot in spots:
        p, n, down = (Vector(v) for v in spot[:3])
        ln, w = spot[3], spot[4]
        lift = spot[5] if len(spot) > 5 else .012
        n.normalize()
        d = (down - n * down.dot(n)).normalized()
        side = d.cross(n)
        sway = rnd.uniform(-curl, curl)
        ln *= rnd.uniform(.88, 1.12)
        tone = rnd.uniform(-vary, vary)
        rows = []
        for i in range(rings):
            t = i / rings
            c = p + d * ln * t + side * sway * ln * t * t + n * (lift * (1 - .3 * t) - (.55 * w * thick if i == 0 else 0) + w * .22 * math.sin(math.pi * min(t * 1.1, 1)))
            half = w * .5 * (.46, 1.0, .86, .50, .3)[i] if rings <= 5 else w * .5 * (1 - t * .6)
            deep = w * thick * (.55 if i == 0 else 1.0 - .45 * t)
            dark, light = ramp(stops, t * .80), ramp(stops, min(t * .80 + .30, 1))
            dark = tuple(min(x * (.80 + tone), 1) for x in dark)
            light = tuple(min(x * (1.12 + tone), 1) for x in light)
            rows.append([paint.vert(bm, c + side * half, dark), paint.vert(bm, c + n * deep, light), paint.vert(bm, c - side * half, dark)])
        end = p + d * ln + side * sway * ln * 1.25 + n * lift * .4
        tip = paint.vert(bm, end, tuple(min(x * (1.08 + tone), 1) for x in ramp(stops, 1)))
        for a, b in zip(rows, rows[1:]):
            for i in range(3):
                j = (i + 1) % 3
                bm.faces.new((a[i], a[j], b[j], b[i]))
        for i in range(3):
            bm.faces.new((rows[-1][i], rows[-1][(i + 1) % 3], tip))
        bm.faces.new(rows[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def rows(at, ys, n, length, width, seed=1, arc=(0.0, 360.0), flare=.0, skip=None, lift=.012):
    """Spots for locks() in staggered rows: `at(deg, y)` gives a point on the
    body and its normal. `length` and `width` may be one number or one per row."""
    rnd, out = random.Random(seed), []
    pick = lambda v, i: v[i] if isinstance(v, (list, tuple)) else v
    whole = arc[1] - arc[0] >= 359
    for i, y in enumerate(ys):
        m = pick(n, i)
        for j in range(m):
            u = (j + (.5 if i % 2 else 0)) / (m if whole else max(m - 1, 1))
            if u > 1:
                continue
            deg = lerp(arc[0], arc[1], u) + rnd.uniform(-3, 3)
            if skip is not None and skip(deg % 360, y):
                continue
            p, nr = at(deg, y + rnd.uniform(-.012, .012))
            out.append((p, nr, Vector((nr.x * flare, -1, nr.z * flare)), pick(length, i), pick(width, i), pick(lift, i)))
    return out


def round_body(rings, n=2.2, cx=0.0, cz=0.0):
    """at(deg, y) for rows(), over (y, rx, rz) rings; 0 is the front, 90 left."""
    body = k.Skin(rings, n)

    def at(deg, y):
        p, nr = body.around(deg, y)
        return p + Vector((cx, 0, cz)), nr
    return at


def horn(pts, r0, r1, stops, segs=10, per=5, ribs=0.0, pinch=0.0):
    """A horn or tusk through `pts`, ringed near its root by `ribs` (0..1)."""
    line = smooth([Vector(p) for p in pts], per)
    m = len(line) - 1
    radii = []
    for i in range(m + 1):
        t = i / m
        r = lerp(r0, r1, t ** 1.15)
        if ribs and t < .62:
            r *= 1 + ribs * (.5 if i % 2 else -.5) * (1 - t / .62)
        radii.append(r)
    bm = vm.tube(line, r0, segs, radii)
    paint, at = {}, Paint.key

    def color(co):
        i = min(range(m + 1), key=lambda q: (line[q] - Vector(co)).length_squared)
        c = ramp(stops, i / m)
        f = .86 if ribs and i % 2 == 0 and i / m < .62 else 1.0
        return tuple(x * f for x in c)
    return bm, color


def flag(w, h, nx=5, ny=3, wave=.02, seed=0, phase=0.0, swallow=0.0):
    """A small cloth hanging from its top edge (y 0), billowing along Z."""
    g = []
    for i in range(nx + 1):
        u = i / nx
        col = []
        for j in range(ny + 1):
            v = j / ny
            y = -h * v + (swallow * abs(u - .5) * -2 * v if swallow else 0)
            col.append(((u - .5) * w * (1 - .06 * v), y, wave * v * math.sin(u * 5 + phase) + wave * 1.4 * v * v))
        g.append(col)
    out, back = k.shell(g, .008)
    return vm.merge(out, back)


def head(field, center, cols, pitches, tint, reach=.7):
    """k.sculpt with a painter that takes (n, 3) points."""
    return k.sculpt(field, center, cols, pitches, reach), k.paint(tint)


def swing(s, node, names):
    """A weight rule for hair hanging from `node` in sectors: `names` maps an
    angle round Y (0 front, 90 left) to the pivot that part swings on, mixed
    over the seams between them."""
    ways = [(math.radians(a), s.b.bone(n)) for a, n in names.items()]

    def rule(co):
        yaw, out = math.atan2(co[0], co[2]), {}
        for a, bone in ways:
            w = max(0.0, math.cos(yaw - a)) ** 2.5
            if w > .02:
                out[bone] = w
        return out or {s.b.bone(node): 1.0}
    return rule
