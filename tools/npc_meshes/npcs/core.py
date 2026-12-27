"""Core: the base's reactor, the tower's big brother. Made by Opus 5.6 (Dec 2026).

An eight-sided pad carries four armor petals and four sprung legs. The legs
rise past the petals and hold up the crown deck, so the light column stands in
the open between them, inside a turning ring. On top, four claws guard the
crystal. Team light shows behind every leg, in the collar at the foot, in the
petals and under the crown. A service hatch faces the lane.
Same footprint as before (2 m foot, 1.3 m crown, crystal at 3.8 m).

Nodes: model root (static), Column (glow), Crystal (pulses as the core is
damaged), TeamBand (team light), Petal0..3 (front, right, back, left; hinged
at the foot, turn round X to open), Gyro (the ring round the
column; spin round Y), Crown (claws and turntable), Crown/CrownRing (the
broken ring, centered on the crystal).
"""

import math

import bmesh
import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs import _station as st
from npcs._station import DARK, OCHRE, SEAM, STEEL

TEAM = "part:TeamBand"
LEAN = 17.0


def build(b):
    root = b.bone("")
    st.one_paint(b, root)
    pad(b, root)
    drum(b, root)
    for i in range(4):
        petal(b, i)
        leg(b, root, rot(0, 45 + 90 * i, 0))
    chamber(b, root)
    deck(b, root)
    crown(b)


def pad(b, root):
    b.add(st.prism([(0.0, 1.93), (0.17, 1.93)], 8, 0.035), "trim", root, flat=True)
    b.add(st.prism([(0.16, 1.80), (0.31, 1.80)], 8, 0.035), "paint", root, flat=True)
    b.add(st.prism([(0.30, 1.68), (0.46, 1.60)], 8, 0.03), "trim", root, flat=True)
    # The team collar in the step above the deck.
    b.add(st.hoop(0.32, 0.42, 1.705, 8, 0.05), TEAM, root, ao=False, flat=True)
    for i in range(8):
        m = rot(0, 45 * i, 0)
        b.add(k.block(0.80, 0.06, 0.05, 0.012), TEAM, root, local=m @ tr(0, 0.09, 1.925), ao=False, flat=True)
        for s in (-1, 1):
            b.add(vm.cylinder(0.05, 0.05, 0.05, 6), "trim+metal", root, local=m @ tr(s * 0.62, 0.30, 1.745))
    # Warning stripes and a step in front of the hatch.
    st.hazard(b, root, tr(0, 0.235, 1.80), 1.10, 0.12, 8)


def drum(b, root):
    """The dark machine behind the armor, with a lit slot behind each leg."""
    b.add(vm.loft([(0.44, 1.46, 1.46, 2.0), (1.10, 1.26, 1.26, 2.0), (1.80, 1.02, 1.02, 2.0), (1.90, 0.94, 0.94, 2.0)], 24, cap0=None, cap1=0.0), "trim", root)
    for y, r in ((0.62, 1.46), (1.86, 1.03)):
        b.add(vm.torus(r, 0.055, 32, 6), "trim+metal", root, local=tr(0, y, 0))
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        lit = m @ tr(0, 1.16, 1.32) @ rot(-LEAN, 0, 0)
        b.add(k.block(0.50, 1.22, 0.06, 0.015), TEAM, root, local=lit, ao=False, flat=True)
        for y in (-0.44, -0.15, 0.15, 0.44):
            b.add(k.block(0.62, 0.085, 0.14, 0.02), "trim", root, local=lit @ tr(0, y, 0.01), flat=True)
        for s in (-1, 1):
            b.add(k.block(0.07, 1.34, 0.12, 0.02), "trim", root, local=lit @ tr(s * 0.285, 0, 0), flat=True)


