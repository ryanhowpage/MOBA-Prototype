"""Cadence, Enchanter (Halcyon): the signal-keeper.

A slender figure in pale, softly lit Halcyon plating: a cinched plated
bodice with a collar, the team belt and a glowing tuning-fork emblem;
speaker-cone shoulder caps; slim plated limbs, knee plates and heeled
boots; a smooth helm face with the glowing eye band, ear discs and the
crescent receiver with its two horns; a skirt of eight blade-shaped tuning
fins, each with a glowing spine; a glowing orb in the right palm; and the
lyre antenna in the left hand: two curved horns with team tips, a yoke and a
crossbar (the strings and carrier-wave rings stay the model's own parts).
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

DARK = "rgb:28303A"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    lyre = b.bone("_lyre")
    for i in range(4):
        b.keep_part("_strings[%d]" % i)
    for i in range(3):
        b.keep_part("_waves[%d]" % i)
    waist = vm.split(torso, hips, 0.14, 0.12)

    # --- legs: slim plated legs, knee plates, heeled boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 1.0, 0.115, "hull+ink", "trim+ink", knee_role="trim", d=0.12, boot_h=0.3,
                            toe=0.04, cuff_role="tint")
        b.add(vm.loft([(-0.08, 0.066, 0.07, 2.4, 0.0, 0.006), (-0.36, 0.058, 0.062, 2.4, 0.0, 0.008)], 16, cap0=0.3,
                      cap1=0.3), "hull", thigh, at=name)
        b.add(vm.rbox(0.04, 0.07, 0.06, 0.4), "trim", shin, at=name, local=tr(0, -0.955, -0.05))

    # --- pelvis and the skirt of tuning fins.
    b.add(vm.loft([(-0.1, 0.13, 0.1, 2.6), (0.02, 0.165, 0.115, 2.8), (0.14, 0.16, 0.11, 2.8)], 22, cap0=0.4, cap1=None),
          "trim+ink", hips, at="hips")
    for i in range(8):
        name = "_fins[%d]" % i
        fin = b.bone(name)
        blade = [(-0.05, 0.21), (0.05, 0.21), (0.062, 0.0), (0.035, -0.19), (0.0, -0.225), (-0.035, -0.19), (-0.062, 0.0)]
        b.add(vm.slab(blade, 0.024, 0.008), "hull+ink", fin, at=name)
        b.add(vm.slab([(-0.012, 0.19), (0.012, 0.19), (0.012, -0.17), (0.0, -0.19), (-0.012, -0.17)], 0.03, 0.004),
              "tint", fin, at=name, ao=False)
        b.add(vm.rbox(0.1, 0.03, 0.03, 0.3), "trim", fin, at=name, local=tr(0, 0.2, 0))

    # --- bodice: slim plated torso, cinched waist, collar.
    tor = [(0.12, 0.14, 0.1, 2.6), (0.28, 0.15, 0.1, 2.8), (0.4, 0.17, 0.11, 3.0), (0.52, 0.185, 0.12, 3.0),
           (0.62, 0.18, 0.115, 3.0), (0.69, 0.13, 0.09, 2.4)]
    b.add(vm.loft(tor, 26, cap0=None, cap1=0.35), "hull+ink", waist, at="torso")
    b.add(vm.band(0.28, 0.32, 0.162, 0.112, 2.8, 0.025), "team", waist, at="torso")
    # Tuning-fork emblem on the chest (glowing).
    p, n = k.soft_point(0.18, 0.12, 3.0, 0.0, 0.42, lift=0.004)
    fork = vm.merge(vm.rbox(0.03, 0.12, 0.02, 0.4), vm.moved(vm.rbox(0.11, 0.025, 0.02, 0.4), tr(0, 0.06, 0)),
                    vm.moved(vm.rbox(0.025, 0.14, 0.02, 0.4), tr(-0.045, 0.13, 0)),
                    vm.moved(vm.rbox(0.025, 0.14, 0.02, 0.4), tr(0.045, 0.13, 0)))
    b.add(fork, "tint", torso, at="torso", local=tr(p.x, p.y - 0.06, p.z + 0.004), ao=False)
    # Breastplate overlay with a trim edge, and a segmented midriff.
    b.add(vm.loft([(0.42, 0.178, 0.122, 3.0, 0.0, 0.004), (0.52, 0.192, 0.128, 3.0, 0.0, 0.004),
                   (0.62, 0.187, 0.122, 3.0, 0.0, 0.003), (0.66, 0.16, 0.11, 2.8)], 26, cap0=None, cap1=None),
          "hull+ink", torso, at="torso")
    b.add(vm.band(0.405, 0.43, 0.18, 0.124, 3.0, 0.015), "trim", torso, at="torso")
    for y in (0.17, 0.215):
        b.add(vm.band(y, y + 0.022, 0.148, 0.104, 2.7, 0.012), "trim", waist, at="torso")
    # Plate seams down the sides and a collar ring.
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(0.14 * sx, 0.33, 0.07), (0.16 * sx, 0.5, 0.08), (0.12 * sx, 0.64, 0.08)], 0.014, 6), "trim",
              torso, at="torso")
    b.add(vm.loft([(0.64, 0.1, 0.085, 2.2), (0.72, 0.075, 0.07, 2.2), (0.75, 0.07, 0.065, 2.2)], 18, cap0=None,
                  cap1=0.0), "trim+ink", torso, at="torso")

    # --- arms: slim plated sleeves, speaker-cone caps, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        # The left hand holds the lyre, whose strings and sound waves are kept
        # parts: a rigid arm keeps the sculpted lyre frame with them.
        upper, fore, elbow = k.sleeve(b, name, 0.6, 0.085, "hull+ink", rigid=side > 0)
        cone = vm.lathe([(0.03, 0.0), (0.075, 0.035), (0.085, 0.06)], 18, cap0=True, cap1=False)
        b.add(cone, "trim+ink", upper, at=name, local=tr(0.01 * side, 0.0, 0) @ rot(z=-90 * side))
        b.add(vm.torus(0.068, 0.011, 18, 6), "tint", upper, at=name,
              local=tr(0.065 * side, 0.0, 0) @ rot(z=-90 * side), ao=False)
        b.add(vm.ellipsoid(0.03, 0.03, 0.03, 10, 6), DARK, upper, at="arm_l" if side > 0 else "arm_r",
              local=tr(0.045 * side, 0.0, 0))
        b.add(vm.loft([(-0.36, 0.05, 0.052, 2.6), (-0.46, 0.054, 0.056, 2.6), (-0.56, 0.05, 0.05, 2.6)], 16,
                      cap0=0.3, cap1=0.3), "hull+ink", fore, at=name)
        b.add(vm.band(-0.48, -0.455, 0.056, 0.058, 2.6, 0.01), "tint", fore, at=name, ao=False)
        b.add(vm.ellipsoid(0.04, 0.045, 0.035, 10, 6), "trim", fore, at=name, local=tr(0, -0.29, -0.035))
        b.add(vm.loft([(-0.04, 0.05, 0.05, 2.4), (-0.16, 0.048, 0.048, 2.4)], 16, cap0=None, cap1=0.3), "hull",
              upper, at=name)
        k.glove(b, name, hand, side, fore, "trim+ink", r=0.042)
    hr = b.bone("hand_r")
    b.add(vm.ellipsoid(0.06, 0.06, 0.06, 14, 8), "var:_hand_mat", hr, at="hand_r", local=tr(0, -0.05, 0.03), ao=False)

    # --- head: a smooth helm face, eye band, ear discs, crescent receiver.
    b.add(vm.ellipsoid(0.118, 0.14, 0.125, 24, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.126, -55, 55, -4, 9, 16, 2, ry=0.146, rz=0.132), "core", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.124, -60, 60, 10, 50, 16, 4, ry=0.146, rz=0.131), "trim", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.035, 0.025, 14, 0.006), "trim+ink", head, at="head",
              local=tr(0.112 * sx, -0.01, 0) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.02, 0.02, 0.01, 10, 0.003), "tint", head, at="head",
              local=tr(0.137 * sx, -0.01, 0) @ rot(z=-90 * sx), ao=False)
    b.add(vm.loft([(-0.18, 0.06, 0.055, 2.2), (-0.12, 0.08, 0.07, 2.2)], 16, cap0=None, cap1=None), "trim", head, at="head")
    # Crescent receiver and its horns, in the model's crown glow.
    arc = []
    for j in range(17):
        a = math.radians(vm.lerp(-150, 150, j / 16.0))
        arc.append((0.175 * math.sin(a), 0.0, -0.175 * math.cos(a) * 0.6))
    b.add(vm.tube(arc, 0.016, 8), "var:_crown_mat", head, at="head", local=tr(0, 0.12, -0.03) @ rot(x=-25), ao=False)
    for sx in (-1.0, 1.0):
        horn = vm.slab([(-0.022, 0.0), (0.022, 0.0), (0.006, 0.17), (-0.004, 0.17)], 0.024, 0.006)
        b.add(horn, "var:_crown_mat", head, at="head", local=tr(0.165 * sx, 0.14, -0.03) @ rot(z=-25 * sx), ao=False)

    # --- the lyre antenna (in the lyre's space: base at 0, top at +0.5).
    for sx in (-1.0, 1.0):
        horn = []
        for j in range(9):
            t = j / 8.0
            horn.append((sx * (0.06 + 0.14 * math.sin(t * math.pi * 0.62) - 0.02 * t), 0.02 + 0.5 * t, 0.0))
        b.add(vm.tube(horn, 0.018, 8), "tint", lyre, at="_lyre", ao=False)
        b.add(vm.ellipsoid(0.042, 0.042, 0.042, 12, 8), "team", lyre, at="_lyre", local=tr(*horn[-1]))
    b.add(vm.rbox(0.22, 0.065, 0.07, 0.4), "trim+ink", lyre, at="_lyre", local=tr(0, 0.02, 0))
    b.add(vm.rbox(0.34, 0.025, 0.035, 0.4), "tint", lyre, at="_lyre", local=tr(0, 0.46, 0), ao=False)
    for x in (-0.075, -0.025, 0.025, 0.075):
        b.add(vm.ellipsoid(0.01, 0.01, 0.012, 6, 6), "trim", lyre, at="_lyre", local=tr(x, 0.05, 0.03))
    b.add(vm.cylinder(0.022, 0.022, 0.1, 10, 0.004), "trim", lyre, at="_lyre", local=tr(0, -0.1, 0))
