"""Equinox, Fighter (Celestial): a duelist in balance.

Day-ivory doublet and trousers with night-blue armor: a cuirass with a
center seam, pauldrons, shin guards and a short split coat skirt; the team
belt with a round buckle; a capelet over the left shoulder; tall dark boots,
bracers and gloves; a half-light, half-dark mask with eye slits and the team
center strip under a night-blue cowl; the balance-beam yoke across the
shoulders (beam with end caps, team fulcrum, hanger rods, a lit pan and a
dark pan); and two long blades with real fittings, bright in the right hand
and dark with a glowing core in the left.
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

NIGHT = "paint2+ink"
BRIGHT = "var:_bright"
DGLOW = "var:_dark_glow"
DARK = "rgb:22202C"


def blade_space():
    """Slab X (width) -> Y, slab Y (length) -> Z, slab Z (thickness) -> X."""
    m = vm.Matrix.Identity(4)
    m[0][0], m[1][0], m[2][0] = 0.0, 1.0, 0.0
    m[0][1], m[1][1], m[2][1] = 0.0, 0.0, 1.0
    m[0][2], m[1][2], m[2][2] = 1.0, 0.0, 0.0
    return m


def sword(b, name, blade_role, core_role):
    bone = b.bone(name)
    bs = tr(0, -0.02, 0) @ blade_space()
    outline = [(-0.042, 0.06), (0.042, 0.06), (0.046, 0.8), (0.04, 0.96), (0.0, 1.13), (-0.04, 0.96), (-0.046, 0.8)]
    b.add(vm.slab(outline, 0.026, 0.008), blade_role, bone, at=name, local=bs, ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.012, 0.016, 0.7, 0.4), core_role, bone, at=name, local=tr(0.014 * sx, -0.02, 0.45),
              ao=False)
    # Guard with swept tips, grip with wraps, team pommel.
    b.add(vm.rbox(0.2, 0.045, 0.05, 0.4), "trim+ink", bone, at=name, local=tr(0, -0.02, 0.06))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.045, 0.045, 0.1, 0.4), "trim+ink", bone, at=name,
              local=tr(0.11 * sx, -0.02, 0.1) @ rot(y=-25 * sx))
    b.add(vm.cylinder(0.026, 0.024, 0.16, 12, 0.004), DARK, bone, at=name, local=tr(0, -0.02, 0.04) @ rot(x=-90))
    for j in range(4):
        b.add(vm.torus(0.027, 0.006, 12, 4), "trim", bone, at=name, local=tr(0, -0.02, -0.0 - j * 0.035) @ rot(x=90))
    b.add(vm.ellipsoid(0.042, 0.042, 0.042, 12, 8), "team", bone, at=name, local=tr(0, -0.02, -0.13))


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    yoke = b.bone("_yoke")
    waist = vm.split(torso, hips, 0.14, 0.14)

    # --- legs: ivory trousers, night shin guards, tall dark boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 0.98, 0.15, "hull+ink", "trim+ink", knee_role=NIGHT, d=0.16, boot_h=0.4,
                            toe=0.05, cuff_role=NIGHT)
        b.add(vm.loft([(-0.6, 0.074, 0.086, 2.6, 0.0, 0.012), (-0.72, 0.072, 0.084, 2.6, 0.0, 0.014),
                       (-0.82, 0.066, 0.078, 2.6, 0.0, 0.012)], 18, cap0=0.3, cap1=0.3), NIGHT, shin, at=name)

    # --- doublet, cuirass, split coat skirt, team belt.
    b.add(vm.loft([(-0.12, 0.15, 0.12, 2.8), (0.0, 0.19, 0.135, 3.0), (0.14, 0.19, 0.135, 3.0)], 22, cap0=0.3,
                  cap1=None), "hull+ink", hips, at="hips")
    tor = [(0.12, 0.2, 0.135, 3.0), (0.3, 0.205, 0.14, 3.0), (0.48, 0.24, 0.15, 3.2), (0.64, 0.245, 0.15, 3.2),
           (0.72, 0.2, 0.125, 2.6), (0.76, 0.12, 0.09, 2.2)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    cuir = [(0.36, 0.222, 0.155, 3.4), (0.5, 0.252, 0.165, 3.6), (0.64, 0.255, 0.162, 3.6), (0.7, 0.22, 0.14, 3.0)]
    b.add(vm.loft(cuir, 28, cap0=0.2, cap1=None), NIGHT, torso, at="torso")
    seam = [tuple(k.soft_point(0.252, 0.165, 3.6, 0.0, y, lift=0.003)[0]) for y in (0.38, 0.48, 0.58, 0.66)]
    b.add(vm.tube(seam, 0.012, 6), BRIGHT, torso, at="torso", ao=False)
    b.add(vm.band(0.28, 0.34, 0.215, 0.148, 3.0, 0.03), "team", waist, at="torso")
    b.add(vm.cylinder(0.04, 0.04, 0.02, 16, 0.005), "accent", torso, at="torso", local=tr(0, 0.31, 0.15) @ rot(x=90))
    # Coat skirt: two front panels and a back panel, hanging from the belt.
    for sx in (-1.0, 1.0):
        panel = vm.slab([(-0.09, 0.0), (0.09, 0.0), (0.1, -0.3), (-0.07, -0.32)], 0.022, 0.008)
        b.add(panel, "hull+ink", hips, at="torso", local=tr(0.1 * sx, 0.28, 0.14) @ rot(x=8, y=12 * sx))
    back = vm.slab([(-0.18, 0.0), (0.18, 0.0), (0.2, -0.34), (-0.2, -0.34)], 0.022, 0.008)
    b.add(back, "hull+ink", hips, at="torso", local=tr(0, 0.28, -0.14) @ rot(x=-8))
    # High fencing collar.
    b.add(vm.band(0.7, 0.8, 0.12, 0.1, 2.4, 0.02), NIGHT, torso, at="torso")
    # Capelet over the left shoulder.
    cape = vm.sphere_patch(0.2, -10, 150, -50, 60, 16, 8, ry=0.22, rz=0.18, center=(0.0, 0.0, 0.0))
    b.add(cape, NIGHT, torso, at="torso", local=tr(0.17, 0.62, -0.02) @ rot(y=-60))

    # --- arms: ivory sleeves, night pauldrons, bracers, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.62, 0.12, "hull+ink")
        b.add(vm.ellipsoid(0.1, 0.075, 0.12, 18, 10), NIGHT, upper, at=name, local=tr(0.02 * side, 0.03, 0))
        b.add(vm.loft([(-0.03, 0.09, 0.105, 2.6), (-0.09, 0.085, 0.1, 2.6)], 18, cap0=None, cap1=None), NIGHT, upper,
              at=name, local=tr(0.015 * side, 0, 0))
        b.add(vm.loft([(-0.38, 0.058, 0.058, 2.4), (-0.48, 0.062, 0.062, 2.4), (-0.56, 0.06, 0.06, 2.4)], 16,
                      cap0=0.3, cap1=0.3), "trim+ink", fore, at=name)
        k.glove(b, name, hand, side, fore, "trim+ink", r=0.048)

    # --- head: face, split mask, cowl.
    b.add(vm.ellipsoid(0.13, 0.15, 0.135, 22, 12), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.142, -75, -1.5, -42, 40, 12, 8, ry=0.16, rz=0.146), BRIGHT, head, at="head", ao=False)
    b.add(vm.sphere_patch(0.142, 1.5, 75, -42, 40, 12, 8, ry=0.16, rz=0.146), "paint2", head, at="head")
    b.add(vm.rbox(0.022, 0.28, 0.03, 0.4), "team", head, at="head", local=tr(0, 0.0, 0.143))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.055, 0.016, 0.02, 0.4), DARK, head, at="head",
              local=tr(0.05 * sx, 0.02, 0.137) @ rot(y=20 * sx, z=-8 * sx))
    cowl = vm.sphere_patch(0.152, 60, 300, -40, 80, 20, 8, ry=0.17, rz=0.156, center=(0, 0.0, -0.005))
    b.add(cowl, NIGHT, head, at="head")
    b.add(vm.torus(0.135, 0.02, 24, 6), NIGHT, head, at="head", local=tr(0, -0.12, -0.01))

    # --- the balance yoke: beam, end caps, fulcrum, hangers, pans.
    b.add(vm.cylinder(0.024, 0.024, 1.0, 14, 0.008), "trim+ink", yoke, at="_yoke", local=tr(-0.5, 0, 0) @ rot(z=-90))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.035, 0.035, 0.035, 12, 8), "accent", yoke, at="_yoke", local=tr(0.51 * sx, 0, 0))
        for a in (0, 120, 240):
            ax = math.radians(a)
            b.add(vm.tube([(0.48 * sx, -0.01, 0.0), (0.48 * sx + 0.06 * math.cos(ax), -0.13, 0.06 * math.sin(ax))],
                          0.006, 5), "trim", yoke, at="_yoke")
    fulcrum = vm.slab([(-0.065, 0.0), (0.065, 0.0), (0.0, 0.13)], 0.06, 0.012)
    b.add(fulcrum, "team", yoke, at="_yoke", local=tr(0, 0.015, 0))
    b.add(vm.cylinder(0.04, 0.04, 0.07, 14, 0.006), "trim", yoke, at="_yoke", local=tr(0, 0, -0.035) @ rot(x=90))
    for sx, role in ((-1.0, BRIGHT), (1.0, DGLOW)):
        pan = vm.lathe([(0.02, -0.165), (0.07, -0.15), (0.095, -0.12), (0.1, -0.11)], 20, cap0=True, cap1=True)
        b.add(pan, role, yoke, at="_yoke", local=tr(0.48 * sx, 0, 0), ao=False)
        b.add(vm.torus(0.1, 0.008, 20, 5), "trim", yoke, at="_yoke", local=tr(0.48 * sx, -0.11, 0))

    sword(b, "_blade_r", BRIGHT, "trim")
    sword(b, "_blade_l", "paint2+ink", DGLOW)