def petal(b, i):
    """One armor petal: a dark back plate, two pale plates with a stepped
    joint, a lit slit and what the crew needs on that side."""
    n = "Petal%d" % i
    p = b.bone(n)
    lean = rot(-LEAN, 0, 0)
    b.add(k.plate([(-0.60, 0.04), (0.60, 0.04), (0.43, 1.42), (-0.43, 1.42)], 0.08, 0.02), "trim", p, at=n, local=lean @ tr(0, 0, -0.10), flat=True)
    b.add(k.plate([(-0.66, 0.0), (0.66, 0.0), (0.60, 0.52), (0.40, 0.66), (-0.40, 0.66), (-0.60, 0.52)], 0.15, 0.032), "paint", p, at=n, local=lean, flat=True)
    b.add(k.plate([(-0.37, 0.72), (0.37, 0.72), (0.58, 0.575), (0.50, 1.36), (0.40, 1.48), (-0.40, 1.48), (-0.50, 1.36), (-0.58, 0.575)], 0.16, 0.032), "paint", p, at=n,
          local=lean @ tr(0, 0, 0.02), flat=True)
    # Capping lip and hinge barrels.
    b.add(k.block(0.62, 0.09, 0.20, 0.02), "trim", p, at=n, local=lean @ tr(0, 1.46, 0.0), flat=True)
    for s in (-1, 1):
        b.add(vm.cylinder(0.075, 0.075, 0.26, 10, 0.015), "trim+metal", p, at=n, local=tr(s * 0.42 + 0.13, -0.01, 0.03) @ rot(0, 0, 90))
        for x, y in ((0.55, 0.12), (0.50, 0.50), (0.48, 0.74), (0.42, 1.32)):
            st.bolt(b, p, lean @ tr(s * x, y, 0.075 if y < 0.6 else 0.10), 0.04, at=n)
    st.slit(b, p, lean @ tr(0, 1.10, 0.105), 1.0, TEAM, at=n)
    for s in (-1, 1):
        b.add(k.block(0.05, 0.30, 0.04, 0.01), "trim", p, at=n, local=lean @ tr(s * 0.30, 1.10, 0.10), flat=True)
    if i == 0:
        # Hatch: frame, leaf, wheel and a lamp over it.
        b.add(k.plate(k.chamfered(0.66, 0.50, 0.12), 0.08, 0.02), "trim", p, at=n, local=lean @ tr(0, 0.31, 0.085), flat=True)
        b.add(k.plate(k.chamfered(0.52, 0.38, 0.08), 0.05, 0.015), "paint", p, at=n, local=lean @ tr(0, 0.31, 0.125), color=STEEL, flat=True)
        b.add(vm.moved(vm.torus(0.12, 0.024, 16, 6), rot(90, 0, 0)), "paint", p, at=n, local=lean @ tr(0, 0.31, 0.18), color=OCHRE)
        for a in (0, 60, 120):
            b.add(k.bar(0.22, 0.03, 0.025), "trim+metal", p, at=n, local=lean @ tr(0, 0.31, 0.175) @ rot(0, 0, a))
        for s in (-1, 1):
            b.add(k.block(0.05, 0.20, 0.05, 0.01), TEAM, p, at=n, local=lean @ tr(s * 0.39, 0.31, 0.085), ao=False, flat=True)
    elif i == 2:
        # Back: a ladder up the plates.
        for s in (-1, 1):
            b.add(vm.tube([(s * 0.17, 0.02, 0.12), (s * 0.17, 0.10, 0.17), (s * 0.17, 0.72, 0.17)], 0.022, 6), "trim+metal", p, at=n, local=lean)
        for j in range(4):
            b.add(k.bar(0.34, 0.032, 0.032), "trim+metal", p, at=n, local=lean @ tr(0, 0.16 + 0.16 * j, 0.17))
    else:
        st.vent(b, p, lean @ tr(0, 0.32, 0.075), 0.62, 0.36, 4, at=n)


