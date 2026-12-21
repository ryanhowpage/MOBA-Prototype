"""Lane gate: two stepped pylons with emitter heads facing each other and a
lit energy bar between them. Same pylon footprint (0.7 m) and offset.

Nodes: model root (static), Bar (team light).
"""

from vm import loft, rbox, slab, cylinder, band, ellipsoid, rot, tr


def build(b):
    root = b.bone("")
    for s in (-1, 1):
        x = s * 1.4
        b.add(rbox(0.86, 0.18, 0.86, bevel=0.3), "trim", root, local=tr(x, 0.09, 0))
        b.add(loft([(0.18, 0.37, 0.37, 5.0), (1.2, 0.33, 0.33, 5.0), (2.4, 0.3, 0.3, 5.0),
                    (2.95, 0.34, 0.34, 5.0), (3.1, 0.26, 0.26, 5.0)], segs=24, cap0=0.0, cap1=0.2),
              "paint", root, local=tr(x, 0, 0))
        b.add(band(1.1, 1.2, 0.35, 0.35, n=5.0, thick=0.04, segs=24), "trim", root, local=tr(x, 0, 0))
        # Emitter head: a clamp facing the lane with a lit lens.
        b.add(rbox(0.24, 0.44, 0.5, bevel=0.35), "trim", root, local=tr(x - s * 0.36, 2.6, 0))
        b.add(ellipsoid(0.05, 0.13, 0.13, segs=12, rings=8), "part:Bar", root, local=tr(x - s * 0.49, 2.6, 0))
        # Spine fin on the outer face.
        b.add(slab([(0.0, 0.0), (0.22, 0.2), (0.22, 1.6), (0.0, 1.9)], 0.07, bevel=0.02), "trim", root,
              local=tr(x + s * 0.33, 0.6, 0) @ rot(0, 0 if s > 0 else 180, 0))
    bar = b.bone("Bar")
    b.add(loft([(-1.06, 0.05, 0.05, 2.0), (-0.9, 0.1, 0.1, 2.0), (0.9, 0.1, 0.1, 2.0), (1.06, 0.05, 0.05, 2.0)],
               segs=14, cap0=0.4, cap1=0.4), "part:Bar", bar, at="Bar", local=rot(0, 0, 90))
