"""Comet, Mage (Drifters): the comet itself, no body.

A lumpy nucleus of dark rock-ice (one sculpted mass with knobs, pits and
ridges) under thick frost crust drifts on its leading face, split by jagged
glowing cracks, with the team band round its middle. Behind it the tail of
faceted ice chunks, each on its own tail pivot, keeps its glowing streamers
and the coma haze. Two orbiting crystal shards (frost-crusted, with glowing
cores) are its fists.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import kit_humanoid as kh

ICE = "rgb:CFEFFB"
ICE_DARK = "rgb:9FC6D8"


def lumpy(rx, ry, rz, amp, seed, segs=32, rings=20):
    """An ellipsoid pushed in and out by a few fixed waves: a rock."""
    bm = vm.ellipsoid(rx, ry, rz, segs, rings)

    def f(v):
        d = Vector((v.x / rx, v.y / ry, v.z / rz))
        k = (math.sin(5.1 * d.x + seed) * math.cos(4.3 * d.y + seed * 0.7) * 0.6 +
             math.sin(7.3 * d.z + 2.1 * d.y + seed * 1.3) * 0.35 +
             math.cos(3.1 * d.x - 2.7 * d.z + seed * 2.1) * 0.5)
        return v * (1.0 + amp * k)
    return vm.deform(bm, f)


def crystal(length, r, sides=6, twist=0.0):
    """A faceted crystal along +Z: a prism body ending in a point."""
    rings = [(0.0, r * 0.7, r * 0.7, 2.0), (length * 0.18, r, r, 2.0), (length * 0.62, r * 0.92, r * 0.92, 2.0),
             (length, 0.004, 0.004, 2.0)]
    bm = kh.loft(rings, sides, cap0=0.0, cap1=0.0)
    return vm.moved(bm, rot(z=twist) @ rot(x=90))


def surface_path(r, pts, lift=0.01):
    """Points (yaw, pitch in degrees) on a sphere of radius r -> 3D path."""
    out = []
    for yaw, pitch in pts:
        y, p = math.radians(yaw), math.radians(pitch)
        out.append((r * math.cos(p) * math.sin(y) * (1 + lift), r * math.sin(p) * (1 + lift),
                    r * math.cos(p) * math.cos(y) * (1 + lift)))
    return out


def build(b: vm.Build):
    spin = b.bone("head")
    for k in range(9):
        b.keep_part("_streamers[%d]" % k)
    b.keep_part("_coma")

    # --- nucleus: one big lumpy rock and two knobs.
    b.add(lumpy(0.36, 0.33, 0.38, 0.07, 0.3), "hull+ink", spin, at="head")
    b.add(lumpy(0.23, 0.2, 0.25, 0.1, 1.7, 22, 14), "hull+ink", spin, at="head", local=tr(0.2, 0.12, -0.13))
    b.add(lumpy(0.21, 0.18, 0.21, 0.1, 2.9, 22, 14), "hull+ink", spin, at="head", local=tr(-0.18, -0.12, -0.09))
    # Pits (dark craters).
    for (x, y, z, r) in ((0.15, -0.18, 0.27, 0.05), (-0.26, 0.05, 0.22, 0.04), (0.32, 0.02, -0.05, 0.045)):
        n = Vector((x, y, z)).normalized()
        b.add(vm.torus(r, r * 0.35, 14, 6), "hull", spin, at="head",
              local=tr(x, y, z) @ vm.Matrix(n.to_track_quat('Y', 'Z').to_matrix().to_4x4()))
    # Frost crust drifts over the leading face and top.
    for (x, y, z, rx, ry, rz, s) in ((0.04, 0.12, 0.12, 0.27, 0.18, 0.23, 4.1), (-0.2, 0.19, 0.0, 0.17, 0.12, 0.18, 5.3),
                                     (0.23, -0.15, 0.1, 0.14, 0.11, 0.14, 6.7), (0.18, 0.2, -0.15, 0.13, 0.08, 0.13, 7.9)):
        b.add(lumpy(rx, ry, rz, 0.12, s, 24, 14), "paint2+ink", spin, at="head", local=tr(x, y, z))
    # Icicle spikes off the crust.
    for (x, y, z, ax, az) in ((0.08, 0.28, 0.12, -20, 10), (-0.12, 0.3, 0.02, 10, -15), (0.22, 0.22, 0.02, 0, -35),
                              (-0.25, 0.24, -0.04, 15, 30)):
        b.add(crystal(0.12, 0.028, 5), "paint2", spin, at="head", local=tr(x, y, z) @ rot(x=-90 + ax, z=az))
    # Glowing cracks: jagged lines across the front, branching.
    cracks = [[(-40, 8), (-22, 3), (-8, 9), (8, 2), (22, 7), (38, 0)],
              [(8, 2), (12, -10), (6, -22), (14, -34)],
              [(-22, 3), (-30, -12), (-44, -18)],
              [(38, 0), (55, 10), (68, 6), (80, 14)],
              [(-8, 9), (-4, 22), (-14, 34)]]
    for c in cracks:
        b.add(vm.tube(surface_path(0.37, c, 0.02), 0.016, 6), "var:_crack_mat", spin, at="head", ao=False)
    # Team band round the middle.
    b.add(vm.torus(0.405, 0.022, 40, 8, 0.8), "team", spin, at="head", local=tr(0, -0.04, 0) @ rot(x=8, z=-6),
          ao=False)

    # --- tail chunks: faceted loose ice, smaller down the tail.
    for i in range(9):
        name = "_tail_bits[%d]" % i
        seg = b.bone(name)
        r = 0.15 - i * 0.012
        off = (0.08 * math.sin(i * 2.1), 0.07 * math.cos(i * 1.7), -0.05)
        chunk = lumpy(r * 0.85, r * 0.72, r * 1.15, 0.16, i * 1.3 + 0.5, 10, 6)
        b.add(chunk, ICE + "+ink" if i % 2 == 0 else ICE_DARK + "+ink", seg, at=name,
              local=tr(*off) @ rot(y=i * 37.0, z=i * 21.0))

    # --- orbiting shards (the fists): frost crystal with a glowing core.
    for name, side in (("hand_r", -1.0), ("hand_l", 1.0)):
        sh = b.bone(name)
        place = rot(z=25 * side)
        b.add(crystal(0.3, 0.085, 6, 15), "paint2+ink", sh, at=name, local=place @ tr(0, 0, -0.12))
        b.add(crystal(0.18, 0.05, 6, 45), "var:_shard_mat", sh, at=name, local=place @ tr(0, 0, 0.02), ao=False)
        for k, a in enumerate((70, 190, 300)):
            sm = crystal(0.1, 0.03, 5, a)
            b.add(sm, "paint2", sh, at=name,
                  local=place @ tr(0, 0, -0.04) @ rot(y=a) @ rot(x=-55) @ tr(0, 0, 0.04))