def leg(b, root, m):
    """A sprung leg: foot, shin, knee, and the rib that carries the crown."""
    b.add(k.block(0.56, 0.24, 0.46, 0.045, (0.74, 0.66)), "trim", root, local=m @ tr(0, 0.42, 1.66), flat=True)
    b.add(st.beam([(0, 0.50, 1.68), (0, 1.05, 1.66), (0, 1.56, 1.50), (0, 1.92, 1.30)], [(0.20, 0.13), (0.20, 0.14), (0.17, 0.12), (0.13, 0.10)]), "paint", root, local=m, flat=True)
    b.add(st.beam([(0, 1.78, 1.33), (0, 2.12, 1.17), (0, 2.55, 1.09), (0, 2.98, 1.08)], [(0.11, 0.09), (0.10, 0.08), (0.095, 0.075), (0.12, 0.085)]), "paint", root, local=m, flat=True)
    b.add(vm.cylinder(0.12, 0.12, 0.40, 12, 0.02), "trim+metal", root, local=m @ tr(0.20, 1.84, 1.34) @ rot(0, 0, 90))
    b.add(k.block(0.13, 0.42, 0.03, 0.01), "trim", root, local=m @ tr(0, 1.02, 1.795) @ rot(-3, 0, 0), color=DARK, flat=True)
    b.add(k.block(0.055, 0.30, 0.03, 0.008), TEAM, root, local=m @ tr(0, 1.02, 1.81) @ rot(-3, 0, 0), ao=False, flat=True)
    b.add(k.block(0.30, 0.09, 0.03, 0.01), "paint", root, local=m @ tr(0, 1.42, 1.695) @ rot(-20, 0, 0), color=OCHRE, flat=True)
    for s in (-1, 1):
        st.piston(b, root, m, (s * 0.255, 0.50, 1.62), (s * 0.19, 1.80, 1.32), 0.042)
    b.add(k.block(0.30, 0.13, 0.24, 0.025), "trim", root, local=m @ tr(0, 2.86, 1.07), flat=True)


def chamber(b, root):
    """The light column, its coils and the ring that turns round it."""
    c = b.bone("Column")
    b.add(vm.cylinder(0.36, 0.36, 1.30, 20, 0.05), "part:Column", c, at="Column", local=tr(0, -0.10, 0), ao=False)
    for y, r in ((1.95, 0.52), (2.86, 0.52)):
        b.add(vm.lathe([(r, y - 0.06), (r + 0.05, y), (r, y + 0.06), (0.38, y + 0.06), (0.38, y - 0.06)], 20, False, False), "trim+metal", root)
    for y in (2.10, 2.70):
        b.add(vm.torus(0.375, 0.03, 20, 6), "trim+metal", root, local=tr(0, y, 0))
    for i in range(4):
        m = rot(0, 90 * i, 0)
        b.add(k.block(0.09, 0.22, 0.13, 0.02), "paint", root, local=m @ tr(0, 2.03, 0.50), color=STEEL, flat=True)
        b.add(k.block(0.09, 0.18, 0.13, 0.02), "paint", root, local=m @ tr(0, 2.76, 0.50), color=STEEL, flat=True)
    st.broken_ring(b, b.bone("Gyro"), "Gyro", 0.76, 0.95, "part:Column", rot(12, 0, 0), 4, 0.05, 0.10)


def deck(b, root):
    """The crown deck: flared armor under and over a lit collar, as on the tower."""
    b.add(st.prism([(2.88, 0.92), (2.98, 1.12), (3.04, 1.16)], 8, 0.02), "paint", root, flat=True)
    b.add(st.prism([(3.02, 1.06), (3.17, 1.06)], 8, 0.0), "trim", root, flat=True)
    b.add(st.hoop(3.05, 3.15, 1.125, 8, 0.05), TEAM, root, ao=False, flat=True)
    b.add(st.prism([(3.15, 1.16), (3.20, 1.16), (3.27, 0.98)], 8, 0.02), "paint", root, flat=True)
    for i in range(8):
        b.add(k.block(0.15, 0.27, 0.13, 0.022), "trim", root, local=rot(0, 45 * i + 22.5, 0) @ tr(0, 3.10, 1.205), flat=True)


