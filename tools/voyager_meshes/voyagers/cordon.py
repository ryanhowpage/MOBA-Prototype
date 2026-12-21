"""Cordon, Warden (Halcyon): the tallest warden, behind a riot shield.

Pale Halcyon armor over a slate undersuit: a plated vest with side straps,
belt pouches and the team belt; rounded pauldrons; knee and elbow pads,
armored boots and gloves; a full helmet with a brow ridge, a chin guard and
a single glowing visor line in a dark slot. The riot shield is nearly as
tall as the body: a rounded slab with a raised rim, a viewport strip, the
tint bar, rivets and a grip on the back, a tether reel on its rim, and the
hard-light outline (its own node, so it grows on a cast) round it.
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

DARK = "rgb:242A33"
STRAP = "rgb:39414C"


def rounded_rect(w, h, c, z=0.0, steps=4):
    pts = []
    corners = [(w / 2 - c, h / 2 - c), (-w / 2 + c, h / 2 - c), (-w / 2 + c, -h / 2 + c), (w / 2 - c, -h / 2 + c)]
    for i, (cx, cy) in enumerate(corners):
        for s in range(steps + 1):
            a = math.pi * 0.5 * (i + s / steps)
            pts.append((cx + c * math.cos(a), cy + c * math.sin(a), z))
    return pts


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    shield = b.bone("_shield")
    light = b.bone("_light")
    waist = vm.split(torso, hips, 0.14, 0.14)

    # --- legs: slate undersuit, hull thigh plates, knee pads, armored boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 1.02, 0.15, "trim+ink", "hull+ink", knee_role="hull+ink", d=0.16,
                            boot_h=0.3, toe=0.06, cuff_role="trim")
        b.add(vm.loft([(-0.06, 0.09, 0.096, 2.6, 0.0, 0.008), (-0.38, 0.08, 0.086, 2.6, 0.0, 0.01)], 18, cap0=0.3,
                      cap1=0.3), "hull+ink", thigh, at=name)
        b.add(vm.rbox(0.07, 0.05, 0.03, 0.35), DARK, shin, at=name, local=tr(0, -0.51, 0.105))
        b.add(vm.band(-0.86, -0.83, 0.082, 0.1, 2.6, 0.012), STRAP, shin, at=name)

    # --- hips and torso: undersuit, plated vest, belt with pouches.
    b.add(vm.loft([(-0.12, 0.16, 0.12, 2.8), (0.0, 0.2, 0.14, 3.0), (0.14, 0.2, 0.14, 3.0)], 22, cap0=0.3, cap1=None),
          "trim+ink", hips, at="hips")
    tor = [(0.12, 0.2, 0.135, 3.0), (0.3, 0.205, 0.14, 3.0), (0.5, 0.225, 0.15, 3.2), (0.68, 0.225, 0.15, 3.2),
           (0.78, 0.17, 0.12, 2.6)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.3), "trim+ink", waist, at="torso")
    vest = [(0.33, 0.218, 0.152, 3.4), (0.5, 0.237, 0.163, 3.6), (0.7, 0.235, 0.16, 3.6), (0.76, 0.2, 0.14, 3.0)]
    b.add(vm.loft(vest, 28, cap0=0.2, cap1=None), "hull+ink", torso, at="torso")
    # Vest seams, a chest plate and side straps.
    p, n = k.soft_point(0.237, 0.163, 3.6, 0.0, 0.58, lift=0.006)
    b.add(vm.rbox(0.26, 0.16, 0.03, 0.3), "hull+ink", torso, at="torso", local=tr(p.x, p.y, p.z) @ rot(x=-3))
    b.add(vm.rbox(0.12, 0.03, 0.02, 0.3), "tint", torso, at="torso", local=tr(0, 0.61, p.z + 0.018), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.05, 0.22, 0.32, 0.3), STRAP, torso, at="torso", local=tr(0.225 * sx, 0.44, 0))
        b.add(vm.rbox(0.03, 0.06, 0.06, 0.3), "trim", torso, at="torso", local=tr(0.25 * sx, 0.44, 0.1))
    b.add(vm.band(0.3, 0.35, 0.225, 0.158, 3.0, 0.03), "team", waist, at="torso")
    for sx in (-1.0, 1.0):
        for x in (0.09, 0.17):
            b.add(vm.rbox(0.065, 0.08, 0.045, 0.35), STRAP, hips, at="torso", local=tr(x * sx, 0.255, 0.155))
            b.add(vm.rbox(0.068, 0.025, 0.05, 0.35), DARK, hips, at="torso", local=tr(x * sx, 0.29, 0.157))
    # Back plate with a strap cross.
    b.add(vm.rbox(0.3, 0.3, 0.04, 0.3), "hull+ink", torso, at="torso", local=tr(0, 0.56, -0.16))
    b.add(vm.loft([(0.74, 0.13, 0.11, 2.4), (0.82, 0.1, 0.09, 2.2), (0.86, 0.09, 0.08, 2.2)], 18, cap0=None, cap1=0.0),
          "trim+ink", torso, at="torso")

    # --- arms: pauldrons, undersuit sleeves, elbow pads, forearm guards.
    # The left fist grips the riot shield's handle, just behind its back
    # face, so nothing pokes out the front; the shield is its own node, so
    # that arm stays straight (no elbow bend) and keeps its fist when the
    # shield is planted or thrown.
    shield_end = k.arm_reach(b, "arm_l", "_shield", -0.09)
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        reach = shield_end if side > 0 else None
        upper, fore, elbow = k.sleeve(b, name, 0.62, 0.11, "trim+ink", rigid=side > 0, end=reach)
        b.add(vm.ellipsoid(0.115, 0.09, 0.15, 18, 10), "hull+ink", upper, at=name, local=tr(0.02 * side, 0.03, 0))
        b.add(vm.loft([(-0.04, 0.1, 0.13, 2.6), (-0.1, 0.095, 0.12, 2.6)], 18, cap0=None, cap1=None), "hull", upper,
              at=name, local=tr(0.02 * side, 0, 0))
        b.add(vm.ellipsoid(0.055, 0.06, 0.045, 12, 8), "hull+ink", fore, at=name, local=tr(0, -0.3, -0.045))
        guard_end = reach - 0.01 if reach is not None else 0.54
        b.add(vm.loft([(-0.37, 0.062, 0.064, 2.6), (-guard_end, 0.06, 0.062, 2.6)], 16, cap0=0.3, cap1=0.3),
              "hull+ink", fore, at=name)
        if reach is None:
            k.glove(b, name, hand, side, fore, "trim+ink", r=0.05)
        else:
            b.add(vm.ellipsoid(0.05, 0.06, 0.05, 14, 8), "trim+ink", fore, at=name, local=tr(0, -reach - 0.01, 0))

    # --- helmet: dome, brow ridge, dark visor slot with the glowing line.
    b.add(vm.ellipsoid(0.15, 0.16, 0.16, 26, 14), "hull+ink", head, at="head", local=tr(0, 0.01, -0.005))
    b.add(vm.sphere_patch(0.158, -70, 70, -16, 12, 18, 4, ry=0.168, rz=0.168, center=(0, 0.01, -0.005)), DARK, head,
          at="head")
    b.add(vm.sphere_patch(0.164, -58, 58, -4, 4, 16, 2, ry=0.172, rz=0.174, center=(0, 0.01, -0.005)), "core", head,
          at="head", ao=False)
    brow = []
    for j in range(13):
        a = math.radians(vm.lerp(-80, 80, j / 12.0))
        brow.append((0.162 * math.sin(a), 0.045, 0.166 * math.cos(a) - 0.005))
    b.add(vm.tube(brow, 0.018, 8), "hull+ink", head, at="head")
    # Chin guard and cheek plates.
    b.add(vm.sphere_patch(0.162, -75, 75, -60, -18, 18, 4, ry=0.168, rz=0.17, center=(0, 0.01, -0.005)), "hull+ink",
          head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.04, 0.02, 14, 0.005), "trim", head, at="head",
              local=tr(0.148 * sx, -0.01, -0.01) @ rot(z=-90 * sx))
    b.add(vm.rbox(0.04, 0.06, 0.24, 0.4), "trim", head, at="head", local=tr(0, 0.165, -0.02))

    # --- the riot shield (face toward +Z, its own node).
    out = rounded_rect(0.62, 1.55, 0.08)
    b.add(vm.slab([(x, y) for x, y, _ in out], 0.07, 0.018), "hull+ink", shield, at="_shield", ao=False)
    b.add(vm.tube(rounded_rect(0.58, 1.51, 0.07, z=0.035) + [rounded_rect(0.58, 1.51, 0.07, z=0.035)[0]], 0.02, 8),
          "trim", shield, at="_shield")
    b.add(vm.rbox(0.4, 0.075, 0.025, 0.4), "tint", shield, at="_shield", local=tr(0, 0.35, 0.045), ao=False)
    b.add(vm.rbox(0.36, 0.09, 0.02, 0.4), DARK, shield, at="_shield", local=tr(0, 0.55, 0.04))
    b.add(vm.rbox(0.03, 0.9, 0.02, 0.4), "trim", shield, at="_shield", local=tr(0, -0.22, 0.042))
    for x, y in ((-0.24, 0.68), (0.24, 0.68), (-0.24, -0.68), (0.24, -0.68), (-0.24, 0.0), (0.24, 0.0)):
        b.add(vm.ellipsoid(0.018, 0.018, 0.012, 8, 6), DARK, shield, at="_shield", local=tr(x, y, 0.042))
    b.add(vm.rbox(0.07, 0.3, 0.07, 0.35), DARK, shield, at="_shield", local=tr(0, 0.05, -0.07))
    # Tether reel on the right rim.
    b.add(vm.cylinder(0.1, 0.1, 0.09, 18, 0.01), "trim+ink", shield, at="_shield", local=tr(0.29, 0.45, 0) @ rot(z=-90))
    b.add(vm.torus(0.075, 0.016, 18, 6), "tint", shield, at="_shield", local=tr(0.385, 0.45, 0) @ rot(z=90), ao=False)
    b.add(vm.cylinder(0.025, 0.025, 0.03, 10, 0.004), DARK, shield, at="_shield", local=tr(0.38, 0.45, 0) @ rot(z=-90))
    # Hard-light outline (scales with its node).
    rim = rounded_rect(0.7, 1.62, 0.06)
    b.add(vm.tube(rim + [rim[0]], 0.02, 8), "var:_light_mat", light, at="_light", ao=False)
