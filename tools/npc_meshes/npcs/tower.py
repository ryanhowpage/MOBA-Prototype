"""Tower: a station-ceramic keep braced on four legs, with a floating crown.
Made by Opus 5.6 (Dec 2026).

A stepped hex pad carries four sprung buttresses. The shaft is a dark core in
four tall armor slabs; team light shows in the slots between them, in the
collar and round the pad, so the side reads from every direction. A door with
a lamp faces the lane, a ladder climbs the back. Above, four claws hold the
orb its shots leave from, inside a broken ring. Same footprint and orb height
as before (1.6 m column, 1.5 m pad, orb at 4.7 m).

Nodes: model root (static), Orb (the shot orb; glow), TeamBand (team light),
Crown (the claws and their turntable; turn or tilt it), Crown/CrownRing (the
broken ring, centered on the orb; spin it).
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import STRUCTURE, dark_trim, flat_tone, stripes

TEAM = "part:TeamBand"
STEEL = flat_tone("8B93A2", STRUCTURE)
OCHRE = flat_tone("B08C4E", STRUCTURE)
DARK = flat_tone("2A2E38", "9BA2AF")


def hexagon(r):
    return [(r * math.cos(math.radians(60 * i)), r * math.sin(math.radians(60 * i))) for i in range(6)]


def build(b):
    root, orb, ring = b.bone(""), b.bone("Orb"), b.bone("TeamBand")
    crown, halo = b.bone("Crown"), b.bone("CrownRing")

    dark_trim(b, "5C6372", "9BA2AF")
    # Stepped hex pad: a dark skirt, a pale deck, a light and a bolt per side.
    lie = rot(90, 0, 0)
    b.add(vm.slab(hexagon(1.50), 0.16, 0.035, 1), "trim", root, local=tr(0, 0.10, 0) @ lie, flat=True)
    b.add(vm.slab(hexagon(1.36), 0.14, 0.035, 1), "paint", root, local=tr(0, 0.24, 0) @ lie, flat=True)
    b.add(vm.slab(hexagon(1.06), 0.12, 0.03, 1), "trim", root, local=tr(0, 0.35, 0) @ lie, flat=True)
    for i in range(6):
        m = rot(0, 60 * i, 0)
        b.add(k.block(0.62, 0.055, 0.05, 0.012), TEAM, root, local=m @ tr(0, 0.115, 1.295), ao=False, flat=True)
        for s in (-1, 1):
            b.add(vm.cylinder(0.05, 0.05, 0.05, 6), "trim+metal", root, local=m @ tr(s * 0.50, 0.30, 1.07))
    # Warning stripes on the deck's front step.
    b.add(k.block(0.96, 0.13, 0.05, 0.01), "paint", root, local=tr(0, 0.24, 1.17), color=stripes("B08C4E", "3A3E48", STRUCTURE, 1.0, 0.16), flat=True)

    # The core, and the plinth it stands on.
    b.add(vm.loft([(0.36, 0.86, 0.86, 6.0), (0.60, 0.86, 0.86, 6.0), (0.90, 0.74, 0.74, 6.0), (1.02, 0.66, 0.66, 6.0)], 32, cap0=0.0, cap1=0.0), "paint", root, color=k.paint(lambda p: k.mix(
        k.srgb("B9BDC6")[None].repeat(len(p), 0), k.srgb("FFFFFF")[None], k.step(0.36, 0.75, p[:, 1]))))
    b.add(vm.loft([(0.95, 0.60, 0.60, 5.0), (2.2, 0.55, 0.55, 5.0), (3.40, 0.57, 0.57, 5.0)], 24, cap0=0.0, cap1=0.0), "trim", root)
    b.add(vm.band(0.98, 1.10, 0.70, 0.70, 6.0, 0.10, 32), "trim+metal", root)
    # Four armor slabs, each in two plates with a stepped joint.
    for i in range(4):
        face = rot(0, 90 * i, 0)
        for o, y, d in (([(-0.50, 0.0), (0.50, 0.0), (0.47, 0.92), (0.30, 1.04), (-0.30, 1.04), (-0.47, 0.92)], 1.14, 0.655),
                        ([(-0.28, 0.0), (0.28, 0.0), (0.46, 0.13), (0.50, 1.12), (-0.50, 1.12), (-0.46, 0.13)], 2.25, 0.640)):
            b.add(vm.slab(o, 0.15, 0.03, 1), "paint", root, local=face @ tr(0, y, d), flat=True)
        for x, y in ((0.40, 1.26), (0.38, 1.98), (0.40, 2.52), (0.42, 3.24)):
            for s in (-1, 1):
                b.add(vm.ellipsoid(0.036, 0.036, 0.024, 6, 4), "trim+metal", root, local=face @ tr(s * x, y, 0.735 if y < 2.2 else 0.72))
        # The lit slot at the corner between two slabs.
        c = rot(0, 45 + 90 * i, 0)
        b.add(k.block(0.13, 1.95, 0.06, 0.015), TEAM, root, local=c @ tr(0, 2.22, 0.735), ao=False, flat=True)
        for y in (1.32, 1.92, 2.52, 3.12):
            b.add(k.block(0.24, 0.10, 0.12, 0.02), "trim", root, local=c @ tr(0, y, 0.755), flat=True)
        # A lit arrow slit in each upper slab.
        b.add(k.block(0.30, 0.56, 0.05, 0.02), "trim", root, local=face @ tr(0, 2.86, 0.715), color=DARK, flat=True)
        b.add(k.plate([(-0.06, -0.18), (0.06, -0.18), (0.06, 0.12), (0.0, 0.20), (-0.06, 0.12)], 0.03, 0.006), TEAM, root, local=face @ tr(0, 2.86, 0.745), ao=False, flat=True)

    # Sprung buttresses on the diagonals.
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        b.add(k.sweep([(0, 0.44, 1.14), (0, 0.86, 1.10), (0, 1.34, 0.96), (0, 1.74, 0.82)], (1, 0, 0),
                      [[(-w, -d), (w, -d), (w * 0.7, d), (-w * 0.7, d)] for w, d in ((0.17, 0.12), (0.16, 0.12), (0.13, 0.10), (0.09, 0.07))]), "paint", root, local=m, flat=True)
        b.add(k.block(0.46, 0.18, 0.42, 0.04, (0.72, 0.72)), "trim", root, local=m @ tr(0, 0.38, 1.15), flat=True)
        b.add(vm.tube([(0, 0.52, 0.92), (0, 1.22, 0.80)], 0.055, 8), "trim+metal", root, local=m)
        b.add(vm.tube([(0, 0.62, 0.905), (0, 0.98, 0.845)], 0.085, 8), "paint", root, local=m, color=OCHRE)
        b.add(k.block(0.10, 0.30, 0.03, 0.01), "trim", root, local=m @ tr(0, 1.02, 1.165) @ rot(-13, 0, 0), flat=True)

    # Door on the front: frame, leaf with cross braces, lamp and two steps.
    b.add(k.plate(k.chamfered(0.62, 0.86, 0.12), 0.16, 0.025), "trim", root, local=tr(0, 0.82, 0.80), flat=True)
    b.add(k.plate(k.chamfered(0.44, 0.70, 0.08), 0.05, 0.015), "paint", root, local=tr(0, 0.79, 0.885), color=STEEL, flat=True)
    for a in (-1, 1):
        b.add(k.bar(0.045, 0.56, 0.03), "trim+metal", root, local=tr(0, 0.79, 0.915) @ rot(0, 0, 28 * a))
    b.add(vm.cylinder(0.055, 0.055, 0.03, 10), "trim+metal", root, local=tr(0, 0.79, 0.915) @ rot(90, 0, 0))
    b.add(k.block(0.24, 0.06, 0.09, 0.015), TEAM, root, local=tr(0, 1.30, 0.80), ao=False, flat=True)
    b.add(k.block(0.40, 0.045, 0.20, 0.012), "trim", root, local=tr(0, 1.36, 0.80), flat=True)
    b.add(k.block(0.60, 0.10, 0.24, 0.02), "paint", root, local=tr(0, 0.43, 0.98), flat=True)
    # Ladder up the back; vents and a riser pipe on the sides.
    for s in (-1, 1):
        b.add(vm.tube([(s * 0.15, 0.50, -0.93), (s * 0.15, 1.10, -0.82), (s * 0.15, 2.55, -0.80)], 0.022, 6), "trim+metal", root)
        b.add(k.block(0.05, 0.34, 0.42, 0.015), "trim", root, local=tr(s * 0.735, 1.62, 0), flat=True)
        for j in range(4):
            b.add(k.bar(0.05, 0.035, 0.36), "paint", root, local=tr(s * 0.765, 1.50 + 0.08 * j, 0) @ rot(0, 0, s * 25), color=STEEL)
    for j in range(9):
        y = 0.62 + j * 0.23
        b.add(k.bar(0.30, 0.03, 0.03), "trim+metal", root, local=tr(0, y, lerp(-0.905, -0.80, min(1.0, j / 2.2))))
    b.add(vm.tube([(0.79, 0.42, -0.32), (0.80, 0.95, -0.32), (0.765, 1.15, -0.32), (0.765, 3.30, -0.32), (0.80, 3.48, -0.32)], 0.045, 8), "paint", root, color=OCHRE)
    for y in (1.28, 2.10, 3.10):
        b.add(k.block(0.07, 0.07, 0.15, 0.012), "trim+metal", root, local=tr(0.765, y, -0.32), flat=True)

    # Head: flared armor under and over the lit collar, brackets across it.
    b.add(vm.loft([(3.32, 0.60, 0.60, 6.0), (3.44, 0.76, 0.76, 6.0), (3.62, 0.82, 0.82, 6.0), (3.66, 0.80, 0.80, 6.0)], 32, cap0=0.0, cap1=0.0), "paint", root)
    b.add(vm.loft([(3.66, 0.70, 0.70, 6.0), (3.84, 0.70, 0.70, 6.0)], 32, cap0=0.0, cap1=0.0), "trim", root)
    b.add(vm.loft([(3.83, 0.82, 0.82, 6.0), (3.89, 0.84, 0.84, 6.0), (3.98, 0.72, 0.72, 5.0), (4.0, 0.66, 0.66, 4.0)], 32, cap0=0.0, cap1=0.0), "paint", root)
    b.add(vm.band(-0.075, 0.075, 0.79, 0.79, 6.0, 0.08, 32), TEAM, ring, at="TeamBand", local=rot(0, -45, 0), ao=False)
    for i in range(8):
        b.add(k.block(0.13, 0.30, 0.12, 0.022), "trim", root, local=rot(0, 45 * i, 0) @ tr(0, 3.745, 0.80 if i % 2 == 0 else 1.03), flat=True)

    # Crown: a toothed turntable, four jointed claws, small fins between them.
    b.add(vm.lathe([(0.60, 0.0), (0.64, 0.03), (0.64, 0.10), (0.52, 0.16), (0.30, 0.20)], 28, True, True), "trim+metal", crown, at="Crown")
    for i in range(16):
        b.add(k.bar(0.08, 0.07, 0.07), "trim+metal", crown, at="Crown", local=rot(0, 22.5 * i, 0) @ tr(0, 0.065, 0.655))
    b.add(vm.cylinder(0.24, 0.16, 0.08, 16, 0.01), "part:Orb", crown, at="Crown", local=tr(0, 0.18, 0), ao=False)
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        lower = [(0, 0.06, 0.60), (0, 0.24, 0.84), (0, 0.52, 0.95)]
        upper = [(0, 0.46, 0.95), (0, 0.80, 0.95), (0, 1.12, 0.78), (0, 1.40, 0.44)]
        b.add(k.sweep(lower, (1, 0, 0), [[(-w, -d), (w, -d), (w, d), (-w, d)] for w, d in ((0.13, 0.09), (0.12, 0.08), (0.10, 0.07))]), "trim", crown, at="Crown", local=m, flat=True)
        b.add(k.sweep(upper, (1, 0, 0), [[(-w, -d), (w, -d), (w * 0.45, d), (-w * 0.45, d)] for w, d in ((0.13, 0.08), (0.15, 0.10), (0.11, 0.08), (0.015, 0.012))]), "paint", crown, at="Crown", local=m, flat=True)
        b.add(vm.cylinder(0.085, 0.085, 0.30, 12, 0.015), "trim+metal", crown, at="Crown", local=m @ tr(0.15, 0.49, 0.95) @ rot(0, 0, 90))
        b.add(vm.tube([(0, 0.56, 0.855), (0, 0.80, 0.845), (0, 1.08, 0.70)], 0.026, 5, [0.012, 0.026, 0.010]), "part:Orb", crown, at="Crown", local=m, ao=False)
        f = rot(0, 90 * i, 0)
        b.add(k.plate([(-0.17, 0.0), (0.17, 0.0), (0.11, 0.24), (0.0, 0.34), (-0.11, 0.24)], 0.06, 0.015), "paint", crown, at="Crown", local=f @ tr(0, 0.06, 0.66) @ rot(24, 0, 0), flat=True)
    # The broken ring: three armored arcs with lit seams.
    for i in range(3):
        pts = [(0.70 * math.sin(a), 0.0, 0.70 * math.cos(a)) for a in [math.radians(120 * i + lerp(-46, 46, j / 9)) for j in range(10)]]
        b.add(k.sweep(pts, (0, 1, 0), [[(-w, -0.028), (w, -0.028), (w, 0.028), (-w, 0.028)] for w in [0.03 + 0.05 * math.sin(math.pi * j / 9) for j in range(10)]]), "trim+metal", halo, at="CrownRing", flat=True)
        b.add(k.block(0.17, 0.19, 0.09, 0.02), "paint", halo, at="CrownRing", local=rot(0, 120 * i, 0) @ tr(0, 0, 0.715), flat=True)
        b.add(k.block(0.05, 0.12, 0.10, 0.01), "part:Orb", halo, at="CrownRing", local=rot(0, 120 * i, 0) @ tr(0, 0, 0.72), ao=False, flat=True)
    # The orb, with two thin dark meridians so its turning shows.
    b.add(vm.ellipsoid(0.46, 0.46, 0.46, 28, 16), "part:Orb", orb, at="Orb", ao=False)
    for a in (0, 90):
        b.add(vm.torus(0.462, 0.014, 32, 4), "trim", orb, at="Orb", local=rot(0, a, 0) @ rot(0, 0, 72), ao=False)
