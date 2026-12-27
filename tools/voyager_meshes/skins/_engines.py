"""Pieces the Engines set shares: turned parts that face forward, trusses of
railroad track, cut stone, rows of rivets and tiny lit windows."""

import math
import random

import bmesh
import vm
from skins import _fire_rock as f
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

rgb, blend, noise, metal = f.rgb, f.blend, f.noise, f.metal


def pick(form, *a):
    return a[form - 1]


def hung(s, node, at):
    """A pen that draws in the space of a pivot's parent, onto the pivot that sits at `at`."""
    pen = s.on(node)
    pen.place = tr(*[-a for a in at])
    return pen


def forward(profile, segs=20):
    """A turned part of (radius, z) points facing +Z. It may double back on itself."""
    from skinkit import turned
    return vm.moved(turned(profile, segs), rot(x=90))


def worn(low, high, freq=7.0, seed=0.0, tip="", y=None):
    """Mottled paint from `low` to `high`; with `y` = (y0, y1) also darker toward y0."""
    a, c = rgb(low), rgb(high)

    def paint(co):
        t = noise(co, freq, seed)
        if y is not None:
            t = .35 * t + .65 * vm.smoothstep(y[0], y[1], co[1])
        return blend(a, c, t)
    return paint


def rivets(spots, r=.012):
    return vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots])


def rock(seed, r, planes=16, rough=.18, cols=0):
    """A broken stone: the hull of random points on an ellipsoid of half sizes r."""
    dice, pts = random.Random(seed), []
    for i in range(planes):
        y = 1 - 2 * (i + .5) / planes
        a = i * 2.39996 + dice.uniform(-.4, .4)
        q = math.sqrt(1 - y * y)
        s = 1 - dice.random() * rough * 2
        pts.append((r[0] * q * math.cos(a) * s, r[1] * y * s, r[2] * q * math.sin(a) * s))
    return k.shard(pts, 0)


def crystals(rows, sides=6):
    """Cut crystals: (place, direction, length, radius) each, as one piece."""
    return vm.merge(*[vm.moved(k.crystal(ln, r, sides, 0, 0), k.place(Vector(p), Vector(d))) if abs(Vector(d).normalized().y) < .999
                      else vm.moved(k.crystal(ln, r, sides, 0, 0), tr(*p) @ rot(x=-90 if d[1] > 0 else 90)) for p, d, ln, r in rows])


def gem_paint(rows, dark, mid, light):
    """Paint for crystals(): dark at the root, light at the tip."""
    a, c, e = rgb(dark), rgb(mid), rgb(light)
    at = [(Vector(p), Vector(d).normalized(), ln) for p, d, ln, _ in rows]

    def paint(co):
        co = Vector(co)
        best, t = 9.0, 0.0
        for p, d, ln in at:
            q = min(max((co - p).dot(d) / ln, 0), 1)
            far = (co - p - d * ln * q).length
            if far < best:
                best, t = far, q
        side = .10 * math.sin(co.x * 90 + co.z * 70)
        t = min(max(t + side, 0), 1)
        return blend(a, c, t * 2) if t < .5 else blend(c, e, t * 2 - 1)
    return paint


def loop_track(pen, r, rail, tie, gauge=.085, ties=26, w=.011, a0=0.0, a1=360.0, tie_size=(.150, .014, .036)):
    """Railroad track laid in a ring of radius r, flat round Y."""
    full = a1 - a0 >= 360
    n = 44 if full else max(6, int(44 * (a1 - a0) / 360))
    for d in (-gauge / 2, gauge / 2):
        pts = [((r + d) * math.sin(math.radians(lerp(a0, a1, i / n))), .016, (r + d) * math.cos(math.radians(lerp(a0, a1, i / n)))) for i in range(n if full else n + 1)]
        pen.add(k.sweep(pts, (0, 1, 0), [(-w, -w * .7), (w, -w * .7), (w, w * .7), (-w, w * .7)], close=full), rail, flat=True)
    m = max(2, round(ties * (a1 - a0) / 360))
    bits = [vm.moved(k.bar(tie_size[2], tie_size[1], tie_size[0]), rot(y=lerp(a0, a1, (i + .5) / m)) @ tr(0, 0, r)) for i in range(m)]
    pen.add(vm.merge(*bits), tie, flat=True)


def windows(spots, size=(.012, .016)):
    """Tiny lit windows: (place, way they face) each."""
    return vm.merge(*[vm.moved(k.bar(size[0], size[1], .006), k.place(Vector(p), Vector(n))) for p, n in spots])


def pine(h, r):
    """(leaves, trunk) of a tiny pine on +Y."""
    return vm.merge(*[vm.moved(vm.cylinder(r * (1 - .28 * i), .001, h * .42, 6), tr(0, h * (.16 + .24 * i), 0)) for i in range(3)]), vm.cylinder(r * .22, r * .18, h * .2, 5)


def slab_star(n, r0, r1, depth, bevel=.004):
    pts = [((r0, r1)[i % 2] * math.cos(math.pi / 2 + i * math.pi / n), (r0, r1)[i % 2] * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(n * 2)]
    return vm.slab(pts, depth, bevel, 1)
