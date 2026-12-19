"""Ballast, Tank (Kestrel haulers): a broad hauler in an exo-frame.

A barrel-chested loader in olive work coveralls with second-color shin
guards and shoulder caps; heavy work boots with steel toes; hydraulic struts
(glowing pistons in dark sleeves) down the outside of each leg; the
exo-frame towers either side of a small helmeted head with the core visor
slit and a jaw guard; cargo straps over the chest; the team band round the
chest; thick arms with forearm guards and big armored fists. On his back
the full cargo container: corrugated walls, corner castings, door bars and
lock rods, two cargo straps, a stencil plate and the glowing load-light
edges that flash on a cast.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:2C2925"
BOOT = "rgb:3B352D+ink"
STEEL = "rgb:8A8E90+metal"
SOLE = "rgb:181614"
FRAME = "rgb:59534A+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    crate = b.bone("_crate")
    h = 0.85

    # --- legs: coverall legs, shin guards, heavy boots, hydraulic struts.
    for name, sx in (("leg_l", 1.0), ("leg_r", -1.0)):
        thigh, shin, kr = kh.leg(b, name, h, 0.22, role="hull+ink", boot=BOOT, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.27, bulk=1.0, knee_pad=FRAME)
        # Shin guard plate (the second color).
        guard = kh.loft([(-0.48, 0.1, 0.03, 4.0), (-0.56, 0.115, 0.036, 4.0), (-0.66, 0.11, 0.034, 4.0)], 16,
                        cap0=0.4, cap1=0.4)
        b.add(guard, "paint2+ink", shin, at=name, local=tr(0, 0, 0.12))
        for y in (-0.5, -0.64):
            for gx in (-0.07, 0.07):
                b.add(vm.ellipsoid(0.014, 0.014, 0.01, 8, 4), STEEL, shin, at=name, local=tr(gx, y, 0.158))
        # Steel toe cap.
        b.add(vm.sphere_patch(0.13, -70, 70, 0, 80, 12, 6, ry=0.07, rz=0.1, center=(0, -h + 0.04, 0.1)), STEEL,
              shin, at=name)
        # Hydraulic strut: a dark sleeve on the thigh, a glowing rod into a
        # sleeve on the shin, mounts at both ends.
        x = 0.13 * sx
        b.add(vm.cylinder(0.04, 0.04, 0.3, 12, 0.008), FRAME, thigh, at=name, local=tr(x, -0.36, -0.02))
        b.add(vm.cylinder(0.02, 0.02, 0.3, 10, 0.004), "tint", kr, at=name, local=tr(x, -0.52, -0.02), ao=False)
        b.add(vm.cylinder(0.042, 0.042, 0.2, 12, 0.008), FRAME, shin, at=name, local=tr(x, -0.76, -0.02))
        for y, bone in ((-0.06, thigh), (-0.75, shin)):
            b.add(vm.rbox(0.05, 0.07, 0.08, 0.3), DARK, bone, at=name, local=tr(x * 0.85, y, -0.02))

    # --- pelvis: wide hips with a tool belt.
    b.add(kh.loft([(-0.12, 0.28, 0.17, 3.0), (-0.02, 0.33, 0.2, 3.2), (0.14, 0.33, 0.2, 3.2)], 28, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    # --- torso: barrel chest.
    rings = [(0.1, 0.33, 0.2, 3.2), (0.25, 0.345, 0.205, 3.2), (0.45, 0.375, 0.215, 3.4), (0.62, 0.38, 0.215, 3.4),
             (0.66, 0.34, 0.195, 3.0), (0.69, 0.2, 0.13, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.2, 0.16)
    b.add(kh.loft(rings, 32, cap0=None, cap1=0.15), "hull+ink", waist, at="torso")
    b.add(vm.band(0.07, 0.16, 0.335, 0.205, 3.2, 0.03), "trim+ink", waist, at="torso")
    for bx in (-0.12, 0.12):
        b.add(vm.rbox(0.11, 0.09, 0.05, 0.3), DARK, waist, at="torso", local=kh.on(sec, bx, 0.11, 0.03))
    b.add(vm.rbox(0.1, 0.07, 0.03, 0.3), STEEL, waist, at="torso", local=kh.on(sec, 0.0, 0.115, 0.03))
    # Team band round the chest.
    b.add(kh.belt(sec, 0.425, 0.475, 0.03), "team", torso, at="torso")
    # Chest straps from the exo-frame down to the band, with buckles.
    for sx in (-1.0, 1.0):
        pts, nrm = sec.strap((0.2 * sx, 0.76), (0.15 * sx, 0.48), 8, lift=0.012)
        b.add(vm.ribbon(pts, nrm, 0.07, 0.016), DARK, torso, at="torso")
        b.add(vm.rbox(0.08, 0.06, 0.02, 0.3), STEEL, torso, at="torso", local=kh.on(sec, 0.16 * sx, 0.58, 0.028))
    # Coverall chest pocket and zip seam.
    b.add(vm.rbox(0.13, 0.1, 0.025, 0.3), "trim", torso, at="torso", local=kh.on(sec, -0.1, 0.33, 0.01))
    pts, nrm = sec.strap((0.0, 0.18), (0.0, 0.41), 6, lift=0.006)
    b.add(vm.ribbon(pts, nrm, 0.018, 0.01), DARK, torso, at="torso")
    # Exo-frame towers flanking the head and the yoke behind it.
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.2, 0.32, 0.44, 0.25, 3), FRAME, torso, at="torso", local=tr(0.3 * sx, 0.83, 0))
        b.add(vm.rbox(0.21, 0.04, 0.45, 0.3), "paint2", torso, at="torso", local=tr(0.3 * sx, 0.93, 0))
        for z in (-0.13, 0.13):
            b.add(vm.cylinder(0.025, 0.025, 0.02, 10, 0.004), STEEL, torso, at="torso",
                  local=tr(0.3 * sx + 0.1 * sx, 0.8, z) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.03, 0.03, 0.03, 12, 0.005), "tint", torso, at="torso",
              local=tr(0.3 * sx, 0.73, 0.21) @ rot(x=90), ao=False)
    b.add(vm.rbox(0.44, 0.12, 0.1, 0.3), FRAME, torso, at="torso", local=tr(0, 0.86, -0.17))

    # --- head: helmet, visor slit, jaw guard (sits low between the towers).
    b.add(vm.ellipsoid(0.13, 0.13, 0.13, 22, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.142, -180, 180, 10, 70, 24, 5, center=(0, 0.0, 0)), "paint2", head, at="head")
    b.add(vm.torus(0.14, 0.014, 26, 6), "trim", head, at="head", local=tr(0, 0.03, 0))
    b.add(vm.sphere_patch(0.136, -60, 60, -26, 8, 16, 4, center=(0, 0.0, 0)), DARK, head, at="head")
    b.add(kh.visor_band(0.142, 44, -11, -2, center=(0, 0.01, 0)), "core", head, at="head", ao=False)
    b.add(vm.rbox(0.16, 0.06, 0.06, 0.4), "trim+ink", head, at="head", local=tr(0, -0.085, 0.09) @ rot(x=-10))

    # --- arms: thick sleeves, shoulder caps, forearm guards, big fists.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        side = 1.0 if name == "arm_l" else -1.0
        upper, fore, er, hy = kh.arm(b, name, hand, 0.17, role="hull+ink", glove=FRAME, cuff=DARK, bulk=1.0,
                                     elbow=0.5)
        b.add(vm.sphere_patch(0.15, -180, 180, 15, 88, 22, 6, ry=0.09, rz=0.145, center=(0, -0.01, 0)), "paint2+ink",
              upper, at=name)
        b.add(vm.band(-0.03, 0.0, 0.142, 0.138, 2.2, 0.015), "trim", upper, at=name)
        guard = kh.loft([(-0.36, 0.105, 0.11, 2.6), (-0.46, 0.112, 0.118, 2.6), (-0.52, 0.108, 0.114, 2.6)], 18,
                        cap0=0.0, cap1=0.0)
        b.add(guard, FRAME, fore, at=name)
        b.add(vm.rbox(0.05, 0.1, 0.02, 0.3), "tint", fore, at=name, local=tr(0.11 * side, -0.44, 0) @ rot(y=90),
              ao=False)
        # Armored knuckle plate over the fist.
        b.add(vm.rbox(0.2, 0.07, 0.15, 0.35), "paint2+ink", fore, at=name, local=tr(0, hy - 0.06, 0.03))

    # --- the cargo container (its own pivot: hitched, dropped, hurled).
    W, H, D = 0.86, 1.2, 0.52
    b.add(vm.rbox(W, H, D, 0.04, 2), "hull+ink", crate, at="_crate")
    # Corrugation: vertical ribs on the outer face and both sides.
    for k in range(9):
        x = -0.36 + k * 0.09
        b.add(vm.rbox(0.055, 1.02, 0.014, 0.3), "hull", crate, at="_crate", local=tr(x, 0, -D / 2 - 0.006), ao=False)
    for sx in (-1.0, 1.0):
        for k in range(5):
            z = -0.2 + k * 0.1
            b.add(vm.rbox(0.014, 1.02, 0.055, 0.3), "hull", crate, at="_crate", local=tr(sx * (W / 2 + 0.006), 0, z), ao=False)
        # Stencil plate.
        b.add(vm.rbox(0.02, 0.18, 0.26, 0.3), "paint2", crate, at="_crate", local=tr(sx * (W / 2 + 0.024), 0.3, 0))
    # Corner castings.
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            for sz in (-1.0, 1.0):
                b.add(vm.rbox(0.08, 0.08, 0.08, 0.2), "trim+ink", crate, at="_crate",
                      local=tr(sx * (W / 2 - 0.01), sy * (H / 2 - 0.01), sz * (D / 2 - 0.01)))
    # Load-light edges (between the castings).
    for x in (-0.46, 0.46):
        for z in (-0.28, 0.28):
            b.add(vm.rbox(0.035, 1.08, 0.035, 0.3), "var:_load_mat", crate, at="_crate", local=tr(x, 0, z), ao=False)
    for y in (-0.63, 0.63):
        for z in (-0.28, 0.28):
            b.add(vm.rbox(0.76, 0.035, 0.035, 0.3), "var:_load_mat", crate, at="_crate", local=tr(0, y, z), ao=False)
    # Outer face: lock rods with cam handles, and the three trim ribs.
    for x in (-0.12, 0.12):
        b.add(vm.cylinder(0.018, 0.018, 1.08, 10, 0.004), STEEL, crate, at="_crate",
              local=tr(x, -0.54, -D / 2 - 0.045))
        for y in (-0.42, 0.42):
            b.add(vm.rbox(0.05, 0.05, 0.04, 0.3), "trim", crate, at="_crate", local=tr(x, y, -D / 2 - 0.035))
        b.add(vm.rbox(0.03, 0.16, 0.03, 0.4), "trim", crate, at="_crate", local=tr(x + 0.04, -0.12, -D / 2 - 0.07))
    for y in (-0.4, 0.0, 0.4):
        b.add(vm.rbox(0.8, 0.04, 0.02, 0.3), "trim", crate, at="_crate", local=tr(0, y, -D / 2 - 0.02))
    # Two cargo straps round the container with ratchets.
    for y in (-0.3, 0.32):
        b.add(vm.band(y - 0.04, y + 0.04, W / 2 + 0.04, D / 2 + 0.05, 8.0, 0.018, segs=40), DARK, crate,
              at="_crate")
        b.add(vm.rbox(0.09, 0.1, 0.04, 0.3), STEEL, crate, at="_crate", local=tr(0.28, y, -D / 2 - 0.07))
