"""The Pickler, Goobler's pet: a four-legged survey probe, older than the Relay.

Made by Opus 5.6 (Dec 2026): one of the probes that Home sent to lay the Relay,
patched up in the debris rings and as good as a dog. A crinkled gold foil body
under old cream shell plates, the front one a burnt orange patch in Goobler's
paint; solar panels folded down its back; a salvaged reactor core caged in its
chest. Its camera head has one big eye and one small one that didn't come with
it, a stubby scoop of a nose, two ear flaps and the gold sensor ring turning
behind them. It wears a checked bandana like Goobler's, and its antenna boom
does the work of a tail. The feet leave the print on Goobler's buckle.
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
FOIL, STEEL, IRON, BRASS, CELL = "D9A03A", "B4B8BE", "565560", "D9A441", "24457E"
AHEAD = rot(x=90)  # +Y becomes +Z (and +Z becomes down)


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


def checked(put, bm, nu, nv, ca, cb):
    """A k.shell sheet of nu by nv faces in checks; its edge takes the second color."""
    for odd, color in ((0, ca), (1, cb)):
        c = bm.copy()
        c.faces.ensure_lookup_table()
        drop = [f for i, f in enumerate(c.faces) if (1 if i >= nu * nv else (i // nv + i % nv) % 2) != odd]
        bmesh.ops.delete(c, geom=drop, context='FACES')
        put(c, P, color)


def body(b):
    put = Kit(b, "_body")
    # The bus, wrapped in gold foil that has been crumpled for a century.
    rng = np.random.default_rng(7)
    rings = [(-.425, .150, .100, 3.5), (-.39, .205, .140, 4), (-.28, .212, .150, 4), (-.17, .212, .150, 4), (-.06, .212, .150, 4), (.05, .212, .150, 4),
             (.16, .212, .150, 4), (.27, .208, .148, 4), (.36, .185, .138, 4), (.415, .150, .110, 3.5)]

    def crinkle(v):
        return v + Vector(rng.uniform(-.0085, .0085, 3).tolist())
    put(vm.deform(vm.loft(rings, 18, cap0=0, cap1=0), crinkle), M, FOIL, AHEAD, flat=True)

    # Old shell plates over the back and sides, one of them Goobler's.
    def saddle(w, h):
        o = [(-w, -.030), (-w, h - .060), (-w + .060, h), (w - .060, h), (w, h - .060), (w, -.030)]
        i = [(w - .024, -.030), (w - .024, h - .068), (w - .068, h - .022), (-w + .068, h - .022), (-w + .024, h - .068), (-w + .024, -.030)]
        return o + i
    for z0, z1, w0, w1, h0, h1, c in ((-.415, -.165, .215, .240, .158, .176, CREAM), (-.150, .110, .240, .240, .176, .176, CREAM), (.125, .375, .240, .212, .176, .162, SUIT)):
        bm = k.sweep([(0, 0, z0), (0, 0, z1)], (1, 0, 0), [saddle(w0, h0), saddle(w1, h1)])
        put(k.bevel(bm, .007), P, c, flat=True)
    # Side lights in the team color, and the marks Home painted on.
    for s in (-1, 1):
        put(k.block(.018, .034, .640, .005), "team", None, tr(.226 * s, -.052, -.010), ao=False, flat=True)
        side = tr(.241 * s, .045, -.020) @ rot(y=90 * s)
        put(vm.cylinder(.044, .044, .006, 16), P0, DARK, side @ AHEAD)
        put(k.sweep([Vector((-.026, -.016, .008)), Vector((0, .016, .008)), Vector((.026, -.016, .008))], (0, 0, 1), k.chamfered(.006, .014, .001)), P0, CREAM, side, flat=True)
        for i in range(3):
            put(k.bar(.012, .050 - .014 * (i == 1), .005), P0, "A8442A", side @ tr(.072 * s + .020 * i * s, 0, .002))
        for z in (-.380, -.200, .150, .340):
            put(vm.ellipsoid(.009, .009, .009, 6, 4), M0, IRON, tr((.232 if abs(z) < .3 else .221) * s, .004, z))
    # Tape where the orange patch meets the old plate.
    for x in (-.120, .125):
        put(k.block(.060, .006, .080, .002), P0, "C9C3B4", tr(x, .1775, .117) @ rot(y=12 if x > 0 else -7), flat=True)

    # Solar panels folded down like a saddle, a strip of team light between them.
    for s in (-1, 1):
        f = tr(.098 * s, .204, -.180) @ rot(z=-15 * s)
        put(k.block(.176, .018, .400, .005), P, DARK, f, flat=True)
        for i in range(2):
            for j in range(4):
                put(k.bar(.074, .008, .084), M0, CELL if (i + j) % 2 else "2F5AA0", f @ tr(-.040 + .080 * i, .012, -.144 + .096 * j))
        put(k.block(.012, .026, .404, .003), P, GOLD, f @ tr(.090 * s, .002, 0), flat=True)
    put(k.block(.030, .034, .420, .007), "team", None, tr(0, .226, -.180), ao=False, flat=True)

    # The salvaged reactor core, caged in the chest.
    c = tr(0, -.098, .400) @ rot(x=101)
    put(vm.lathe([(.120, -.060), (.128, .020), (.112, .040), (.094, .040), (.088, .016)], 20, cap1=False), P, DARK, c)
    put(vm.moved(vm.torus(.108, .011, 20, 6), tr(0, .040, 0)), M0, BRASS, c)
    put(vm.ellipsoid(.088, .062, .088, 18, 10), "var:_core_mat", None, c @ tr(0, .012, 0), ao=False)
    for a in (30, 150, 270):
        arc = [(.102 * math.cos(t), .040 + .046 * math.sin(t), 0) for t in [math.pi / 2 * i / 4 for i in range(5)]]
        put(vm.tube(arc, .010, 6), M, STEEL, c @ rot(y=a))
    put(vm.cylinder(.024, .020, .018, 10, .004), M, STEEL, c @ tr(0, .078, 0))

    # The neck: a stack of rubber rings.
    neck = tr(0, .125, .330) @ rot(x=72)
    put(vm.loft([(y, r, r, 2) for y, r in ((0, .108), (.020, .122), (.040, .104), (.060, .118), (.080, .100), (.100, .112), (.130, .096))], 14, cap0=None, cap1=0), P, BLACK, neck)

    # Rear: two thruster bells, a hatch, and the fins.
    for s in (-1, 1):
        put(vm.lathe([(.032, 0), (.030, .020), (.046, .050), (.056, .086), (.048, .086), (.030, .050)], 12, cap1=False), M, STEEL, tr(.105 * s, -.040, -.405) @ rot(x=-90))
        put(vm.cylinder(.038, .038, .004, 10), "tint", None, tr(.105 * s, -.040, -.462) @ rot(x=-90), ao=False)
        fin = [(-.130, -.040), (.110, -.040), (.060, .060), (-.090, .210), (-.150, .220)]
        m = tr(.196 * s, .140, -.320) @ rot(z=-24 * s) @ rot(y=-90)
        put(k.plate(fin, .026, .006), P, CREAM, m, flat=True)
        put(k.plate([(-.094, .150), (-.078, .186), (-.090, .216), (-.156, .226), (-.144, .150)], .031, .004), P, SUIT, m, flat=True)
    put(k.block(.240, .030, .024, .006), "team", None, tr(0, .066, -.424), ao=False, flat=True)


def tail(b):
    put = Kit(b, "_tail")
    put(vm.ellipsoid(.036, .036, .036, 10, 7), P, DARK)
    pts = [Vector(q) for q in ((0, 0, 0), (0, .050, -.070), (0, .140, -.120), (0, .240, -.135), (0, .320, -.110))]
    put(vm.tube(pts, .013, 7, [.020, .017, .014, .012, .010]), P, IRON)
    put(vm.tube([pts[1].lerp(pts[2], .3), pts[1].lerp(pts[2], .8)], .022, 8), P, GOLD)
    dish = tr(0, .325, -.108) @ rot(x=38)
    put(vm.lathe([(.012, -.012), (.050, .006), (.072, .034), (.066, .036), (.040, .014), (.006, .006)], 14), P, CREAM, dish)
    put(vm.cylinder(.006, .006, .060, 5), M0, STEEL, dish)
    put(vm.ellipsoid(.018, .018, .018, 8, 6), "team", None, dish @ tr(0, .064, 0), ao=False)


def scarf(b):
    """A bandana over the shoulders, its point lying down the back."""
    put = Kit(b, "_scarf")
    nu, nv = 8, 5

    def cloth(i, j):
        u, t = i / nu * 2 - 1, j / nv
        x = u * lerp(.236, .022, t ** 1.1)
        drop = .078 * max(0.0, abs(x) - .150) / .086
        return (x, .012 + .006 * math.cos(u * 8) - drop, .060 - .235 * t)
    out, _ = k.shell([[cloth(i, j) for j in range(nv + 1)] for i in range(nu + 1)], .010)
    checked(put, out, nu, nv, GOLD, DARK)
    roll = [(x * 1.06, .014 - .080 * max(0.0, abs(x) - .150) / .086, .064) for x in [lerp(-.216, .216, i / 8) for i in range(9)]]
    put(vm.tube(roll, .021, 7, [.010, .019, .022, .021, .021, .021, .022, .019, .010]), P, GOLD)


def head(b):
    put = Kit(b, "head")
    # A camera housing with cut corners, one orange cheek.
    box = [(-.150, .104, .086, 3.2), (-.110, .148, .122, 3.4), (-.02, .172, .146, 3.6), (.070, .168, .142, 3.6), (.120, .148, .124, 3.4)]
    put(vm.loft(box, 20, cap0=0, cap1=0), P, CREAM, AHEAD)
    put(k.block(.020, .130, .130, .008), P, SUIT, tr(-.170, .004, -.010), flat=True)
    put(k.block(.130, .018, .150, .006), P, SUIT, tr(.050, .143, -.020), flat=True)
    put(vm.band(-.090, -.064, .163, .138, 3.5, .018, 20), P, DARK, AHEAD)
    for x, y in ((-.184, .046), (-.184, -.038)):
        put(vm.ellipsoid(.008, .010, .010, 6, 4), M0, IRON, tr(x, y, .030))
    # Face plate, then two eyes that never matched.
    put(k.block(.270, .200, .030, .012, (.92, 1)), P, DARK, tr(0, .012, .128), flat=True)
    for x, y, r, deep in ((.066, .034, .066, .060), (-.078, .024, .047, .038)):
        e = tr(x, y, .140) @ AHEAD
        put(vm.lathe([(r + .012, 0), (r + .012, deep * .6), (r + .004, deep), (r - .008, deep), (r - .010, deep * .55)], 16, cap1=False), M, STEEL if r > .05 else BRASS, e)
        put(vm.cylinder(r - .008, r - .008, .006, 16), P0, BLACK, e @ tr(0, deep * .5, 0))
        put(vm.torus(r * .60, r * .20, 16, 5), "var:_eye_mat", None, e @ tr(0, deep * .62, 0), ao=False)
        put(vm.ellipsoid(r * .17, .006, r * .17, 7, 4), P0, "FFFFFF", e @ tr(-r * .30, deep * .85, -r * .34), ao=False)
    # A tired eyelid over the big one, for the look it gives.
    put(vm.sphere_patch(.083, -76, 76, 28, 74, 10, 3, rz=.075, center=(.066, .026, .150)), P0, SUIT)
    # The nose: a soil scoop with a black sampler tip.
    put(k.block(.120, .074, .110, .016, (.84, .90)), P, CREAM, tr(0, -.076, .180), flat=True)
    put(vm.ellipsoid(.034, .025, .026, 10, 7), P, BLACK, tr(0, -.050, .238))
    put(k.block(.126, .016, .100, .004), P0, DARK, tr(0, -.096, .186), flat=True)
    for i in range(3):
        put(k.bar(.016, .020, .010), M0, STEEL, tr(-.030 + .030 * i, -.112, .226))
    # Ears: flaps off an old antenna, the right one bent over.
    ear = lambda h, w: [(-w, 0), (w, 0), (w * .92, h * .5), (w * .25, h), (-w * .25, h), (-w * .92, h * .5)]
    for name, s in (("_ear_l", 1), ("_ear_r", -1)):
        e = Kit(b, name)
        m = rot(y=-14 * s) @ rot(z=-24 * s)
        e(vm.ellipsoid(.024, .020, .024, 8, 6), P, DARK)
        if s > 0:
            e(k.plate(ear(.170, .046), .020, .005), P, DARK, m, flat=True)
            e(k.plate(ear(.120, .027), .008, .002), P0, SUIT, m @ tr(0, .018, .011), flat=True)
        else:
            e(k.plate([(-.046, 0), (.046, 0), (.043, .092), (-.043, .092)], .020, .005), P, DARK, m, flat=True)
            e(k.plate([(-.027, .016), (.027, .016), (.026, .084), (-.026, .084)], .008, .002), P0, SUIT, m @ tr(0, 0, .011), flat=True)
            tip = m @ tr(0, .088, .002) @ rot(x=118)
            e(k.plate([(-.043, -.004), (.043, -.004), (.012, .080), (-.012, .080)], .018, .005), P, DARK, tip, flat=True)
    # The sensor ring, with three beads of light.
    r = Kit(b, "_ring")
    r(k.gear(.250, .218, 14, .024, .013, .5), P, GOLD, flat=True)
    for i in range(3):
        a = 2 * math.pi * i / 3
        r(vm.ellipsoid(.024, .024, .024, 10, 6), "core", None, tr(math.cos(a) * .232, math.sin(a) * .232, 0), ao=False)


def leg(b, i):
    """Built like a lander's: a plated thigh, a bent steel shin, a square pad and four round toes."""
    name = "_legs[%d]" % i
    front, s = i < 2, -1 if i % 2 == 0 else 1
    put = Kit(b, name)
    bend = -.055 if front else -.075
    knee, foot = Vector((.018 * s, -.205, bend)), Vector((.018 * s, -.430, .020))
    put(vm.cylinder(.062, .062, .056, 14, .008), P, DARK, tr(-.010 * s, 0, 0) @ rot(z=-90 * s))
    put(vm.cylinder(.034, .034, .012, 6), M0, BRASS, tr(.044 * s, 0, 0) @ rot(z=-90 * s))
    thigh = k.sweep([(.018 * s, .030, .016), (.018 * s, -.080, -.006), (.018 * s, -.205, bend)], (1, 0, 0),
                    [k.chamfered(.070, .110, .016), k.chamfered(.078, .128, .018), k.chamfered(.060, .076, .014)])
    put(k.bevel(thigh, .005), P, SUIT if i == 3 else CREAM, flat=True)
    put(k.bar(.008, .070, .030), P0, DARK, tr(.058 * s, -.085, -.010) @ rot(x=14))
    put(vm.cylinder(.042, .042, .076, 12, .006), P, DARK, tr(*knee) @ tr(-.038, 0, 0) @ rot(z=-90))
    d = foot - knee
    m = tr(*knee) @ d.to_track_quat('Y', 'Z').to_matrix().to_4x4()
    n = d.length
    put(vm.cylinder(.020, .020, n, 8), M, STEEL, m)
    coil = []
    for j in range(4):
        y = .045 + j * .026
        coil += [(y, .026, .026, 2), (y + .013, .038, .038, 2)]
    put(vm.loft(coil + [(.149, .026, .026, 2)], 10, cap0=0, cap1=0), P, GOLD, m)
    put(vm.lathe([(.032, n - .070), (.040, n - .056), (.044, n - .010), (.040, n)], 10), P, DARK, m)
    f = tr(.018 * s, -.472, .030)
    put(k.block(.118, .036, .110, .010, (.82, .82)), P, DARK, f @ tr(0, .032, 0), flat=True)
    put(k.block(.126, .018, .118, .004), "team", None, f @ tr(0, .009, 0), ao=False, flat=True)
    for x, z in ((-.060, .064), (-.021, .086), (.021, .086), (.060, .064)):
        put(vm.ellipsoid(.021, .023, .025, 8, 5), P, STEEL, f @ tr(x, .021, z))


def build(b: vm.Build):
    body(b)
    tail(b)
    scarf(b)
    head(b)
    for i in range(4):
        leg(b, i)
