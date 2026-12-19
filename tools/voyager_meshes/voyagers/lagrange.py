"""Lagrange, Engage/Tank (Castellan): a broad, squat station-keeper.

A stocky suit in Castellan olive: a wide padded torso with a slate chest
plate, the team bar and the still-point core in a bezel, a belt with side
vents and a back pack that carries two folded solar fins (frames with
glowing cell panels); thick legs with knee rolls and wide boots with a
running stripe; heavy mooring gauntlets; amber marker buoys riding both
shoulders (hull floats, lit cap bands, beacon lamps); a rounded helmet with a
wide wraparound visor band, a low crest and cheek guards; and the gyroscope
round the waist: a glowing hoop with four amber running lights and a slate
hoop crossed at an angle.
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

LAMP = "var:_lamp_mat"
GYRO = "var:_gyro_mat"
DARK = "rgb:1E2219"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    gyro = b.bone("_gyro")
    b.keep_part("_line")
    waist = vm.split(torso, hips, 0.14, 0.14)

    # --- legs: thick suit legs, knee rolls, wide boots with a stripe.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 0.86, 0.19, "hull+ink", "hull+ink", knee_role="trim+ink", d=0.2, boot_h=0.2,
                            toe=0.08, cuff_role="tint")
        b.add(vm.torus(0.092, 0.018, 18, 6), "trim", shin, at=name, local=tr(0, -0.4, 0.005))
        b.add(vm.torus(0.09, 0.016, 18, 6), "trim", shin, at=name, local=tr(0, -0.46, 0.005))
        b.add(vm.rbox(0.02, 0.06, 0.2, 0.4), "tint", shin, at=name, local=tr(0.11 if name == "leg_l" else -0.11, -0.8, 0.04),
              ao=False)

    # --- torso: wide padded suit, chest plate, team bar, core, belt.
    b.add(vm.loft([(-0.12, 0.24, 0.17, 3.0), (0.0, 0.28, 0.19, 3.2), (0.14, 0.28, 0.19, 3.2)], 26, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    tor = [(0.1, 0.28, 0.19, 3.2), (0.26, 0.3, 0.2, 3.4), (0.44, 0.32, 0.205, 3.6), (0.6, 0.31, 0.2, 3.4),
           (0.68, 0.24, 0.16, 2.8), (0.72, 0.15, 0.11, 2.4)]
    b.add(vm.loft(tor, 30, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    b.add(vm.rbox(0.5, 0.3, 0.07, 0.3), "trim+ink", torso, at="torso", local=tr(0, 0.3, 0.205))
    b.add(vm.rbox(0.53, 0.055, 0.08, 0.35), "team", torso, at="torso", local=tr(0, 0.45, 0.205))
    b.add(vm.torus(0.075, 0.018, 20, 6), "accent", torso, at="torso", local=tr(0, 0.29, 0.245) @ rot(x=90))
    b.add(vm.ellipsoid(0.062, 0.062, 0.04, 16, 8), "core", torso, at="torso", local=tr(0, 0.29, 0.25), ao=False)
    for sx in (-1.0, 1.0):
        for j in range(3):
            b.add(vm.rbox(0.1, 0.018, 0.02, 0.3), DARK, torso, at="torso", local=tr(0.17 * sx, 0.2 + j * 0.05, 0.245))
        # Side vents.
        b.add(vm.rbox(0.03, 0.16, 0.16, 0.3), "trim+ink", torso, at="torso", local=tr(0.31 * sx, 0.36, 0))
    b.add(vm.band(0.1, 0.15, 0.29, 0.2, 3.2, 0.03), "trim", waist, at="torso")
    # Back pack for the fins.
    b.add(vm.rbox(0.44, 0.4, 0.14, 0.3), "hull+ink", torso, at="torso", local=tr(0, 0.42, -0.24))
    b.add(vm.rbox(0.36, 0.06, 0.15, 0.3), "trim", torso, at="torso", local=tr(0, 0.28, -0.24))
    b.add(vm.loft([(0.66, 0.17, 0.13, 2.6), (0.74, 0.13, 0.11, 2.4), (0.78, 0.12, 0.1, 2.4)], 20, cap0=None, cap1=0.0),
          "trim+ink", torso, at="torso")

    # --- gyroscope (its own node; it spins and tips).
    b.add(vm.torus(0.495, 0.03, 48, 8), GYRO, gyro, at="_gyro", ao=False)
    b.add(vm.torus(0.52, 0.022, 48, 8), "trim+ink", gyro, at="_gyro", local=rot(z=18))
    for i in range(4):
        a = math.pi * 0.5 * i
        b.add(vm.rbox(0.07, 0.07, 0.07, 0.4), LAMP, gyro, at="_gyro",
              local=tr(math.cos(a) * 0.5, 0, math.sin(a) * 0.5) @ rot(y=-math.degrees(a)), ao=False)
        b.add(vm.rbox(0.04, 0.09, 0.04, 0.3), "trim", gyro, at="_gyro",
              local=rot(z=18) @ tr(math.cos(a + 0.785) * 0.52, 0, math.sin(a + 0.785) * 0.52))

    # --- folded solar fins.
    for i in range(2):
        name = "_fins[%d]" % i
        fin = b.bone(name)
        b.add(vm.rbox(0.045, 0.52, 0.28, 0.3), "hull+ink", fin, at=name, local=tr(0, 0.12, -0.08))
        b.add(vm.rbox(0.05, 0.44, 0.2, 0.25), "tint", fin, at=name, local=tr(0, 0.12, -0.1), ao=False)
        for y in (0.0, 0.12, 0.24):
            b.add(vm.rbox(0.056, 0.012, 0.21, 0.3), "trim", fin, at=name, local=tr(0, y + 0.06, -0.1))
        b.add(vm.rbox(0.056, 0.44, 0.012, 0.3), "trim", fin, at=name, local=tr(0, 0.12, -0.1))
        b.add(vm.cylinder(0.035, 0.035, 0.08, 12, 0.006), "trim+ink", fin, at=name, local=tr(-0.04, -0.14, -0.02) @ rot(z=-90))

    # --- arms: sleeves with an elbow roll, heavy gauntlets, buoys.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.62, 0.15, "hull+ink")
        b.add(vm.torus(0.072, 0.016, 18, 6), "trim", elbow, at=name, local=tr(0, -0.3, 0))
        hy = k.hand_y(b, name, hand)
        b.add(vm.loft([(hy + 0.14, 0.085, 0.085, 2.8), (hy + 0.08, 0.105, 0.105, 3.0)], 18, cap0=None, cap1=0.0),
              "trim+ink", fore, at=name)
        b.add(vm.band(hy + 0.07, hy + 0.1, 0.108, 0.108, 3.0, 0.015), "tint", fore, at=name, ao=False)
        fist = [(hy + 0.08, 0.1, 0.1, 3.0), (hy, 0.11, 0.112, 3.2), (hy - 0.08, 0.1, 0.11, 3.2, 0.0, 0.01),
                (hy - 0.12, 0.08, 0.095, 3.0, 0.0, 0.012)]
        b.add(vm.loft(fist, 20, cap0=None, cap1=0.4), "trim+ink", fore, at=name)
        b.add(vm.loft([(0.0, 0.032, 0.032, 2.0), (-0.07, 0.028, 0.028, 2.0)], 10, cap0=0.5, cap1=0.7), "trim", fore,
              at=name, local=tr(-0.09 * side, hy, 0.05) @ rot(z=-28 * side, x=-20))
        bi = 0 if name == "arm_l" else 1
        bname = "_buoys[%d]" % bi
        buoy = b.bone(bname)
        float_ = vm.lathe([(0.1, -0.09), (0.14, -0.06), (0.14, 0.04), (0.12, 0.08), (0.06, 0.11)], 22)
        b.add(float_, "hull+ink", buoy, at=bname)
        b.add(vm.band(0.04, 0.09, 0.135, 0.135, 2.0, 0.02), LAMP, buoy, at=bname, ao=False)
        b.add(vm.cylinder(0.03, 0.025, 0.05, 12, 0.005), "trim", buoy, at=bname, local=tr(0, 0.1, 0))
        b.add(vm.ellipsoid(0.04, 0.04, 0.04, 12, 8), LAMP, buoy, at=bname, local=tr(0, 0.17, 0), ao=False)
        b.add(vm.band(-0.04, -0.01, 0.142, 0.142, 2.0, 0.01), "trim", buoy, at=bname)

    # --- helmet: dome, wraparound visor, crest, cheek guards.
    b.add(vm.ellipsoid(0.17, 0.165, 0.165, 24, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.176, -100, 100, -12, 14, 20, 4, ry=0.17, rz=0.172), "core", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.178, -104, 104, 14, 20, 20, 2, ry=0.172, rz=0.174), "trim", head, at="head")
    b.add(vm.sphere_patch(0.178, -104, 104, -18, -12, 20, 2, ry=0.172, rz=0.174), "trim", head, at="head")
    crest = vm.slab([(-0.16, 0.0), (0.14, 0.0), (0.1, 0.05), (-0.16, 0.04)], 0.05, 0.012)
    b.add(crest, "tint", head, at="head", local=tr(0, 0.15, -0.02) @ rot(y=-90))
    b.add(vm.sphere_patch(0.172, -60, 60, -70, -20, 14, 4, ry=0.168, rz=0.168), "trim+ink", head, at="head")
