"""Ski Lodge (Orbit): Launchpad.

A mountain hut's terrace on four timber legs in ski boots: logs round the edge,
snow on the boards, a log cabin with warm windows for a cab, a ski lift with
one small chair for the tower and two copper kettles of cocoa behind.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _harbor as harbor
from skins import _islands as isle
from skins import _worlds as worlds
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

RING, TRENCH, VENT, BEACON = "var:_ring_mat", "var:_trench_mat", "var:_vent_mat", "var:_beacon_mat"
SPOTS = [(-.62, .52), (.62, .52), (-.62, -.52), (.62, -.52)]
SNOW = lambda co: isle.mix("D3DCEC", "FFFFFF", .35 + .75 * isle.cloud(co, 9, 2))
LOG = isle.grain("6A3E20", "B87A44", 26, 0)
LOGZ = isle.grain("6A3E20", "B87A44", 26, 2)
POST = isle.grain("5A351C", "A06A3A", 26, 1)
END = "E3B983"
IRON, COPPER, COPPER_DK, PLUM, GOLD = "3E4048", "D9804A", "9A4E28", "8E3F6B", "F2B53C"
N = 7.0


def log(ln, r, segs=9):
    """A log along +X, centered."""
    return vm.moved(vm.cylinder(r, r, ln, segs, r * .15), tr(-ln / 2, 0, 0) @ rot(z=-90))


def drift(pen, pts, r, seed=0, high=.6):
    """Snow lying in lumps along `pts`."""
    rnd, out = random.Random(seed), []
    for p in pts:
        q = r * rnd.uniform(.75, 1.2)
        out.append(vm.moved(vm.ellipsoid(q * 1.25, q * high, q, 9, 6), tr(*p) @ rot(y=rnd.uniform(0, 90))))
    pen.add(vm.merge(*out), SNOW)


def terrace(s):
    p, rnd = s.on("_deck"), random.Random(2)
    p.add(k.block(1.36, .13, 1.16, .012), "4A2C18", tr(0, -.035, 0), flat=True)
    # Two rows of logs, crossed at the corners.
    for y, r in ((-.030, .058), (.088, .062)):
        for q in (-1, 1):
            p.add(log(1.52 if y > 0 else 1.40, r), LOG, tr(0, y, q * .600))
            p.add(vm.moved(log(1.32 if y > 0 else 1.22, r), rot(y=90)), LOGZ, tr(q * .700, y - .012, 0))
            for x in (-1, 1):
                e = (.76 if y > 0 else .70)
                p.add(vm.moved(vm.cylinder(r * .86, r * .80, .006, 10), rot(z=-90 * x)), END, tr(e * x, y, q * .600))
                e = (.66 if y > 0 else .61)
                p.add(vm.moved(vm.cylinder(r * .86, r * .80, .006, 10), rot(x=90 * x)), END, tr(q * .700, y - .012, e * x))
    # A line of light in the joint for the team.
    for q in (-1, 1):
        p.add(k.bar(1.36, .030, .020), "team", tr(0, .030, q * .648))
        p.add(k.bar(.020, .030, 1.16), "team", tr(q * .748, .022, 0))
    # The boards, and the snow nobody has swept.
    for i in range(9):
        z = -.52 + .130 * i
        p.add(k.block(1.36, .030, .122, .006), isle.grain("8A5A32", "D3A066", 26, 0, i * 2.0), tr(0, .134, z), flat=True)
    bm = vm.loft([(.140, .660, .565, N), (.166, .655, .560, N), (.180, .620, .525, N), (.184, .56, .47, 4), (.180, .49, .44, 2.4), (.150, .470, .425, 2.0)], 44, None, None)

    def lumpy(v):
        return Vector((v.x, v.y + (.014 * math.sin(v.x * 13 + 1) * math.cos(v.z * 11) if v.y > .16 else 0), v.z + (.05 if abs(v.y - .150) < .001 else 0)))
    p.add(vm.deform(bm, lumpy) or bm, SNOW)
    edge = [o + Vector((0, .150, 0)) for o, _ in isle.march(.690, .592, N, 34)]
    drift(p, [e for e in edge if (e - Vector((.56, .15, .46))).length > .20 and (e - Vector((-.6, .15, -.5))).length > .13], .056, 4)
    # Icicles off the lower logs.
    ice = []
    for side in range(4):
        ln, off = (1.30, .600) if side % 2 == 0 else (1.10, .700)
        for i in range(11 if side % 2 == 0 else 9):
            x = lerp(-ln / 2, ln / 2, (i + rnd.uniform(.2, .8)) / (11 if side % 2 == 0 else 9))
            h = rnd.uniform(.05, .13)
            ice.append(vm.moved(vm.lathe([(.001, -h), (.007, -h * .5), (.014, 0)], 5), rot(y=90 * side) @ tr(x, -.075, off)))
    isle.plain(p, vm.merge(*ice), "DDF1FF", bright=True, ao=False)
    # The launch ring melts a round of warm flagstones clear.
    c = tr(0, 0, .05)
    p.add(vm.lathe([(.440, .120), (.440, .160), (.001, .162)], 32), "57504E", c, flat=True)
    for ring, n, r0, r1 in ((0, 14, .300, .432), (1, 9, .150, .292), (2, 1, 0, .142)):
        for i in range(n):
            a0, a1 = 2 * math.pi * (i + .03) / n, 2 * math.pi * (i + .97) / n
            if n == 1:
                p.add(vm.lathe([(.136, .160), (.136, .172), (.126, .177), (.001, .177)], 18), "A89C92", c, flat=True)
                continue
            m = 3
            poly = [(math.sin(lerp(a0, a1, j / m)) * r1, math.cos(lerp(a0, a1, j / m)) * r1) for j in range(m + 1)] + [(math.sin(lerp(a1, a0, j / m)) * r0, math.cos(lerp(a1, a0, j / m)) * r0) for j in range(m + 1)]
            tone = isle.mix("8E8580", "C2B6A8", rnd.random())
            p.add(vm.slab([(x, z) for x, z in reversed(poly)], .020, .004, 1), lambda co, t=tone: t, c @ tr(0, .166, 0) @ rot(x=90), flat=True)
    p.add(vm.moved(vm.torus(.372, .019, 40, 6), scl(1, .7, 1)), RING, c @ tr(0, .181, 0))
    p.add(vm.moved(vm.torus(.110, .011, 24, 5), scl(1, .7, 1)), RING, c @ tr(0, .180, 0))
    for i in range(6):
        p.add(k.bar(.022, .010, .150), RING, c @ rot(y=60 * i) @ tr(0, .178, .225))
    # A rail at the back and left with a string of warm bulbs; the four in front count down.
    spots = [Vector(q) for q in ((-.710, .150, .42), (-.710, .150, .10), (-.710, .150, -.24))]
    for q in spots:
        p.add(k.block(.040, .190, .040, .006), POST, tr(q.x, .235, q.z), flat=True)
        drift(p, [q + Vector((0, .182, 0))], .034, 3)
    p.add(vm.moved(log(.74, .021, 7), rot(y=90)), LOGZ, tr(-.710, .300, .09))
    line = isle.smooth([(-.700, .325, .42), (-.690, .262, .26), (-.700, .325, .10), (-.690, .262, -.07), (-.700, .325, -.24)], 4)
    p.add(vm.tube(line, .005, 4), IRON)
    for i in range(1, len(line) - 1, 2):
        p.add(vm.ellipsoid(.016, .020, .016, 7, 5), "FFD27Ag", tr(*(line[i] - Vector((0, .018, 0)))))
    for i, x in enumerate((-.30, -.10, .10, .30)):
        p.add(k.block(.080, .090, .050, .008), IRON, tr(x, .092, .660), flat=True)
        p.add(vm.ellipsoid(.030, .034, .022, 10, 7), "var:_lamps[%d]" % i, tr(x, .092, .686))
        p.add(k.block(.096, .014, .070, .004), GOLD + "m", tr(x, .140, .664), flat=True)
    # The hearth under the front step.
    for i in range(3):
        p.add(k.bar(.80, .014, .014), TRENCH, tr(0, -.070 - .020 * i, .590))
    for x in (-.45, .45):
        for z in (-.35, .35):
            p.add(vm.lathe([(.060, 0), (.104, -.012), (.114, -.060), (.098, -.070)], 14, cap0=False, cap1=False), IRON, tr(x, -.092, z))
            p.add(vm.cylinder(.092, .092, .006, 14), VENT, tr(x, -.150, z))


def cabin(s):
    h = s.on("head")
    h.add(k.block(.330, .036, .290, .008), "6E675F", tr(0, .010, 0), flat=True)
    for i in range(5):
        y = .046 + .040 * i
        for q in (-1, 1):
            h.add(log(.322 if i % 2 == 0 else .296, .0215, 8), LOG, tr(0, y, q * .118))
            h.add(vm.moved(log(.282 if i % 2 else .256, .0215, 8), rot(y=90)), LOGZ, tr(q * .134, y, 0))
    isle.plain(h, k.bar(.24, .19, .21), "3A2214", tr(0, .125, 0), True)
    # Windows: two in front, one each side, with frames.
    for m, w in ((tr(-.066, .138, .138), .082), (tr(.066, .138, .138), .082), (tr(.154, .138, 0) @ rot(y=90), .120), (tr(-.154, .138, 0) @ rot(y=-90), .120)):
        h.add(k.block(w + .024, .100, .014, .003), "F3E3C6", m, flat=True)
        h.add(k.bar(w, .078, .018), "core", m)
        h.add(k.bar(.008, .080, .022), "F3E3C6n", m)
        h.add(k.bar(w, .008, .022), "F3E3C6n", m)
        h.add(k.block(w + .040, .020, .034, .005), SNOW, m @ tr(0, -.054, .010), flat=False)
    h.add(k.block(.082, .150, .016, .004), PLUM, tr(-.050, .108, -.138), flat=True)
    h.add(k.block(.130, .034, .016, .004), "team", tr(.070, .160, -.140), flat=True)
    # The roof: boards, and a thick quilt of snow that hangs over.
    ang = 33
    for q in (-1, 1):
        m = tr(q * .092, .278, 0) @ rot(z=-q * ang)
        h.add(k.block(.236, .022, .350, .006), LOGZ, m, flat=True)
        h.add(vm.loft([(-.004, .122, .182, 5.0), (.024, .130, .188, 4.5), (.050, .112, .170, 4.0), (.058, .060, .110, 3.0)], 26, 0.0, 0.0), SNOW, m @ tr(0, .012, 0))
    for z in (-.118, .118):
        h.add(vm.slab([(-.140, 0), (.140, 0), (0, .094)], .030, .004, 1), LOG, tr(0, .232, z), flat=True)
    drift(h, [(0, .352, -.14), (0, .356, -.05), (0, .354, .05), (0, .350, .14)], .050, 7, .5)
    h.add(vm.moved(vm.torus(.030, .008, 14, 5), rot(x=90)), GOLD + "m", tr(0, .268, .140))
    # A stone chimney with a cap of snow.
    h.add(k.block(.066, .160, .066, .008), "9A8E86", tr(.088, .365, -.070), flat=True)
    h.add(k.block(.084, .024, .084, .006), "7A706A", tr(.088, .440, -.070), flat=True)
    drift(h, [(.088, .455, -.070)], .040, 9, .45)
    # Skis leaning on the wall.
    for i, c in enumerate((GOLD, PLUM)):
        h.add(vm.moved(k.block(.026, .270, .010, .004), rot(x=-8)), c, tr(-.150 + .036 * i, .150, .165) @ rot(z=4 - 8 * i), flat=True)


def lift(s):
    """A pylon with its wheel, an arm with rollers and one small chair."""
    p = s.on("_deck")
    o = tr(-.58, .16, -.48)
    p.add(k.block(.210, .060, .210, .010), "8E8580", o @ tr(0, .020, 0), flat=True)
    for x in (-1, 1):
        for z in (-1, 1):
            p.add(vm.tube([(x * .080, .03, z * .080), (x * .036, .96, z * .036)], .018, 7), POST, o)
    for i, y in enumerate((.20, .42, .64, .84)):
        w = lerp(.080, .036, (y - .03) / .93) * 2 + .034
        for q in range(4):
            p.add(k.block(w, .030, .018, .003), LOG, o @ rot(y=90 * q) @ tr(0, y, w / 2 - .012), flat=True)
    # Lookout board with the team's light and a warm lamp.
    p.add(k.block(.230, .022, .230, .005), LOG, o @ tr(0, .520, 0), flat=True)
    for q in range(4):
        p.add(k.bar(.216, .026, .010), "team", o @ rot(y=90 * q) @ tr(0, .540, .112))
    p.add(k.bar(.064, .058, .012), RING, o @ tr(0, .620, .078))
    p.add(k.block(.170, .050, .170, .010), IRON, o @ tr(0, .965, 0), flat=True)
    # The wheel lies flat on top, a rope in its groove.
    p.add(vm.lathe([(.120, 1.000), (.128, 1.008), (.112, 1.018), (.128, 1.028), (.120, 1.036)], 24, cap0=False, cap1=False), GOLD + "m", o)
    p.add(vm.torus(.114, .010, 24, 5), "E9DCC0", o @ tr(0, 1.018, 0))
    for q in range(3):
        p.add(k.block(.224, .014, .026, .003), GOLD + "m", o @ rot(y=60 * q) @ tr(0, 1.018, 0), flat=True)
    p.add(vm.cylinder(.026, .026, .060, 10, .005), IRON, o @ tr(0, .985, 0))
    p.add(vm.ellipsoid(.034, .040, .034, 10, 7), BEACON, o @ tr(0, 1.080, 0))
    p.add(k.block(.080, .012, .080, .004), IRON, o @ tr(0, 1.118, 0), flat=True)
    drift(p, [o @ Vector((0, 1.130, 0))], .042, 2, .45)
    a = s.on("_tower_arm")
    a.add(k.block(.058, .062, .600, .008), IRON, tr(0, 0, .300), flat=True)
    a.add(k.block(.066, .018, .600, .004), GOLD + "m", tr(0, .036, .300), flat=True)
    for z in (.08, .22, .40, .54):
        a.add(vm.moved(vm.cylinder(.036, .036, .024, 14, .004), tr(.030, -.030, z) @ rot(z=-90)), "C9CED8m")
        a.add(vm.moved(vm.cylinder(.012, .012, .034, 8), tr(.030, -.030, z) @ rot(z=-90)), IRON)
    a.add(vm.tube([(.046, -.066, -.02), (.046, -.066, .62)], .007, 5), "E9DCC0")
    drift(a, [(0, .048, .10), (0, .050, .20), (0, .050, .34), (0, .048, .50)], .040, 6, .4)
    d = s.on("_pad")
    d.add(vm.tube(isle.smooth([(0, .030, 0), (0, -.080, 0), (0, -.150, -.050), (0, -.240, -.070)], 3), .010, 6), "C9CED8m")
    # The chair: two slats to lean on, a round seat that lights up, a bar.
    d.add(vm.lathe([(.118, -.336), (.126, -.324), (.122, -.304), (.001, -.300)], 20), PLUM, flat=False)
    d.add(vm.torus(.092, .009, 20, 5), RING, tr(0, -.296, 0))
    d.add(vm.cylinder(.046, .046, .006, 12), "team", tr(0, -.302, 0))
    for y in (-.200, -.250):
        d.add(k.block(.190, .032, .016, .004), LOG, tr(0, y, -.092) @ rot(x=-8), flat=True)
    for x in (-.090, .090):
        d.add(vm.tube([(x, -.312, .030), (x * 1.04, -.310, -.086), (x, -.180, -.100)], .008, 5), "C9CED8m")
    d.add(vm.tube([(-.100, -.240, -.080), (-.104, -.225, .060), (.104, -.225, .060), (.100, -.240, -.080)], .006, 5), "C9CED8m")


def kettles(s):
    p = s.on("_deck")
    for x, z, r, turn in ((.530, -.430, .135, 30), (.290, -.480, .100, -20)):
        m = tr(x, .172, z) @ rot(y=turn)
        for q in range(3):
            p.add(vm.tube([m @ rot(y=120 * q) @ Vector((0, .030, r * .62)), m @ rot(y=120 * q) @ Vector((0, -.008, r * .86))], .012, 6), IRON)
        p.add(vm.lathe([(r * .62, .020), (r * .94, .020 + r * .42), (r, .020 + r * .86), (r * .84, .020 + r * 1.36), (r * .50, .020 + r * 1.62), (r * .46, .020 + r * 1.70)], 20), COPPER + "m", m)
        p.add(vm.torus(r * 1.005, .009, 22, 5), COPPER_DK + "m", m @ tr(0, .020 + r * .86, 0))
        p.add(vm.lathe([(r * .54, .020 + r * 1.66), (r * .50, .020 + r * 1.80), (r * .20, .020 + r * 1.92), (r * .001, .020 + r * 1.95)], 16), COPPER_DK + "m", m)
        p.add(vm.ellipsoid(r * .15, r * .15, r * .15, 8, 6), GOLD + "m", m @ tr(0, .020 + r * 2.06, 0))
        p.add(vm.tube(isle.smooth([(r * .82, r * .80, 0), (r * 1.25, r * 1.05, 0), (r * 1.38, r * 1.52, 0)], 4), .02, 8, [.030, .026, .022, .019, .018, .017, .016, .016, .016]), COPPER + "m", m)
        p.add(vm.tube(isle.smooth([(-r * .72, r * 1.52, 0), (-r * .50, r * 2.30, 0), (r * .50, r * 2.30, 0), (r * .72, r * 1.52, 0)], 4), .010, 6), IRON, m)
        drift(p, [m @ Vector((-r * .9, .0, r * .5)), m @ Vector((r * .4, .0, r * 1.0))], .036, int(r * 100))


def legs(s):
    for i, (x, z) in enumerate(SPOTS):
        p, q = s.on("_legs[%d]" % i), s.on("_rods[%d]" % i)
        p.add(k.block(.190, .270, .180, .016), POST, tr(0, -.185, 0), flat=True)
        for y in (-.105, -.275):
            p.add(k.block(.206, .034, .196, .006), IRON + "m", tr(0, y, 0), flat=True)
        p.add(vm.band(-.336, -.306, .098, .094, 6.0, .020, 20), "team")
        q.add(vm.cylinder(.062, .062, .240, 14), "C9CED8m", tr(0, -.180, 0))
        # A ski boot, and one ski to each.
        q.add(vm.loft([(-.246, .070, .115, 3.5, 0, .018), (-.190, .072, .112, 3.0, 0, .014), (-.150, .070, .080, 2.6, 0, -.010), (-.080, .076, .078, 2.4, 0, -.014), (-.070, .068, .070, 2.4, 0, -.014)], 18, 0.0, 0.0), PLUM)
        for y, zz in ((-.120, .068), (-.170, .098)):
            q.add(k.block(.120, .018, .020, .004), GOLD + "m", tr(0, y, zz), flat=True)
        ski = [(-.262, -.215), (-.270, -.12), (-.272, .02), (-.270, .14), (-.258, .205), (-.225, .245)]
        grid = [[Vector((w * (.062 if j not in (0, 5) else .042), y, zz)) for y, zz in [ski[j]]][0] for j in range(6) for w in (-1, 1)]
        rows = [[grid[j * 2 + e] for j in range(6)] for e in (0, 1)]
        q.add(vm.merge(*k.shell(rows, .016)), GOLD, flat=True)
        for e in (-.018, .018):
            isle.plain(q, k.bar(.008, .004, .24), PLUM, tr(e, -.2645, .0), ao=False)
        drift(q, [(0, -.250, .165), (.03, -.252, -.150)], .040, i, .5)


def build(b):
    s = Skin(b, __file__)
    s.body(keep=["none"])
    terrace(s)
    cabin(s)
    lift(s)
    kettles(s)
    legs(s)
    desert.slim(b, 24600)
