"""Core: a ribbed reactor cage (armored lower half, open ribs above) around
the light column, crowned by a faceted crystal, with a lit team collar at
its base. Same footprint (2 m base, 1.2 m top, crystal at 3.8 m).

Nodes: model root (static), Column (glow), Crystal (pulses as the core is
damaged), TeamBand (team light).
"""

import math

from vm import loft, rbox, slab, tube, cylinder, band, lathe, rot, tr


def build(b):
    root = b.bone("")
    # Foot ring and armored lower cage.
    b.add(cylinder(2.08, 2.02, 0.22, segs=40, bevel=0.05), "trim", root)
    b.add(loft([(0.2, 1.98, 1.98, 2.0), (0.9, 1.78, 1.78, 2.0), (1.4, 1.62, 1.62, 2.0), (1.5, 1.58, 1.58, 2.0)],
               segs=40, cap0=None, cap1=None), "paint", root)
    b.add(band(1.38, 1.56, 1.64, 1.64, thick=0.08, segs=40), "trim", root)
    # Ribs from the armor up to the crown ring, leaving the column in view.
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        pts = []
        for k in range(6):
            t = k / 5
            r = 1.6 - 0.42 * t + 0.08 * math.sin(math.pi * t)
            pts.append((math.cos(a) * r, 1.45 + 1.55 * t, math.sin(a) * r))
        b.add(tube(pts, 0.09, segs=8, radii=[0.12, 0.11, 0.1, 0.09, 0.09, 0.1]), "paint", root)
    b.add(cylinder(1.3, 1.24, 0.22, segs=40, bevel=0.05), "trim", root, local=tr(0, 2.95, 0))
    # Armor panels between alternate ribs.
    for i in range(4):
        a = 90 * i
        panel = slab([(-0.42, 0.0), (0.42, 0.0), (0.32, 0.9), (-0.32, 0.9)], 0.08, bevel=0.02)
        b.add(panel, "paint", root, local=rot(0, a, 0) @ tr(0, 1.55, 1.52) @ rot(-15, 0, 0))
    column = b.bone("Column")
    b.add(cylinder(0.3, 0.3, 3.4, segs=20, bevel=0.06), "part:Column", column, at="Column", local=tr(0, -1.7, 0))
    crystal = b.bone("Crystal")
    b.add(lathe([(0.0, -0.8), (0.42, -0.3), (0.55, 0.05), (0.38, 0.4), (0.0, 0.85)], segs=6), "part:Crystal",
          crystal, at="Crystal")
    band_bone = b.bone("TeamBand")
    b.add(band(-0.08, 0.08, 2.0, 2.0, thick=0.06, segs=48), "part:TeamBand", band_bone, at="TeamBand")
