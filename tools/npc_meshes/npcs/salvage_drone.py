"""Salvage drones, and the last one with the payout (salvage_drone_last uses
this script). Made by Opus 5.6 (Dec 2026).

An eight-sided diving bell of a machine from the same yard as the Hauler: a
dark tub under mismatched armor staves, a striped belt, one floodlight under
a hood, and a caged rotor on top. Four jointed crab arms hang at the corners.
The decoys carry a netted bundle of scrap; the last one is dressed in gold,
carries a strongbox and flies a lit beacon.

Pivots: Body, Rotor (the blades; their cage stands still), the four arms, Eye
(the floodlight), Core (the beacon). New with this model: fore0..3 (forearms
with their pincers), hood, cargo.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._salvage import FANG, INK, IRON, OCHRE, RUST, SAFETY, SAND, SOOT, STEEL, Stripes, arc, armor, beam, blade, disc, flat, worn

GOLD = "D9A63A"


def adder(b, name, role=INK):
    n = b.bone(name)

    def add(bm, color, local=None, role=role, **kw):
        b.add(bm, role, n, at=name, local=local, color=color if callable(color) else flat(color), **kw)
    return add


def build(b):
    last = b.id.endswith("_last")
    body(b, last)
    rotor(b, last)
    for i in range(4):
        arm(b, i, last)
    if last:
        strongbox(b)
        beacon(b)
        b.keep_part("0/12")
    else:
        scrap(b)
        b.keep_part("0/11")


def octagon(rings):
    """A flat-sided tub through (y, radius) rings, one face toward +Z."""
    return vm.merge(*[_drum(a, c) for a, c in zip(rings, rings[1:])])


def _drum(a, c):
    pts = [(r * math.sin(math.radians(22.5 + 45 * i)), y, r * math.cos(math.radians(22.5 + 45 * i))) for y, r in (a, c) for i in range(8)]
    return k.shard(pts, 0)


def body(b, last):
    add = adder(b, "Body")
    main, second, third = (GOLD, OCHRE, SAND) if last else (OCHRE, SAND, RUST)
    add(octagon([(-0.60, 0.50), (-0.42, 0.80), (-0.10, 0.90), (0.14, 0.88), (0.50, 0.58)]), SOOT, flat=True)
    # Armor staves round the bell: mismatched on the decoys, gold on the last.
    warn = Stripes((1, 1, 0), 0.20, SAFETY if last else OCHRE)
    for i in range(8):
        m = rot(0, 45 * i, 0)
        if i:   # the floodlight sits in front
            stave = k.shard([(-0.34, 0.06, 0.88), (0.34, 0.06, 0.88), (-0.33, 0.20, 0.86), (0.33, 0.20, 0.86), (-0.235, 0.50, 0.60), (0.235, 0.50, 0.60),
                             (-0.32, 0.06, 0.78), (0.32, 0.06, 0.78), (-0.22, 0.46, 0.50), (0.22, 0.46, 0.50)], 0.02)
            c = (main, main, second, third, main, second, third, main)[i]
            add(stave, worn(c, 0.3 if last else 0.8, 5.0 + i), m, flat=True)
        # Belt: a striped bumper with a bolt block at each corner.
        o = k.shard([(x * s, y, z) for s in (-1, 1) for x, y, z in ((0.355, -0.13, 0.90), (0.355, 0.03, 0.90), (0.34, -0.15, 0.80), (0.34, 0.05, 0.80))], 0.012)
        if i in (0, 2, 4, 6):
            add(warn.cut(o), warn, m, flat=True)
        else:
            add(o, IRON, m, flat=True)
        add(k.block(0.10, 0.24, 0.10, 0.018), STEEL, rot(0, 22.5 + 45 * i, 0) @ tr(0, -0.05, 0.925), flat=True)
        # Tub ribs below.
        add(k.shard([(x * s, y, z) for s in (-1, 1) for x, y, z in ((0.26, -0.17, 0.84), (0.26, -0.17, 0.76), (0.24, -0.38, 0.79), (0.15, -0.55, 0.52), (0.15, -0.52, 0.45))], 0.016),
            (IRON, worn(third, 0.6))[i % 2], m, flat=True)
    # Keel ring round the lift thruster.
    add(vm.lathe([(0.42, -0.56), (0.50, -0.60), (0.50, -0.68), (0.44, -0.70), (0.42, -0.62)], 16, False, False), STEEL)
    # Floodlight: a deep ribbed barrel standing out of the front face.
    m = tr(0, 0.05, 0.88) @ rot(90, 0, 0)
    add(vm.lathe([(0.235, -0.20), (0.25, -0.02), (0.275, 0.0), (0.275, 0.07), (0.235, 0.085), (0.20, 0.03)], 16, False, False), IRON, m)
    for i in range(4):
        add(k.block(0.09, 0.13, 0.08, 0.014), SAFETY if last else SAND, m @ rot(0, 45 + 90 * i, 0) @ tr(0, 0.02, 0.275), flat=True)
    eye = b.bone("Eye")
    b.add(vm.lathe([(0.205, -0.02), (0.20, 0.03), (0.14, 0.075), (0.0, 0.095)], 16), "part:Eye", eye, at="Eye", ao=False)
    # Its hood, hinged on the cap.
    hood = adder(b, "hood")
    lid = [(-0.30, 0.10, 0.0), (0.30, 0.10, 0.0), (0.34, 0.02, 0.24), (-0.34, 0.02, 0.24), (0.20, 0.0, 0.40), (-0.20, 0.0, 0.40)]
    hood(armor(lid, 0.07, 0.014, 0.01), worn(main, 0.4 if last else 0.8), flat=True)
    hood(disc(0.045, 0.56, 7), IRON, tr(0, 0.04, 0.0))

    # Cap: a stepped motor house, a tool locker and an exhaust on the back.
    add(octagon([(0.46, 0.50), (0.56, 0.42)]), IRON, flat=True)
    add(vm.lathe([(0.27, 0.54), (0.27, 0.64), (0.20, 0.68), (0.10, 0.69), (0.0, 0.69)], 12), worn(main, 0.5))
    add(k.block(0.36, 0.24, 0.16, 0.024, (0.9, 0.7)), worn(second, 0.8), tr(-0.05, 0.27, -0.86) @ rot(-14, 0, 0), flat=True)
    add(k.bar(0.20, 0.045, 0.05), SOOT, tr(-0.05, 0.28, -0.945) @ rot(-14, 0, 0))
    add(vm.tube([(0.40, 0.10, -0.80), (0.46, 0.34, -0.82), (0.45, 0.52, -0.78)], 0.065, 8, [0.06, 0.065, 0.075]), k.fade(STEEL, SOOT, 0.35, 0.5, 1))

    # Rotor cage: a hoop in six armored arcs on three struts.
    hoop_warn = Stripes((1, 0, 0.6), 0.22, SAFETY if last else OCHRE)
    for i in range(6):
        a = arc(1.0, 60 * i - 28.5, 60 * i + 28.5, 0.075, 0.11, 6, 0.018)
        add(hoop_warn.cut(a) if i in (1, 4) else a, hoop_warn if i in (1, 4) else worn((main, SAND, main, main, SAND, RUST if not last else main)[i], 0.6), tr(0, 0.75, 0), flat=True)
        add(k.block(0.10, 0.15, 0.13, 0.02), IRON, rot(0, 60 * i + 30, 0) @ tr(0, 0.75, 1.0), flat=True)
    for i in range(3):
        add(beam([(0, 0.50, 0.46), (0, 0.60, 0.80), (0, 0.73, 0.985)], [(0.11, 0.08), (0.09, 0.07), (0.08, 0.07)]), STEEL, rot(0, 120 * i + 30, 0), flat=True)


def rotor(b, last):
    add = adder(b, "Rotor")
    for i in range(3):
        m = rot(0, 120 * i, 0) @ tr(0, 0.02, 0)
        add(blade(0.10, 0.74, 0.15, 0.17, 0.035, 11, 0.02), IRON, m, flat=True)
        add(blade(0.73, 0.915, 0.17, 0.13, 0.037, 11, 0.022), SAFETY, m, flat=True)
        add(k.block(0.16, 0.06, 0.10, 0.012), STEEL, m @ tr(0.17, 0.01, 0), flat=True)
    add(vm.lathe([(0.0, 0.13), (0.07, 0.115), (0.13, 0.05), (0.14, -0.05), (0.0, -0.07)], 12), k.fade(IRON, GOLD if last else RUST, 0.02, 0.05, 1))


def arm(b, i, last):
    """Local +X points away from the bell."""
    name = b.path("arm%d" % i)
    add = adder(b, name)
    turn = rot(0, 90, 0)   # beams are built facing +Z
    add(vm.cylinder(0.15, 0.15, 0.10, 12), IRON, tr(-0.03, 0.02, 0) @ rot(0, 0, -90))
    add(vm.moved(disc(0.09, 0.26, 10), turn), STEEL, tr(0.09, 0.02, 0))
    c = GOLD if last else (OCHRE, SAND, OCHRE, RUST)[i]
    add(beam([(0, 0.02, 0.07), (0, 0.03, 0.26), (0, -0.17, 0.47)], [(0.12, 0.12), (0.16, 0.15), (0.11, 0.11)]), worn(c, 0.3 if last else 0.8), turn, flat=True)
    # The lit knuckle, in a fork.
    b.add(vm.moved(vm.cylinder(0.105, 0.105, 0.12, 12), tr(0, 0, 0.06) @ rot(-90, 0, 0)), "part:%s/1" % name, b.bone(name), at=name, local=tr(0.5, -0.2, 0), ao=False)
    fore = adder(b, "fore%d" % i)
    for s in (-1, 1):
        fore(beam([(s * 0.085, 0.05, 0.01), (s * 0.085, -0.10, 0.02), (s * 0.06, -0.22, 0.03)], [(0.045, 0.13), (0.045, 0.12), (0.045, 0.10)]), IRON, turn, flat=True)
    fore(beam([(0, -0.12, 0.02), (0, -0.28, 0.045), (0, -0.48, 0.07)], [(0.11, 0.12), (0.15, 0.16), (0.10, 0.10)]), worn(SAND if last or i % 2 else RUST, 0.6), turn, flat=True)
    fore(vm.moved(disc(0.07, 0.16, 9), turn), IRON, tr(0.07, -0.5, 0))
    # Pincer.
    for s in (-1, 1):
        m = tr(0.07, -0.5, 0)
        fore(beam([(0, 0.01, s * 0.02), (0, -0.08, s * 0.115), (0, -0.19, s * 0.115)], [(0.13, 0.08), (0.12, 0.085), (0.09, 0.07)]), STEEL, m @ turn, flat=True)
        fore(beam([(0, -0.17, s * 0.118), (0, -0.25, s * 0.09), (0, -0.33, s * 0.02)], [(0.09, 0.07), (0.07, 0.055), (0.02, 0.015)]), FANG, m @ turn, flat=True)


# ---------------------------------------------------------------- load

def scrap(b):
    """What it stripped on the way here, roped together."""
    place = adder(b, "cargo")

    def add(bm, color, local=None, **kw):
        place(bm, color, vm.scl(1.2, 1.05, 1.2) @ (local or tr()), **kw)
    add(k.block(0.44, 0.24, 0.34, 0.03, (0.8, 0.9)), worn(STEEL, 0.9), tr(0.05, -0.20, 0.02) @ rot(8, 24, -10), flat=True)
    add(vm.moved(k.gear(0.21, 0.08, 9, 0.07, 0.04), rot(78, 10, 0)), RUST, tr(-0.12, -0.36, 0.12), flat=True)
    for y in (-0.055, 0.055):   # a girder, end on
        add(k.block(0.80, 0.035, 0.13, 0.008), OCHRE, tr(0.0, -0.22, -0.13) @ rot(0, 32, 14) @ tr(0, y, 0), flat=True)
    add(k.block(0.80, 0.09, 0.035, 0.008), IRON, tr(0.0, -0.22, -0.13) @ rot(0, 32, 14), flat=True)
    add(vm.tube([(-0.34, -0.12, 0.20), (0.0, -0.17, 0.27), (0.33, -0.27, 0.20)], 0.055, 8), SAND)
    add(k.shard([(-0.16, 0, -0.10), (0.17, 0.02, -0.06), (0.10, 0.0, 0.16), (-0.12, -0.02, 0.12), (0, 0.07, 0.02)], 0), "5F7C86", tr(0.12, -0.39, -0.10) @ rot(170, 40, 12), flat=True)
    for a in (20, 110):   # two slings round it all
        pts = [(math.sin(t) * 0.36, -0.20 - math.cos(t) * 0.255, 0) for t in [math.radians(lerp(-150, 150, i / 9)) for i in range(10)]]
        add(vm.tube(pts, 0.028, 5), SOOT, rot(0, a, 0))


def strongbox(b):
    """The payout: a banded chest with a lit seam and a lock on the front."""
    add = adder(b, "cargo")
    m = tr(0, -0.28, 0)
    add(k.block(0.58, 0.24, 0.58, 0.025), GOLD, m @ tr(0, -0.12, 0), flat=True)
    add(k.block(0.60, 0.17, 0.60, 0.05, (0.86, 0.86)), GOLD, m @ tr(0, 0.12, 0), flat=True)
    add(k.block(0.56, 0.05, 0.56, 0.0), "FFFFFF", m @ tr(0, 0.018, 0), "part:0/9/0", ao=False)
    for s in (-1, 1):
        add(k.block(0.09, 0.45, 0.66, 0.015), IRON, m @ tr(s * 0.17, -0.01, 0), flat=True)
        add(beam([(s * 0.17, 0.24, 0.0), (s * 0.20, 0.36, 0.0)], [(0.07, 0.10), (0.07, 0.10)]), STEEL, m, flat=True)
        add(vm.cylinder(0.075, 0.075, 0.05, 8), SAND, m @ tr(0, -0.02, s * 0.29) @ rot(s * 90, 0, 0))


def beacon(b):
    add = adder(b, "Body")
    add(vm.lathe([(0.10, 0.80), (0.10, 0.84), (0.05, 0.86), (0.05, 0.90)], 10), IRON)
    core = b.bone("Core")
    b.add(vm.ellipsoid(0.125, 0.14, 0.125, 12, 8), "part:Core", core, at="Core", ao=False)
