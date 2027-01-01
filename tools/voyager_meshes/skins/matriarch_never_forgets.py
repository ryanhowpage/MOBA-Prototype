"""Never Forgets (Flagship): Matriarch as the statue in an old temple.

Form 1, Old Stone: worn gray stone with cracks, moss, chipped tusks and the
last of her paint. Form 2, Gold In The Cracks: the same cracks filled with
gold, the plum and ochre paint back, bronze bells on the seat and the outline
of a calf beside her. Form 3, Every Name: ivory and gold, her ears two sheets
of warm light with small painted scenes of the people she met, oil lamps on a
golden seat and two calves of light."""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _elephant as e
from skins._elephant import INKED, METAL, PLAIN, S, m
from skins._sea_life import blend, ramp, rgb
from vm import Vector, lerp, rot, tr

GOLD, LIGHT = "var:_gold_mat", "var:_ear_mat"
# Form 1, 2 and 3 of everything.
STONE = ("A09580", "A0988A", "F2E6CC")
PALE = ("C6BCA4", "C6BCA8", "FFF8E8")
DARK = ("5A564E", "655E54", "C8A878")
PLUM = ("7E625E", "7A3463", "8A3F6C")
OCHRE = ("A5936C", "DB9A34", "E8B64C")
TRIM = ("8A857A", "B8803A", "E9B84E")
FORM = 1


def of(kind):
    return kind[FORM - 1]


def trim():
    return INKED if FORM == 1 else METAL


def stone(p, tone):
    c = blend(rgb(of(STONE)), rgb(of(PALE)), .45 + 1.3 * e.fan_noise(p, 1.9) + .35 * (p[2] - 1.5))
    if FORM < 3:
        c = blend(c, rgb(of(DARK)), (e.fan_noise(p, 5.5) - .16) * 2.6)
        grow = (e.fan_noise(p + Vector((3, 1, 0)), 2.4) - (.02 if FORM == 1 else .22)) * 6
        c = blend(c, rgb("6E7A48"), min(max(grow, 0), .8))
    t = tone ** (2.0 if FORM == 1 else 1.6 if FORM == 2 else 1.1)
    return tuple(min(max(x * t, 0), 1) for x in c)


# ---------------------------------------------------------------- cracks and paint on the hide

