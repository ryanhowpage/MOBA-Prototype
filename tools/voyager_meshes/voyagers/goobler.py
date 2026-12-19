"""Goobler, Fighter (Drifters): a debris-field wrangler in a scuffed,
patched EVA suit.

Burnt-orange padded suit over a dark undersuit: a big rounded-square
helmet with a wide dark visor split by a glowing crack, a lamp and a bent
antenna, on a ribbed neck ring; a patched chest with a gold panel, the
three team suit lights and the team belt; accordion rings at knees and
elbows; chunky mag boots with the team stripe round the soles. On the back
a maneuvering-jet frame: a padded pack with rails and four jet nozzles
(their flames are their own pivots). On the right forearm the tether-hook
launcher: a strapped housing, a barrel wound with glowing charge coils and
the three-pronged grapple head.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:2E2A35"
BOOT = "rgb:3F3A48+ink"
SOLE = "rgb:18161D"
STEEL = "rgb:8E9096+metal"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    launcher = b.bone("_launcher")
    hook = b.bone("_hook")
    h = 0.9

    # --- legs: padded suit, accordion knees, chunky mag boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.19, role="hull+ink", boot=BOOT, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.3, bulk=1.0, toe=1.05)
        for y in (-0.42, -0.45, -0.48):
            b.add(vm.torus(0.1 if y != -0.45 else 0.108, 0.013, 20, 6), DARK, kr, at=name, local=tr(0, y, 0.004))
        b.add(vm.rbox(0.25, 0.17, 0.33, 0.35, 3), BOOT, shin, at=name, local=tr(0, -0.79, 0.05))
        b.add(vm.band(-0.9, -0.87, 0.13, 0.18, 4.0, 0.012, cz=0.05), "team", shin, at=name, ao=False)
        b.add(vm.rbox(0.2, 0.03, 0.05, 0.4), STEEL, shin, at=name, local=tr(0, -0.73, 0.22))

    # --- pelvis and padded torso.
    b.add(vm.loft([(-0.12, 0.23, 0.16, 2.8), (-0.02, 0.27, 0.18, 3.0), (0.14, 0.27, 0.18, 3.0)], 28, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.27, 0.18, 3.0), (0.25, 0.275, 0.18, 3.0), (0.42, 0.295, 0.19, 3.2), (0.6, 0.3, 0.19, 3.2),
             (0.7, 0.26, 0.17, 3.0), (0.76, 0.16, 0.12, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.18, 0.16)
    b.add(vm.loft(rings, 32, cap0=None, cap1=0.25), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.16, 0.2, 0.03), "team", waist, at="torso")
    b.add(vm.rbox(0.08, 0.06, 0.025, 0.3), STEEL, waist, at="torso", local=kh.on(sec, 0.0, 0.18, 0.03))
    # Patches, a gold panel, the three team suit lights.
    b.add(kh.plate(sec, -0.24, -0.05, 0.33, 0.48, 0.016), DARK, torso, at="torso")
    for k in range(4):
        b.add(vm.rbox(0.012, 0.03, 0.01, 0.3), STEEL, torso, at="torso", local=kh.on(sec, -0.22 + k * 0.05, 0.47, 0.02))
    b.add(kh.plate(sec, 0.08, 0.24, 0.19, 0.29, 0.018), "tint", torso, at="torso", ao=False)
    b.add(kh.plate(sec, 0.06, 0.25, 0.53, 0.6, 0.014), DARK, torso, at="torso")
    for k in range(3):
        b.add(vm.rbox(0.04, 0.024, 0.02, 0.4), "team", torso, at="torso", local=kh.on(sec, 0.1 + k * 0.055, 0.565, 0.02),
              ao=False)
    # Neck ring and shoulder yoke.
    b.add(vm.torus(0.2, 0.035, 28, 8, 0.8), DARK + "+ink", torso, at="torso", local=tr(0, 0.77, 0.01))
    # Jet frame: padded pack, rails, four nozzles.
    b.add(vm.rbox(0.44, 0.44, 0.2, 0.3, 4), "hull+ink", torso, at="torso", local=tr(0, 0.44, -0.27))
    for y in (0.2, 0.7):
        b.add(vm.rbox(0.56, 0.05, 0.08, 0.4), DARK + "+ink", torso, at="torso", local=tr(0, y, -0.33))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.05, 0.56, 0.06, 0.4), DARK, torso, at="torso", local=tr(0.26 * sx, 0.45, -0.34))
        for y in (0.22, 0.68):
            place = tr(0.27 * sx, y, -0.34) @ rot(z=25 * sx)
            b.add(vm.cylinder(0.06, 0.05, 0.1, 14, 0.01), BOOT, torso, at="torso", local=place @ tr(0, -0.05, 0))
            b.add(vm.loft([(-0.05, 0.045, 0.045, 2.0), (-0.09, 0.055, 0.055, 2.0)], 14, cap0=None, cap1=None), STEEL,
                  torso, at="torso", local=place)
    for k in range(3):
        b.add(vm.rbox(0.3, 0.025, 0.02, 0.4), DARK, torso, at="torso", local=tr(0, 0.34 + k * 0.1, -0.375))

    # --- arms: padded sleeves, elbow rings, gloves; launcher on the right.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.16, role="hull+ink", glove=BOOT, cuff=DARK, bulk=1.0,
                                     pad="hull+ink", pad_size=1.0)
        for y in (-0.27, -0.3, -0.33):
            b.add(vm.torus(0.09 if y != -0.3 else 0.1, 0.012, 18, 6), DARK, er, at=name, local=tr(0, y, 0.004))
    b.add(vm.rbox(0.17, 0.27, 0.18, 0.35, 3), BOOT, launcher, at="_launcher")
    for y in (0.07, -0.07):
        b.add(vm.band(y - 0.015, y + 0.015, 0.095, 0.1, 3.0, 0.012), DARK, launcher, at="_launcher")
    b.add(vm.cylinder(0.05, 0.05, 0.3, 14, 0.008), DARK + "+ink", launcher, at="_launcher", local=tr(0, -0.23, 0.1))
    b.add(vm.cylinder(0.06, 0.055, 0.04, 14, 0.008), STEEL, launcher, at="_launcher", local=tr(0, -0.25, 0.1))
    for y in (0.02, -0.05, -0.12):
        b.add(vm.torus(0.062, 0.011, 18, 6), "var:_coil_mat", launcher, at="_launcher", local=tr(0, y, 0.1), ao=False)
    # Grapple head: a hub and three curved prongs.
    b.add(vm.ellipsoid(0.035, 0.03, 0.035, 12, 8), STEEL, hook, at="_hook")
    for k in range(3):
        a = 120 * k
        prong = [(0.0, -0.01, 0.0), (0.04, -0.05, 0.0), (0.05, -0.1, 0.0), (0.025, -0.12, 0.0)]
        b.add(vm.tube(prong, 0.012, 6, radii=[0.014, 0.012, 0.01, 0.006]), "tint", hook, at="_hook", local=rot(y=a),
              ao=False)

    # --- helmet: rounded-square shell, wide visor with the glowing crack.
    b.add(vm.rbox(0.42, 0.4, 0.42, 0.42, 5), "hull+ink", head, at="head")
    b.add(vm.rbox(0.36, 0.22, 0.05, 0.4, 3), DARK + "+ink", head, at="head", local=tr(0, 0.02, 0.2))
    b.add(vm.rbox(0.32, 0.18, 0.04, 0.4, 3), "var:_visor_mat", head, at="head", local=tr(0, 0.02, 0.215), ao=False)
    crack = [(0.03, 0.1, 0.24), (0.06, 0.04, 0.24), (0.05, -0.01, 0.24), (0.09, -0.05, 0.24)]
    b.add(vm.tube(crack, 0.007, 5), "var:_crack_mat", head, at="head", ao=False)
    b.add(vm.tube([(0.06, 0.04, 0.24), (0.11, 0.06, 0.24)], 0.005, 5), "var:_crack_mat", head, at="head", ao=False)
    # Scuffs and patch tape over the shell.
    b.add(vm.rbox(0.12, 0.04, 0.012, 0.3), DARK, head, at="head", local=tr(0.12, 0.17, 0.205) @ rot(z=-20))
    b.add(vm.rbox(0.43, 0.04, 0.43, 0.3), DARK, head, at="head", local=tr(0, -0.1, 0))
    # Lamp and antenna.
    b.add(vm.cylinder(0.04, 0.045, 0.05, 14, 0.008), BOOT, head, at="head", local=tr(-0.16, 0.16, 0.18) @ rot(x=90))
    b.add(vm.cylinder(0.03, 0.03, 0.01, 12, 0.003), "core", head, at="head", local=tr(-0.16, 0.16, 0.23) @ rot(x=90),
          ao=False)
    b.add(vm.tube([(0.12, 0.19, -0.08), (0.15, 0.3, -0.1), (0.2, 0.41, -0.12)], 0.009, 6), DARK, head, at="head")
    b.add(vm.ellipsoid(0.018, 0.018, 0.018, 8, 6), "team", head, at="head", local=tr(0.2, 0.42, -0.12), ao=False)
    b.add(vm.torus(0.24, 0.03, 32, 8, 0.8), DARK + "+ink", head, at="head", local=tr(0, -0.2, 0))
