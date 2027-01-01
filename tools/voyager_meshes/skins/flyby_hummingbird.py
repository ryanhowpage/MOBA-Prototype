"""Hummingbird (Deep Space): Flyby.

A long-beaked hummingbird mask over the sealed helmet, a suit laid with small
shimmering feathers (turquoise-gray flanks, a pale breast, a violet crown),
narrow copper and violet wings in two joints (`_wings[i]`, `_tips[i]`), a
throat patch of bright scales (`_throat`), a fan of five tail feathers
(`_tail`, `_fan[0..4]`), and two loops of flowering vine for her rings.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _night_wings as nw, _plumage as pl
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import flyby as fb, o6kit as k

TEAL, TEAL_D, MIST = "4E8088", "2C4A55", "A9C6C4"
COPPER, COPPER_D, GOLD = "D9834A", "8E4426", "F2C078"
VIOLET, VIOLET_D, LILAC = "7B4FB8", "3E2560", "B79AE0"
CREAM, SOOT = "F4EADB", "1D1622"
LEAF, LEAF_D, VINE = "C6D88A", "7E9A56", "A8B46E"
BLOOM = ("F7E3C4", "E59A5C")

C = np.array((0.0, .035, -.008))


def bird(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .045, -.006), (.136, .144, .152))
    d = k.su(d, k.ell(q, (0, .078, -.095), (.090, .080, .115)), .05)      # the crest swept back
    d = k.su(d, k.ell(q, (0, -.052, .040), (.090, .070, .098)), .05)      # cheeks
    return k.su(d, k.cap(q, (0, .000, .110), (0, -.004, .190), .052, .021), .040)


def head(s):
    h = s.on("head")
    crown, cheek, pale = (nw.hexes(c) for c in (VIOLET, TEAL_D, CREAM))

    def paint(co):
        up = smoothstep(-.02, .10, co[1] + .10 * co[2])
        c = nw.mix(cheek, crown, up)
        return tuple(nw.mix(c, nw.hexes(SOOT), smoothstep(.125, .175, co[2]) * .8))
    pl.mask(h, bird, C, paint, 20, 12)
    # The beak: long and needle thin, a dark upper half on a copper lower one.
    line = [(0, .004, .165), (0, .004, .240), (0, -.002, .330), (0, -.014, .430)]
    h.add(vm.tube([Vector(p) for p in line], .02, 9, [.0235, .0165, .0110, .0030]), SOOT)
    h.add(vm.tube([Vector(p) + Vector((0, -.012, -.008)) for p in line], .018, 8, [.0200, .0130, .0085, .0020]), COPPER_D)
    for side in (-1, 1):
        p, n = pl.on(bird, C, 47 * side, 9, .002)
        pl.eye(h, p, n, .038, glass="22142C", rim=GOLD + "m", squash=.88, turn=-10 * side)
        h.add(vm.moved(vm.torus(.0290, .0042, 16, 5), rot(x=90)), "var:_visor_mat", k.place(p, n) @ rot(z=-10 * side) @ scl(1, .88, 1) @ tr(0, 0, .0125))
        # A white dash behind the eye and a copper brow over it.
        a = [pl.on(bird, C, y * side, q, .004)[0] for y, q in ((74, 14), (88, 13), (102, 9))]
        h.add(vm.tube(a, .010, 5, [.006, .012, .004]), CREAM + "n")
        b = [pl.on(bird, C, y * side, q, .004)[0] for y, q in ((14, 22), (32, 31), (54, 33), (78, 27))]
        h.add(vm.tube(b, .010, 5, [.004, .010, .009, .003]), COPPER + "m")
    # Scale feathers over the crown, laid back from the brow.
    rnd = 0
    for pitch, n, half, ln in ((40, 5, 40, .060), (56, 5, 62, .070), (74, 4, 100, .080)):
        for i in range(n):
            rnd += 1
            y = lerp(-half, half, i / (n - 1))
            p, _ = pl.on(bird, C, y, pitch, -.002)
            nn = pl.normal(bird, p)
            low, high = ((VIOLET_D, LILAC), (VIOLET_D, VIOLET), (TEAL_D, TEAL))[rnd % 3]
            nw.soft(h, nw.feather(ln, .048, nw.SHORT, .004, .16), nw.plume(ln, low, high), pl.lay(p, nn, (0, .15, -1)) @ rot(x=-10))
    for yaw, pitch, ln in ((180, 40, .120), (158, 34, .105), (202, 34, .105), (180, 18, .110), (150, 12, .090), (210, 12, .090), (128, 26, .085), (232, 26, .085)):
        p, _ = pl.on(bird, C, yaw, pitch, -.004)
        nn = pl.normal(bird, p)
        nw.soft(h, nw.feather(ln, .060, nw.BROAD, -.01, .16), nw.plume(ln, VIOLET_D, LILAC if pitch > 30 else TEAL), pl.lay(p, nn, (0, -.35, -1)) @ rot(x=-14))
    # Her team's light: a soft band under the back of the mask.
    for side in (-1, 1):
        g = [[pl.on(bird, C, 180 + side * a, p, .008)[0] for p in (q - 9, q)] for a, q in ((0, -12), (20, -8), (42, -4), (60, 0))]
        h.add(k.shell(g, .010)[0], "team", ao=False)


def throat(s):
    """Overlapping bright scales from the chin to the collar."""
    t = s.on("_throat", like="torso")
    def at(deg, y):
        a = math.radians(deg)
        q = (y - .50) / .19
        rx, rz = lerp(.128, .086, q), lerp(.118, .100, q)
        return Vector((math.sin(a) * rx, y, math.cos(a) * rz + .010)), Vector((math.sin(a), .10, math.cos(a)))
    t.add(vm.loft([(.500, .118, .116, 2.2, 0, .008), (.560, .110, .112, 2.2, 0, .010), (.630, .096, .104, 2.1, 0, .010), (.690, .078, .090, 2.0, 0, .008)], 16, cap0=None, cap1=None), TEAL_D)
    rows = ((.520, 4, 26, "C24E9A", "FFC46A"), (.552, 5, 42, "B8429A", "FFB45A"), (.584, 6, 54, "A83C9C", "F7A04E"), (.616, 7, 64, "9A3A9E", "F08E58"), (.648, 6, 64, "8C3A9E", "E47A72"), (.680, 5, 58, "7E3A9C", "D870A0"))
    for j, (y, cnt, half, low, high) in enumerate(rows):
        for i in range(cnt):
            a = lerp(-half, half, i / (cnt - 1))
            p, nn = at(a, y)
            bm = nw.feather(.056, .050, nw.BROAD, .004, .10)
            m = pl.lay(p + nn * (.010 + .0012 * j), nn, (0, -1, 0)) @ rot(x=-9)
            if j in (1, 3) and i % 2:
                t.add(bm, "FFB05Ag", m)
            else:
                nw.soft(t, bm, nw.plume(.056, low, high, start=.25, end=.85), m)


def body(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .16, .18))

    def paint(a, y, r):
        a = abs((a + 180) % 360 - 180)
        if a < 44:
            return ("CDBBA8", CREAM) if y > .30 else ("8FA8A6", MIST)
        if a < 100:
            return (TEAL_D, MIST if r > .7 else TEAL)
        return (VIOLET_D, TEAL if r > .5 else VIOLET)
    at = lambda a, y: fb.BODY.around(a, y, .002)
    pl.coat(t, at, [(.560, 15, 0, 360, .100, .078), (.490, 14, 0, 360, .105, .080), (.415, 13, 0, 360, .105, .076), (.340, 12, 0, 360, .100, .072), (.268, 12, 0, 360, .090, .070)][::-1], paint, flare=8,
            skip=lambda a, y: y > .53 and min(a, 360 - a) < 50)
    # A copper sash of light armor at the collar, and shoulder feathers.
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        up, fore = s.b.arm(name, -.290)
        p = s.on(name, up)
        rings = lambda a, y: (Vector((math.sin(math.radians(a)) * .074, y, math.cos(math.radians(a)) * .076)), Vector((math.sin(math.radians(a)), .25, math.cos(math.radians(a)))))
        for y, n, ln, col in ((-.055, 7, .100, (COPPER_D, GOLD)), (-.010, 7, .100, (VIOLET_D, VIOLET)), (.040, 6, .095, (TEAL_D, MIST))):
            pl.coat(p, rings, [(y, n, 90 * side - 105, 90 * side + 105, ln, .062)], lambda a, y, r, col=col: col, flare=10, seed=int(y * 100) + 9)
        s.band(name, (0, -.150, 0), .060, thick=.008)
        # Cuffs of small feathers over the gloves.
        f = s.on(name, fore)
        wrist = lambda a, y: (Vector((math.sin(math.radians(a)) * .058, y, math.cos(math.radians(a)) * .060)), Vector((math.sin(math.radians(a)), .3, math.cos(math.radians(a)))))
        pl.coat(f, wrist, [(-.362, 8, 0, 360, .085, .050)], lambda a, y, r: (COPPER_D, GOLD if r > .5 else COPPER), flare=16, seed=5)
    for name in ("leg_l", "leg_r"):
        th, sh = s.b.leg(name, -.465, -.860)
        shin = lambda a, y: (Vector((math.sin(math.radians(a)) * .070, y, math.cos(math.radians(a)) * .078)), Vector((math.sin(math.radians(a)), .3, math.cos(math.radians(a)))))
        pl.coat(s.on(name, sh), shin, [(-.555, 9, 0, 360, .105, .058)], lambda a, y, r: (CREAM, "FFFFFF") if r > .35 else ("CDBBA8", CREAM), flare=20, seed=3)


def hips(s):
    """Small feathers over the hips, in front of the tail."""
    h = s.on("torso", s.b.bone("hips"))
    ring = lambda a, y: (Vector((math.sin(math.radians(a)) * .150, y, math.cos(math.radians(a)) * .118)), Vector((math.sin(math.radians(a)), .1, math.cos(math.radians(a)))))
    pl.coat(h, ring, [(.110, 14, 0, 360, .125, .082)], lambda a, y, r: (VIOLET_D, VIOLET) if r > .5 else (TEAL_D, TEAL), flare=12, seed=8)


def wings(s):
    for i in (0, 1):
        w = pl.Wings(s, i, ["_tips[%d]"])
        w.bone(0, [(.0, -.01, 0), (.075, .045, .004), (.170, .120, 0)], [.022, .024, .017], TEAL_D)
        w.bone(1, [(.165, .116, 0), (.240, .190, 0), (.330, .262, 0)], [.018, .014, .005], VIOLET_D)
        # Long primaries from the wrist, longest first.
        for j in range(8):
            q = j / 7
            ln = lerp(.420, .215, q ** .85)
            root = (lerp(.225, .170, q), lerp(.175, .112, q))
            tip = GOLD if j % 2 else COPPER
            w.feather(1, root, lerp(43, -44, q), ln, .068, nw.plume(ln, VIOLET_D, tip, "F6E2C6", start=.18, end=.92, back=None), z=-.0035 * j, shape=nw.POINT, bend=-.02)
        # Secondaries along the arm.
        for j in range(5):
            q = j / 4
            ln = lerp(.205, .150, q)
            w.feather(0, (lerp(.150, .030, q), lerp(.100, .010, q)), lerp(-50, -80, q), ln, .070, nw.plume(ln, VIOLET_D, COPPER, "F6E2C6"), z=-.024 - .003 * j, shape=nw.BROAD)
        # Two layers of coverts, on both faces.
        for face in (1, -1):
            for j in range(7):
                q = j / 6
                joint = 1 if q < .55 else 0
                ln = lerp(.150, .095, q)
                w.feather(joint, (lerp(.270, .040, q), lerp(.210, .030, q)), lerp(34, -68, q), ln, .060, nw.plume(ln, TEAL_D, (TEAL, LILAC)[j % 2]), z=.014 * face - .008, shape=nw.SHORT, tilt=-3 * face, ink=False)
            for j in range(5):
                q = j / 4
                w.feather(1 if q < .4 else 0, (lerp(.235, .045, q), lerp(.186, .040, q)), lerp(30, -60, q), .070, .050, nw.plume(.070, TEAL_D, MIST), z=.022 * face - .006, shape=nw.SHORT, tilt=-4 * face, ink=False)
        # Her team's light along the leading edge.
        w.bar(1, [(.185, .148, .008), (.255, .216, .008), (.325, .272, .006)], .0085, "team")


def tail(s):
    for i in range(5):
        a = (i - 2) * 15
        ln = (.330, .385, .420, .385, .330)[i]
        rows, paint = nw.barred(ln, COPPER, VIOLET_D, 2, .52, .88, .55, tip=GOLD)
        p = s.on("_fan[%d]" % i)
        m = tr(0, 0, 0) @ rot(x=30) @ rot(z=a)
        p.add(nw.feather(ln, .098, nw.ROUND, -.05, .10, .06, .008, rows=rows), paint, m)
        p.add(vm.ellipsoid(.020, .013, .008, 8, 4), CREAM + "n", m @ tr(0, -ln * .955, -.040))
    t = s.on("_tail")
    for q, a in enumerate((-32, -11, 11, 32)):
        t.add(nw.feather(.190, .080, nw.BROAD, -.03, .12), nw.plume(.190, VIOLET_D, LILAC), rot(x=26) @ tr(0, .015, -.014) @ rot(z=a))
    t.add(vm.ellipsoid(.052, .040, .030, 10, 6), VIOLET_D, tr(0, .010, -.012))
    s.light("_tail", (0, .040, -.040), .085, high=.028)


def loops(s):
    """Two rings of vine: a wavy stem, a second one round it, leaves, blossoms."""
    r = .238
    for i in range(2):
        p = s.on("_rings[%d]" % i)
        n = 40
        go = lambda a, q, w: Vector(((r + w * math.cos(q)) * math.sin(a), w * math.sin(q), (r + w * math.cos(q)) * math.cos(a)))
        for ph, th, col in ((0, .0085, VINE), (math.pi, .0060, LEAF_D)):
            pts = [go(2 * math.pi * j / n, 7 * 2 * math.pi * j / n + ph, .010) for j in range(n + 1)]
            p.add(vm.tube(pts, th, 5), col)
        for j in range(12):
            a = 360 / 12 * j + 8
            up = 1 if j % 2 else -1
            m = rot(y=a) @ tr(0, 0, r) @ rot(z=90 + 38 * up) @ rot(x=-26)
            nw.soft(p, nw.feather(.062, .034, nw.BROAD, .006, .10, thick=.003), nw.plume(.062, LEAF_D, LEAF), m, (0, 0, 0))
        for j in range(4):
            m = rot(y=90 * j + 20 + 40 * i) @ tr(0, .004, r + .012)
            pl.petal_flower(p, m, .044, BLOOM if (i + j) % 2 else ("F0E6FF", "A97FE0"), "var:_ring_mat")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["head", "pack", "wing", "ring", *DROP])
    # The neck again, which the mask leaves open below.
    head(s)
    throat(s)
    body(s)
    hips(s)
    wings(s)
    tail(s)
    loops(s)


DROP = [4, 7, 8, 9, 10, 11, 12, 2, 5]
