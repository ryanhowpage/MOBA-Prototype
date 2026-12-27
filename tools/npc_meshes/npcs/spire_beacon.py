"""Spire Beacon: a navigation mast at mid-lane. Made by Opus 5.6 (Dec 2026).

An octagonal footing braced by four buttresses carries a slim mast of four
tapered blades with light running up the channels between them. Collars mark
where the two gimbal rings float round it: segmented brass bands with a
hooded lamp on every third. At the top four claws hold a cut crystal, the
beam's source when a team holds it. Brass keeps it apart from the cold steel
floor. As slim and as tall as before.

Nodes: Deck, Core (the crystal), Halo0, Halo1 (the rings), Claw0..3 (hinged
at the collar, +Z outward).
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import flat_tone
from npcs._objective import ALLOY, ALONG_Z, BRASS, FLAT, beam, deck, facets, few_surfaces, rect, rod, spin

CORE, LIT = "part:Core", "part:Light0"
STEEL = flat_tone("6C7482", ALLOY)
FOOT, TOP = .60, 4.78


def octagon(r):
    return [(r * math.sin(math.radians(45 * i)), r * math.cos(math.radians(45 * i))) for i in range(8)]


def footing(b):
    n = b.bone("")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, local=local, **kw)
    add(vm.slab(octagon(1.40), .16, .03, 1), "trim", tr(0, .10, 0) @ FLAT, flat=True)
    add(k.shard([(x, .17, z) for x, z in octagon(1.26)] + [(x, .30, z) for x, z in octagon(1.22)] + [(x, .40, z) for x, z in octagon(1.04)], .022), "paint", flat=True)
    add(vm.slab(octagon(.86), .16, .03, 1), "trim", tr(0, .44, 0) @ FLAT, flat=True)
    add(k.shard([(x, .50, z) for x, z in octagon(.74)] + [(x, .58, z) for x, z in octagon(.72)] + [(x, .74, z) for x, z in octagon(.44)], .02), "paint", flat=True)
    add(spin([(.40, .70), (.44, .74), (.42, .84), (.36, .88)], 16), BRASS)
    for i in range(8):
        # Eight sides, square on to the axes at 22.5 degrees.
        m = rot(0, 22.5 + 45 * i, 0)
        add(k.block(.46, .05, .04, .01), LIT, m @ tr(0, .10, 1.285), ao=False, flat=True)
        for s in (-1, 1):
            add(rod(.035, .028, .03, 6, .006), BRASS, m @ tr(s * .36, .375, 1.03))
        if i % 2:
            add(k.plate(k.chamfered(.34, .13, .03), .04, .01), "trim", m @ tr(0, .34, 1.045) @ rot(-60, 0, 0), flat=True)
            for x in (-.09, 0, .09):
                add(k.bar(.045, .09, .05), "paint", m @ tr(x, .345, 1.05) @ rot(-60, 0, 0), color=STEEL)
    for i in range(4):
        # Buttresses on the diagonals, each with a brass strut.
        m = rot(0, 45 + 90 * i, 0)
        add(k.block(.40, .20, .34, .03, (.75, .75)), "trim", m @ tr(0, .30, 1.13), flat=True)
        add(beam([(0, .26, 1.14), (0, .62, .98), (0, 1.06, .62), (0, 1.62, .33)], (1, 0, 0), [rect(.13, .10), rect(.12, .10), rect(.09, .08), rect(.045, .05)], .018), "paint", m, flat=True)
        add(vm.tube([(0, .46, .76), (0, .92, .38)], .05, 8), BRASS, m)
        add(k.block(.07, .28, .03, .01), LIT, m @ tr(0, .80, .905) @ rot(-39, 0, 0), ao=False, flat=True)


def mast(b):
    n = b.bone("")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, local=local, **kw)
    add(spin([(.17, FOOT), (.145, 2.0), (.11, 3.4), (.085, TOP)], 10), "trim")

    def r(y):
        return lerp(.34, .165, (y - FOOT) / (TOP - FOOT))
    # Blades between the lights, in three lengths with stepped joints.
    joints = (.86, 2.50, 3.80, TOP)
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        for y0, y1 in zip(joints, joints[1:]):
            y1 -= .05
            add(k.shard([(x * w, y, z) for y in (y0, y1) for x in (-1, 1) for w, z in ((.045, .05), (.075, r(y) - .05), (.035, r(y)))] +
                        [(x * .055, y0 + .02, r(y0) - .0) for x in (-1, 1)], .010), "paint", m, color=STEEL if y0 == 2.50 else None, flat=True)
        c = rot(0, 90 * i, 0)
        for y0, y1 in ((1.02, 2.38), (2.72, 3.70), (4.02, 4.66)):
            add(k.sweep([(0, y0, r(y0) * .70), (0, y1, r(y1) * .74)], (1, 0, 0), rect(.034, .02)), LIT, c, ao=False, flat=True)
        for y in (1.36, 1.70, 2.04, 3.05, 3.38):
            add(k.block(.13, .035, .05, .008), "trim", c @ tr(0, y, r(y) * .74), flat=True)
    # Collars: two bearings for the rings, one below the crystal.
    for y, w in ((2.60, .10), (3.90, .09)):
        q = r(y)
        add(spin([(q - .03, y - w), (q + .045, y - w * .6), (q + .045, y + w * .6), (q - .03, y + w)], 12), "trim")
        add(spin([(q + .04, y - .025), (q + .065, y - .015), (q + .065, y + .015), (q + .04, y + .025)], 12, False, False), LIT, ao=False)
        for i in range(4):
            add(k.block(.09, .11, .11, .016, (.8, .8)), BRASS, rot(0, 45 + 90 * i, 0) @ tr(0, y, q + .06), flat=True)
    add(spin([(.13, 4.70), (.20, 4.78), (.30, 4.92), (.33, 4.98), (.33, 5.05), (.27, 5.08), (.20, 5.02)], 16), "trim")
    add(spin([(.325, 4.955), (.345, 4.97), (.345, 5.01), (.325, 5.025)], 16, False, False), BRASS)
    # A ladder up the back.
    for s in (-1, 1):
        add(vm.tube([(s * .10, .80, -.52), (s * .10, 1.30, -.36), (s * .085, 2.40, -.31)], .014, 5), "trim")
    for j in range(8):
        y = .92 + .19 * j
        add(k.bar(.19, .02, .02), "trim", tr(0, y, -(.36 + .12 * max(0, (1.30 - y) / .5)) + .0 + .035 * max(0, (y - 1.30) / 1.1)))


def halo(b, i):
    name, lamp = "Halo%d" % i, "part:Light%d" % (i + 1)
    n = b.bone(name)
    r = .81 + .3 * i

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, at=name, local=local, **kw)
    for j in range(3):
        # The lamps sit at 0, 120 and 240 degrees from +X.
        m = rot(0, 90 + 120 * j, 0)
        span = [lerp(11, 109, q / 13) for q in range(14)]
        pts = [(r * math.sin(math.radians(a)), 0, r * math.cos(math.radians(a))) for a in span]
        hexa = [(-.05, 0), (-.034, -.036), (.034, -.036), (.05, 0), (.034, .036), (-.034, .036)]
        add(k.sweep(pts, (0, 1, 0), hexa), BRASS, m)
        # Alloy cladding at the middle of each arc, a clamp at both ends.
        mid = [p for p, a in zip(pts, span) if 38 < a < 82]
        add(k.sweep(mid, (0, 1, 0), [[(x * 1.45, y * 1.45) for x, y in hexa]] * len(mid)), "paint", m, flat=True)
        for a in (14, 106):
            add(k.block(.05, .125, .10, .012), "trim", m @ rot(0, a, 0) @ tr(0, 0, r), flat=True)
        # The hooded lamp.
        add(k.block(.17, .15, .10, .025), "trim", m @ tr(0, 0, r), flat=True)
        add(vm.ellipsoid(.082, .082, .06, 12, 8), lamp, m @ tr(0, .01, r + .05), ao=False)
        add(vm.ellipsoid(.068, .045, .055, 10, 6), lamp, m @ tr(0, .08, r + .005), ao=False)
        add(k.block(.19, .025, .15, .008), "paint", m @ tr(0, -.082, r + .01), flat=True)


def crystal(b):
    c = b.bone("Core")
    rim = [(.31 * math.sin(math.radians(60 * i)), .31 * math.cos(math.radians(60 * i))) for i in range(6)]
    low = [(.24 * math.sin(math.radians(60 * i + 30)), .24 * math.cos(math.radians(60 * i + 30))) for i in range(6)]
    gem = k.shard([(0, .74, 0), (0, -.52, 0)] + [(x, .10, z) for x, z in rim] + [(x, -.14, z) for x, z in low], 0)
    bright, dim = facets(gem, lambda n, p: int(math.degrees(math.atan2(p.x, p.z)) // 60) % 2 == (0 if p.y > 0 else 1))
    b.add(bright, CORE, c, at="Core", ao=False, flat=True)
    b.add(dim, LIT, c, at="Core", ao=False, flat=True)
    for i in range(4):
        name = "Claw%d" % i
        w = b.bone(name)
        b.add(rod(.05, .05, .16, 8), "trim", w, at=name, local=tr(-.08, .04, .04) @ rot(0, 0, -90))
        b.add(beam([(0, .02, .05), (0, .20, .16), (0, .46, .17), (0, .70, .07)], (1, 0, 0), [rect(.06, .035), rect(.065, .045), rect(.05, .035), rect(.012, .010)], .010), "paint", w, at=name, flat=True)
        b.add(k.sweep([(0, .12, .165), (0, .28, .218), (0, .44, .212)], (1, 0, 0), rect(.02, .012)), BRASS, w, at=name, flat=True)


def build(b):
    few_surfaces(b, ("Halo", "Claw"))
    deck(b, 5.0, [(1.26, 2.10), (2.16, 3.14), (3.20, 4.28)])
    footing(b)
    mast(b)
    halo(b, 0)
    halo(b, 1)
    crystal(b)
