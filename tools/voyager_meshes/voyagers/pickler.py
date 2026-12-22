"""The Pickler, Goobler's pet: a four-legged survey probe, older than the Relay.

Made by Opus 5.6 (Dec 2026): one of the probes that Home sent to lay the Relay,
patched up in the debris rings. An eight-sided lander wrapped in crinkled gold
foil, on four splayed strut legs with round landing pads. A salvaged reactor
core glows through a caged dome in its deck; behind that a dish turns on a mast.
A solar wing opens to each side, one with an orange patch in Goobler's paint for
a lost cell, and a gold record of Home is bolted to each flank. The head is a
camera ball on a bellows neck: one big lens under a sunshade, a small spare
beside it, and the gold sensor ring turning round it like a planet's. A scrap of
Goobler's checked cloth flies from an antenna.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

P, P0 = "rgb:FFFFFF+ink", "rgb:FFFFFF"
M, M0 = "rgb:FFFFFF+metal+ink", "rgb:FFFFFF+metal"
SUIT, DARK, BLACK, CREAM, GOLD = "CB6C2E", "3B3644", "1B1920", "ECE2CC", "F2BE45"
FOIL, STEEL, IRON, BRASS, CELL, HIDE = "D9A03A", "B4B8BE", "565560", "D9A441", "24457E", "65402A"
AHEAD = rot(x=90)  # +Y becomes +Z (and +Z becomes down)
FLAT = rot(x=-90)  # an outline in XY lies down: +Y becomes -Z, +Z becomes up


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node: put(mesh, role, color)."""

    def __init__(self, b, at, bone=None):
        self.b, self.at, self.bone = b, at, b.bone(at) if bone is None else bone

    def __call__(self, bm, role, color=None, local=None, **kw):
        if color is not None:
            kw["color"] = flat(color) if isinstance(color, str) else color
        self.b.add(bm, role, self.bone, at=self.at, local=local, **kw)


def strut(p, q, r0, r1=None, segs=7):
    """A straight rod between two points."""
    return vm.tube([Vector(p), Vector(q)], r0, segs, [r0, r0 if r1 is None else r1])


def along(p, q):
    """A transform at p whose +Y points at q, and the distance."""
    d = Vector(q) - Vector(p)
    return tr(*p) @ d.to_track_quat('Y', 'Z').to_matrix().to_4x4(), d.length


def deck(w, l, c):
    """The bus outline: a long octagon (half sizes w and l, corners cut by c)."""
    return k.chamfered(w * 2, l * 2, c)


