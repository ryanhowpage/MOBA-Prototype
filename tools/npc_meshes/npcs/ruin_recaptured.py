"""Recaptured tower pad: the hex pad rebuilt in fresh plate with a lit team
ring, dark patched seams, and six scaffold struts with caged lamps.

Nodes: Body (static), Core (the first lamp; flashes).
"""

import math

from vm import loft, rbox, slab, tube, cylinder, torus, ellipsoid, rot, tr


def build(b):
    body = b.bone("Body")
    pbase = b.path("Body")
    b.add(cylinder(1.6, 1.5, 0.18, segs=6, bevel=0.04), "paint", body, local=rot(0, 30, 0))
    b.add(cylinder(1.36, 1.28, 0.14, segs=6, bevel=0.03), "paint", body, local=tr(0, 0.16, 0) @ rot(0, 30, 0))
    ring = pbase + "/1"
    b.add(torus(1.4, 0.045, segs=48, minor_segs=6), "part:" + ring, body, at=ring)
    for k in (2, 3, 4):
        seam = pbase + "/%d" % k
        b.add(slab([(-0.25, -0.12), (0.2, -0.12), (0.25, 0.02), (0.1, 0.12), (-0.22, 0.1)], 0.04, bevel=0.01),
              "part:" + seam, body, at=seam, local=rot(-90, 0, 0))
    lamps = ["Core"] + [pbase + "/%d" % k for k in (8, 10, 12, 14, 16)]
    struts = [pbase + "/%d" % k for k in (5, 7, 9, 11, 13, 15)]
    for strut, lamp in zip(struts, lamps):
        b.add(rbox(0.18, 0.12, 0.18, bevel=0.3), "trim", body, at=strut, local=tr(0, -0.66, 0))
        b.add(loft([(-0.62, 0.07, 0.07, 4.0), (0.5, 0.05, 0.05, 4.0), (0.7, 0.06, 0.06, 4.0)], segs=12,
                   cap0=0.0, cap1=0.2), "trim", body, at=strut)
        for y in (-0.3, 0.2):
            b.add(rbox(0.16, 0.04, 0.04, bevel=0.3), "trim", body, at=strut, local=tr(0, y, 0))
        lb = b.bone(lamp) if lamp == "Core" else body
        b.add(ellipsoid(0.065, 0.065, 0.065, segs=12, rings=8), "part:" + lamp, lb, at=lamp)
        for i in range(3):
            a = 120 * i
            b.add(tube([(0.08, -0.06, 0), (0.09, 0.02, 0), (0.0, 0.1, 0)], 0.01, segs=5), "trim", lb, at=lamp,
                  local=rot(0, a, 0))