def cracks(b, h, nose):
    """The same cracks in every form: dark, then full of gold."""
    rng = random.Random(41)
    role, color = (PLAIN, m.flat("2C2926")) if FORM == 1 else (GOLD, None)
    parts = []

    def run(center, a, c, da, dc, n, wide, kink):
        """Walks over the hide: angle a round, c up, wandering."""
        ways = []
        for i in range(n):
            ways.append((math.sin(a) * math.cos(c), -math.cos(a) * math.cos(c), math.sin(c)))
            a += da * rng.uniform(.5, 1.5) + rng.uniform(-kink, kink)
            c += dc * rng.uniform(.5, 1.5) + rng.uniform(-kink, kink)
        centers = [center] * n if not isinstance(center, list) else [Vector(center[0]).lerp(Vector(center[1]), i / (n - 1)) for i in range(n)]
        p, nr = h.land(centers, ways, .08)
        parts.append(e.ribbon(p, nr, wide, .010 if FORM == 1 else .016, taper=True))
        return ways, centers

    def tree(center, a, c, da, dc, n=8, wide=.042, kink=.10):
        ways, centers = run(center, a, c, da, dc, n, wide, kink)
        for i, s in ((n // 3, 1), (n * 2 // 3, -1)):
            w = Vector(ways[i])
            run(centers[i], math.atan2(w.x, -w.y), math.asin(max(min(w.z, 1), -1)), da * .3 + s * abs(dc) * .8 + s * .06, dc * .3 - s * abs(da) * .6, 5, wide * .62, kink * .7)
    face = (0, -1.05, 2.16)
    tree(face, .15, 1.25, .10, -.17, 8, .034, .07)
    tree(face, -.75, .95, -.02, -.16, 7, .032, .07)
    tree(face, 1.15, .75, -.05, -.17, 7, .032, .07)
    for s, y in ((1, -.42), (-1, -.36)):  # shoulders and chest
        tree((0, y, 1.58), 1.25 * s, .55, .03 * s, -.17, 8)
        tree((0, y, 1.45), .55 * s, .25, .07 * s, -.13, 7)
    for s in (1, -1):  # haunches and belly line
        tree((0, .85, 1.52), 1.75 * s, .75, .09 * s, -.17, 9)
        tree((0, .80, 1.45), 2.5 * s, .35, -.07 * s, -.14, 7)
        run((0, .25, 1.40), 1.1 * s, -.32, .16 * s, .01, 7, .034, .08)
    for i, (x, y) in enumerate(((.32, -.45), (-.32, -.45), (.32, .76), (-.32, .76))):  # legs
        s = 1 if x > 0 else -1
        a = (.5, 2.2, 1.4, .3)[i] * s
        run([(x, y, 1.02), (x, y, .24)], a, 0, .14, 0, 8, .036, .22)
    for bm in parts:
        b.add(bm, role, h.wear, color=color, ao=False)
    # One long crack winds down the trunk.
    line = m.spline(m.TRUNK, 40)
    r = np.interp(np.linspace(0, 1, 41), np.linspace(0, 1, 8), (.178, .160, .140, .120, .102, .088, .076, .068))
    p, nr = [], []
    for i in range(2, 34, 2):
        d = (line[i + 1] - line[i - 1]).normalized()
        a = -1.1 + i * .075 + .22 * math.sin(i * 1.9)
        side = Vector((1, 0, 0))
        up = side.cross(d).normalized()
        n = side * math.sin(a) + up * math.cos(a) * (1 if up.y < 0 else -1)
        p.append(line[i] + n * r[i] * .985)
        nr.append(n)
    b.add(e.ribbon(p, nr, .036, .012, taper=True), role, nose[0]["weights"], color=color, ao=False)


def painted(b, h):
    """Bands round her legs and a ring on each haunch, in what paint is left."""
    rng = random.Random(6)

    def worn(hexa):
        c, base = rgb(hexa), rgb(of(STONE))
        loss = (.52, .10, 0)[FORM - 1]
        return lambda co: blend(c, base, min(1, max(0, loss + 1.7 * loss * e.fan_noise(co, 9) + (.0 if FORM == 3 else .3 * e.fan_noise(co, 21)))))
    for x, y in ((.32, -.45), (-.32, -.45), (.32, .78), (-.32, .78)):
        for z, wide, kind in ((.31, .055, OCHRE), (.39, .085, PLUM)):
            b.add(e.hoop(h, (x, y, z), wide, .014), INKED if FORM > 1 else PLAIN, h.wear, color=worn(of(kind)))
    for s in (1, -1):
        (c,), (n,) = h.land([(0, .80, 1.46)], [(s, .32, .05)])
        t = Vector(n).cross(Vector((0, 0, 1))).normalized()
        u = t.cross(Vector(n))
        for r, k, wide, kind in ((.17, 14, .040, PLUM), (.095, 10, .036, OCHRE)):
            pts = [Vector(c) + (t * math.cos(2 * math.pi * i / k) + u * math.sin(2 * math.pi * i / k)) * r for i in range(k)]
            p, nr = h.land([q - Vector(n) * .16 for q in pts], [n] * k, .0)
            b.add(e.ribbon(p, nr, wide, .012, True), PLAIN, h.wear, color=worn(of(kind)))
        k = 8
        pts = [Vector(c) + (t * math.cos(2 * math.pi * i / k) + u * math.sin(2 * math.pi * i / k)) * .235 for i in range(k)]
        p, nr = h.land([q - Vector(n) * .16 for q in pts], [n] * k, .0)
        for q, nn in zip(p, nr):
            h.set(q, nn, vm.ellipsoid(.017, .008, .017, 6, 3), worn(of(OCHRE)), PLAIN)


def brow(b, h):
    """The plate of round bosses that temple elephants wear on the forehead."""
    rows = ((.52, 5, .070), (.36, 5, .068), (.20, 4, .066), (.05, 3, .062), (-.08, 2, .058), (-.20, 1, .058))
    metal = trim()
    for tilt, n, r in rows:
        half = (n - 1) * .165
        for i in range(n):
            a = -half + 2 * half * (i / (n - 1) if n > 1 else .5)
            way = (math.sin(a) * math.cos(tilt), -math.cos(a) * math.cos(tilt), math.sin(tilt) + .12)
            (p,), (nn,) = h.land([(0, -1.0, 2.10)], [way], .1)
            if FORM == 1 and (i + n) % 4 == 3:
                continue  # some have dropped off
            h.set(p, nn, vm.lathe([(r * .95, -.010), (r * .86, .016), (r * .45, .036), (.001, .042)], 8, False, True), of(TRIM) if (i + n) % 2 else of(OCHRE), metal)
    (p,), (nn,) = h.land([(0, -1.0, 2.10)], [(0, -.72, .92)], .1)
    for i in range(5):  # a lotus over it
        a = math.radians(-64 + 32 * i)
        ln = (.115, .15, .175, .15, .115)[i]
        q = Vector(p) + Vector((math.sin(a) * .05, -.01, .01))
        petal = vm.moved(vm.ellipsoid(.032, ln * .5, .013, 7, 5), tr(0, ln * .42, 0))
        h.set(q, (math.sin(a), -.25, math.cos(a)), petal, of(PLUM) if i % 2 else of(TRIM), INKED if i % 2 else metal)
    h.set(Vector(p) + Vector((0, -.03, .0)), (0, -.9, .5), vm.ellipsoid(.034, .034, .034, 8, 5), of(OCHRE), metal)


# ---------------------------------------------------------------- tusks

def tusks(b, head):
    whole = [(.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.82, 1.60), (.33, -2.12, 1.68), (.27, -2.36, 1.90), (.20, -2.44, 2.08)]
    short = [(-.17, -1.30, 1.86), (-.24, -1.52, 1.68), (-.31, -1.80, 1.60), (-.325, -1.96, 1.62)]
    tone = lambda co: blend(rgb(("A8A296", "E2D0AC", "F8EFDC")[FORM - 1]), rgb(("C9C3B4", "FFF4DC", "FFFFFF")[FORM - 1]), .5 + 1.6 * e.fan_noise(co, 6))
    if FORM == 1:
        rng = random.Random(3)
        for pts, radii in ((whole[:5] + [(.24, -2.41, 2.0)], (.074, .084, .074, .058, .044, .020)), (short, (.074, .084, .074, .058))):
            bm = m.tube(pts, radii, 12, 7)
            for v in bm.verts:  # chips and wear
                v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * .0065
            b.add(bm, INKED, head, color=tone, flat=True)
        return
    b.add(m.tube(whole, (.070, .080, .072, .058, .038, .006), 14, 9), INKED, head, color=tone)
    b.add(m.tube(short, (.070, .080, .072, .064), 8, 9), INKED, head, color=tone)
    for pts, spots in ((whole, ((.24, .104), (.52, .084), (.60, .076), (.86, .046))), (short, ((.36, .104), (.94, .082)))):
        line = m.spline(pts, 40)
        for t, r in spots:
            i = int(t * 40)
            ring = vm.torus(r * S * .92, .015 * S, 12, 5)
            b.add(vm.moved(ring, m.aim(line[i], line[min(i + 1, 40)] - line[i - 1])), METAL, head, color=m.flat(of(TRIM)))
    # The broken end is mended with gold.
    d = Vector(short[-1]) - Vector(short[-2])
    b.add(vm.moved(vm.lathe([(.062 * S, -.02), (.060 * S, .012), (.034 * S, .032), (.001, .036)], 9), m.aim(short[-1], d)), METAL, head, color=m.flat(of(OCHRE)))
    if FORM == 3:
        line = m.spline(whole, 60)
        p, nr = [], []
        for i in range(17, 50, 2):  # a gold vine winds round the whole one
            d = (line[i + 1] - line[i - 1]).normalized()
            x = d.orthogonal().normalized()
            a = i * .42
            n = x * math.cos(a) + d.cross(x) * math.sin(a)
            r = float(np.interp(i / 60, np.linspace(0, 1, 6), (.070, .080, .072, .058, .038, .006)))
            p.append(line[i] + n * r * .97)
            nr.append(n)
        b.add(e.ribbon(p, nr, .024, .012, taper=True), METAL, head, color=m.flat(of(OCHRE)))


# ---------------------------------------------------------------- ears

FIGURES = {
    "man": [(-.10, 0), (-.03, 0), (.0, .30), (.05, .0), (.12, .0), (.09, .42), (.13, .70), (.22, .52), (.26, .56), (.15, .82), (.05, .84), (.09, .92), (.05, 1.02), (-.04, 1.02), (-.08, .92), (-.04, .84), (-.14, .80), (-.20, .50), (-.15, .48), (-.09, .68), (-.10, .40)],
    "robe": [(-.20, 0), (.20, 0), (.12, .55), (.26, .74), (.22, .80), (.08, .82), (.09, .92), (.05, 1.02), (-.04, 1.02), (-.08, .92), (-.05, .82), (-.15, .74), (-.11, .5)],
    "child": [(-.12, 0), (.12, 0), (.08, .32), (.20, .56), (.15, .58), (.06, .48), (.09, .58), (.05, .70), (-.04, .70), (-.08, .58), (-.05, .49), (-.14, .36), (-.08, .28)],
    "house": [(-.36, 0), (-.08, 0), (-.08, .30), (.08, .30), (.08, 0), (.36, 0), (.36, .46), (.48, .44), (0, .86), (-.48, .44), (-.36, .46)],
    "tree": [(-.05, 0), (.05, 0), (.04, .40), (.30, .42), (.42, .60), (.30, .82), (.08, 1.0), (-.14, .98), (-.34, .80), (-.42, .58), (-.28, .42), (-.04, .40)],
    "boat": [(-.48, .22), (-.30, 0), (.30, 0), (.48, .22), (.06, .20), (.06, .28), (.36, .30), (.05, .92), (.0, .92), (.0, .20)],
    "calf": [(-.40, 0), (-.27, 0), (-.25, .24), (.06, .24), (.08, 0), (.20, 0), (.24, .30), (.38, .34), (.42, .04), (.50, .05), (.52, .46), (.44, .66), (.26, .72), (.10, .60), (-.22, .62), (-.38, .52), (-.44, .26)],
    "sun": [((.30 if i % 2 else .46) * math.cos(math.pi * i / 9), .46 + (.30 if i % 2 else .46) * math.sin(math.pi * i / 9)) for i in range(18)],
    "bird": [(-.40, .20), (-.12, .16), (0, .02), (.14, .16), (.42, .24), (.12, .34), (0, .22), (-.14, .34)],
}
# What she remembers: (figure, u, v, height) on each ear.
SCENES = (
    (("sun", .60, .22, .17), ("bird", .86, .28, .10), ("man", .42, .40, .20), ("child", .53, .43, .19), ("robe", .66, .43, .21), ("house", .84, .45, .19), ("tree", .30, .56, .20), ("calf", .50, .62, .18), ("man", .74, .62, .20), ("boat", .60, .80, .19), ("robe", .82, .74, .17)),
    (("bird", .55, .20, .11), ("tree", .76, .24, .20), ("robe", .42, .38, .20), ("man", .56, .40, .21), ("house", .78, .44, .20), ("calf", .36, .56, .18), ("child", .58, .61, .19), ("robe", .69, .61, .20), ("man", .82, .62, .18), ("sun", .58, .80, .16), ("bird", .78, .80, .10)),
)


def ear(b, side, weights, inner, tip):
    rng = random.Random(7 if side > 0 else 11)
    pt = lambda u, v: m.ear_point(side, u, v)
    spots = [(m.at(pt(i / 12, j / 40)), i / 12, j / 40) for i in range(13) for j in range(41)]
    near = lambda co: min(spots, key=lambda q: (q[0] - co).length_squared)[1:]
    if FORM == 1:
        def paint(co):
            u, v = near(co)
            c = stone(e.back(co), 1.0)
            left = .55 * max(0, min(1, (u - .5) * 6)) * max(0, min(1, .55 + 2.5 * e.fan_noise(co, 7)))
            c = blend(c, rgb(of(PLUM)), left)
            return blend(c, rgb(of(OCHRE)), left * (1 if u > .88 else 0))
        b.add(m.sheet(lambda u, v: pt(u * (.955 + .03 * math.sin(v * 37)), v), 6, 34, .075), INKED, weights, color=paint, flat=True)
        carve, role, wide = m.flat("55514A"), PLAIN, .024
    elif FORM == 2:
        def paint(co):
            u, v = near(co)
            c = blend(stone(e.back(co), 1.0), rgb(of(PLUM)), (u - .10) * 5)
            if u > .84:
                c = rgb(of(OCHRE))
            return tuple(x * (.92 + .5 * max(-.3, min(.3, e.fan_noise(co, 6)))) for x in c)
        b.add(m.sheet(pt, 6, 34, .055), INKED, weights, color=paint)
        carve, role, wide = m.flat(of(OCHRE)), PLAIN, .030
    else:
        def paint(co):
            u, v = near(co)
            c = ramp(["E8963C", "FFC45A", "FFE098", "FFF0C4", "FFDF94", "F6B04C"], u + .10 * math.sin(v * 21) + .3 * e.fan_noise(co, 5))
            return tuple(x * .94 for x in c)
        b.add(m.sheet(pt, 6, 36, .012), LIGHT, weights, color=paint, ao=False)
        b.add(vm.tube([m.at(pt(1, j / 50)) for j in range(1, 50)], .017 * S, 4), METAL, weights, color=m.flat(of(OCHRE)))
        ink = m.flat("5E2A48")
        for name, u, v, tall in SCENES[0 if side > 0 else 1]:
            p = pt(u, v)
            du = (pt(min(u + .06, 1), v) - pt(u - .06, v)).normalized()
            dv = (pt(u, v - .03) - pt(u, v + .03)).normalized()
            n = du.cross(dv).normalized()
            up = (Vector((0, 0, 1)) - n * n.z).normalized()
            x = up.cross(n)
            base = m.at((0, 0, 0))
            ax, ay, az, at = (m.at(q) - base for q in (x, up, n, p))
            if ax.cross(ay).dot(az) < 0:
                ax = -ax
            shape = FIGURES[name]
            if sum(q[0] * w[1] - w[0] * q[1] for q, w in zip(shape, shape[1:] + shape[:1])) < 0:
                shape = shape[::-1]
            bm = vm.slab([(q[0] * tall, (q[1] - .45) * tall) for q in shape], .058, 0)
            at += base
            mat = vm.Matrix(((ax.x, ay.x, az.x, at.x), (ax.y, ay.y, az.y, at.y), (ax.z, ay.z, az.z, at.z), (0, 0, 0, 1)))
            b.add(vm.moved(bm, mat), LIGHT, weights, color=ink if name not in ("sun", "bird") else m.flat("B0482E"), ao=False)
        return
    # Carved ribs, a border of small bosses, and the cracks.
    for i in range(6):
        v0, v1 = .22 + .11 * i, .12 + .15 * i
        line = [pt(u, lerp(v0, v1, u)) for u in (.12, .36, .60, .80)]
        for off in (-1, 1):
            b.add(vm.tube([m.at(q + Vector((0, off * .030, 0))) for q in line], .01, 4, [S * wide * f for f in (.8, .8, .6, .2)]), role, weights, color=carve)
    if FORM == 2:
        for j in range(13):
            q = m.at(pt(.90, .08 + .84 * j / 12))
            b.add(vm.moved(vm.ellipsoid(.019, .019, .030, 6, 4), tr(*q)), METAL, weights, color=m.flat(of(PALE)))
    for i in range(4):
        v = .16 + .20 * i + rng.uniform(-.03, .03)
        line, u = [], 1.0
        while u > .34:
            line.append(m.at(pt(u, v)))
            u -= rng.uniform(.09, .15)
            v += rng.uniform(-.045, .045)
        k = len(line) - 1
        b.add(vm.tube(line, .01, 4, [S * lerp(.046 if FORM == 2 else .044, .030, j / k) for j in range(k + 1)]), GOLD if FORM == 2 else PLAIN, weights, color=None if FORM == 2 else m.flat("2C2926"), ao=False)


# ---------------------------------------------------------------- the seat

def seat(b, h):
    on = b.bone("_seat")
    pieces = h.part(m.seat, on, (b.bone("_lamp_l"), b.bone("_lamp_r")))
    for p in pieces:
        if FORM == 1 and p["role"] in (INKED, PLAIN):
            p["flat"] = True
        if FORM == 3 and p["role"] == INKED:
            p["role"] = METAL
    e.thinner([p for p in pieces if p["role"] != "team"], .62)
    z = e.SEAT.z
    # A pointed arch behind the rider, a lotus bud on each corner.
    arch = [(-.33, 0), (.33, 0), (.35, .22), (.27, .40), (.12, .50), (0, .62), (-.12, .50), (-.27, .40), (-.35, .22)]
    b.add(vm.moved(vm.slab([(x * S, y * S) for x, y in arch], .050 * S, .010, 1), tr(*m.at((0, .775, z + .05)))), trim(), on, color=m.flat(of(TRIM)), flat=True)
    inset = [(x * .74, .05 + y * .74) for x, y in arch]
    b.add(vm.moved(vm.slab([(x * S, y * S) for x, y in inset], .066 * S, .004, 1), tr(*m.at((0, .775, z + .05)))), PLAIN, on, color=m.flat(of(PLUM)), flat=True)
    for off in (-1, 1):
        b.add(vm.moved(vm.ellipsoid(.075 * S, .075 * S, .020 * S, 10, 4), tr(*m.at((0, .775 + off * .034, z + .32)))), trim(), on, color=m.flat(of(OCHRE)))
    for s in (1, -1):
        for y in (-.02, .72):
            bud = vm.lathe([(.022, 0), (.036, .022), (.030, .048), (.001, .082)], 7)
            b.add(vm.moved(bud, tr(*m.at((.33 * s, y, z + .30)))), trim(), on, color=m.flat(of(OCHRE)))
    if FORM == 1:
        return
    for i in range(4):  # bells under the corners
        node = "_bells[%d]" % i
        bell = vm.lathe([(.001, .0), (.020, -.004), (.034, -.030), (.040, -.075), (.056, -.100), (.044, -.098)], 9, False, False)
        b.add(vm.moved(bell, tr(0, -.02, 0)), METAL, b.bone(node), at=node, color=m.flat("B87A34" if FORM == 2 else "F0C25A"))
        b.add(vm.moved(vm.ellipsoid(.015, .015, .015, 6, 4), tr(0, -.125, 0)), PLAIN, b.bone(node), at=node, color=m.flat("5A3A1C"))
        b.add(vm.tube([(0, .02, 0), (0, -.02, 0)], .006, 4), PLAIN, b.bone(node), at=node, color=m.flat("5A3A1C"))
    if FORM == 3:
        for i in range(2):  # oil bowls on the lamps, a glowing wick in each
            node = "_flames[%d]" % i
            on_ = b.bone("_lamp_l" if i == 0 else "_lamp_r")
            b.add(vm.moved(vm.lathe([(.001, 0), (.030, .004), (.052, .026), (.044, .028), (.030, .018)], 9, False, False), tr(0, .055, 0)), METAL, on_, at="_lamp_l" if i == 0 else "_lamp_r", color=m.flat("F0C25A"))
            b.add(vm.ellipsoid(.010, .018, .010, 6, 5), "glow:FFE0A0", b.bone(node), at=node, local=tr(0, .042, 0), ao=False)


# ---------------------------------------------------------------- calves of light

def calf_field():
    """A calf 0.62 m tall in game meters, nose to +Z, at its own feet."""
    f = m.Field()
    f.cap("body", (0, .40, -.14), (0, .42, .10), .125, .118, .06)
    f.egg("head", (0, .525, .245), (.092, .098, .094), .05)
    f.cap("head", (0, .50, .32), (0, .40, .385), .040, .032, .04).cap("head", (0, .40, .385), (0, .25, .40), .032, .022, .02).cap("head", (0, .25, .40), (0, .215, .44), .022, .017, .02)
    f.egg("head", (.115, .53, .20), (.070, .085, .020), .02)
    for (x, z), n in (((.066, .10), "a"), ((-.066, .10), "b"), ((.066, -.17), "b"), ((-.066, -.17), "a")):
        # cap() mirrors what is off the middle, and each leg has a node of its own.
        f.shapes.append((n, "c", np.array((x, .34, z)), np.array((x, .045, z)), (.056, .046), .04))
    return f


def calf(b, i):
    node = "_calves[%d]" % i
    f = calf_field()
    bones = {"body": b.bone(node), "head": b.bone("_calf_heads[%d]" % i), "a": b.bone("_calf_a[%d]" % i), "b": b.bone("_calf_b[%d]" % i)}
    if FORM == 3:
        bm = m.surface(f, (-.24, -.02, -.34), (.24, .68, .50), .024, 900)
        names = list(bones)

        def weigh(co):
            w = f.shares(np.array([co[:]]), names)[0]
            return {bones[n]: float(q) for n, q in zip(names, w) if q > 0}
        b.add(bm, "ghost:FFD88A", weigh, at=node, ao=False)
        for s in (1, -1):
            b.add(vm.moved(vm.ellipsoid(.010, .013, .010, 6, 4), tr(.083 * s, .545, .288)), "glow:FFF6DC", bones["head"], at=node, ao=False)
    if FORM == 3:
        return
    # The outline: her back, head and trunk from the side, both ears, four feet.
    wire = lambda pts, bone, r=.0085: b.add(vm.tube([Vector(q) for q in m.spline(pts, len(pts) * 3)], r, 4), GOLD, bone, at=node, ao=False)
    thick = .0085
    wire([(0, .36, -.275), (0, .47, -.265), (0, .535, -.15), (0, .525, .0), (0, .545, .12)], bones["body"], thick)
    wire([(0, .36, -.275), (0, .29, -.20), (0, .275, -.04), (0, .30, .12), (0, .40, .17)], bones["body"], thick)
    wire([(0, .545, .13), (0, .625, .20), (0, .62, .29), (0, .53, .345), (0, .43, .405), (0, .30, .425), (0, .20, .455)], bones["head"], thick)
    wire([(0, .40, .18), (0, .42, .28), (0, .40, .345), (0, .27, .385), (0, .20, .455)], bones["head"], thick)
    for s in (1, -1):
        wire([(.07 * s, .58, .20), (.15 * s, .62, .19), (.20 * s, .55, .17), (.15 * s, .46, .18), (.075 * s, .48, .21), (.07 * s, .58, .20)], bones["head"], thick)
        for z, n in ((.10, "a" if s > 0 else "b"), (-.17, "b" if s > 0 else "a")):
            wire([(.07 * s, .36, z + .045), (.07 * s, .20, z + .052), (.07 * s, .015, z + .060), (.07 * s, .012, z - .045), (.07 * s, .20, z - .048), (.07 * s, .36, z - .045)], bones[n], thick)
    wire([(0, .44, -.27), (0, .36, -.33), (0, .26, -.325)], bones["body"], thick * .8)


def moss(b, h):
    rng = random.Random(17)
    rays = [h.flank(y, d) for y, d in ((-.52, 18), (-.46, -30), (-.36, 52), (.98, 22), (1.04, -20), (.90, 58), (.96, -60), (-.20, -70), (-.58, -4))]
    p, n = h.land([r[0] for r in rays], [r[1] for r in rays])
    for q, nn in zip(p, n):
        for _ in range(4):
            a = Vector(q) + Vector((rng.uniform(-.08, .08), rng.uniform(-.08, .08), rng.uniform(-.03, .02)))
            r = rng.uniform(.026, .052)
            h.set(a, nn, vm.ellipsoid(r, r * .55, r, 6, 4), rng.choice(("6E7A48", "7F8C52", "5C683C")), lift=-.02)


def build(b, form=1):
    global FORM
    FORM = form
    Skin(b, __file__, form)
    e.colors(HIDE="8B8794", DARK=("4E4A44", "544C44", "A8834E")[form - 1], NAIL=("AFA999", "D6C49A", "E9BE5E")[form - 1],
             CLOTH=of(("8C7470", "7A3463", "8A3F6C")), GOLD=of(("A19A8A", "DB9A34", "F0C468")), STRAP=of(("6A655C", "6A4428", "B8822E")),
             WOOD=of(("9A948A", "7A4C2C", "E0AC46")), BRASS=of(("7E796E", "B8803A", "EDBE56")), ROLL=of(("8C8678", "C8892E", "7A3463")), TUFT=of(("6A655C", "4A3A34", "D9A040")))
    h = e.Herd(b)
    skin = h.hide((4300, 4100, 3600)[form - 1], stone)
    skin[0]["flat"] = form == 1
    e.thinner(skin[1:], .45)
    eyes = h.part(m.face, h.head)
    h.drop(eyes[6:])
    for p in eyes[1:3] + eyes[4:6]:
        p["color"] = m.flat(of(DARK))
    tusks(b, h.head)
    nose = h.part(m.trunk, h.nose, h.head)
    e.thinner(nose[:1], .7)
    h.repaint(nose[:1], stone)
    h.repaint(nose[-1:], stone)
    h.ears(lambda *a: ear(b, *a))
    cracks(b, h, nose)
    painted(b, h)
    brow(b, h)
    cloth = h.part(m.blanket, h.body)
    if form == 1:
        h.drop(cloth[25:26])  # the tassels are long gone
        for p in cloth:
            p["flat"] = True
    e.thinner([p for i, p in enumerate(cloth) if i < 5], .7)
    seat(b, h)
    e.thinner(h.part(m.collar, h.body, h.neck)[:2], .6)
    e.studs(b, h, of(TRIM), role=trim())
    e.anklets(b, h, of(TRIM), z=.55)
    end = h.part(m.tail, b.bone("_tail[0]"), b.bone("_tail[1]"))
    h.repaint(end[:1], stone)
    if form == 1:
        moss(b, h)
    if form == 2:
        calf(b, 0)
    if form == 3:
        calf(b, 0)
        calf(b, 1)
