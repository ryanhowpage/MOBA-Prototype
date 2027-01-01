"""Knitwear (Dock): Torpor knitted from forty balls of wool. Thick wings in
cream, plum and mustard with their ends still loose, a huge scarf for the ruff,
button eyes sewn over her own, a knitted cap on each antenna, two needles and a
ball of wool on her back.
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw, _sails as sl, _silk as sk
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

CREAM, CREAM_D, PLUM, PLUM_HI = "FFF3DA", "DCC9A4", "7A3A66", "A65C8C"
MUSTARD, MUSTARD_D, WOODEN = "E2A93A", "B47C22", "D9A869"


def cable(pen, pts, r, a, b, turns, segs=5, per=3):
    """A thick two-ply cord: two strands wound round each other."""
    p = sk.smooth(pts, per)
    n = len(p) - 1
    for q, color in ((0, a), (math.pi, b)):
        line = []
        for i in range(n + 1):
            d = (p[min(i + 1, n)] - p[max(i - 1, 0)]).normalized()
            u = d.cross(Vector((0, 0, 1)))
            u = (u if u.length > .1 else d.cross(Vector((0, 1, 0)))).normalized()
            g = q + 2 * math.pi * turns * i / n
            line.append(p[i] + (u * math.cos(g) + d.cross(u) * math.sin(g)) * r * .52)
        pen.add(vm.tube(line, r * .62, segs), color)


def wings(s):
    bands = ((0, .20, PLUM), (.20, .27, MUSTARD), (.27, .52, CREAM), (.52, .60, PLUM), (.60, .80, MUSTARD), (.80, .87, CREAM), (.87, 1.01, PLUM))
    for i, side, kind, pen in sl.each(s):
        w = sl.Sail(sl.FORE if kind == 0 else sl.HIND, cup=.07, veins=6, scallop=.03, thick=.034)
        edges = [v for a, b, _ in bands for v in (a + .004, b - .004)]
        rows = [.03] + [v for v in edges if .04 < v < .99] + [1.0]

        def tint(u, v):
            for a, b, c in bands:
                if a <= v < b:
                    return nw.hexes(c)
            return nw.hexes(PLUM)
        w.build(pen, side, tr(), tint, rows, 18 if kind == 0 else 16)
        # Stitches: rows of small Vs, as knitting shows them.
        for v, n, color, sz in ((.335, 11, PLUM, .026), (.455, 15, PLUM, .026), (.665, 20, MUSTARD_D, .027), (.735, 22, CREAM, .027), (.925, 26, PLUM_HI, .027)):
            n = int(n * (.86 if kind == 0 else .7))
            for j in range(n):
                u = lerp(.06, .95, (j + .5) / n)
                c = w.flat(u, v)
                out = (w.flat(u, min(v + .02, 1)) - w.flat(u, v - .02)).normalized()
                on = Vector((out.y, -out.x, 0))
                for e in (1, -1):
                    a, b = c - out * sz * .55, c + out * sz * .45 + on * e * sz * .62
                    q = (b - a).normalized().cross(Vector((0, 0, 1))) * sz * .20
                    w.cut([(p.x, p.y) for p in (a - q, a + q, b + q, b - q)], color + "n", .005)
        # The margin: a rope of two plies.
        pts = [w.at(j / 24, 1.0) for j in range(25)]
        cable(pen, [w.place @ p for p in pts], .026, MUSTARD, CREAM, 11 if kind == 0 else 9, 3, 2)
        w.strip(.835, .860, .16, .80, "team", 20, lift=.008)
        # Loose ends of wool.
        for u, ln, color in (((.42, .26, PLUM_HI), (.62, .34, MUSTARD)) if kind == 0 else ((.45, .24, CREAM), (.62, .30, PLUM_HI), (.76, .20, MUSTARD))):
            a = w.at(u, 1.0)
            pts = [a, a + Vector((.03, -ln * .3, .02)), a + Vector((-.02, -ln * .62, .0)), a + Vector((.03, -ln * .85, .02)), a + Vector((.00, -ln, .0))]
            pen.add(vm.moved(vm.tube(sk.smooth(pts, 2), .0085, 3), w.place), color)
        # A knitted patch over the joint.
        for z in (1, -1):
            for q, c in ((.105, PLUM), (.075, MUSTARD), (.042, CREAM)):
                pen.add(vm.ellipsoid(q, q, .020, 10, 4), c + "n" if q < .1 else c, tr(.09 * side, .05 if kind == 0 else -.05, z * (.016 + (.105 - q) * .25)))


def scarf(s):
    t = s.on("torso")

    def coil(y, r, thick, tilt, a, b, n=18, start=0):
        """One turn of ribbed scarf round her neck."""
        for j in range(n):
            g0 = 360 / n * j + start
            m = tr(0, y, 0) @ rot(z=tilt) @ rot(y=g0) @ tr(0, 0, r)
            col = a if (j // 2) % 2 else b
            t.add(vm.ellipsoid(2 * math.pi * r / n * .64, thick, thick * .84, 6, 5), col, m)
    coil(.610, .218, .086, 5, PLUM, MUSTARD)
    coil(.500, .250, .078, -6, CREAM, PLUM_HI, 20, 8)
    # The two ends, hanging in front, ribbed and fringed.
    for x, ln, z0, cols in ((.120, .52, .275, (PLUM, MUSTARD, CREAM)), (-.105, .38, .285, (CREAM, PLUM_HI, MUSTARD))):
        pts = [Vector((x * .8, .50, z0)), Vector((x * 1.1, .36, z0 + .055)), Vector((x * 1.25, .36 - ln * .45, z0 + .035)), Vector((x * 1.35, .36 - ln, z0 + .02))]
        p = sk.smooth(pts, 3)
        n = len(p) - 1
        w = [.115 + .035 * i / n for i in range(n + 1)]

        def paint(co, cols=cols, ln=ln):
            q = (.50 - co[1]) / (ln + .14)
            return tuple(k.srgb(cols[int(q * 9) % 3]))
        t.add(k.sweep(p, (1, 0, 0), [[(a * .5, .018), (-a * .5, .018), (-a * .5, -.018), (a * .5, -.018)] for a in w]), paint)
        for j in range(5):      # ribs
            a = (j - 2) * .026
            t.add(vm.tube([q + Vector((a * (1 + .3 * i / n), 0, .019)) for i, q in enumerate(p)], .010, 3), paint)
        for j in range(6):
            a = (j - 2.5) * .027
            q = p[-1] + Vector((a, 0, 0))
            t.add(vm.tube([q, q + Vector((a * .1, -.045, .006)), q + Vector((a * .3, -.090, .0))], .011, 4, [.010, .012, .007]), cols[j % 3])


def buttons(s):
    """Two unlike buttons sewn on over her eyes."""
    h = s.on("head")
    for side, r, face, rim, thread in ((1, .098, MUSTARD, MUSTARD_D, PLUM), (-1, .084, PLUM_HI, PLUM, CREAM)):
        m = tr(.112 * side, .085, .088) @ rot(y=36 * side) @ rot(x=-4) @ tr(0, 0, .066)
        h.add(vm.moved(vm.lathe([(.001, .012), (r * .60, .012), (r * .74, .020), (r * .94, .022), (r, .010), (r * .96, -.006), (.001, -.010)], 16), rot(x=90)), face, m)
        h.add(vm.moved(vm.torus(r * .70, .0055, 22, 4), rot(x=90)), rim + "n", m @ tr(0, 0, .017))
        q = r * .22
        for x, y in ((q, q), (-q, q), (q, -q), (-q, -q)):
            h.add(vm.ellipsoid(r * .125, r * .125, .006, 8, 4), "2A1420n", m @ tr(x, y, .012))
        for g in (45, -45):
            h.add(vm.tube([Vector((-q * 1.41, 0, .014)), Vector((-q * .7, 0, .024)), Vector((q * .7, 0, .024)), Vector((q * 1.41, 0, .014))], .0075, 5), thread + "n", m @ rot(z=g))
        # A lick of light, so that the eyes still look alive.
        h.add(vm.ellipsoid(r * .16, r * .10, .004, 8, 4), "FFFFFFn", m @ tr(-r * .36, r * .52, .020) @ rot(z=32))


def caps(s):
    for name, side in (("_ant_l", 1), ("_ant_r", -1)):
        p = s.on(name)
        line = [Vector((x * side, y, z)) for x, y, z in ((0, -.02, -.01), (.040, .11, .055), (.105, .225, .085), (.165, .300, .085))]
        p.add(vm.tube(sk.smooth(line, 3), .016, 6), CREAM_D)
        m = tr(.150 * side, .285, .085) @ rot(z=-34 * side)
        a, b = (PLUM, MUSTARD) if side > 0 else (MUSTARD, PLUM)
        p.add(vm.lathe([(.058, 0), (.064, .030), (.060, .065), (.046, .102), (.024, .128), (.004, .136)], 12), lambda co, a=a: tuple(k.srgb(a if int(co[1] / .028) % 2 else CREAM)), m)
        p.add(vm.torus(.058, .017, 14, 5), b, m @ tr(0, .004, 0))
        for j in range(9):       # the pompom
            g, u = j * 2.4, 1 - 2 * (j + .5) / 9
            q = (1 - u * u) ** .5
            p.add(vm.ellipsoid(.021, .021, .021, 5, 4), b if j % 3 else CREAM, m @ tr(q * math.cos(g) * .020, .152 + u * .020, q * math.sin(g) * .020))


def craft(s):
    """Two needles crossed on her back, through a ball of wool."""
    t = s.on("torso")
    c = Vector((0, .235, -.330))
    t.add(vm.ellipsoid(.108, .104, .104, 14, 9), PLUM, tr(*c))
    for g, a in ((0, 20), (60, -30), (110, 60)):
        for d in (-.030, 0, .030):
            r = math.sqrt(.106 ** 2 - d * d)
            t.add(vm.moved(vm.torus(r, .0085, 16, 3), tr(*c) @ rot(y=g) @ rot(x=a) @ tr(0, d, 0)), PLUM_HI + "n" if d else PLUM)
    for x in (1, -1):
        m = tr(0, .275, -.330 - .010 * x) @ rot(z=33 * x)
        t.add(vm.tube([Vector((0, -.34, 0)), Vector((0, -.30, 0)), Vector((0, .37, 0))], .013, 7, [.002, .012, .013]), WOODEN, m)
        t.add(vm.ellipsoid(.030, .024, .030, 10, 7), MUSTARD if x > 0 else PLUM_HI, m @ tr(0, .385, 0))
    # The thread runs from the ball down past her hip.
    pts = [c + Vector((.09, -.05, 0)), Vector((.17, .04, -.30)), Vector((.12, -.16, -.32)), Vector((.20, -.36, -.28)), Vector((.13, -.52, -.31))]
    t.add(vm.tube(sk.smooth(pts, 4), .0095, 4), PLUM_HI)
    s.light("torso", (0, .425, -.300), .13, high=.05)
    # Leg warmers and mittens' cuffs.
    for name in ("leg_l", "leg_r"):
        q = s.on(name)
        x = 1 if name == "leg_l" else -1
        for j in range(5):
            y = -.600 - .052 * j
            q.add(vm.moved(vm.torus(.052 + .004 * (j == 0) + .002 * j, .031, 10, 4), tr(.040 * x, y, .010 + .012 * j)), (MUSTARD, CREAM, PLUM)[j % 3])
    s.band("torso", (0, .055, 0), .185, squash=(1, .95), thick=.014)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["wing", "antenna", 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23])
    wings(s)
    scarf(s)
    buttons(s)
    caps(s)
    craft(s)
