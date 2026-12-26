"""River stones, moon rock and leaves for higher tier skins: rounded stones with
bands, speckles and moss, and a bonsai. Used by Balancing Stones, Shattered Moon
and Grave Guard."""

import math
import random

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins._fur import blend, put, rgb, smooth


def wobble(seed, amount, scale=1.0):
    """A soft, even bumpiness over space."""
    rng = np.random.default_rng(seed)
    f, ph = rng.normal(0, 1, (5, 3)) * 9 * scale, rng.uniform(0, 6.28, 5)
    return lambda p: amount * np.sin(p @ f.T + ph).sum(1) / 5 * 1.6


def river(seed, r, dark="6E747C", light="B4BAC0", band=None, moss=0.0, cols=18, rows=8, rough=.05):
    """A river stone of half sizes r = (x, y, z), flat on top and below, with
    bands of another color and `moss` (0..1) grown over its top. Returns
    (bmesh, paint)."""
    r = np.array(r, float)
    n = 2.35
    lump = wobble(seed, rough * r.min(), .10 / r.mean())
    edge = wobble(seed + 50, .22, .11 / r.mean())
    tilt = np.random.default_rng(seed).normal(0, .30, 3)

    def green(p):
        up = p[:, 1] / r[1]
        side = np.hypot(p[:, 0] / r[0], p[:, 2] / r[2])
        return k.step(.0, .16, up * .75 + edge(p) - (1.02 - moss * 1.05) + .22 * side * moss) if moss > 0 else np.zeros(len(p))

    def field(p):
        q = np.abs(p) / r
        d = ((q ** n).sum(1) ** (1 / n) - 1) * r.min()
        return d + lump(p) - .012 * green(p)
    yaws = [360.0 * i / cols for i in range(cols)]
    flat = r[1] / max(r[0], r[2])
    pitches = [math.degrees(math.atan(math.tan(math.radians(a)) * flat)) if abs(a) < 89 else a for a in (lerp(-82, 82, j / (rows - 1)) for j in range(rows))]
    bm = k.sculpt(field, (0, 0, 0), yaws, pitches, float(r.max()) * 1.6)
    a, b = k.srgb(dark), k.srgb(light)
    line = k.srgb(band) if band else None

    def tint(p):
        t = np.clip(.42 + .40 * p[:, 1] / r[1] + 1.4 * edge(p * 1.7), 0, 1)
        c = k.mix(np.tile(a, (len(p), 1)), b, t)
        if line is not None:
            s = p[:, 1] / r[1] + p @ (tilt / r) * .6
            c = k.mix(c, line, k.step(.16, .05, np.abs(s - .12)) * .85)
        g = green(p)
        m = k.mix(np.tile(k.srgb("3F6630"), (len(p), 1)), k.srgb("93B850"), np.clip(.5 + 2.6 * edge(p * 3.1) + .3 * p[:, 1] / r[1], 0, 1))
        return c * (1 - g[:, None]) + m * g[:, None]
    return bm, k.paint(tint)


