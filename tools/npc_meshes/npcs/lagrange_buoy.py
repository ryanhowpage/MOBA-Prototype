"""Lagrange's mooring buoy where her line stops. Made by Opus 5.6 (Dec 2026).

The marker buoy from her shoulder dock grown to its working size: an amber
float with a cream band, a caged lamp and a topmark, on a short mast. The foot
is a weighted drum with three folding flukes dug into the deck, a turn of
mooring rope round it and the team's light in a band. A steel balance ring with
two lit pips swings round the float, like the gyroscope at her waist.

Nodes: Foot (still), Orb (the float), Spin > Tilt (the ring).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, bent, coil, spin, twist

OLIVE, STEEL, IRON, BRASS, AMBER, CREAM = "6B7759", "C3C8C4", "50554F", "B8893F", "E39A2C", "E9DFC2"


def build(b):
    f = Kit(b, "Foot")
    for m in spin(3):
        f.metal(k.sweep([(0, .118, .100), (0, .104, .180), (0, .050, .248), (0, .006, .300)], (1, 0, 0), k.chamfered(.052, .034, .009)), IRON, m, flat=True)
        f.metal(vm.slab([(-.060, .0), (.060, .0), (.034, .070), (0, .100), (-.034, .070)], .018, .004, 1), STEEL, m @ tr(0, .010, .218) @ rot(x=78), flat=True)
        f.metal(vm.cylinder(.020, .020, .064, 8), BRASS, m @ tr(.032, .112, .118) @ rot(z=90))
    f(vm.lathe([(.120, .014), (.186, .022), (.196, .050), (.196, .098), (.176, .124), (.120, .140), (.080, .150)], 16), OLIVE)
    f.lit(vm.band(.052, .094, .212, .212, 2, .022, 16), "Team")
    # Rope laid round the mast, its end shackled to the drum.
    f(coil(.112, .098, lambda u: .162 + .070 * u, 3, .020, per=11, segs=4), twist("E8AE62", "B06A22"))
    f(bent([(.112, .164, .0), (.150, .158, .050), (.166, .140, .100), (.150, .128, .140)], .019, 5, steps=2), "D98A34")
    f.metal(vm.moved(vm.torus(.030, .009, 8, 4), rot(x=90)), STEEL, tr(.146, .136, .146) @ rot(y=-45))
    # The mast: two sleeves and a clamp.
    f.metal(vm.lathe([(.074, .148), (.074, .300), (.060, .312), (.046, .318), (.046, .640), (.040, .660)], 12), STEEL)
    f.metal(vm.band(.290, .322, .080, .080, 2, .024, 12), IRON)
    f.metal(k.block(.050, .040, .040, .006), BRASS, tr(0, .306, .086), flat=True)
    for i in range(3):
        f(vm.band(.400 + .072 * i, .428 + .072 * i, .051, .051, 2, .012, 10), AMBER)
    f.metal(vm.lathe([(.046, .640), (.092, .672), (.100, .694), (.076, .704)], 14), IRON)

    o = Kit(b, "Orb")
    o(vm.lathe([(.060, -.236), (.150, -.206), (.196, -.140), (.206, -.050), (.196, .020), (.160, .066), (.098, .088)], 16), AMBER)
    o(vm.band(-.150, -.090, .209, .211, 2, .018, 16), CREAM)
    o.lit(vm.band(-.040, .018, .213, .213, 2, .018, 16), "Lamp")
    for m in spin(4):  # lifting lugs over the band
        o.metal(k.block(.030, .100, .022, .005), IRON, m @ tr(0, -.012, .214), flat=True)
    o.metal(vm.cylinder(.096, .088, .034, 16), IRON, tr(0, .080, 0))
    o.lit(vm.cylinder(.066, .060, .112, 12), "Lamp", tr(0, .112, 0))
    for m in spin(4, 45):
        o.metal(vm.tube([(0, .108, .082), (0, .168, .090), (0, .234, .074)], .008, 4), IRON, m)
    o(vm.lathe([(.090, .224), (.094, .242), (.050, .276), (.022, .288)], 16), AMBER)
    o.metal(vm.cylinder(.010, .010, .060, 6), STEEL, tr(0, .284, 0))
    o.lit(vm.ellipsoid(.028, .028, .028, 8, 6), "Lamp", tr(0, .352, 0))

    t = Kit(b, "Tilt")
    n = 24
    hoop = [(.362 * math.cos(2 * math.pi * i / n), 0, .362 * math.sin(2 * math.pi * i / n)) for i in range(n)]
    t.metal(k.sweep(hoop, (0, 1, 0), k.chamfered(.052, .024, .007), close=True), STEEL, flat=True)
    for i, m in enumerate(spin(4)):
        if i % 2:
            t.metal(k.block(.060, .068, .042, .008), BRASS, m @ tr(0, 0, .362), flat=True)
        else:
            t.metal(k.block(.050, .074, .034, .008), IRON, m @ tr(0, 0, .362), flat=True)
    for q in (-1, 1):
        t.lit(vm.ellipsoid(.042, .042, .042, 10, 7), "Pip", tr(.384 * q, 0, 0))
