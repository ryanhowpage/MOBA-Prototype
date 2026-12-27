"""Lane gate: two armored pylons that hold a beam of light between them.
Made by Opus 5.6 (Dec 2026).

Each pylon is a small tower: a stepped pad, a dark core in bolted slabs with
team light in the corners, a sprung brace on the outside and a flared head
with a lit collar. An armored beak reaches over the gap from each head, and
three claws grip each end of the beam; a broken ring floats round its middle.
Same pylons (0.7 m square, 1.4 m either side) and the gap stays open.

Nodes: model root (static), Bar (the beam; team light), EmitterL and EmitterR
(the claws at the beam's ends; spin round X), BarRing (the broken ring; spin
round X).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs import _station as st
from npcs._station import DARK, OCHRE

TEAM = "part:Bar"
LIE = rot(90, 0, 0)


def build(b):
    root = b.bone("")
    st.one_paint(b, root)
    for s in (-1, 1):
        # Built with +X away from the gap; the left one is turned half round.
        pylon(b, root, tr(s * 1.4, 0, 0) @ rot(0, 0 if s > 0 else 180, 0))
        emitter(b, "EmitterL" if s < 0 else "EmitterR")
    beam(b)


def pylon(b, root, m):
    b.add(vm.slab(k.chamfered(0.92, 0.92, 0.20), 0.14, 0.025, 1), "trim", root, local=m @ tr(0, 0.07, 0) @ LIE, flat=True)
    b.add(vm.slab(k.chamfered(0.84, 0.84, 0.18), 0.12, 0.025, 1), "paint", root, local=m @ tr(0, 0.18, 0) @ LIE, flat=True)
    b.add(vm.slab(k.chamfered(0.70, 0.70, 0.14), 0.12, 0.02, 1), "trim", root, local=m @ tr(0, 0.28, 0) @ LIE, flat=True)
    b.add(vm.loft([(0.30, 0.27, 0.27, 6.0), (2.40, 0.24, 0.24, 6.0)], 20, cap0=None, cap1=None), "trim", root, local=m)
    for i in range(4):
        f = m @ rot(0, 90 * i, 0)
        b.add(k.block(0.36, 0.05, 0.04, 0.01), TEAM, root, local=f @ tr(0, 0.075, 0.455), ao=False, flat=True)
        for s in (-1, 1):
            b.add(vm.cylinder(0.03, 0.03, 0.04, 6), "trim+metal", root, local=f @ tr(s * 0.20, 0.23, 0.375))
        # Two plates per face with a stepped joint.
        b.add(k.plate([(-0.25, 0.0), (0.25, 0.0), (0.24, 0.74), (0.15, 0.84), (-0.15, 0.84), (-0.24, 0.74)], 0.09, 0.02), "paint", root, local=f @ tr(0, 0.36, 0.31) @ rot(-1.5, 0, 0), flat=True)
        b.add(k.plate([(-0.14, 0.0), (0.14, 0.0), (0.23, 0.10), (0.23, 1.00), (-0.23, 1.00), (-0.23, 0.10)], 0.09, 0.02), "paint", root, local=f @ tr(0, 1.25, 0.295), flat=True)
        for x, y in ((0.19, 0.46), (0.18, 1.02), (0.175, 1.46), (0.175, 2.16)):
            for s in (-1, 1):
                st.bolt(b, root, f @ tr(s * x, y, 0.355 if y < 1.2 else 0.342), 0.024)
        c = m @ rot(0, 45 + 90 * i, 0)
        b.add(k.block(0.10, 1.84, 0.05, 0.012), TEAM, root, local=c @ tr(0, 1.32, 0.35), ao=False, flat=True)
        for y in (0.44, 1.02, 1.62, 2.20):
            b.add(k.block(0.17, 0.08, 0.09, 0.016), "trim", root, local=c @ tr(0, y, 0.36), flat=True)
    # Lit slits up and down the lane; warning stripes at the foot of the gap side.
    for a in (0, 180):
        st.slit(b, root, m @ rot(0, a, 0) @ tr(0, 1.80, 0.34), 0.72, TEAM)
        st.vent(b, root, m @ rot(0, a, 0) @ tr(0, 0.72, 0.355), 0.26, 0.26, 3)
    st.hazard(b, root, m @ rot(0, -90, 0) @ tr(0, 0.72, 0.362), 0.32, 0.20, 4)
    # The sprung brace on the outside.
    o = m @ rot(0, 90, 0)
    b.add(k.block(0.32, 0.16, 0.20, 0.03, (0.74, 0.7)), "trim", root, local=o @ tr(0, 0.30, 0.45), flat=True)
    b.add(st.beam([(0, 0.34, 0.47), (0, 0.80, 0.49), (0, 1.40, 0.45), (0, 2.00, 0.38), (0, 2.42, 0.36)], [(0.11, 0.07), (0.115, 0.075), (0.10, 0.065), (0.08, 0.05), (0.09, 0.05)]), "paint", root, local=o, flat=True)
    b.add(vm.cylinder(0.07, 0.07, 0.28, 10, 0.012), "trim+metal", root, local=o @ tr(0.14, 1.40, 0.45) @ rot(0, 0, 90))
    b.add(k.block(0.18, 0.06, 0.03, 0.008), "paint", root, local=o @ tr(0, 1.08, 0.545) @ rot(-4, 0, 0), color=OCHRE, flat=True)
    for s in (-1, 1):
        st.piston(b, root, o, (s * 0.145, 0.38, 0.44), (s * 0.12, 1.38, 0.43), 0.026)

    # Head: flared armor round a lit collar, and the beam's housing.
    b.add(vm.loft([(2.24, 0.29, 0.29, 6.0), (2.34, 0.37, 0.37, 6.0), (2.74, 0.39, 0.39, 6.0), (2.78, 0.37, 0.37, 6.0)], 28, cap0=0.0, cap1=0.0), "paint", root, local=m)
    b.add(vm.loft([(2.77, 0.31, 0.31, 6.0), (2.92, 0.31, 0.31, 6.0)], 28, cap0=None, cap1=None), "trim", root, local=m)
    b.add(vm.band(2.79, 2.89, 0.355, 0.355, 6.0, 0.04, 28), TEAM, root, local=m, ao=False)
    b.add(vm.loft([(2.90, 0.38, 0.38, 6.0), (2.95, 0.39, 0.39, 6.0), (3.02, 0.31, 0.31, 5.0)], 28, cap0=0.0, cap1=0.0), "paint", root, local=m)
    for i in range(8):
        b.add(k.block(0.075, 0.17, 0.07, 0.014), "trim", root, local=m @ rot(0, 45 * i, 0) @ tr(0, 2.84, 0.355 if i % 2 == 0 else 0.45), flat=True)
    for a in (0, 180):
        b.add(k.block(0.34, 0.24, 0.04, 0.012), "trim", root, local=m @ rot(0, a, 0) @ tr(0, 2.54, 0.385), color=DARK, flat=True)
        b.add(k.block(0.22, 0.05, 0.03, 0.008), TEAM, root, local=m @ rot(0, a, 0) @ tr(0, 2.54, 0.405), ao=False, flat=True)
    h = m @ tr(-0.34, 2.60, 0) @ rot(0, 0, 90)  # +Y now points into the gap
    b.add(vm.lathe([(0.25, 0.0), (0.25, 0.04), (0.20, 0.08), (0.12, 0.09)], 20, True, True), "trim+metal", root, local=h)

    # An armored beak that reaches over the gap, with a spine and lit cheeks.
    r = m @ rot(0, -90, 0)
    b.add(k.block(0.50, 0.09, 0.50, 0.02), "trim", root, local=m @ tr(0, 3.03, 0), flat=True)
    b.add(st.beam([(0, 3.13, -0.36), (0, 3.15, -0.10), (0, 3.16, 0.30), (0, 3.11, 0.56), (0, 2.99, 0.84)],
                  [(0.20, 0.06), (0.27, 0.09), (0.25, 0.085), (0.17, 0.065), (0.04, 0.02)]), "paint", root, local=r, flat=True)
    b.add(k.plate([(-0.34, 0.0), (0.42, 0.0), (0.26, 0.10), (-0.24, 0.13), (-0.40, 0.06)], 0.085, 0.015), "trim", root, local=m @ rot(0, 180, 0) @ tr(0, 3.21, 0), flat=True)
    for s in (-1, 1):
        b.add(k.block(0.045, 0.045, 0.34, 0.01), TEAM, root, local=r @ tr(s * 0.262, 3.115, 0.08), ao=False, flat=True)
        b.add(k.block(0.055, 0.16, 0.07, 0.012), "trim", root, local=r @ tr(s * 0.255, 3.12, -0.12), flat=True)
        b.add(k.block(0.055, 0.16, 0.07, 0.012), "trim", root, local=r @ tr(s * 0.245, 3.12, 0.28), flat=True)
    b.add(k.block(0.16, 0.02, 0.05, 0.005), "paint", root, local=r @ tr(0, 3.19, 0.50) @ rot(14, 0, 0), color=OCHRE, flat=True)


def emitter(b, n):
    """Three small claws and a lens on a turntable; -X points into the gap."""
    e = b.bone(n)
    turn = rot(0, 0, 90)  # +Y becomes -X
    b.add(vm.lathe([(0.17, -0.02), (0.19, 0.01), (0.19, 0.05), (0.11, 0.08)], 18, True, True), "trim+metal", e, at=n, local=turn)
    b.add(vm.ellipsoid(0.095, 0.06, 0.095, 14, 8), TEAM, e, at=n, local=turn @ tr(0, 0.085, 0), ao=False)
    for i in range(3):
        m = turn @ rot(0, 60 + 120 * i, 0)
        st.claw(b, e, n, m, [(0, 0.0, 0.155), (0, 0.06, 0.215), (0, 0.13, 0.235)], [(0, 0.11, 0.235), (0, 0.22, 0.235), (0, 0.32, 0.19), (0, 0.40, 0.10)], 0.42, TEAM)


def beam(b):
    bar = b.bone("Bar")
    turn = rot(0, 0, 90)
    b.add(vm.loft([(-0.90, 0.06, 0.06, 2.0), (-0.60, 0.105, 0.105, 2.0), (0.0, 0.085, 0.085, 2.0), (0.60, 0.105, 0.105, 2.0), (0.90, 0.06, 0.06, 2.0)], 12, cap0=0.4, cap1=0.4), TEAM, bar, at="Bar", local=turn, ao=False)
    # Two strands wound round it, so its turning shows.
    for a in (0.0, math.pi):
        pts = []
        for j in range(37):
            t = j / 36.0
            r = 0.115 * math.sin(math.pi * t) ** 0.4 + 0.03
            pts.append((r * math.cos(a + t * 4 * math.pi), -0.72 + 1.44 * t, r * math.sin(a + t * 4 * math.pi)))
        b.add(vm.tube(pts, 0.024, 5), TEAM, bar, at="Bar", local=turn, ao=False)
    st.broken_ring(b, b.bone("BarRing"), "BarRing", 0.29, 0.75, TEAM, turn)
