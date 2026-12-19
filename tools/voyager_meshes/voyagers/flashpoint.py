"""Flashpoint, Mage (Kestrel reactor crew): a squat tech in a padded heat suit.

A round, quilted heat suit (padded ribs round the belly, a chest panel with
gauges), the team belt; a padded hood helmet with a scorched visor band and
one bright slit; two tall exhaust stacks on the back with heat-sink fins,
clamps and glowing mouths (the flame jets stay as they are); padded arms
with heavy cuffed mitts; padded legs and boots. The plasma ball and its
halo ride their own nodes at the chest.
"""

import math

import vm
from vm import rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.82
DARK = "rgb:2B2522"
SOOT = "rgb:3A302A"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    kk.keep_paths(b, "0/2/9/0", "0/2/12/0")

    # --- legs: padded, quilt rings, boots.
    lg = kk.legs(b, HIP, 0.19, role="hull+ink", boot="trim+ink", bulk=1.12, boot_top=0.3, toe=1.05)
    for name, (thigh, shin, knee) in lg.items():
        for y in (-0.12, -0.24):
            b.add(vm.torus(0.108, 0.014, 20, 6), "hull", thigh, at=name, local=tr(0, y, 0))
        b.add(vm.ellipsoid(0.09, 0.09, 0.06, 14, 8), "trim+ink", knee, at=name, local=tr(0, -0.41, 0.085))

    # --- pelvis and the round padded body.
    b.add(vm.loft([(-0.12, 0.2, 0.16, 2.6), (0.0, 0.25, 0.2, 2.6), (0.1, 0.27, 0.22, 2.6)], 24, cap0=0.4, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.08, 0.27, 0.23, 2.2), (0.2, 0.34, 0.28, 2.2), (0.36, 0.39, 0.32, 2.2), (0.5, 0.395, 0.325, 2.2),
             (0.64, 0.36, 0.3, 2.2), (0.76, 0.27, 0.23, 2.2), (0.84, 0.15, 0.13, 2.0)]
    body = vm.split(torso, hips, 0.12, 0.16)
    b.add(vm.loft(rings, 36, cap0=0.2, cap1=0.2), "hull+ink", body, at="torso")
    # Quilt ribs round the belly and chest.
    for y in (0.36, 0.46, 0.56, 0.66):
        rx, rz, n = kk.section_at(rings, y)
        b.add(vm.torus(1.0, 0.035, 48, 6, 0.4), SOOT, body, at="torso", local=tr(0, y, 0) @ vm.scl(rx, 1.0, rz))
    # Team belt round the waist.
    b.add(vm.band(0.22, 0.28, 0.375, 0.31, 2.2, 0.035, segs=40), "team", body, at="torso")
    # Chest panel with two gauges (off to the side, the plasma sits center).
    for sx in (-1.0, 1.0):
        p, nn = kk.on_section(*kk.section_at(rings, 0.58), 0.2 * sx, 0.58, lift=0.008)
        b.add(vm.cylinder(0.04, 0.04, 0.02, 16, 0.004), DARK, torso, at="torso", local=tr(*p) @ kk.facing(nn) @ rot(x=90))
        b.add(vm.cylinder(0.03, 0.03, 0.01, 16, 0.002), "rgb:EDE3C8", torso, at="torso",
              local=tr(*(p + nn * 0.012)) @ kk.facing(nn) @ rot(x=90), ao=False)
        b.add(vm.rbox(0.006, 0.026, 0.006, 0.3), "core", torso, at="torso",
              local=tr(*(p + nn * 0.02)) @ kk.facing(nn) @ rot(z=35 * sx), ao=False)
    # Back plate the stacks bolt to.
    b.add(vm.rbox(0.42, 0.42, 0.06, 0.3), "trim+ink", torso, at="torso", local=tr(0, 0.55, -0.3) @ rot(x=-8))

    # --- exhaust stacks with heat-sink fins and glowing mouths.
    for sx in (-1.0, 1.0):
        place = tr(0.16 * sx, 0.85, -0.28) @ rot(x=-8)
        stack = [(-0.375, 0.1, 0.1, 2.0), (0.3, 0.085, 0.085, 2.0), (0.345, 0.095, 0.095, 2.0), (0.375, 0.092, 0.092, 2.0)]
        b.add(vm.loft(stack, 20, cap0=0.0, cap1=None), "hull+ink+metal", torso, at="torso", local=place)
        b.add(vm.loft([(0.37, 0.07, 0.07, 2.0), (0.39, 0.07, 0.07, 2.0)], 20, cap0=0.0, cap1=0.0), "var:_vent_mat",
              torso, at="torso", local=place, ao=False)
        for k in range(5):
            y = -0.2 + k * 0.08
            b.add(vm.torus(0.11, 0.012, 24, 6, 0.8), DARK, torso, at="torso", local=place @ tr(0, y, 0))
        b.add(vm.band(0.23, 0.27, 0.098, 0.098, 2.0, 0.012), SOOT, torso, at="torso", local=place)

    # --- arms: padded sleeves, quilt rings, cuffed mitts.
    def shoulder(b, name, side, upper):
        b.add(vm.ellipsoid(0.12, 0.1, 0.12, 16, 10), "hull+ink", upper, at=name, local=tr(0.0, -0.02, 0))
    arms = kk.sleeves(b, 0.5, 0.16, role="hull+ink", bulk=1.15, shoulder=shoulder)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        b.add(vm.torus(0.09, 0.014, 18, 6), SOOT, el, at=name, local=tr(0, -0.24, 0))
        b.add(vm.band(-0.48, -0.4, 0.1, 0.1, 2.2, 0.02), "trim+ink", fore, at=name)
        hy = kk.local_y(b, name, hand)
        mitt = [(hy + 0.05, 0.07, 0.072, 2.4), (hy, 0.09, 0.095, 2.6), (hy - 0.06, 0.085, 0.09, 2.6), (hy - 0.1, 0.06, 0.07, 2.4)]
        b.add(vm.loft(mitt, 16, cap0=None, cap1=0.5), "trim+ink", fore, at=name)
        b.add(vm.loft([(0.0, 0.03, 0.03, 2.0), (-0.06, 0.026, 0.026, 2.0)], 10, cap0=0.5, cap1=0.7), "trim", fore, at=name,
              local=tr(-0.06 * side, hy, 0.05) @ rot(z=-30 * side, x=-20))

    # --- head: padded hood helmet, scorched visor band, bright slit.
    b.add(vm.ellipsoid(0.185, 0.18, 0.18, 26, 14), "hull+ink", head, at="head")
    b.add(vm.torus(0.178, 0.026, 32, 8, 0.9), DARK, head, at="head", local=tr(0, 0.02, 0))
    b.add(vm.sphere_patch(0.212, -28, 28, 1, 9, 10, 2, center=(0, 0.0, 0)), "core", head, at="head", ao=False)
    for y in (0.09, 0.14):
        b.add(vm.torus(math.sqrt(max(0.0, 0.18 ** 2 - y * y)) + 0.003, 0.01, 28, 5), SOOT, head, at="head",
              local=tr(0, y, 0))
    b.add(vm.torus(0.15, 0.03, 28, 8, 0.8), "hull+ink", head, at="head", local=tr(0, -0.15, 0))

    # --- plasma and halo.
    b.add(vm.ellipsoid(0.13, 0.13, 0.13, 20, 12), "var:_ball_mat", b.bone("_ball"), at="_ball", ao=False)
    b.add(vm.torus(0.185, 0.016, 32, 6), "tint", b.bone("_halo"), at="_halo", ao=False)
