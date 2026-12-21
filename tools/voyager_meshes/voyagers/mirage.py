"""Mirage, Enchanter (Drifters): a desert relay keeper.

A pointed sand-brown hood with a dark face opening and the lilac glass veil
over it; a shoulder capelet; a wrapped over-robe with crossed straps and a
big gold clasp; a tint sash tied at the waist with long tails streaming
behind; a long robe skirt with soft folds and the team hem; bell sleeves
over light under-sleeves, wrapped hands; leggings and wrapped desert boots
showing under the hem. In her left hand, the heat lantern: a gold cage
round the glowing globe on a short rod. The two shimmer copies at her
sides stay the model's own glass parts.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

SAND = "rgb:6B5242"
SAND_LT = "rgb:8A6D55"
SAND_DK = "rgb:4A382D"
GOLD = "rgb:E0B866+metal"
FACE = "rgb:1C1620"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    robe = b.bone("robe")
    sash = b.bone("_sash")
    lantern = b.bone("_lantern")
    for p in ("1/0", "1/1", "1/2", "2/0", "2/1", "2/2"):
        b.keep_part(p)

    # --- legs: light leggings, wrapped desert boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 1.0, 0.1, role="hull+ink", boot=SAND_DK + "+ink", boot_top=0.26, boot_w=1.15)
        F.wraps(b, "trim", sh, name, -0.97, -0.76, 0.066, 0.07, count=4)

    # --- robe skirt with soft folds and the team hem (rides the robe pivot).
    skirt = [(0.06, 0.185, 0.14, 2.4), (-0.06, 0.215, 0.17, 2.3), (-0.3, 0.285, 0.245, 2.2),
             (-0.6, 0.37, 0.33, 2.1)]
    b.add(F.fold_loft(skirt, 40, folds=9, depth=0.016, cap0=0.2, cap1=0.0), SAND + "+ink", robe, at="robe")
    b.add(vm.band(-0.6, -0.545, 0.38, 0.34, 2.1, 0.03, 40), "team", robe, at="robe")
    b.add(vm.band(-0.5, -0.48, 0.355, 0.315, 2.1, 0.012, 40), SAND_DK, robe, at="robe")

    # --- over-robe on the chest.
    body = F.Section([(0.0, 0.17, 0.125, 2.6), (0.12, 0.18, 0.13, 2.7), (0.3, 0.195, 0.135, 2.9),
                      (0.48, 0.21, 0.14, 3.0), (0.6, 0.205, 0.135, 3.0), (0.69, 0.14, 0.11, 2.6)])
    b.add(body.loft(30, cap0=None, cap1=0.35), SAND + "+ink", vm.split(torso, hips, 0.08, 0.12), at="torso")
    # Crossed wrap straps.
    for sx in (-1.0, 1.0):
        pts, nrm = body.strap(F.polyline((0.15 * sx, 0.64), (-0.14 * sx, 0.2), 9), 0.05)
        b.add(vm.ribbon(pts, nrm, 0.055, 0.014), SAND_DK + "+ink", torso, at="torso")
    # Big gold clasp where they cross, with a lilac stone.
    p, n = body.point(0.0, 0.47, lift=0.012)
    b.add(vm.ellipsoid(0.06, 0.06, 0.028, 16, 8), GOLD + "+ink", torso, at="torso", local=F.at_surface(p, n))
    b.add(vm.ellipsoid(0.03, 0.03, 0.02, 12, 6), "var:_veil_mat", torso, at="torso", local=F.at_surface(p, n) @ tr(0, 0, 0.022), ao=False)
    # Tint sash round the waist, knotted at her left hip.
    b.add(vm.band(0.06, 0.15, 0.19, 0.145, 2.6, 0.03), "tint", vm.split(torso, hips, 0.08, 0.12), at="torso", ao=False)
    p, n = body.point(0.13, 0.11, lift=0.02)
    b.add(vm.ellipsoid(0.045, 0.04, 0.03, 12, 8), "tint", torso, at="torso", local=F.at_surface(p, n), ao=False)
    for k, dx in enumerate((0.0, 0.035)):
        tail = [p + Vector((dx, -0.02 - 0.09 * i, 0.02 + 0.006 * i)) for i in range(4)]
        b.add(vm.ribbon(tail, [Vector((0, 0, 1))] * 4, 0.04, 0.01, [0.045, 0.042, 0.038, 0.03]), "tint", hips,
              at="torso", ao=False)
    # Shoulder capelet with folds.
    cape = [(0.75, 0.11, 0.1, 2.2), (0.69, 0.2, 0.14, 2.4), (0.62, 0.255, 0.165, 2.5), (0.56, 0.268, 0.172, 2.5)]
    b.add(F.fold_loft(cape, 36, folds=10, depth=0.009, cap0=None, cap1=0.0), SAND_LT + "+ink", torso, at="torso")
    b.add(vm.band(0.555, 0.575, 0.272, 0.176, 2.5, 0.012, 36), SAND_DK, torso, at="torso")

    # --- the streaming sash behind (rides its own pivot).
    pts = [Vector((0.0, 0.03 - 0.07 * i, -0.012 - 0.002 * i)) for i in range(9)]
    widths = [vm.lerp(0.13, 0.1, i / 8.0) for i in range(9)]
    b.add(vm.ribbon(pts, [Vector((0, 0, -1))] * 9, 0.12, 0.016, widths), "tint", sash, at="_sash", ao=False)
    for k in range(5):
        x = -0.04 + k * 0.02
        b.add(vm.tube([(x, -0.53, -0.02), (x, -0.6, -0.022)], 0.007, 5), GOLD, sash, at="_sash")

    # --- arms: light under-sleeves, sand bell sleeves, wrapped hands.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.1, side, role="hull+ink", glove="rgb:C9A98A", elbows=(name != "arm_l"))
        bell = [(-0.24, 0.066, 0.064, 2.1), (-0.32, 0.08, 0.077, 2.1), (-0.46, 0.115, 0.108, 2.1),
                (-0.56, 0.135, 0.125, 2.1)]
        b.add(F.fold_loft(bell, 24, folds=6, depth=0.008, cap0=0.3, cap1=0.0), SAND + "+ink", elbow, at=name)
        b.add(vm.band(-0.26, -0.22, 0.07, 0.068, 2.1, 0.015), SAND_DK, elbow, at=name)
        b.add(vm.band(-0.565, -0.53, 0.138, 0.128, 2.1, 0.015, 24), SAND_DK, fore, at=name)
        F.wraps(b, SAND_DK, fore, name, hy + 0.03, hy + 0.1, 0.045, 0.042, count=2, thick=0.01)

    # --- hood: rounded crown pointing up and back, dark face, glass veil.
    b.add(vm.ellipsoid(0.165, 0.18, 0.185, 26, 16), SAND + "+ink", head, at="head", local=tr(0, 0.01, -0.025))
    peak = [(0.08, 0.15, 0.16, 2.0, 0.0, -0.04), (0.17, 0.115, 0.12, 2.0, 0.0, -0.075), (0.27, 0.06, 0.065, 2.0, 0.0, -0.12),
            (0.35, 0.02, 0.022, 2.0, 0.0, -0.16)]
    b.add(vm.loft(peak, 20, cap0=None, cap1=0.6), SAND + "+ink", head, at="head")
    b.add(vm.sphere_patch(0.168, -56, 56, -46, 40, 18, 10, ry=0.183, rz=0.188, center=(0, 0.01, -0.02)), FACE, head,
          at="head", ao=False)
    rim = []
    for k in range(37):
        a = 2.0 * math.pi * k / 36
        yaw = math.radians(58 * math.cos(a))
        pitch = math.radians(-3 + 44 * math.sin(a))
        rim.append((0.172 * math.cos(pitch) * math.sin(yaw), 0.01 + 0.187 * math.sin(pitch),
                    -0.02 + 0.192 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.022, 8), SAND_LT + "+ink", head, at="head")
    # Glass veil over the lower face, two glints of eyes above it.
    veil = vm.slab([(-0.1, 0.0), (0.1, 0.0), (0.095, -0.12), (0.05, -0.2), (0.0, -0.23), (-0.05, -0.2), (-0.095, -0.12)],
                   0.012, 0.004)
    veil = vm.deform(veil, lambda co: Vector((co.x, co.y, co.z - 2.2 * co.x * co.x)))
    b.add(veil, "var:_veil_mat", head, at="head", local=tr(0, 0.05, 0.205) @ rot(x=8), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.022, 0.012, 0.01, 10, 6), "var:_veil_mat", head, at="head",
              local=tr(0.056 * sx, 0.085, 0.15) @ rot(y=20 * sx, x=-22), ao=False)
    # Gold veil chain across the brow.
    brow = [(0.18 * math.cos(math.radians(11)) * math.sin(math.radians(a)), 0.01 + 0.19 * math.sin(math.radians(11)),
             -0.02 + 0.198 * math.cos(math.radians(11)) * math.cos(math.radians(a))) for a in range(-52, 53, 8)]
    b.add(vm.tube(brow, 0.008, 6), GOLD, head, at="head")

    # --- the heat lantern (its own pivot under the left hand).
    b.add(vm.cylinder(0.014, 0.014, 0.13, 8, 0.004), GOLD, lantern, at="_lantern", local=tr(0, -0.13, 0))
    b.add(vm.ellipsoid(0.075, 0.075, 0.075, 18, 12), "var:_lantern_mat", lantern, at="_lantern", local=tr(0, -0.2, 0), ao=False)
    b.add(vm.cylinder(0.05, 0.03, 0.04, 14, 0.006), GOLD + "+ink", lantern, at="_lantern", local=tr(0, -0.135, 0))
    b.add(vm.cylinder(0.03, 0.055, 0.035, 14, 0.006), GOLD + "+ink", lantern, at="_lantern", local=tr(0, -0.3, 0))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        rib = [(0.045 * math.sin(a), -0.13, 0.045 * math.cos(a)), (0.088 * math.sin(a), -0.2, 0.088 * math.cos(a)),
               (0.05 * math.sin(a), -0.27, 0.05 * math.cos(a))]
        b.add(vm.tube(rib, 0.008, 6), GOLD, lantern, at="_lantern")
    b.add(vm.torus(0.088, 0.011, 24, 6), GOLD, lantern, at="_lantern", local=tr(0, -0.2, 0))
