"""Houses, towers, windows, trees, hills and planets for the Worlds skins
(World Builder, Sleeping Giant, City That Walks, Top Of The World, Master
Builder). A `pen` is what Skin.on() returns; everything is in Godot's axes: X
the Voyager's left, Y up, Z the front."""

import math
import random

import bmesh
import numpy as np
import vm
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

LAMP = "FFD27Ag"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def blend(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def shade(h, by):
    """Color `h` lighter (by > 0) or darker, as "RRGGBB"."""
    c = blend(rgb(h), (1, 1, 1) if by > 0 else (0, 0, 0), abs(by))
    return "".join("%02X" % round(x * 255) for x in c)


def ramp(stops, t):
    """The color at t (0..1) of a list of "RRGGBB"."""
    t = min(max(t, 0.0), 1.0) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return blend(rgb(stops[i]), rgb(stops[i + 1]), t - i)


def rise(low, high, a, b):
    """Paint from `low` at height a to `high` at b."""
    lo, hi = rgb(low), rgb(high)
    return lambda co: blend(lo, hi, smoothstep(a, b, co[1]))


def side(n, off=0.0, x=0.0, y=0.0):
    """A place on a wall: n 0 front, 1 left, 2 back, 3 right, `off` from the
    middle. X runs along the wall and Z out of it."""
    return rot(y=90 * n) @ tr(x, y, off)


def bare(pen, bm, color, local=None, flat=False):
    """Adds a painted piece without the dark outline (small things on others)."""
    if isinstance(color, str):
        c = rgb(color)
        color = lambda co: c
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF", pen.w, at=pen.at, local=local, flat=flat, color=color)


# ---------------------------------------------------------------- buildings

def panes(spots):
    """Flat window panes, one sheet: spots of (place, width, height)."""
    bm = bmesh.new()
    for m, w, h in spots:
        bm.faces.new([bm.verts.new(m @ Vector(p)) for p in ((-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0))])
    return bm


def grid(pen, at, cols, rows, w, h, dx, dy, seed=0, lit=.6, colors=(LAMP,), dark="1B2440"):
    """`cols` x `rows` small windows on a wall at `at` (its middle), a share
    `lit` of them alight."""
    rng, by = random.Random(seed), {}
    for i in range(cols):
        for j in range(rows):
            c = rng.choice(colors) if rng.random() < lit else dark
            by.setdefault(c, []).append((at @ tr((i - (cols - 1) / 2) * dx, (j - (rows - 1) / 2) * dy, .002), w, h))
    for c, spots in by.items():
        if c == dark:
            bare(pen, panes(spots), c, flat=True)
        else:
            pen.add(panes(spots), c, flat=True)


def window(pen, at, w, h, frame="F4EBD8", glass=LAMP, sill=True, cross=True):
    """A framed window with a sill, lit from inside."""
    pen.add(k.bar(w + .036, h + .036, .022), frame, at, flat=True)
    pen.add(panes([(at @ tr(0, 0, .0125), w, h)]), glass, flat=True)
    if cross:
        bare(pen, vm.merge(vm.moved(k.bar(w, .012, .008), tr(0, h * .06, 0)), k.bar(.012, h, .008)), frame, at @ tr(0, 0, .016), flat=True)
    if sill:
        pen.add(k.bar(w + .07, .022, .050), frame, at @ tr(0, -h / 2 - .022, .016), flat=True)


def shutters(pen, at, w, h, color):
    for d in (-1, 1):
        m = at @ tr(d * (w / 2 + .055), 0, .010)
        pen.add(k.bar(.070, h + .03, .020), color, m, flat=True)
        bare(pen, vm.merge(*[vm.moved(k.bar(.050, .008, .006), tr(0, h * (.4 - .2 * i), .012)) for i in range(5)]), shade(color, -.35), m, flat=True)


def door(pen, at, w, h, color, frame="F4EBD8", light=LAMP):
    """A door with an arched light over it; `at` is the middle of its foot."""
    pen.add(k.bar(w + .06, h + .04, .030), frame, at @ tr(0, h / 2 + .01, 0), flat=True)
    pen.add(k.bar(w, h, .036), color, at @ tr(0, h / 2, .004), flat=True)
    for y in (.27, .62):
        for d in (-1, 1):
            bare(pen, k.bar(w * .34, h * .25, .006), shade(color, -.28), at @ tr(d * w * .22, h * y, .024), flat=True)
    pen.add(panes([(at @ tr(0, h * .88, .0235), w * .78, h * .13)]), light, flat=True)


def bricks(pen, at, w, h, tones, n, seed=0, size=(.074, .030), out=(), deep=.012):
    """Single bricks standing a little out of a wall `w` x `h` whose middle is
    `at`, laid on courses, clear of the (x, y, width, height) boxes in `out`."""
    rng, used, by = random.Random(seed), set(), {}
    bw, bh = size
    rows, cols = int(h / bh / 1.25), int(w / bw / 1.12)
    for _ in range(n * 6):
        if len(used) >= n:
            break
        r, c = rng.randrange(rows), rng.randrange(cols)
        x, y = (c - (cols - 1) / 2 + (.25 if r % 2 else -.25)) * bw * 1.12, (r - (rows - 1) / 2) * bh * 1.25
        if (r, c) in used or abs(x) + bw / 2 > w / 2 or any(abs(x - a) < (e + bw) / 2 and abs(y - b) < (f + bh) / 2 for a, b, e, f in out):
            continue
        used.add((r, c))
        by.setdefault(rng.choice(tones), []).append(vm.moved(k.bar(bw, bh, deep), tr(x, y, 0)))
    for tone, parts in by.items():
        bare(pen, vm.merge(*parts), tone, at, flat=True)


def gable(pen, at, w, h, d, wall, tile, rows=4, eave=.045, trim=None, over=.03):
    """A pitched roof, its ridge along Z: `at` is the middle of its foot."""
    pen.add(vm.slab([(-w / 2, 0), (w / 2, 0), (0, h)], d - .02, .002, 1), wall, at, flat=True)
    run, a = math.hypot(w / 2, h), math.atan2(h, w / 2)
    ln = run + eave
    for q in (-1, 1):
        for i in range(rows):
            t = (i + .5) / rows * ln
            m = at @ tr(q * (w / 2 + eave * math.cos(a) - t * math.cos(a)), t * math.sin(a) - eave * math.sin(a), 0) @ rot(z=-q * math.degrees(a)) @ tr(0, .012, 0) @ rot(z=q * 3.5)
            pen.add(k.bar(ln / rows * 1.22, .020, d + over * 2), shade(tile, .10 if i % 2 else -.06), m, flat=True)
        if trim:
            for z in (-1, 1):
                pen.add(k.bar(ln, .034, .018), trim, at @ tr(q * (w / 4 + eave * .5 * math.cos(a)), h / 2 - eave * .5 * math.sin(a) - .010, z * (d / 2 + over + .006)) @ rot(z=-q * math.degrees(a)), flat=True)
    pen.add(k.bar(.040, .026, d + over * 2 + .012), shade(tile, -.25), at @ tr(0, h + .018, 0), flat=True)


def cottage(pen, at, w, h, d, wall="F6E7C8", tile="B8573A", glass=LAMP, seed=0, chimney=True, windows=True):
    """A tiny house, its door to +Z: about 150 triangles."""
    pen.add(k.bar(w, h, d), wall, at @ tr(0, h / 2, 0), flat=True)
    top, run = at @ tr(0, h, 0), math.hypot(w / 2, w * .42)
    pen.add(vm.slab([(-w / 2, 0), (w / 2, 0), (0, w * .42)], d, 0, 1), wall, top, flat=True)
    for q in (-1, 1):
        pen.add(k.bar(run * 1.28, w * .07, d * 1.18), tile, top @ tr(q * w * .28, w * .21, 0) @ rot(z=-q * 40) , flat=True)
    if chimney:
        pen.add(k.bar(w * .15, w * .34, w * .15), "9A8C7C", top @ tr(w * .25, w * .38, -d * .2), flat=True)
    bare(pen, k.bar(w * .24, h * .58, .008), "6B3F26", at @ tr(0, h * .29, d / 2), flat=True)
    if windows:
        spots = [(at @ tr(q * w * .31, h * .56, d / 2 + .003), w * .20, h * .34) for q in (-1, 1)]
        spots += [(at @ tr(0, h + w * .15, d / 2 + .003), w * .15, w * .15)]
        spots += [(at @ rot(y=90 * q) @ tr(0, h * .55, w / 2 + .003), d * .34, h * .36) for q in (-1, 1)]
        spots += [(at @ rot(y=180) @ tr(q * w * .22, h * .55, d / 2 + .003), w * .22, h * .36) for q in (-1, 1)]
        pen.add(panes(spots), glass, flat=True)


# ---------------------------------------------------------------- things that grow and live

def pine(pen, at, h, tones=("1F4A34", "3E8A50"), tiers=3, segs=7, snow=None):
    """A fir `h` tall standing on `at`."""
    pen.add(vm.cylinder(h * .055, h * .045, h * .22, 5), "5A3A24", at, flat=True)
    for i in range(tiers):
        t = i / tiers
        y, r, ln = h * (.14 + .27 * i * 3 / tiers), h * lerp(.30, .15, t), h * (.42 if i < tiers - 1 else .86 - .27 * (tiers - 1) * 3 / tiers)
        col = rise(tones[0], tones[1], 0, ln)
        if snow:
            a, b, c = rgb(tones[0]), rgb(tones[1]), rgb(snow)
            col = lambda co, ln=ln: blend(blend(a, b, co[1] / ln), c, smoothstep(.10, .45, co[1] / ln))
        pen.add(vm.lathe([(r * .30, .012 * h), (r, 0), (r * .52, ln * .45), (.002, ln)], segs, True, False), col, at @ tr(0, y, 0) @ rot(y=25 * i), flat=True)


def oak(pen, at, h, tones=("3F7A2E", "9ACB4A"), seed=0, blobs=4):
    """A round tree `h` tall."""
    rng = random.Random(seed)
    pen.add(vm.cylinder(h * .075, h * .045, h * .55, 6), "6A4629", at, flat=True)
    for i in range(blobs):
        a, far = 2.4 * i + rng.random(), 0 if i == 0 else h * .19
        r = h * (.30 if i == 0 else rng.uniform(.17, .23))
        y = h * (.70 if i == 0 else rng.uniform(.52, .74))
        pen.add(vm.ellipsoid(r, r * .86, r, 8, 5), rise(tones[0], tones[1], -r * .7, r * .8), at @ tr(math.sin(a) * far, y, math.cos(a) * far))


def sheep(pen, at, h):
    pen.add(vm.ellipsoid(h * .42, h * .36, h * .58, 8, 5), "FBF6EA", at @ tr(0, h * .60, 0))
    pen.add(vm.ellipsoid(h * .16, h * .19, h * .21, 6, 4), "3A3238", at @ tr(0, h * .78, h * .58))
    bare(pen, vm.merge(*[vm.moved(k.bar(h * .09, h * .34, h * .09), tr(x * h * .2, h * .17, z * h * .3)) for x in (-1, 1) for z in (-1, 1)]), "3A3238", at, flat=True)


def bird(pen, at, s, color="FFFFFF", spread=20):
    """A bird on the wing: two bent blades, `s` across."""
    for q in (-1, 1):
        w = k.shard([(0, 0, s * .16), (0, 0, -s * .14), (q * s * .30, s * .10, s * .06), (q * s * .28, s * .10, -s * .12), (q * s * .5, s * .02, -s * .10), (0, -s * .02, 0)], 0)
        bare(pen, w, color, at, flat=True)
    pen.add(vm.ellipsoid(s * .055, s * .055, s * .20, 6, 4), color, at)


def flag(pen, at, w, h, color, pole=.0, wave=.5, stripe=None):
    """A cloth flying toward +X from its pole at the origin."""
    n, bm, sides = 8, bmesh.new(), []
    for o in (.004, -.004):
        sides.append([[bm.verts.new((w * i / n, y * lerp(1, .82, i / n), math.sin(i / n * 5.2) * w * .10 * wave * (i / n + .2) + o)) for i in range(n + 1)] for y in (h / 2, 0, -h / 2)])
    f, g = sides
    for i in range(n):
        for j in range(2):
            bm.faces.new((f[j + 1][i], f[j + 1][i + 1], f[j][i + 1], f[j][i]))
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    a, b = rgb(color), rgb(stripe or color)
    pen.add(bm, lambda co: blend(a, b, smoothstep(.10, .02, abs(co[1]) / h)), at)
    if pole:
        pen.add(vm.cylinder(.012, .010, pole, 6), "D8D2C4", at @ tr(0, h / 2 - pole + .03, 0))


# ---------------------------------------------------------------- ground

class Noise:
    """Soft bumps over a direction: the same seed gives the same land."""

    def __init__(self, seed, scale=1.0, octaves=3):
        rng = np.random.default_rng(seed)
        self.rows = [(rng.normal(0, 1, (6, 3)) * scale * 2.0 ** o, rng.uniform(0, 6.28, 6), .55 ** o) for o in range(octaves)]

    def __call__(self, p):
        """-1 to 1, about."""
        v = np.array(tuple(p), float)
        return float(sum(a * np.sin(f @ v + ph).sum() / 3.2 for f, ph, a in self.rows) / sum(a for _, _, a in self.rows))


def ball(r, cols, rows, height):
    """A globe of radii `r` whose surface lies `height(direction)` further out
    (a share of its radius)."""
    bm = vm.ellipsoid(1, 1, 1, cols, rows)
    for v in bm.verts:
        d = v.co.normalized()
        v.co = Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * (1 + height(d))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def over(r, paint):
    """Vertex paint for a ball(): paint(direction, share of extra height)."""
    def fn(co):
        d = Vector((co[0] / r[0], co[1] / r[1], co[2] / r[2]))
        n = d.length
        return paint(d / max(n, 1e-6), n - 1)
    return fn


def slim(b, limit):
    """Takes the flattest edges out of the biggest pieces until the whole body
    is under `limit` triangles."""
    from skins import _desert
    _desert.slim(b, limit)


def bend(pts, per=2):
    """A smooth line through a few points."""
    from skinkit import curve
    return curve([Vector(q) for q in pts], per)


def vine(pen, pts, r0, r1, color, local=None, segs=5, per=2):
    """A root, branch or rope through `pts`, `r0` thick at its start and `r1`
    at its end."""
    line = bend(pts, per)
    n = len(line) - 1
    pen.add(vm.tube(line, r0, segs, [lerp(r0, r1, i / n) for i in range(n + 1)]), color, local)


def storeys(b, node, names, cuts):
    """Weights that hang each point on the floor it belongs to: below cuts[0]
    on `node`, then on names[0], names[1] ... Walls whose ends are on two floors
    slide into each other when the upper one comes down."""
    low, bones = b.bone(node), [b.bone(n) for n in names]

    def rule(co):
        got = low
        for y, bone in zip(cuts, bones):
            if co[1] >= y:
                got = bone
        return {got: 1.0}
    return rule
