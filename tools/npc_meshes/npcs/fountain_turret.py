"""Fountain turret: a fluted tapering pylon on a round foot, with a clamped
lit ring and the bobbing orb above. Same height and footprint.

Nodes: model root (static), Ring (glow), Orb (bobs; glow).
"""

import math

from vm import loft, rbox, slab, cylinder, torus, ellipsoid, rot, tr


def build(b):
    root = b.bone("")
    b.add(cylinder(0.62, 0.56, 0.14, segs=24, bevel=0.03), "trim", root)
    b.add(loft([(0.12, 0.44, 0.44, 2.0), (0.6, 0.36, 0.36, 2.0), (2.2, 0.24, 0.24, 2.0), (2.9, 0.2, 0.2, 2.0),
                (3.15, 0.25, 0.25, 2.0), (3.25, 0.16, 0.16, 2.0)], segs=24, cap0=0.0, cap1=0.3), "paint", root)
    for i in range(3):
        a = 120 * i
        b.add(slab([(0.0, 0.0), (0.26, 0.0), (0.06, 2.3), (0.0, 2.4)], 0.07, bevel=0.02), "trim", root,
              local=rot(0, a, 0) @ tr(0, 0.12, 0) @ rot(0, -90, 0) @ tr(0.3, 0, 0))
    ring = b.bone("Ring")
    b.add(torus(0.615, 0.05, segs=36, minor_segs=8), "part:Ring", ring, at="Ring")
    for i in range(3):
        a = math.radians(60 + 120 * i)
        b.add(rbox(0.12, 0.2, 0.12, bevel=0.35), "trim", root,
              local=tr(math.cos(a) * 0.615, 3.0, math.sin(a) * 0.615))
        b.add(rbox(0.06, 0.06, 0.4, bevel=0.3), "trim", root,
              local=tr(math.cos(a) * 0.4, 3.0, math.sin(a) * 0.4) @ rot(0, 90 - math.degrees(a), 0))
    orb = b.bone("Orb")
    b.add(ellipsoid(0.3, 0.3, 0.3, segs=24, rings=14), "part:Orb", orb, at="Orb")
