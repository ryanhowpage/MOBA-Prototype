"""Fountain turret: a slim guard post with claws round its orb.
Made by Opus 5.6 (Dec 2026).

A hex pad and three sprung legs hold a dark shaft in three long armor slabs,
with team light in the slots between them. Over a flared collar three claws
cradle the orb its shots leave from, and a bright broken ring floats round the
neck. Same height and footprint as before (0.62 m foot, orb at 3.6 m).

Nodes: model root (static), Ring (floats at 3.0 m; glow; spin it), Orb (bobs;
glow), Crown (the claws and their turntable; turn or tilt it).
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs import _station as st
from npcs._station import OCHRE, SEAM

TEAM = "part:Ring"


def build(b):
    root, ring, orb, crown = b.bone(""), b.bone("Ring"), b.bone("Orb"), b.bone("Crown")
    st.one_paint(b, root)

    # Hex pad with a light on every side.
    b.add(st.prism([(0.0, 0.555), (0.11, 0.555)], 6, 0.02), "trim", root, flat=True)
    b.add(st.prism([(0.10, 0.50), (0.20, 0.50)], 6, 0.02), "paint", root, flat=True)
    b.add(st.prism([(0.19, 0.38), (0.30, 0.34)], 6, 0.02), "trim", root, flat=True)
    for i in range(6):
        m = rot(0, 60 * i, 0)
        b.add(k.block(0.30, 0.042, 0.035, 0.008), TEAM, root, local=m @ tr(0, 0.055, 0.55), ao=False, flat=True)
        for s in (-1, 1):
            b.add(vm.cylinder(0.024, 0.024, 0.035, 6), "trim+metal", root, local=m @ tr(s * 0.19, 0.19, 0.45))

    # Shaft: a dark core, three slabs in two plates, three lit slots.
    b.add(vm.loft([(0.28, 0.25, 0.25, 2.0), (1.2, 0.17, 0.17, 2.0), (2.62, 0.14, 0.14, 2.0)], 16, cap0=None, cap1=None), "trim", root)
    for i in range(3):
        f = rot(0, 120 * i, 0) @ tr(0, 0.32, 0.265) @ rot(-2.6, 0, 0)
        b.add(k.plate([(-0.17, 0.0), (0.17, 0.0), (0.145, 0.84), (0.09, 0.92), (-0.09, 0.92), (-0.145, 0.84)], 0.08, 0.018), "paint", root, local=f, flat=True)
        b.add(k.plate([(-0.085, 0.96), (0.085, 0.96), (0.14, 0.89), (0.115, 2.24), (-0.115, 2.24), (-0.14, 0.89)], 0.08, 0.018), "paint", root, local=f, flat=True)
        for x, y in ((0.125, 0.10), (0.105, 0.76), (0.10, 1.06), (0.08, 2.14)):
            for s in (-1, 1):
                st.bolt(b, root, f @ tr(s * x, y, 0.042), 0.018)
        st.slit(b, root, f @ tr(0, 1.60, 0.04), 0.60, TEAM)
        st.vent(b, root, f @ tr(0, 0.42, 0.036), 0.18, 0.24, 3)
        b.add(k.block(0.17, 0.05, 0.03, 0.008), "paint", root, local=f @ tr(0, 1.20, 0.04), color=OCHRE, flat=True)

        c = rot(0, 60 + 120 * i, 0)
        b.add(vm.tube([(0, 0.40, 0.235), (0, 1.2, 0.185), (0, 2.52, 0.145)], 0.035, 6), TEAM, root, local=c, ao=False)
        for y, z in ((1.42, 0.185), (1.84, 0.172), (2.26, 0.160)):
            b.add(k.block(0.13, 0.06, 0.07, 0.012), "trim", root, local=c @ tr(0, y, z), flat=True)
        # Sprung leg.
        b.add(k.block(0.20, 0.13, 0.18, 0.022, (0.74, 0.7)), "trim", root, local=c @ tr(0, 0.25, 0.46), flat=True)
        b.add(st.beam([(0, 0.27, 0.47), (0, 0.58, 0.46), (0, 0.98, 0.36), (0, 1.26, 0.23)], [(0.075, 0.05), (0.075, 0.055), (0.06, 0.045), (0.04, 0.03)]), "paint", root, local=c, flat=True)
        for s in (-1, 1):
            st.piston(b, root, c, (s * 0.095, 0.30, 0.42), (s * 0.06, 1.06, 0.25), 0.018)
        b.add(vm.cylinder(0.04, 0.04, 0.17, 8, 0.008), "trim+metal", root, local=c @ tr(0.085, 1.02, 0.31) @ rot(0, 0, 90))

    # Collar: flared armor with a lit band and a bracket on every corner.
    b.add(st.prism([(2.48, 0.17), (2.60, 0.27), (2.67, 0.29)], 6, 0.012), "paint", root, flat=True)
    b.add(st.prism([(2.66, 0.23), (2.79, 0.23)], 6, 0.0), "trim", root, flat=True)
    b.add(st.hoop(2.68, 2.77, 0.265, 6, 0.03), TEAM, root, ao=False, flat=True)
    b.add(st.prism([(2.78, 0.29), (2.82, 0.29), (2.88, 0.20)], 6, 0.012), "paint", root, flat=True)
    for i in range(6):
        b.add(k.block(0.06, 0.16, 0.06, 0.012), "trim", root, local=rot(0, 30 + 60 * i, 0) @ tr(0, 2.725, 0.305), flat=True)

    # Crown: turntable, socket and three claws.
    b.add(vm.lathe([(0.24, -0.08), (0.26, -0.05), (0.26, 0.02), (0.18, 0.07), (0.10, 0.10)], 20, True, True), "trim+metal", crown, at="Crown")
    for i in range(12):
        b.add(k.bar(0.045, 0.045, 0.04), "trim+metal", crown, at="Crown", local=rot(0, 30 * i, 0) @ tr(0, -0.015, 0.265))
    b.add(vm.cylinder(0.12, 0.08, 0.09, 14, 0.01), "part:Orb", crown, at="Crown", local=tr(0, 0.08, 0), ao=False)
    for i in range(3):
        m = rot(0, 120 * i, 0)
        st.claw(b, crown, "Crown", m, [(0, 0.02, 0.22), (0, 0.16, 0.39), (0, 0.36, 0.475)], [(0, 0.32, 0.475), (0, 0.58, 0.49), (0, 0.84, 0.41), (0, 1.07, 0.20)], 0.72, "part:Orb")
        b.add(k.plate([(-0.09, 0.0), (0.09, 0.0), (0.06, 0.15), (0.0, 0.22), (-0.06, 0.15)], 0.04, 0.01), "paint", crown, at="Crown", local=rot(0, 60 + 120 * i, 0) @ tr(0, 0.0, 0.25) @ rot(28, 0, 0), flat=True)

    # The ring: a bright hoop in three armored arcs.
    b.add(vm.torus(0.615, 0.042, 36, 6), TEAM, ring, at="Ring", ao=False)
    for i in range(3):
        a = [math.radians(120 * i + 60 + lerp(-34, 34, j / 7)) for j in range(8)]
        b.add(k.sweep([(0.64 * math.sin(t), 0.0, 0.64 * math.cos(t)) for t in a], (0, 1, 0),
                      [[(-w, -0.022), (w, -0.022), (w, 0.022), (-w, 0.022)] for w in [0.030 + 0.045 * math.sin(math.pi * j / 7) for j in range(8)]]), "trim+metal", ring, at="Ring", flat=True)
        b.add(k.block(0.13, 0.15, 0.07, 0.015), "paint", ring, at="Ring", local=rot(0, 60 + 120 * i, 0) @ tr(0, 0, 0.645), flat=True)
        b.add(k.block(0.04, 0.09, 0.08, 0.008), TEAM, ring, at="Ring", local=rot(0, 60 + 120 * i, 0) @ tr(0, 0, 0.648), ao=False, flat=True)

    # The orb, with two thin dark meridians so its turning shows.
    b.add(vm.ellipsoid(0.29, 0.29, 0.29, 24, 14), "part:Orb", orb, at="Orb", ao=False)
    for a in (0, 90):
        b.add(vm.torus(0.291, 0.005, 28, 4), "paint", orb, at="Orb", local=rot(0, a, 0) @ rot(0, 0, 72), ao=False, color=SEAM)
