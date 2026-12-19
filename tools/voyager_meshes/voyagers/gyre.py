"""Gyre, Mage (Kestrel weather crew): a storm-caller with a gas-giant head.

A pale flight suit with slate panels, knee pads and boots; a chest rig with
the glowing barometer plate, the team band high across the chest and a
slate neck collar; a cloak of soft cloud clumps over the shoulders and down
the back (each clump its own piece, they swell and burst on cast); gloved
hands cupped round the spinning vortices. The head is a banded storm world:
a slate sphere with raised cloud belts, the glowing great spot and its rust
ring. The spinning bands, the vortices and the storm rings stay as they are.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.88
CREAM = "rgb:FFE5BF"
SLATE_D = "rgb:3C4650"


def cloud(r, seed):
    """A soft cloud clump: a few merged blobs."""
    parts = [vm.ellipsoid(r, r * 0.85, r, 14, 9)]
    for k in range(4):
        a = seed * 1.7 + k * 1.6
        c = Vector((math.cos(a) * r * 0.6, math.sin(a * 1.3) * r * 0.25 + r * 0.1, math.sin(a) * r * 0.55))
        rr = r * (0.55 + 0.1 * (k % 2))
        parts.append(vm.moved(vm.ellipsoid(rr, rr * 0.85, rr, 12, 8), tr(*c)))
    return vm.merge(*parts)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    keep = ["0/2/5/%d/0" % i for i in range(1, 5)] + ["0/2/5/6"]
    keep += ["0/2/18/%d/%d" % (i, k) for i in range(3) for k in range(4)]
    keep += ["0/2/3/1/0/0", "0/2/3/1/0/1", "0/2/4/1/0/0", "0/2/4/1/0/1"]
    kk.keep_paths(b, *keep)

    # --- legs: pale suit, slate knee pads and side stripes, boots.
    lg = kk.legs(b, HIP, 0.18, role="hull+ink", boot="trim+ink", bulk=1.0, boot_top=0.3, knee_pad="trim+ink")
    for name, (thigh, shin, knee) in lg.items():
        side = 1.0 if name == "leg_l" else -1.0
        b.add(vm.rbox(0.02, 0.32, 0.05, 0.3), "trim", thigh, at=name, local=tr(0.095 * side, -0.2, 0))

    # --- pelvis and torso.
    b.add(vm.loft([(-0.11, 0.19, 0.14, 2.6), (0.0, 0.22, 0.16, 2.8), (0.1, 0.225, 0.165, 2.8)], 22, cap0=0.4, cap1=None),
          "trim+ink", hips, at="hips")
    rings = [(0.06, 0.21, 0.15, 2.8), (0.2, 0.215, 0.152, 2.8), (0.38, 0.25, 0.17, 3.0), (0.54, 0.265, 0.178, 3.0),
             (0.64, 0.25, 0.168, 2.8), (0.72, 0.17, 0.12, 2.4)]
    body = vm.split(torso, hips, 0.1, 0.14)
    b.add(vm.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", body, at="torso")
    # Slate side panels and waist.
    for sx in (-1.0, 1.0):
        kk.strap(b, rings, (0.22 * sx, 0.56), (0.2 * sx, 0.08), "trim", body, "torso", width=0.07, thick=0.012, lift=0.002)
    b.add(vm.band(0.06, 0.14, 0.215, 0.155, 2.8, 0.02), "trim", body, at="torso")
    # Chest rig: straps, the glowing barometer plate, team band.
    for sx in (-1.0, 1.0):
        kk.strap(b, rings, (0.12 * sx, 0.68), (0.1 * sx, 0.36), SLATE_D, torso, "torso", width=0.035, thick=0.014)
    b.add(vm.rbox(0.31, 0.23, 0.04, 0.3), SLATE_D + "+ink", torso, at="torso", local=tr(0, 0.46, 0.18))
    b.add(vm.rbox(0.26, 0.18, 0.03, 0.3), "tint", torso, at="torso", local=tr(0, 0.46, 0.198), ao=False)
    for k in range(3):
        b.add(vm.rbox(0.2, 0.012, 0.01, 0.3), SLATE_D, torso, at="torso", local=tr(0, 0.41 + k * 0.05, 0.215))
    b.add(vm.band(0.6, 0.65, 0.262, 0.176, 3.0, 0.03), "team", torso, at="torso")
    b.add(vm.loft([(0.7, 0.16, 0.16, 2.0), (0.78, 0.18, 0.18, 2.0), (0.8, 0.17, 0.17, 2.0)], 24, cap0=None, cap1=None),
          "trim+ink", torso, at="torso")

    # --- cloud cloak: each clump rides its own node.
    for i in range(9):
        name = "_puffs[%d]" % i
        n = b.node(b.path(name))
        r = n["aabb"][3] * 0.5
        b.add(cloud(r * 1.05, i), CREAM, b.bone(name), at=name, ao=False)

    # --- arms: pale sleeves, slate cuffs, gloves cupped round the vortex.
    # Rigid arms: the kept vortex rides the hand nodes, so the cupped hands must too.
    arms = kk.sleeves(b, 0.58, 0.14, role="hull+ink", bulk=1.05, cuff="trim", cuff_at=0.84, rigid=True)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        b.add(vm.torus(0.07, 0.014, 18, 6), "trim", el, at=name, local=tr(0, -0.28, 0))
        hy = kk.local_y(b, name, hand)
        hb = b.bone(hand)
        # Open glove: a palm cupped under, fingers curled round the vortex.
        b.add(vm.loft([(hy + 0.06, 0.05, 0.055, 2.4), (hy + 0.01, 0.06, 0.06, 2.6), (hy - 0.03, 0.055, 0.05, 2.6)], 14,
                      cap0=None, cap1=0.4), "trim+ink", hb, at=name)
        for k in range(3):
            a = -30 + k * 30
            b.add(vm.tube([(0, 0, 0), (0, -0.05, 0.02), (0, -0.09, 0.0)], 0.014, 6), "trim", hb, at=name,
                  local=tr(0, hy - 0.02, 0) @ rot(y=a + (0 if side > 0 else 180)) @ tr(0, 0, 0.04))

    # --- head: banded storm world, raised cloud belts, the great spot.
    b.add(vm.ellipsoid(0.25, 0.25, 0.25, 32, 18), "trim+ink", head, at="head")
    for y, k in ((0.02, 0), (0.12, 1), (-0.17, 2)):
        r = math.sqrt(max(0.0, 0.25 ** 2 - y * y))
        b.add(vm.torus(r, 0.018, 40, 6, 1.6), SLATE_D if k != 1 else "hull", head, at="head", local=tr(0, y, 0))
    b.add(vm.ellipsoid(0.07, 0.07, 0.07, 16, 10), "var:_spot_mat", head, at="head",
          local=tr(0.06, -0.08, 0.2) @ vm.scl(1.4, 0.9, 0.6), ao=False)