def leaves(s, node, pts, normals, size=.055, step=.052, seed=1, dark="35502C", light="7C9A4C", stem=.010, weights=None):
    """An ivy vine: a stem through `pts` lying on a surface with `normals`, and
    pointed leaves to both sides, each standing a little off it."""
    rnd = random.Random(seed)
    line = smooth([Vector(p) for p in pts], 4)
    ns = smooth([Vector(n) for n in normals], 4)
    put(s, node, vm.tube(line, stem, 5, [lerp(stem, stem * .45, i / (len(line) - 1)) for i in range(len(line))]), "4A3A26", ink=False, weights=weights)
    shape = [(0, -.10), (.34, -.30), (.62, .04), (.40, .20), (.30, .52), (0, 1.0), (-.30, .52), (-.40, .20), (-.62, .04), (-.34, -.30)]
    run, side = 0.0, 1
    parts, tones = [], []
    for a, b, n in zip(line, line[1:], ns):
        run += (b - a).length
        if run < step:
            continue
        run = 0.0
        d = (b - a).normalized()
        n = (n - d * n.dot(d)).normalized()
        out = (d.cross(n) * side + d * rnd.uniform(-.1, .5) + n * .25).normalized()
        up = (n - out * n.dot(out) + d * rnd.uniform(-.3, .3)).normalized()
        up = (up - out * up.dot(out)).normalized()
        x = out.cross(up)
        w = size * rnd.uniform(.78, 1.2)
        m = vm.Matrix(((x.x, out.x, up.x, 0), (x.y, out.y, up.y, 0), (x.z, out.z, up.z, 0), (0, 0, 0, 1)))
        bm = vm.bmesh.new()
        o = a + n * stem
        top = bm.verts.new(o + (m @ Vector((0, .32 * w, .10 * w))))
        ring = [bm.verts.new(o + (m @ Vector((p[0] * w, p[1] * w, -.05 * w - .12 * w * (p[1] > .9))))) for p in shape]
        under = bm.verts.new(o + (m @ Vector((0, .32 * w, -.10 * w))))
        for i in range(10):
            j = (i + 1) % 10
            bm.faces.new((ring[i], ring[j], top))
            bm.faces.new((ring[j], ring[i], under))
        vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        tone = rnd.random()
        c = blend(rgb(dark), rgb(light), tone)
        mid = blend(c, rgb("C8D8A0"), .38)
        at = Vector(top.co)
        put(s, node, bm, lambda co, c=c, mid=mid, at=at: mid if (Vector(co) - at).length < .001 else c, ink=False, weights=weights, flat=True)
        side = -side


def bonsai(s, node, pads, trunk, seed=1, blossom=None):
    """A small old tree: `trunk` (points) from its roots up, and `pads`
    (middle, half sizes) of leaves, each on a branch from the trunk."""
    line = smooth([Vector(p) for p in trunk], 5)
    m = len(line) - 1
    bark = lambda co: blend(rgb("4A3220"), rgb("8A6442"), .5 + .5 * math.sin(co.y * 120 + co.x * 60))
    put(s, node, vm.tube(line, .05, 8, [lerp(.052, .016, (i / m) ** .8) * (1 + .10 * math.sin(i * 2.1)) for i in range(m + 1)]), bark)
    for i in range(5):
        a = 2 * math.pi * i / 5 + .3
        o, d = line[0], Vector((math.cos(a), 0, math.sin(a)))
        put(s, node, vm.tube([o + Vector((0, .055, 0)) + d * .02, o + d * .062 + Vector((0, .016, 0)), o + d * .118 + Vector((0, -.022, 0))], .018, 5, [.022, .018, .006]), bark, ink=False)
    rnd = random.Random(seed)
    for i, (at, r) in enumerate(pads):
        at = Vector(at)
        near = min(line[m // 3:], key=lambda p: (p - at).length + max(0, p.y - at.y) * 2)
        put(s, node, vm.tube([near, near.lerp(at, .5) + Vector((0, -.012, 0)), at], .014, 5, [.020, .014, .010]), bark, ink=False)
        rr, lump = np.array(r, float), wobble(seed * 10 + i, .020, 2.6)
        bm = k.sculpt(lambda p: k.ell(p, (0, 0, 0), rr) + lump(p) + .5 * np.maximum(0, -p[:, 1] - rr[1] * .35), (0, 0, 0), [30.0 * j for j in range(12)], [-60, -28, -4, 18, 40, 62, 82], .6)
        put(s, node, bm, k.paint(lambda p, h=rr[1]: k.mix(np.tile(k.srgb("2F5A2E"), (len(p), 1)), k.srgb("8FBF4C"), np.clip(.45 + .45 * p[:, 1] / h - 14 * lump(p), 0, 1))), local=tr(*at))
        for j in range(3 if blossom else 0):
            a, e = rnd.uniform(0, 6.28), rnd.uniform(.35, 1.1)
            q = Vector((math.cos(a) * math.cos(e) * r[0], math.sin(e) * r[1], math.sin(a) * math.cos(e) * r[2])) * 1.04
            put(s, node, vm.slab([(.028 * (1 if t % 2 else .52) * math.cos(math.pi * t / 5), .028 * (1 if t % 2 else .52) * math.sin(math.pi * t / 5)) for t in range(10)], .012, 0), blossom, local=tr(*at) @ k.place(q, q), ink=False, flat=True)
