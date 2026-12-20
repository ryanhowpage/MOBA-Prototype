"""Jammer: a squat signal station on a two-step hex plinth, an armored
housing with lit vent slits, three leaning prongs with jamming tips, a
braced mast and a turning dish under the jamming emitter.

Nodes: Body (static), the three prong pivots, Dish (turns, droops when
captured). Kept as they are: the emitter, its halo and the capture ring
(the station animates them).
"""

import math

from vm import loft, rbox, slab, tube, cylinder, torus, ellipsoid, lathe, sphere_patch, rot, tr


def build(b):
    body = b.bone("Body")
    p = b.path("Body")
    b.add(cylinder(1.36, 1.28, 0.3, segs=6, bevel=0.04), "paint", body)
    b.add(cylinder(1.1, 1.02, 0.2, segs=6, bevel=0.03), "trim", body, local=tr(0, 0.3, 0))
    b.add(torus(1.12, 0.035, segs=6, minor_segs=6, squash=1.0), "part:" + p + "/2", body, at=p + "/2")
    # Housing: a bevelled block with vent slits on each face.
    b.add(rbox(1.22, 0.92, 1.22, bevel=0.12), "trim", body, local=tr(0, 0.95, 0))
    for k in range(5, 17):
        vent = "%s/%d" % (p, k)
        b.add(rbox(0.64, 0.05, 0.04, bevel=0.4), "part:" + vent, body, at=vent)
        b.add(rbox(0.7, 0.03, 0.06, bevel=0.3), "trim", body, at=vent, local=tr(0, 0.045, -0.01))
    b.add(lathe([(0.78, 0.0), (0.74, 0.12), (0.55, 0.3), (0.4, 0.36)], segs=24, cap0=True, cap1=True), "paint", body,
          local=tr(0, 1.38, 0))
    # Prongs: tapered antennas with a collar and a lit tip.
    for k in (17, 18, 19):
        prong = "%s/%d" % (p, k)
        bone = b.bone(prong)
        b.add(cylinder(0.07, 0.07, 0.1, segs=12, bevel=0.015), "trim", bone, at=prong)
        b.add(cylinder(0.045, 0.02, 0.88, segs=10, bevel=0.01), "paint", bone, at=prong, local=tr(0, 0.04, 0))
        b.add(ellipsoid(0.06, 0.06, 0.06, segs=10, rings=6), "part:%s/1" % prong, bone, at=prong + "/1")
    # Mast with braces.
    b.add(cylinder(0.11, 0.07, 1.9, segs=14, bevel=0.02), "trim", body, local=tr(0, 1.7, 0))
    for y, w in ((2.2, 0.6), (2.7, 0.42)):
        b.add(rbox(w, 0.05, 0.05, bevel=0.3), "paint", body, local=tr(0, y, 0))
        for s in (-1, 1):
            b.add(tube([(s * w * 0.45, y, 0), (0, y + 0.3, 0)], 0.015, segs=5), "paint", body)
    # Dish on its turning pivot.
    dish = b.bone("Dish")
    tilt = b.path("Dish") + "/0"
    b.add(sphere_patch(0.55, -180, 180, -90, -20, segs=24, rings=6, ry=0.2), "trim", dish, at=tilt,
          local=tr(0, 0, 0.05) @ rot(-90, 0, 0) @ rot(180, 0, 0))
    b.add(torus(0.53, 0.03, segs=32, minor_segs=6), "part:%s/1" % tilt, dish, at=tilt + "/1")
    b.add(cylinder(0.015, 0.015, 0.5, segs=6), "paint", dish, at=tilt + "/2", local=tr(0, -0.25, 0))
    b.add(cylinder(0.07, 0.07, 0.12, segs=12, bevel=0.015), "trim", dish, at="Dish", local=tr(0, -0.12, 0))
    b.keep_part(p + "/24")   # emitter (the station flickers and fades it)
    b.keep_part(p + "/25")   # halo
    b.keep_part("CaptureRing")
