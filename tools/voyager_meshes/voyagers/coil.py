"""Coil, Fighter (Drifters): a heavy brawler with magnetic gauntlets.

A thick-set body in plated work armor with the orange second-color chest
plate, thigh and shin plates; big sloped pauldrons; the team belt; scrap
bolted and welded onto the chest; a squat helmet with a visor slit and a
grille jaw. Oversized gauntlets: armored fists with knuckle plates and a
cobalt armature up the forearm where the three glowing coil rings ride
(each ring on its own pivot, so they still spin up and slide off). The
live arc between the fists keeps its own glow.
"""

import math

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:262A33"
PLATE = "rgb:4A4F5C+ink"
SOLE = "rgb:15171D"
STEEL = "rgb:8C8F96+metal"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    h = 0.88
    b.keep_part("_arc")

    # --- legs: heavy armored legs with orange thigh and shin plates.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.18, role="hull+ink", boot=PLATE, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.24, bulk=1.0, knee_pad=PLATE)
        b.add(kh.loft([(-0.12, 0.1, 0.03, 4.0), (-0.21, 0.108, 0.034, 4.0), (-0.3, 0.1, 0.03, 4.0)], 16,
                      cap0=0.4, cap1=0.4), "paint2+ink", thigh, at=name, local=tr(0, 0, 0.088))
        b.add(kh.loft([(-0.52, 0.09, 0.03, 4.0), (-0.62, 0.098, 0.034, 4.0), (-0.72, 0.09, 0.03, 4.0)], 16,
                      cap0=0.4, cap1=0.4), "paint2+ink", shin, at=name, local=tr(0, 0, 0.085))
        for y in (-0.56, -0.68):
            for gx in (-0.06, 0.06):
                b.add(vm.ellipsoid(0.013, 0.013, 0.01, 8, 4), STEEL, shin, at=name, local=tr(gx, y, 0.12))

    # --- pelvis and torso.
    b.add(kh.loft([(-0.12, 0.24, 0.16, 3.0), (-0.02, 0.27, 0.18, 3.2), (0.14, 0.27, 0.18, 3.2)], 28, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.27, 0.18, 3.2), (0.25, 0.28, 0.18, 3.2), (0.42, 0.31, 0.19, 3.4), (0.6, 0.315, 0.19, 3.4),
             (0.7, 0.27, 0.17, 3.0), (0.76, 0.16, 0.12, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.2, 0.16)
    b.add(kh.loft(rings, 32, cap0=None, cap1=0.25), "hull+ink", waist, at="torso")
    b.add(vm.band(0.07, 0.16, 0.275, 0.185, 3.2, 0.03), "trim+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.335, 0.385, 0.03), "team", torso, at="torso")
    # Orange chest plate with a center ridge and bolts.
    b.add(kh.plate(sec, -0.23, 0.23, 0.42, 0.67, 0.03), "paint2+ink", torso, at="torso")
    pts, nrm = sec.strap((0.0, 0.42), (0.0, 0.67), 6, lift=0.034)
    b.add(vm.ribbon(pts, nrm, 0.03, 0.016), "trim", torso, at="torso")
    for sx in (-0.18, 0.18):
        for y in (0.46, 0.62):
            b.add(vm.ellipsoid(0.016, 0.016, 0.012, 8, 4), STEEL, torso, at="torso", local=kh.on(sec, sx, y, 0.034))
    # Scrap stuck to the armor: a bent plate, a bolt cluster, a cable stub.
    b.add(vm.rbox(0.12, 0.07, 0.03, 0.3), PLATE, torso, at="torso", local=kh.on(sec, 0.1, 0.36, 0.02) @ rot(z=25))
    b.add(vm.rbox(0.08, 0.1, 0.03, 0.3), STEEL, torso, at="torso", local=kh.on(sec, -0.15, 0.3, 0.015) @ rot(z=-15))
    b.add(vm.tube([(-0.2, 0.3, 0.17), (-0.24, 0.26, 0.15), (-0.27, 0.27, 0.1)], 0.014, 6), DARK, torso, at="torso")
    # Sloped pauldrons over the shoulders.
    for sx in (-1.0, 1.0):
        pl = tr(0.3 * sx, 0.68, 0) @ rot(z=-15 * sx)
        b.add(vm.rbox(0.27, 0.2, 0.41, 0.35, 4), "hull+ink", torso, at="torso", local=pl)
        b.add(vm.rbox(0.28, 0.045, 0.42, 0.35), "paint2", torso, at="torso", local=pl @ tr(0, 0.06, 0))
        b.add(vm.rbox(0.29, 0.03, 0.43, 0.3), DARK, torso, at="torso", local=pl @ tr(0, -0.09, 0))
    # Back: a magnet capacitor block.
    b.add(vm.rbox(0.36, 0.3, 0.1, 0.35), PLATE, torso, at="torso", local=tr(0, 0.5, -0.2))
    for x in (-0.1, 0.0, 0.1):
        b.add(vm.cylinder(0.03, 0.03, 0.24, 12, 0.006), "tint", torso, at="torso", local=tr(x, 0.38, -0.26), ao=False)

    # --- head: squat helmet, visor slit, grille jaw.
    b.add(vm.ellipsoid(0.14, 0.14, 0.14, 24, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.146, -62, 62, -20, 14, 18, 5), DARK, head, at="head")
    b.add(kh.visor_band(0.15, 42, -2, 8, center=(0, 0.02, 0)), "core", head, at="head", ao=False)
    b.add(vm.rbox(0.17, 0.08, 0.07, 0.35), PLATE, head, at="head", local=tr(0, -0.07, 0.1))
    for k in range(4):
        b.add(vm.rbox(0.14, 0.008, 0.012, 0.3), DARK, head, at="head", local=tr(0, -0.095 + k * 0.018, 0.137))
    b.add(vm.band(0.05, 0.075, 0.145, 0.145, 2.0, 0.012), "paint2", head, at="head")

    # --- arms: thick sleeves; the gauntlets ride the hands.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.15, role="hull+ink", glove=PLATE, cuff=DARK, bulk=1.0,
                                     thumb=False, fingers=False, straight=True)
        hb = b.bone(hand)
        # Fist: a big rounded block with knuckle plates and a thumb guard.
        b.add(vm.rbox(0.3, 0.3, 0.32, 0.3, 4), "hull+ink", hb, at=hand, local=tr(0, -0.1, 0.02))
        for k in range(4):
            x = -0.105 + k * 0.07
            b.add(vm.rbox(0.06, 0.07, 0.06, 0.35), PLATE, hb, at=hand, local=tr(x, -0.22, 0.14))
        b.add(vm.rbox(0.31, 0.05, 0.33, 0.3), "paint2", hb, at=hand, local=tr(0, -0.02, 0.02))
        side = 1.0 if name == "arm_l" else -1.0
        b.add(vm.rbox(0.06, 0.14, 0.1, 0.4), PLATE, hb, at=hand, local=tr(-0.15 * side, -0.12, 0.08))
        # Forearm armature for the coil rings, with end caps.
        b.add(vm.cylinder(0.1, 0.1, 0.34, 18, 0.01), DARK, hb, at=hand, local=tr(0, 0.04, 0))
        b.add(vm.cylinder(0.14, 0.14, 0.04, 20, 0.01), PLATE, hb, at=hand, local=tr(0, 0.04, 0))
        b.add(vm.cylinder(0.13, 0.13, 0.03, 20, 0.008), PLATE, hb, at=hand, local=tr(0, 0.38, 0))
        for k in range(6):
            a = math.radians(60 * k)
            b.add(vm.rbox(0.02, 0.3, 0.02, 0.3), STEEL, hb, at=hand,
                  local=tr(0.1 * math.cos(a), 0.22, 0.1 * math.sin(a)))
    # Coil rings: wound copper-glow rings, each on its own pivot.
    for i in range(6):
        name = "_rings[%d]" % i
        rb = b.bone(name)
        b.add(vm.torus(0.14, 0.026, 32, 10, 1.4), "var:_coil_mat", rb, at=name, ao=False)
        for k in range(8):
            a = math.radians(45 * k + 22)
            b.add(vm.rbox(0.03, 0.05, 0.05, 0.3), DARK, rb, at=name,
                  local=tr(0.14 * math.cos(a), 0, 0.14 * math.sin(a)) @ rot(y=-math.degrees(a)))