def body(b):
    put = Kit(b, "_body")
    # The bus: gold foil that has been crumpled for a century.
    rng = np.random.default_rng(7)
    rings = [(-.175, .120, .205, 4), (-.150, .175, .265, 4.5), (-.105, .214, .310, 5), (-.050, .222, .318, 5), (.010, .222, .318, 5)]
    foil = vm.loft(rings, 24, cap0=0, cap1=0)
    put(vm.deform(foil, lambda v: v + Vector(rng.uniform(-.0085, .0085, 3).tolist())), M, FOIL, flat=True)
    # A belt of team light all round, and the cream deck over it.
    put(k.plate(deck(.232, .330, .105), .034, .005), "team", None, tr(0, .025, 0) @ FLAT, ao=False, flat=True)
    put(k.plate(deck(.246, .345, .110), .056, .010), P, CREAM, tr(0, .072, 0) @ FLAT, flat=True)
    put(k.plate(deck(.190, .290, .090), .016, .005), P0, DARK, tr(0, .104, 0) @ FLAT, flat=True)
    # Bolted plates: two at the front corners, one of them Goobler's.
    for x, z, turn, c in ((.186, .280, 46, SUIT), (-.186, .280, -46, CREAM), (.186, -.280, 134, CREAM), (-.186, -.280, 226, SUIT)):
        f = tr(x, -.062, z) @ rot(y=turn) @ rot(x=6)
        put(k.block(.120, .098, .020, .006), P, c, f, flat=True)
        for s in (-1, 1):
            put(vm.ellipsoid(.008, .008, .006, 6, 4), M0, IRON, f @ tr(.045 * s, .034, .010))
    # The gold record on each flank, and the mission bars beside it.
    for s in (-1, 1):
        f = tr(.222 * s, -.062, 0) @ rot(y=90 * s) @ AHEAD
        put(vm.lathe([(.078, -.010), (.078, .010), (.072, .014)], 20), P, DARK, f)
        put(vm.lathe([(.068, .013), (.066, .018), (.052, .018), (.050, .015), (.046, .018), (.034, .018), (.032, .015), (.028, .018), (.020, .018)], 20, cap0=False), M0, GOLD, f)
        put(vm.cylinder(.018, .018, .005, 12), P0, SUIT, f @ tr(0, .017, 0))
        for i in range(3):
            put(k.bar(.012, .052 - .016 * (i == 1), .010), P0, "A8442A", tr(.224 * s, -.062, -.104 - .020 * i) @ rot(y=90 * s))

    # The salvaged reactor core under a caged dome, in plain sight of the sky.
    c = tr(0, .104, .055)
    put(vm.lathe([(.142, 0), (.142, .020), (.130, .032), (.112, .032)], 20, cap1=False), P, DARK, c)
    put(vm.ellipsoid(.108, .092, .108, 18, 10), "var:_core_mat", None, c @ tr(0, .022, 0), ao=False)
    for a in range(0, 360, 90):
        arc = [(.126 * math.cos(t), .028 + .100 * math.sin(t), 0) for t in [math.pi / 2 * i / 5 for i in range(6)]]
        put(vm.tube(arc, .0095, 6), M, STEEL, c @ rot(y=a + 45))
    put(vm.cylinder(.030, .024, .020, 10, .004), P, GOLD, c @ tr(0, .118, 0))
    # And a porthole into it at the front.
    f = tr(0, -.060, .312) @ rot(x=86)
    put(vm.lathe([(.070, -.010), (.070, .022), (.058, .030), (.046, .026)], 16, cap1=False), M, STEEL, f)
    put(vm.ellipsoid(.047, .020, .047, 12, 6), "var:_core_mat", None, f @ tr(0, .014, 0), ao=False)

    # Tanks and boxes that fill the deck: nothing lines up any more.
    put(vm.ellipsoid(.052, .052, .052, 12, 8), M, STEEL, tr(.142, .140, -.130))
    put(vm.band(-.007, .007, .055, .055, 2, .008, 12), P0, GOLD, tr(.142, .140, -.130))
    put(k.block(.082, .058, .110, .010), P, SUIT, tr(-.138, .138, -.120) @ rot(y=8), flat=True)
    for i in range(3):
        put(k.bar(.066, .006, .012), P0, BLACK, tr(-.138, .169, -.120) @ rot(y=8) @ tr(0, 0, -.030 + .030 * i))
    # Rear: two thruster bells.
    for s in (-1, 1):
        f = tr(.082 * s, -.075, -.300) @ rot(x=-90)
        put(vm.lathe([(.032, 0), (.030, .020), (.046, .050), (.056, .086), (.048, .086), (.030, .050)], 12, cap1=False), M, STEEL, f)
        put(vm.cylinder(.041, .041, .004, 12), "tint", None, f @ tr(0, .072, 0), ao=False)

    # The neck: a bellows from the deck's front edge to the camera ball.
    m, n = along((0, .065, .285), (0, .150, .420))
    put(vm.loft([(i * n / 8, (.044, .058)[i % 2], (.044, .058)[i % 2], 2) for i in range(9)], 12, cap0=0, cap1=0), P, BLACK, m)
    put(k.block(.150, .040, .070, .008), P, IRON, tr(0, .078, .290), flat=True)


def dish(b):
    put = Kit(b, "_dish")
    put(vm.lathe([(.040, -.030), (.040, 0), (.024, .010)], 12), P, IRON)
    put(strut((0, 0, 0), (0, .150, 0), .015), M, STEEL)
    put(vm.ellipsoid(.030, .030, .030, 8, 6), P, GOLD, tr(0, .155, 0))
    d = tr(0, .165, .004) @ rot(x=30, z=-10)
    rim, bowl = 18, [(.020, .0), (.075, .014), (.125, .042), (.160, .078)]
    put(vm.lathe(bowl + [(.160, .086), (.152, .085)], rim, cap1=False), P, CREAM, d)
    put(vm.lathe([(.012, .010), (.074, .022), (.123, .050), (.157, .084), (.150, .087), (.118, .056), (.070, .031), (.012, .021)], rim), P0, CREAM, d)
    put(vm.lathe([(.080, .030), (.117, .0505), (.115, .0575), (.078, .0375)], rim, False, False), P0, SUIT, d)
    tip = Vector((0, .150, 0))
    for i in range(3):
        a = 2 * math.pi * i / 3
        put(strut((.128 * math.cos(a), .062, .128 * math.sin(a)), tip, .0055, segs=4), M0, STEEL, d)
    put(vm.cylinder(.020, .014, .030, 8), P, DARK, d @ tr(0, .138, 0))
    put(vm.ellipsoid(.015, .015, .015, 8, 6), "team", None, d @ tr(0, .175, 0), ao=False)


