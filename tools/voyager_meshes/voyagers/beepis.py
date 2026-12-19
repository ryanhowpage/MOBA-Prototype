"""Beepis, Marksman (Drifters): a slim courier pilot with a long railgun.

A white flight suit with teal panels: helmet with a narrow visor slit in a
dark faceplate, ear pods and a short top fin; a fitted torso with the teal
chest plate, harness straps and the team belt; knee pads, teal shin
panels, courier tally marks on the left thigh, pilot boots. Twin backpack
thrusters (teal casings, fins, nozzle bells) keep their flames. The railgun
is longer than Beepis: a teal barrel shroud between twin rails, three charge
coils, the glowing charge rail on top, a vented muzzle with the core light,
receiver, pistol grip, scope and shoulder stock. Gloved hands hold it.
"""


import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

BOOT = "rgb:3C3848+ink"
DARK = "rgb:2C2833"
SOLE = "rgb:18161D"
GUNMETAL = "rgb:4A4756+metal"


def build(b: vm.Build):
    hips = b.bone("_hips")
    torso = b.bone("_torso")
    gun = b.bone("_gun")
    h = 0.95
    for p in ("_flame_l", "_flame_r"):
        b.keep_part(p)

    # --- legs.
    for name in ("_leg_l", "_leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.15, role="hull+ink", boot=BOOT, sole=SOLE, cuff="paint2", knee=0.5,
                                 boot_top=0.24, bulk=0.95, knee_pad="paint2+ink")
        panel = kh.loft([(-0.6, 0.05, 0.02, 4.0), (-0.68, 0.058, 0.024, 4.0), (-0.7, 0.056, 0.022, 4.0)], 14,
                        cap0=0.5, cap1=0.5)
        b.add(panel, "paint2", shin, at=name, local=tr(0, 0, 0.075))
        # Thigh pocket.
        sx = 1.0 if name == "_leg_l" else -1.0
        b.add(vm.rbox(0.03, 0.1, 0.09, 0.3), "trim", thigh, at=name, local=tr(0.075 * sx, -0.3, 0.0))
    for i in range(3):
        b.add(vm.rbox(0.02, 0.014, 0.06, 0.3), "tint", b.bone("_leg_l", "thigh"), at="_leg_l",
              local=tr(0.077, -0.12 - i * 0.05, 0.03) @ rot(z=-20), ao=False)

    # --- pelvis and torso.
    b.add(kh.loft([(-0.1, 0.17, 0.11, 2.6), (0.0, 0.2, 0.125, 2.8), (0.14, 0.2, 0.128, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="_hips")
    rings = [(0.1, 0.2, 0.128, 2.8), (0.25, 0.205, 0.13, 2.8), (0.45, 0.235, 0.145, 3.2), (0.6, 0.24, 0.145, 3.2),
             (0.68, 0.21, 0.13, 3.0), (0.73, 0.12, 0.09, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.15, 0.14)
    b.add(kh.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="_torso")
    b.add(kh.belt(sec, 0.175, 0.225, 0.028), "team", waist, at="_torso")
    b.add(vm.rbox(0.06, 0.05, 0.02, 0.3), DARK, waist, at="_torso", local=kh.on(sec, 0.0, 0.2, 0.024))
    # Teal chest plate (raised, with a seam) and harness straps.
    plate = kh.loft([(0.42, 0.17, 0.03, 4.0), (0.52, 0.185, 0.034, 4.0), (0.62, 0.16, 0.03, 4.0)], 18, cap0=0.4, cap1=0.4)
    b.add(plate, "paint2+ink", torso, at="_torso", local=tr(0, 0, 0.125))
    b.add(vm.rbox(0.016, 0.16, 0.02, 0.4), DARK, torso, at="_torso", local=tr(0, 0.52, 0.165))
    for sx in (-1.0, 1.0):
        pts, nrm = sec.strap((0.13 * sx, 0.7), (0.1 * sx, 0.24), 10, lift=0.012)
        b.add(vm.ribbon(pts, nrm, 0.035, 0.012), DARK, torso, at="_torso")
        b.add(vm.rbox(0.05, 0.04, 0.02, 0.3), "trim", torso, at="_torso", local=kh.on(sec, 0.11 * sx, 0.36, 0.024))
    b.add(vm.torus(0.07, 0.025, 20, 8, 0.8), "trim+ink", torso, at="_torso", local=tr(0, 0.7, 0))
    # Helmet (on the torso): shell, dark faceplate, visor slit, ear pods, fin.
    hc = (0.0, 0.84, 0.0)
    b.add(vm.ellipsoid(0.16, 0.162, 0.16, 26, 16), "hull+ink", torso, at="_torso", local=tr(*hc))
    b.add(vm.sphere_patch(0.165, -55, 55, -40, 18, 18, 6, center=hc), DARK, torso, at="_torso")
    b.add(kh.visor_band(0.17, 40, -2, 8, center=(0.0, 0.85, 0.0)), "core", torso, at="_torso", ao=False)
    b.add(vm.tube(kh.rim_loop(0.168, 57, 28, cy=0.83), 0.01, 6), "paint2", torso, at="_torso")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.045, 0.04, 16, 0.01), "paint2+ink", torso, at="_torso",
              local=tr(0.15 * sx, 0.84, 0.0) @ rot(z=-90 * sx))
    fin = vm.slab([(-0.13, 0.0), (0.12, 0.0), (0.05, 0.05), (-0.1, 0.035)], 0.018, 0.006)
    b.add(fin, "paint2+ink", torso, at="_torso", local=tr(0, 0.985, -0.02) @ rot(y=90) @ rot(x=0))

    # --- twin backpack thrusters (each on its own pivot).
    b.add(vm.rbox(0.34, 0.3, 0.08, 0.35), "trim+ink", torso, at="_torso", local=tr(0, 0.46, -0.16))
    for k in range(2):
        name = "_packs[%d]" % k
        pk = b.bone(name)
        tilt = rot(x=-12)
        b.add(vm.cylinder(0.1, 0.082, 0.42, 18, 0.02), "paint2+ink", pk, at=name, local=tilt @ tr(0, -0.2, 0))
        b.add(vm.ellipsoid(0.082, 0.04, 0.082, 16, 8), "hull", pk, at=name, local=tilt @ tr(0, 0.22, 0))
        b.add(vm.band(0.08, 0.11, 0.096, 0.096, 2.0, 0.015), DARK, pk, at=name, local=tilt)
        b.add(vm.band(-0.08, -0.05, 0.103, 0.103, 2.0, 0.015), DARK, pk, at=name, local=tilt)
        bell = [(-0.2, 0.09, 0.09, 2.0), (-0.24, 0.085, 0.085, 2.0), (-0.28, 0.1, 0.1, 2.0)]
        b.add(kh.loft(bell, 18, cap0=None, cap1=None), GUNMETAL, pk, at=name, local=tilt)
        b.add(vm.torus(0.086, 0.012, 20, 6), "tint", pk, at=name, local=tilt @ tr(0, -0.2, 0), ao=False)
        side = -1.0 if k == 0 else 1.0
        for a in (0.0, 90.0 * side):
            fin = vm.slab([(0.0, -0.12), (0.07, -0.16), (0.06, 0.02), (0.0, 0.08)], 0.016, 0.005)
            b.add(fin, "hull+ink", pk, at=name, local=tilt @ rot(y=a + 180) @ tr(0, -0.04, 0.09) @ rot(y=-90))

    # --- arms (aimed at the gun every frame) and gloves.
    for name, length in (("_arm_r", 0.46), ("_arm_l", 0.62)):
        kh.arm(b, name, -length, 0.1, role="hull+ink", glove=BOOT, cuff="paint2", bulk=1.0, elbow=0.5,
               pad="paint2+ink", pad_size=0.85, straight=True)

    # --- the railgun (gun space: barrel along +Z).
    b.add(vm.rbox(0.1, 0.12, 1.5, 0.3, 3), "paint2+ink", gun, at="_gun", local=tr(0, 0, 0.45))
    b.add(vm.rbox(0.07, 0.035, 1.42, 0.3), GUNMETAL, gun, at="_gun", local=tr(0, 0.06, 0.48))
    b.add(vm.rbox(0.035, 0.035, 1.5, 0.3), "var:_rail_mat", gun, at="_gun", local=tr(0, 0.085, 0.42), ao=False)
    for s in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.075, 1.3, 0.3), DARK, gun, at="_gun", local=tr(0.068 * s, 0.0, 0.55))
        for k in range(6):
            b.add(vm.rbox(0.012, 0.03, 0.08, 0.3), "tint", gun, at="_gun", local=tr(0.086 * s, 0.0, 0.92 + k * 0.045),
                  ao=False)
    for z in (0.3, 0.55, 0.8):
        b.add(vm.torus(0.088, 0.02, 24, 8), "trim+ink", gun, at="_gun", local=tr(0, 0, z) @ rot(x=90))
        b.add(vm.torus(0.09, 0.008, 24, 6), "tint", gun, at="_gun", local=tr(0, 0, z) @ rot(x=90), ao=False)
    # Muzzle: vented block, flared ring, the core light.
    b.add(vm.rbox(0.17, 0.17, 0.12, 0.3), "trim+ink", gun, at="_gun", local=tr(0, 0, 1.2))
    for k in range(3):
        b.add(vm.rbox(0.18, 0.02, 0.025, 0.3), DARK, gun, at="_gun", local=tr(0, -0.05 + k * 0.05, 1.21))
    b.add(vm.cylinder(0.06, 0.075, 0.04, 18, 0.008), GUNMETAL, gun, at="_gun", local=tr(0, 0, 1.25) @ rot(x=90))
    b.add(vm.ellipsoid(0.045, 0.045, 0.045, 12, 8), "core", gun, at="_gun", local=tr(0, 0, 1.28), ao=False)
    # Receiver, grip, trigger guard, scope, stock.
    b.add(vm.rbox(0.16, 0.16, 0.32, 0.25), "trim+ink", gun, at="_gun", local=tr(0, -0.02, -0.25))
    b.add(vm.rbox(0.165, 0.04, 0.2, 0.3), "paint2", gun, at="_gun", local=tr(0, 0.03, -0.25))
    b.add(vm.rbox(0.055, 0.15, 0.065, 0.35), BOOT, gun, at="_gun", local=tr(0, -0.14, -0.08) @ rot(x=-15))
    b.add(vm.tube([(0.0, -0.08, -0.15), (0.0, -0.13, -0.15), (0.0, -0.14, -0.04), (0.0, -0.09, 0.0)], 0.008, 6),
          DARK, gun, at="_gun")
    b.add(vm.cylinder(0.036, 0.036, 0.26, 14, 0.006), GUNMETAL, gun, at="_gun", local=tr(0, 0.15, -0.15) @ rot(x=90))
    b.add(vm.cylinder(0.044, 0.036, 0.04, 14, 0.006), "trim", gun, at="_gun", local=tr(0, 0.15, 0.1) @ rot(x=90))
    b.add(vm.sphere_patch(0.036, -60, 60, -60, 60, 8, 6, center=(0, 0.15, 0.115)), "core", gun, at="_gun", ao=False)
    for z in (-0.1, 0.02):
        b.add(vm.rbox(0.03, 0.05, 0.025, 0.3), DARK, gun, at="_gun", local=tr(0, 0.1, z))
    stock = vm.slab([(-0.08, -0.1), (0.1, -0.06), (0.12, 0.06), (-0.04, 0.08)], 0.07, 0.015)
    b.add(stock, "paint2+ink", gun, at="_gun", local=tr(0, -0.04, -0.52) @ rot(y=90))
    b.add(vm.rbox(0.075, 0.18, 0.03, 0.4), BOOT, gun, at="_gun", local=tr(0, -0.045, -0.64))
