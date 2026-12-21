"""Tower: a tapered station-ceramic keep on a stepped hex pad, with corner
buttresses, banded armor courses, a lit team collar and a four-claw crown
cradling the orb its shots leave from. Same footprint and height as before
(1.6 m column, 1.5 m pad, orb at 4.7 m).

Nodes: model root (static), Orb (the shot orb; glow), TeamBand (team light).
"""

import math

from vm import loft, rbox, slab, tube, cylinder, band, torus, ellipsoid, rot, tr


def build(b):
    root = b.bone("")
    # Stepped hex pad.
    b.add(cylinder(1.5, 1.38, 0.16, segs=6, bevel=0.04), "trim", root, local=tr(0, 0.02, 0) @ rot(0, 30, 0))
    b.add(cylinder(1.22, 1.12, 0.12, segs=6, bevel=0.03), "paint", root, local=tr(0, 0.18, 0) @ rot(0, 30, 0))
    # The keep: a soft square column, wider at the foot, banded in courses.
    b.add(loft([
        (0.28, 0.92, 0.92, 5.0),
        (0.7, 0.86, 0.86, 5.0),
        (1.0, 0.8, 0.8, 5.0),
        (2.4, 0.74, 0.74, 5.0),
        (3.55, 0.7, 0.7, 5.0),
        (3.9, 0.76, 0.76, 5.0),
        (4.05, 0.7, 0.7, 5.0),
    ], segs=32, cap0=0.0, cap1=0.05), "paint", root)
    for y, r in ((1.0, 0.82), (2.4, 0.76)):
        b.add(band(y - 0.06, y + 0.06, r, r, n=5.0, thick=0.05, segs=32), "trim", root)
    # Corner buttresses down to the pad.
    for i in range(4):
        a = 45 + 90 * i
        fin = slab([(0.0, 0.0), (0.42, 0.0), (0.12, 1.5), (0.0, 1.7)], 0.18, bevel=0.03)
        b.add(fin, "trim", root, local=rot(0, a, 0) @ tr(0, 0.26, 0.0) @ tr(0, 0, 0.0) @ rot(0, -90, 0) @ tr(0.82, 0, 0) @ rot(0, 0, 0))
    # Armor slots on each face, lit in team light from within.
    for i in range(4):
        a = math.radians(90 * i)
        face = rot(0, 90 * i, 0)
        b.add(rbox(0.12, 0.5, 0.05, bevel=0.4), "part:TeamBand", root, local=face @ tr(0, 2.95, 0.715))
        b.add(rbox(0.5, 0.86, 0.04, bevel=0.3), "trim", root, local=face @ tr(0, 1.7, 0.75))
        _ = a
    # Team collar near the top.
    band_bone = b.bone("TeamBand")
    b.add(band(-0.08, 0.08, 0.8, 0.8, n=5.0, thick=0.06, segs=32), "part:TeamBand", band_bone, at="TeamBand",
          local=rot(0, -45, 0))
    # Crown: a ring with four claws cradling the orb.
    b.add(cylinder(0.62, 0.66, 0.14, segs=32, bevel=0.03), "trim", root, local=tr(0, 4.02, 0))
    for i in range(4):
        claw = rot(0, 45 + 90 * i, 0)
        b.add(tube([(0, 4.1, 0.56), (0, 4.45, 0.66), (0, 4.85, 0.5), (0, 5.02, 0.32)], 0.06, segs=8,
                   radii=[0.09, 0.08, 0.06, 0.03]), "paint", root, local=claw)
    orb = b.bone("Orb")
    b.add(ellipsoid(0.46, 0.46, 0.46, segs=28, rings=16), "part:Orb", orb, at="Orb")
    b.add(torus(0.5, 0.03, segs=32, minor_segs=6), "trim", root, local=tr(0, 4.7, 0) @ rot(90, 0, 0))