def wing(b, name, s):
    """A solar wing on its hinge; the right one has lost a cell."""
    put = Kit(b, name)
    put(vm.cylinder(.022, .022, .120, 10, .004), P, IRON, tr(0, 0, -.060) @ AHEAD)
    f = rot(z=(13 if s > 0 else 17) * s) @ rot(x=-5 if s > 0 else 4)
    for z in (-.040, .040):
        put(strut((0, 0, z), (.080 * s, 0, z), .010), M, STEEL, f)
    at = f @ tr(.200 * s, 0, 0)
    put(k.block(.250, .018, .270, .005), P, DARK, at, flat=True)
    for z in (-.134, .134):
        put(k.block(.262, .026, .014, .004), P, GOLD, at @ tr(0, 0, z), flat=True)
    for i in range(3):
        for j in range(3):
            x, z = (-.078 + .078 * i), -.082 + .082 * j
            if s < 0 and (i, j) == (1, 2):
                put(k.block(.080, .014, .086, .004), P0, SUIT, at @ tr(x, .012, z) @ rot(y=7), flat=True)
                put(k.bar(.120, .005, .018), P0, CREAM, at @ tr(x, .021, z) @ rot(y=38))
                continue
            put(k.bar(.070, .008, .074), M0, CELL if (i + j) % 2 else "2F5AA0", at @ tr(x, .012, z))
    put(k.block(.014, .024, .274, .004), "team", None, at @ tr(.130 * s, .002, 0), ao=False, flat=True)


