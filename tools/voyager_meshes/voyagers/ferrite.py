"""Ferrite, Tank (Kestrel ore crew): a hulking ore-plated brawler.

A heavy frame wrapped in faceted ore plates (six on the chest, each its own
piece so they fly off on cast, three on the back) with the glowing seam
showing between them and the core blazing in the middle; boulder shoulders;
a small sunken head of rock with one slit of light under a heavy brow; ore
greaves over the legs and heavy feet; ingot fists banded with the glowing
seam; the team belt. On his back the horseshoe magnet: a thick U with
grip bands, red and team-lit pole shoes, and iron filings orbiting it.
"""

import math

import vm
from vm import rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.9
ORE = "rgb:87492D"
IRON = "rgb:5A5A60"
DARK = "rgb:221C1A"


def ore_plate(sx, sy, sz, seed):
    """A faceted ore slab (full sizes) with chipped corners."""
    bm = vm.subdivide(vm.rbox(sx, sy, sz, 0.25, 1), 1)
    for v in bm.verts:
        k = math.sin(v.co.x * 31.0 + seed) * math.cos(v.co.y * 27.0 + seed * 1.3)
        v.co.z += (0.012 * k) if v.co.z > 0 else 0.0
        v.co.x *= 1.0 + 0.06 * math.sin(v.co.y * 20.0 + seed)
    return bm


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    magnet = b.bone("_magnet")

    # --- legs: dark frame legs, ore greaves, heavy feet.
    lg = kk.legs(b, HIP, 0.22, role="hull+ink", boot="trim+ink", bulk=1.0, boot_top=0.22, toe=1.1)
    for name, (thigh, shin, knee) in lg.items():
        greave = kk.rock(1.0, 7 if name == "leg_l" else 11, squash=(0.15, 0.2, 0.15), segs=14, rings=9, rough=0.12)
        b.add(greave, ORE + "+ink", knee, at=name, local=tr(0, -0.32, 0.02))
        shin_g = kk.rock(1.0, 3 if name == "leg_l" else 5, squash=(0.13, 0.15, 0.12), segs=12, rings=8, rough=0.1)
        b.add(shin_g, ORE + "+ink", shin, at=name, local=tr(0, -0.63, 0.025))
        b.add(vm.band(-0.48, -0.44, 0.115, 0.118, 2.4, 0.016), "var:_seam_mat", knee, at=name, ao=False)

    # --- pelvis and torso frame.
    b.add(vm.loft([(-0.12, 0.25, 0.18, 2.8), (0.0, 0.29, 0.21, 3.0), (0.12, 0.3, 0.21, 3.0)], 24, cap0=0.4, cap1=None),
          "trim+ink", hips, at="hips")
    rings = [(0.06, 0.27, 0.19, 3.0), (0.2, 0.3, 0.2, 3.2), (0.4, 0.32, 0.215, 3.2), (0.58, 0.32, 0.215, 3.2),
             (0.64, 0.28, 0.185, 3.0), (0.68, 0.18, 0.13, 2.6)]
    body = vm.split(torso, hips, 0.12, 0.14)
    b.add(vm.loft(rings, 30, cap0=None, cap1=0.12), "hull+ink", body, at="torso")
    # Glowing seam panel behind the chest plates and the core.
    b.add(vm.rbox(0.52, 0.44, 0.04, 0.2), "var:_seam_mat", torso, at="torso", local=tr(0, 0.3, 0.2), ao=False)
    b.add(vm.ellipsoid(0.1, 0.1, 0.1, 18, 10), "var:_core_mat", torso, at="torso", local=tr(0, 0.44, 0.27), ao=False)
    b.add(vm.torus(0.11, 0.018, 24, 6), DARK, torso, at="torso", local=tr(0, 0.44, 0.27) @ rot(x=90))
    # Chest ore plates (each rides its own node).
    for i in range(6):
        name = "_plates[%d]" % i
        b.add(ore_plate(0.215, 0.195, 0.075, i), ORE + "+ink", b.bone(name), at=name)
    # Back plates (still).
    for i, x in enumerate((-0.24, 0.0, 0.24)):
        b.add(ore_plate(0.235, 0.215, 0.075, 10 + i), ORE + "+ink", torso, at="torso",
              local=tr(x, 0.32, -0.22) @ rot(z=8 - i * 8))
    # Team belt.
    b.add(vm.band(-0.005, 0.045, 0.302, 0.215, 3.0, 0.035), "team", vm.split(torso, hips, 0.04, 0.1), at="torso")
    # Boulder shoulders.
    for sx in (-1.0, 1.0):
        b.add(kk.rock(1.0, 20 + int(sx), squash=(0.2, 0.16, 0.2), segs=16, rings=10, rough=0.14), ORE + "+ink", torso,
              at="torso", local=tr(0.38 * sx, 0.62, 0) @ rot(y=20 * sx))

    # --- arms: frame arms, ingot fists banded with the seam.
    arms = kk.sleeves(b, 0.64, 0.18, role="hull+ink", bulk=1.0, cuff=DARK, cuff_at=0.82)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        b.add(kk.rock(1.0, 30 + int(side), squash=(0.1, 0.09, 0.11), segs=12, rings=8, rough=0.12), ORE + "+ink", el,
              at=name, local=tr(0, -0.3, -0.03))
        ingot = vm.rbox(0.25, 0.19, 0.23, 0.22, 2)
        b.add(ingot, ORE + "+ink", fore, at=hand, local=tr(0, -0.08, 0))
        b.add(vm.rbox(0.265, 0.03, 0.245, 0.3), "var:_seam_mat", fore, at=hand, local=tr(0, -0.02, 0), ao=False)
        for k in range(3):
            b.add(vm.rbox(0.05, 0.04, 0.02, 0.3), DARK, fore, at=hand, local=tr(-0.07 + k * 0.07, -0.12, 0.118))

    # --- head: a small rock with a heavy brow and a slit of light.
    # (Raised off the head node so it clears the frame's shoulders.)
    up = tr(0, 0.06, 0)
    b.add(kk.rock(1.0, 41, squash=(0.125, 0.105, 0.115), segs=16, rings=10, rough=0.1), ORE + "+ink", head, at="head",
          local=up)
    b.add(vm.rbox(0.26, 0.05, 0.1, 0.35), ORE + "+ink", head, at="head", local=up @ tr(0, 0.05, 0.08) @ rot(x=12))
    b.add(vm.rbox(0.16, 0.026, 0.03, 0.4), "core", head, at="head", local=up @ tr(0, 0.015, 0.115), ao=False)

    # --- the horseshoe magnet (its own space, U opening down).
    u = []
    for k in range(15):
        a = math.radians(vm.lerp(-90, 90, k / 14.0))
        u.append((0.23 * math.sin(a), 0.23 * math.cos(a) - 0.0, 0.0))
    u = [(-0.23, -0.17, 0.0)] + u + [(0.23, -0.17, 0.0)]
    b.add(vm.tube(u, 0.055, 14), "tint", magnet, at="_magnet", ao=False)
    for x in (-0.23, 0.23):
        b.add(vm.band(-0.08, -0.03, 0.062, 0.062, 2.0, 0.012), DARK, magnet, at="_magnet", local=tr(x, 0, 0))
    for i, x in enumerate((-0.23, 0.23)):
        b.add(vm.rbox(0.13, 0.11, 0.13, 0.3), "var:_pole_mats[%d]" % i, magnet, at="_magnet", local=tr(x, -0.22, 0),
              ao=False)
    # Mount bracket to the back.
    b.add(vm.rbox(0.12, 0.12, 0.1, 0.3), DARK + "+ink", torso, at="torso", local=tr(0, 0.72, -0.24))
    # Iron filings: little bent slivers.
    fil = b.bone("_filings")
    for k in range(6):
        path = "0/2/20/3/%d" % k
        b.add(vm.tube([(0, 0, -0.04), (0.008, 0.006, 0.0), (0, 0, 0.04)], 0.016, 6), IRON, fil, at=path)
