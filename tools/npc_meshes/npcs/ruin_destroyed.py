"""Destroyed tower: the hex pad split in two tilted halves along a glowing
ember crack, the keep snapped off in jagged stone, the crown's shell and
armor plates scattered round it. Built in meters for TowerRuin's pad.

Nodes: Body (static), its two half pivots, Core (ember heart; pulses).
"""

import math
import random

from vm import loft, rbox, slab, tube, cylinder, ellipsoid, sphere_patch, deform, rot, tr


def _jag(rng, n, amp):
    return [rng.uniform(-amp, amp) for _ in range(n)]


def build(b):
    rng = random.Random(7)
    body = b.bone("Body")
    # Pad halves: half a hex each, with a broken inner edge.
    for k, s in enumerate((-1, 1)):
        pivot = b.path("Body") + "/%d" % k
        bone = b.bone(pivot)
        hexr = 1.55
        # Counter-clockwise: the outer rim, then the broken edge back up.
        angles = (-60, 0, 60) if s > 0 else (120, 180, 240)
        outer = [(hexr * math.cos(math.radians(a)), hexr * math.sin(math.radians(a))) for a in angles]
        jag = _jag(rng, 7, 0.07)
        edge = [(s * (0.04 + abs(j)), 1.34 - 2.68 * i / 6) for i, j in enumerate(jag)]
        outline = outer + (edge if s > 0 else list(reversed(edge)))
        plate = slab(outline, 0.28, bevel=0.035)
        b.add(plate, "paint", bone, at=pivot, local=tr(s * 0.04, 0.14, 0) @ rot(-90, 0, 0))
        b.add(slab(outline, 0.08, bevel=0.02), "trim", bone, at=pivot,
              local=tr(s * 0.04, 0.03, 0) @ rot(-90, 0, 0))
    crack = b.path("Body") + "/2"
    pts = [(rng.uniform(-0.05, 0.05), 0.0, -1.2 + 2.4 * i / 8) for i in range(9)]
    b.add(tube(pts, 0.04, segs=6, radii=[0.02, 0.05, 0.04, 0.06, 0.05, 0.06, 0.04, 0.05, 0.02]), "part:" + crack,
          body, at=crack)
    # Stump: the keep's foot with broken courses, then jagged shards.
    b.add(loft([(0.2, 0.84, 0.84, 5.0), (0.6, 0.8, 0.8, 5.0), (1.15, 0.77, 0.77, 5.0), (1.3, 0.7, 0.7, 5.0)],
               segs=32, cap0=0.0, cap1=0.0), "paint", body)
    b.add(cylinder(0.66, 0.66, 0.05, segs=24), "trim", body, local=tr(0, 1.28, 0))
    for k in range(4, 8):
        shard = b.path("Body") + "/%d" % k
        h = b.node(shard)["aabb"][4]
        outline = [(-0.25, -h * 0.5), (0.25, -h * 0.5), (0.22, h * 0.1 + rng.uniform(-0.05, 0.05)),
                   (0.05 + rng.uniform(-0.05, 0.05), h * 0.5), (-0.12, h * 0.25), (-0.24, h * 0.3)]
        b.add(slab(outline, 0.42, bevel=0.03), "paint", body, at=shard)
    b.add(rbox(0.56, 0.08, 0.56, bevel=0.3), "part:Core", b.bone("Core"), at="Core")
    for i in range(5):
        a = math.radians(72 * i + 10)
        b.add(ellipsoid(0.07, 0.03, 0.05, segs=8, rings=5), "part:Core", b.bone("Core"), at="Core",
              local=tr(math.cos(a) * 0.2, 0.05, math.sin(a) * 0.2))
    # The crown's fallen shell, upturned.
    dome = b.path("Body") + "/9"
    b.add(sphere_patch(0.5, -180, 130, 0, 85, segs=18, rings=7), "trim", body, at=dome)
    b.add(sphere_patch(0.47, -180, 130, 0, 85, segs=18, rings=7), "paint", body, at=dome)
    # Scattered armor plates, bent and chipped.
    for k in range(10, 15):
        part = b.path("Body") + "/%d" % k
        w = b.node(part)["aabb"][3]
        outline = [(-w * 0.5, -0.17), (w * 0.4, -0.17), (w * 0.5, 0.05), (w * 0.2, 0.17), (-w * 0.45, 0.12)]
        p = slab(outline, 0.08, bevel=0.02)

        def bend(co, w=w):
            co.z += 0.06 * (co.x / max(w, 0.1)) ** 2
            return co
        deform(p, bend)
        b.add(p, "paint" if k % 2 else "trim", body, at=part, local=rot(90, 0, 0))
    for k in range(15, 19):
        part = b.path("Body") + "/%d" % k
        b.add(ellipsoid(0.06, 0.04, 0.05, segs=8, rings=5), "part:" + crack, body, at=part)
