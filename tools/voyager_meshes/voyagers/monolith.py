"""Monolith, Tank (Kestrel gravity): a walking slab of pale stone.

The tallest silhouette: a slab with chamfered edges built from carved
blocks, a darker plinth with the team band, inset grav channels running up
the faces, a stepped crown with the glowing sensor ridge, and the bone-white
core window set deep in a bolted frame in the chest. Stubby block legs with
knee plates on wide, stepped feet. Four chipped chunks of debris orbit it.
"""

import math
import random

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

STEEL = "rgb:8E94A4"


def chunk(sx, sy, sz, seed):
    """A chipped rock: a beveled box with its corners pushed about."""
    rnd = random.Random(seed)
    bm = vm.rbox(sx, sy, sz, 0.25, 2)
    for v in bm.verts:
        f = 1.0 + rnd.uniform(-0.12, 0.12)
        v.co = Vector((v.co.x * f, v.co.y * (1.0 + rnd.uniform(-0.1, 0.1)), v.co.z * f))
    return bm


def build(b: vm.Build):
    slab = b.bone("_slab")

    # --- legs: stone block legs with knee plates and stepped feet.
    for name in ("_legs[0]", "_legs[1]"):
        lb = b.bone(name)
        leg = [(0.04, 0.15, 0.17, 4.0), (-0.12, 0.155, 0.175, 4.2), (-0.3, 0.14, 0.16, 4.0)]
        b.add(vm.loft(leg, 22, cap0=0.15, cap1=None), "hull+ink", lb, at=name)
        b.add(vm.rbox(0.26, 0.16, 0.06, 0.3), "trim+ink", lb, at=name, local=tr(0, -0.14, 0.17))
        foot = [(-0.45, 0.19, 0.25, 4.6, 0.0, 0.05), (-0.38, 0.2, 0.26, 4.6, 0.0, 0.05), (-0.33, 0.17, 0.21, 4.2, 0.0, 0.03),
                (-0.28, 0.14, 0.16, 4.0)]
        b.add(vm.loft(foot, 24, cap0=0.0, cap1=None), "trim+ink", lb, at=name)
        b.add(vm.rbox(0.36, 0.02, 0.04, 0.3), "tint", lb, at=name, local=tr(0, -0.34, 0.3), ao=False)

    # --- the slab (its space: from y 0 up to 2).
    body = [(0.0, 0.5, 0.275, 6.0), (0.3, 0.505, 0.28, 6.0), (1.0, 0.5, 0.278, 6.0), (1.7, 0.49, 0.272, 6.0),
            (1.9, 0.47, 0.262, 5.6)]
    b.add(vm.loft(body, 48, cap0=0.02, cap1=None), "hull+ink", slab, at="_slab")
    # Plinth with the team band.
    b.add(vm.band(0.0, 0.3, 0.525, 0.3, 6.0, 0.04, 48), "trim+ink", slab, at="_slab")
    b.add(vm.band(0.13, 0.18, 0.535, 0.31, 6.0, 0.03, 48), "team", slab, at="_slab")
    # Block seams: courses round the slab, staggered joints on the faces.
    for y in (0.6, 1.0, 1.35, 1.6):
        b.add(k.seam_ring(body, y, 48, thick=0.012, height=0.018), "trim", slab, at="_slab")
    for (y0, y1, x) in ((0.3, 0.6, 0.18), (0.6, 1.0, -0.22), (1.35, 1.6, 0.25), (1.6, 1.9, -0.15)):
        for back in (False, True):
            p0, n0 = k.surf(body, x, y0, lift=0.002, back=back)
            p1, n1 = k.surf(body, x, y1, lift=0.002, back=back)
            b.add(vm.ribbon([p0, p1], [n0, n1], 0.016, 0.01), "trim", slab, at="_slab")
    # Glowing grav channels running up both flanks.
    for sx in (-1.0, 1.0):
        pts = [(0.503 * sx, y, 0.0) for y in (0.35, 0.8, 1.25, 1.75)]
        nrm = [(sx, 0.0, 0.0)] * 4
        b.add(vm.ribbon(pts, nrm, 0.03, 0.012), "tint", slab, at="_slab", ao=False)
    # Core window: a bolted frame, a deep inset, the glowing core.
    p, n = k.surf(body, 0.0, 1.15, lift=0.0)
    face = k.facing(p, n)
    b.add(vm.rbox(0.42, 0.58, 0.05, 0.2), "trim+ink", slab, at="_slab", local=face @ tr(0, 0, 0.01))
    b.add(vm.rbox(0.3, 0.46, 0.03, 0.25), "rgb:1E2230", slab, at="_slab", local=face @ tr(0, 0, 0.03))
    b.add(vm.rbox(0.26, 0.4, 0.03, 0.3), "var:_core_mat", slab, at="_slab", local=face @ tr(0, 0, 0.04), ao=False)
    for sx in (-0.17, 0.17):
        for sy in (-0.25, 0.0, 0.25):
            b.add(k.rivet(0.018), STEEL, slab, at="_slab", local=face @ tr(sx, sy, 0.04))
    # Chevron carvings above and below the window.
    for y, flip in ((1.55, 1.0), (0.75, -1.0)):
        q, m = k.surf(body, 0.0, y, lift=0.004)
        chev = vm.slab([(-0.16, -0.03 * flip), (0.0, 0.05 * flip), (0.16, -0.03 * flip), (0.16, -0.08 * flip),
                        (0.0, 0.0), (-0.16, -0.08 * flip)] if flip > 0 else
                       [(-0.16, 0.08), (0.0, 0.0), (0.16, 0.08), (0.16, 0.03), (0.0, -0.05), (-0.16, 0.03)], 0.016, 0.004)
        b.add(chev, "trim", slab, at="_slab", local=k.facing(q, m))
    # Stepped crown with the sensor ridge.
    b.add(vm.loft([(1.9, 0.47, 0.262, 5.6), (1.95, 0.46, 0.25, 5.6)], 48, cap0=None, cap1=None), "hull+ink", slab,
          at="_slab")
    b.add(vm.rbox(0.92, 0.08, 0.5, 0.3), "trim+ink", slab, at="_slab", local=tr(0, 1.97, 0))
    b.add(vm.rbox(0.74, 0.08, 0.3, 0.3), "hull+ink", slab, at="_slab", local=tr(0, 2.04, -0.02))
    b.add(vm.rbox(0.8, 0.05, 0.05, 0.35), "rgb:1E2230", slab, at="_slab", local=tr(0, 1.98, 0.25))
    b.add(vm.rbox(0.72, 0.03, 0.04, 0.4), "tint", slab, at="_slab", local=tr(0, 1.98, 0.265), ao=False)

    # --- orbiting debris (each in its pivot; the chunk sits out at +X).
    for i in range(4):
        name = "_debris[%d]" % i
        db = b.bone(name)
        sz = 0.12 + (i % 2) * 0.06
        x = 0.9 + (i % 2) * 0.15
        b.add(chunk(sz * 1.15, sz * 0.9, sz * 1.3, i), "hull+ink", db, at=name,
              local=tr(x, 0, 0) @ rot(x=20 * i, y=30 * i, z=10))
        b.add(vm.rbox(sz * 0.5, 0.012, sz * 0.9, 0.3), "tint", db, at=name,
              local=tr(x, 0, 0) @ rot(x=20 * i, y=30 * i, z=10) @ tr(0, sz * 0.45, 0), ao=False)
