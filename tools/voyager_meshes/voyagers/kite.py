"""Kite, Marksman (Drifters): a small, quick drone wrangler.

A light sand flight suit with the green second-color chest plate,
shoulder caps and shin guards; the team belt; a rounded pilot helmet with
the mint visor band, ear cups and a short antenna; a controller cuff on the
raised steering arm. On her back the drone rack: a frame with three
diamond cradles lit mint. Heel jets keep their afterburn streaks. Three
faceted diamond drones circle her, each with fins, a mint eye and a little
thruster.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:2A2E2C"
BOOT = "rgb:3D4340+ink"
SOLE = "rgb:151816"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    h = 0.82
    b.keep_part("_streaks[0]")
    b.keep_part("_streaks[1]")

    # --- legs: light suit, green shin guards, quick boots with heel jets.
    # Straight legs (no knee): the kept afterburn streaks hang off the
    # heels on the leg nodes, so a bent knee would pull the boots off them.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.12, role="hull+ink", boot=BOOT, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.26, bulk=1.0, knee_pad=DARK, straight=True)
        b.add(kh.plate(kh.Section([(-0.45, 0.064, 0.066, 2.3), (-0.62, 0.062, 0.064, 2.3)]), -0.055, 0.055, -0.62, -0.46,
                       0.02), "paint2+ink", shin, at=name)
        b.add(vm.cylinder(0.04, 0.035, 0.05, 12, 0.008), DARK, shin, at=name, local=tr(0, -0.76, -0.12) @ rot(x=-80))
        b.add(vm.cylinder(0.028, 0.028, 0.01, 12, 0.003), "tint", shin, at=name,
              local=tr(0, -0.765, -0.17) @ rot(x=-80), ao=False)

    # --- pelvis and torso.
    b.add(kh.loft([(-0.1, 0.15, 0.1, 2.6), (0.0, 0.165, 0.11, 2.8), (0.14, 0.16, 0.108, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.16, 0.108, 2.8), (0.22, 0.158, 0.108, 2.8), (0.38, 0.18, 0.118, 3.0), (0.54, 0.192, 0.12, 3.2),
             (0.62, 0.18, 0.112, 3.0), (0.68, 0.1, 0.08, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.15, 0.14)
    b.add(kh.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.24, 0.28), "team", waist, at="torso")
    b.add(vm.rbox(0.06, 0.05, 0.02, 0.3), DARK, waist, at="torso", local=kh.on(sec, 0.0, 0.26, 0.026))
    b.add(kh.plate(sec, -0.14, 0.14, 0.38, 0.6, 0.024), "paint2+ink", torso, at="torso")
    for k in range(3):
        b.add(vm.rbox(0.05, 0.014, 0.02, 0.3), DARK, torso, at="torso", local=kh.on(sec, -0.06 + k * 0.06, 0.45, 0.028))
    for sx in (-1.0, 1.0):
        pts, nrm = sec.strap((0.11 * sx, 0.66), (0.12 * sx, 0.3), 8, lift=0.03)
        b.add(vm.ribbon(pts, nrm, 0.03, 0.012), DARK, torso, at="torso")
    # Drone rack: frame, three diamond cradles lit mint.
    b.add(vm.rbox(0.38, 0.42, 0.07, 0.35, 3), "rgb:4A524E+ink", torso, at="torso", local=tr(0, 0.45, -0.16))
    b.add(vm.rbox(0.42, 0.04, 0.09, 0.4), DARK, torso, at="torso", local=tr(0, 0.67, -0.16))
    b.add(vm.rbox(0.42, 0.04, 0.09, 0.4), DARK, torso, at="torso", local=tr(0, 0.24, -0.16))
    for i in range(3):
        x = -0.12 + i * 0.12
        dia = vm.slab([(0.0, -0.06), (0.04, 0.0), (0.0, 0.06), (-0.04, 0.0)], 0.03, 0.006)
        b.add(dia, "paint2", torso, at="torso", local=tr(x, 0.48, -0.21))
        b.add(vm.rbox(0.08, 0.022, 0.06, 0.4), "tint", torso, at="torso", local=tr(x, 0.62, -0.21), ao=False)

    # --- arms: sleeves, green shoulder caps, gloves; a controller cuff on
    # the steering (left) arm.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.09, role="hull+ink", glove=BOOT, cuff=DARK, bulk=1.05,
                                     pad="paint2+ink", pad_size=1.05)
        if name == "arm_l":
            b.add(vm.rbox(0.09, 0.12, 0.1, 0.35), DARK + "+ink", fore, at=name, local=tr(0, hy + 0.13, 0.0))
            b.add(vm.rbox(0.05, 0.06, 0.02, 0.3), "tint", fore, at=name, local=tr(0, hy + 0.13, 0.055), ao=False)

    # --- pilot helmet: shell, visor band, ear cups, antenna.
    b.add(vm.ellipsoid(0.145, 0.145, 0.145, 26, 16), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.15, -62, 62, -18, 16, 18, 5), DARK, head, at="head")
    b.add(kh.visor_band(0.156, 48, -6, 8, center=(0, 0.02, 0)), "core", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.152, -180, 180, 30, 80, 24, 5), "paint2", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.045, 0.035, 16, 0.008), DARK + "+ink", head, at="head",
              local=tr(0.14 * sx, 0.0, 0.0) @ rot(z=-90 * sx))
    b.add(vm.tube([(-0.15, 0.03, -0.02), (-0.17, 0.15, -0.04), (-0.18, 0.24, -0.06)], 0.007, 6), DARK, head, at="head")
    b.add(vm.ellipsoid(0.016, 0.016, 0.016, 8, 6), "tint", head, at="head", local=tr(-0.18, 0.25, -0.06), ao=False)

    # --- the three diamond drones (each orbits on its own pivot).
    for i in range(3):
        name = "_drones[%d]" % i
        d = b.bone(name)
        c = tr(0.75, 0, 0)
        body = kh.faceted(vm.ellipsoid(0.13, 0.09, 0.17, 4, 6))
        b.add(body, "hull+ink", d, at=name, local=c @ rot(y=45))
        b.add(vm.slab([(0.0, -0.15), (0.09, 0.0), (0.0, 0.15), (-0.09, 0.0)], 0.02, 0.005), "paint2", d, at=name,
              local=c @ tr(0, 0.07, 0) @ rot(x=-90))
        for sx in (-1.0, 1.0):
            fin = vm.slab([(0.0, -0.04), (0.1, -0.08), (0.12, -0.06), (0.03, 0.05)], 0.012, 0.004)
            b.add(fin, DARK + "+ink", d, at=name, local=c @ tr(0.07 * sx, 0.0, -0.04) @ rot(x=90) @ vm.scl(sx, 1, 1))
        b.add(vm.ellipsoid(0.035, 0.035, 0.02, 10, 6), "core", d, at=name, local=c @ tr(0, 0, 0.155), ao=False)
        b.add(vm.cylinder(0.03, 0.025, 0.04, 10, 0.006), DARK, d, at=name, local=c @ tr(0, 0, -0.15) @ rot(x=-90))