def crown(b):
    c = b.bone("Crown")
    b.add(vm.lathe([(0.86, 0.03), (0.90, 0.06), (0.90, 0.12), (0.74, 0.18), (0.40, 0.22)], 28, True, True), "trim+metal", c, at="Crown")
    for i in range(18):
        b.add(k.bar(0.09, 0.07, 0.07), "trim+metal", c, at="Crown", local=rot(0, 20 * i, 0) @ tr(0, 0.09, 0.915))
    b.add(vm.torus(0.50, 0.035, 24, 6), "part:Column", c, at="Crown", local=tr(0, 0.215, 0), ao=False)
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        st.claw(b, c, "Crown", m, [(0, 0.08, 0.76), (0, 0.20, 1.00), (0, 0.46, 1.12)], [(0, 0.40, 1.12), (0, 0.76, 1.13), (0, 1.12, 0.96), (0, 1.46, 0.56)], 1.25, "part:Column")
        f = rot(0, 90 * i, 0)
        b.add(k.plate([(-0.24, 0.0), (0.24, 0.0), (0.16, 0.26), (0.0, 0.38), (-0.16, 0.26)], 0.07, 0.018), "paint", c, at="Crown", local=f @ tr(0, 0.08, 0.90) @ rot(26, 0, 0), flat=True)
    st.broken_ring(b, b.bone("CrownRing"), "CrownRing", 0.80, 1.05, "part:Column")

    # The crystal: a long cut stone, each facet set in dark leading, and three
    # shards grown from its foot.
    x = b.bone("Crystal")
    cut = [(0.12, -0.72), (0.42, -0.36), (0.54, 0.08), (0.37, 0.50), (0.0, 0.92)]
    stone(b, x, cut, tr())
    for i in range(3):
        stone(b, x, [(0.06, -0.30), (0.15, -0.10), (0.12, 0.14), (0.0, 0.36)], rot(0, 60 + 120 * i, 0) @ tr(0, -0.42, 0.44) @ rot(32, 0, 0), False)


def stone(b, bone, cut, m, leading=True):
    """A six-sided crystal through (radius, height) steps, the last its tip.
    With `leading` every facet is its own bright pane on a dark body."""
    n = 6
    loops = [[vm.Vector((r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n))) for i in range(n)] for r, y in cut[:-1]]
    tip = vm.Vector((0, cut[-1][1], 0))
    faces = [list(reversed(loops[0]))]
    for i in range(n):
        j = (i + 1) % n
        faces += [[p[i], q[i], q[j], p[j]] for p, q in zip(loops, loops[1:])] + [[loops[-1][i], tip, loops[-1][j]]]
    if not leading:
        b.add(panes(faces, 0.0, 0.0), "part:Crystal", bone, at="Crystal", local=m, ao=False)
        return
    b.add(panes(faces, 0.014, 0.0), "part:Crystal", bone, at="Crystal", local=m, ao=False)
    b.add(panes(faces, 0.0, -0.022), "paint", bone, at="Crystal", local=m, ao=False, color=SEAM)


def panes(faces, inset, lift):
    """Flat facets, each shrunk by `inset` and moved out by `lift` meters."""
    bm = bmesh.new()
    for f in faces:
        mid = sum(f, vm.Vector()) / len(f)
        out = (f[1] - f[0]).cross(f[2] - f[1]).normalized()
        if out.dot(mid) < 0.0:
            f, out = list(reversed(f)), -out
        # Each edge moves in by the same distance; corners follow.
        pts = []
        for i, p in enumerate(f):
            a, c = (p - f[i - 1]).normalized(), (f[(i + 1) % len(f)] - p).normalized()
            na, nc = out.cross(a), out.cross(c)
            pts.append(p + (na + nc) * (inset / max(1.0 + na.dot(nc), 0.2)) + out * lift)
        bm.faces.new([bm.verts.new(p) for p in pts])
    bm.normal_update()
    return bm