def whips(b):
    """Two long antennas swept back, and Goobler's checked cloth on one."""
    for name, s in (("_whip_l", 1), ("_whip_r", -1)):
        put = Kit(b, name)
        put(vm.lathe([(.022, -.014), (.022, .012), (.012, .028)], 10), P, IRON)
        end = Vector((.115 * s, .360, -.185))
        put(vm.tube([Vector((0, 0, 0)), end * .5 + Vector((0, .018, 0)), end], .006, 5, [.010, .0075, .0055]), M0, STEEL)
        put(vm.ellipsoid(.015, .015, .015, 8, 5), P0, GOLD, tr(*end))
    put = Kit(b, "_flag")
    nu, nv = 6, 4

    def cloth(i, j):
        u, t = i / nu, j / nv - .5
        return (-.010 * math.sin(u * 5), -.030 * u - t * lerp(.120, .026, u) + .010 * math.sin(u * 6), -.200 * u + .008)
    out, back = k.shell([[cloth(i, j) for j in range(nv + 1)] for i in range(nu + 1)], .008)
    for sheet, edge in ((out, 1), (back, 0)):
        for odd, color in ((0, GOLD), (1, DARK)):
            c = sheet.copy()
            c.faces.ensure_lookup_table()
            drop = [q for i, q in enumerate(c.faces) if (edge if i >= nu * nv else (i // nv + i % nv) % 2) != odd]
            bmesh.ops.delete(c, geom=drop, context='FACES')
            put(c, P0, color)
    put(vm.torus(.013, .007, 8, 5), P0, HIDE, rot(x=-25))


def head(b):
    put = Kit(b, "head")
    # The camera ball: two halves and a seam, not a scratch of it matching.
    r = .142
    put(vm.ellipsoid(r, r, r, 22, 14), P, lambda co: tuple(k.srgb(CREAM if co.y > -.012 else DARK)))
    put(vm.band(-.020, .002, r + .008, r + .008, 2, .014, 24), P, IRON)
    for s in (-1, 1):
        put(vm.lathe([(.046, 0), (.046, .018), (.034, .026)], 12), P, SUIT if s > 0 else IRON, tr((r - .010) * s, .012, -.010) @ rot(z=-90 * s))
        put(vm.cylinder(.014, .014, .008, 6), M0, BRASS, tr((r + .014) * s, .012, -.010) @ rot(z=-90 * s))
    # One big lens, deep in its barrel, dark in the middle with a lit iris.
    e = tr(.012, .010, .092) @ AHEAD
    put(vm.lathe([(.098, 0), (.098, .050), (.106, .056), (.106, .078), (.094, .082), (.084, .078), (.080, .040)], 22, cap1=False), M, STEEL, e)
    put(vm.cylinder(.084, .084, .006, 20), P0, BLACK, e @ tr(0, .040, 0))
    put(vm.torus(.056, .013, 20, 6), "var:_eye_mat", None, e @ tr(0, .052, 0), ao=False)
    put(vm.ellipsoid(.026, .012, .026, 12, 5), M0, "2B3F78", e @ tr(0, .046, 0), ao=False)
    put(vm.ellipsoid(.011, .004, .011, 7, 4), P0, "FFFFFF", e @ tr(-.030, .066, -.034), ao=False)
    # A sunshade over it, in Goobler's orange, and a bent one at that.
    g = []
    for i in range(9):
        a = math.radians(lerp(-62, 70, i / 8))
        g.append([(.012 + .116 * math.sin(a), .010 + .116 * math.cos(a), z - .030 * abs(math.sin(a)) * (z > .16)) for z in (.120, .175, .228)])
    out, under = k.shell(g, .010)
    put(out, P, SUIT)
    put(under, P0, "7A3E1C")
    # The spare: a small lens off something else, clamped on low at one side.
    e = tr(-.098, -.070, .074) @ rot(y=-10) @ AHEAD
    put(vm.lathe([(.040, -.020), (.040, .048), (.034, .052), (.027, .048), (.026, .030)], 14, cap1=False), P, GOLD, e)
    put(vm.cylinder(.028, .028, .005, 12), P0, BLACK, e @ tr(0, .030, 0))
    put(vm.ellipsoid(.014, .008, .014, 10, 4), "var:_eye_mat", None, e @ tr(0, .036, 0), ao=False)
    # The sensor ring, with three beads of light.
    q = Kit(b, "_ring")
    q(k.gear(.252, .220, 24, .022, .010, .5), P, GOLD, flat=True)
    for i in range(3):
        a = 2 * math.pi * i / 3
        q(vm.ellipsoid(.025, .025, .025, 10, 6), "core", None, tr(math.cos(a) * .236, math.sin(a) * .236, 0), ao=False)


def leg(b, i):
    """A lander's leg: one shock strut and two braces down to a round pad."""
    put = Kit(b, "_legs[%d]" % i)
    f, s = 1 if i < 2 else -1, -1 if i % 2 == 0 else 1
    hip, foot = Vector((.010 * s, .012, .006 * f)), Vector((.150 * s, -.432, .085 * f))
    put(vm.cylinder(.046, .046, .100, 12, .008), P, DARK, tr(-.050, .012, 0) @ rot(z=-90))
    put(vm.cylinder(.028, .028, .012, 6), M0, BRASS, tr(.050 * s, .012, 0) @ rot(z=-90 * s))
    m, n = along(hip, foot)
    put(vm.lathe([(.030, .02), (.044, .045), (.046, n * .52), (.036, n * .56)], 12), P, SUIT if i == 3 else CREAM, m)
    put(vm.band(n * .20, n * .27, .050, .050, 2, .010, 12), P0, DARK, m)
    put(vm.cylinder(.021, .021, n, 8), M, STEEL, m)
    put(vm.lathe([(.034, n * .60), (.034, n * .64), (.026, n * .65)], 10), P, GOLD, m)
    for t in (-1, 1):
        put(strut((-.012 * s, -.010, .085 * t), Vector(foot) + Vector((0, .055, 0)), .0115, segs=6), P, IRON)
        put(vm.ellipsoid(.020, .020, .020, 8, 5), P, DARK, tr(-.012 * s, -.010, .085 * t))
    put(k.block(.040, .034, .200, .008), P, DARK, tr(-.014 * s, .002, 0), flat=True)
    # The pad: a shallow dish with a lit rim.
    p = tr(foot.x, -.472, foot.z)
    put(vm.ellipsoid(.032, .032, .032, 10, 6), P, DARK, p @ tr(0, .044, 0))
    put(vm.lathe([(.060, 0), (.084, .010), (.092, .030), (.080, .030), (.030, .022)], 16), M, STEEL, p)
    put(vm.band(.014, .026, .0945, .0945, 2, .008, 16), "team", None, p, ao=False)


def build(b: vm.Build):
    body(b)
    dish(b)
    wing(b, "_wing_l", 1)
    wing(b, "_wing_r", -1)
    whips(b)
    head(b)
    for i in range(4):
        leg(b, i)
