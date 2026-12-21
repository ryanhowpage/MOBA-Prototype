"""Torque, Fighter (Kestrel industry): a squat drill-rig mech.

Scuffed safety-orange plates with black hazard stripes over a dark frame:
a wide, stepped chest with a striped hazard panel and the team band, a low
cab in place of a head with an amber slit window, work lights and a roll
bar; the chest clutch lever; heavy shoulder blocks, pistoned arms and dark
three-fingered fists; stubby legs on wide treaded feet. On the back, the
flywheel on its mount: a spoked steel wheel taller than the cab with an
amber rim and hub. In the right hand, the spanner: a long hex shaft with a
rubber grip and an open jaw.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

STEEL = "rgb:9A9CA2"
DARK = "rgb:2E2C2A+metal"
RUBBER = "rgb:1B1A19"
LAMP = "var:_lamp_mat"
RIM = "var:_rim_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    wheel = b.bone("_wheel")
    spanner = b.bone("_spanner")
    lever = b.bone("_lever")
    waist = vm.split(torso, hips, 0.14, 0.26)

    # --- legs: stubby armored legs, orange thigh plates, treaded feet.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.72, 0.24, pants="hull+ink", boot=DARK + "+ink", sole=RUBBER,
                                knee=0.46, boot_top=0.74, toe=1.55, bulk=1.08, n=3.6, boot_n=4.2, rigid=True)
        b.add(vm.band(-0.08, -0.02, 0.14, 0.15, 4.0, 0.025), "trim", thigh, at=name)
        b.add(vm.rbox(0.25, 0.16, 0.07, 0.3), "hull+ink", shin, at=name, local=tr(0, -0.43, 0.12) @ rot(x=-6))
        for x in (-0.08, 0.08):
            b.add(k.rivet(0.014), STEEL, shin, at=name, local=tr(x, -0.39, 0.16))
        b.add(vm.ellipsoid(0.085, 0.07, 0.05, 14, 8), DARK, kr, at=name, local=tr(0, -0.33, 0.125))
        for i in range(4):
            b.add(vm.rbox(0.27, 0.02, 0.03, 0.3), RUBBER, shin, at=name, local=tr(0, -0.71, -0.08 + i * 0.08))

    k.pelvis(b, hips, 0.6, 0.42, role=DARK + "+ink", y0=-0.06, y1=0.17, n=4.0)

    # --- torso: dark frame, orange chest armor, a stepped top.
    tor = [(0.02, 0.33, 0.22, 4.0), (0.16, 0.35, 0.235, 4.0), (0.4, 0.4, 0.26, 4.4), (0.62, 0.41, 0.26, 4.6),
           (0.76, 0.38, 0.24, 4.2), (0.8, 0.3, 0.2, 3.6)]
    b.add(vm.loft(tor, 32, cap0=None, cap1=0.15), "trim+ink", waist, at="torso")
    armor = [(0.26, 0.415, 0.272, 4.6), (0.4, 0.42, 0.275, 4.6), (0.62, 0.43, 0.275, 4.8), (0.74, 0.4, 0.258, 4.4)]
    b.add(vm.loft(armor, 32, cap0=0.05, cap1=0.12), "hull+ink", torso, at="torso")
    b.add(vm.band(0.17, 0.23, 0.37, 0.25, 4.0, 0.03, 32), "team", waist, at="torso")
    # Hazard panel across the chest: dark bars at 35 degrees on orange.
    p, n = k.surf(armor, 0.0, 0.44, lift=0.0)
    face = k.facing(p, n)
    b.add(vm.rbox(0.62, 0.2, 0.025, 0.3), "hull", torso, at="torso", local=face @ tr(0, 0, 0.006))
    for i in range(6):
        bar = vm.slab([(-0.03, -0.1), (0.03, -0.1), (0.1, 0.1), (0.04, 0.1)], 0.02, 0.004)
        b.add(bar, "trim", torso, at="torso", local=face @ tr(-0.26 + i * 0.09, 0, 0.022))
    for sx in (-0.29, 0.29):
        for sy in (0.62, 0.3):
            q, m = k.surf(armor, sx, sy, lift=0.002)
            b.add(k.rivet(0.016), STEEL, torso, at="torso", local=k.facing(q, m))
    # Exhaust pipes behind the shoulders.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.045, 0.3, 12, 0.008), DARK + "+ink", torso, at="torso", local=tr(0.28 * sx, 0.62, -0.24))
        b.add(vm.cylinder(0.05, 0.05, 0.03, 12, 0.006), STEEL, torso, at="torso", local=tr(0.28 * sx, 0.9, -0.24))
    # The clutch lever (it slams down on W).
    b.add(vm.rbox(0.1, 0.08, 0.06, 0.3), DARK, torso, at="torso", local=tr(0.22, 0.6, 0.275))
    b.add(vm.cylinder(0.02, 0.02, 0.2, 10, 0.004), STEEL, lever, at="_lever")
    b.add(vm.ellipsoid(0.045, 0.045, 0.045, 14, 8), LAMP, lever, at="_lever", local=tr(0, 0.21, 0), ao=False)

    # --- the flywheel on its back mount.
    b.add(vm.rbox(0.18, 0.5, 0.12, 0.25), DARK + "+ink", torso, at="torso", local=tr(0, 0.52, -0.29))
    b.add(vm.cylinder(0.07, 0.07, 0.24, 14, 0.01), STEEL, torso, at="torso", local=tr(-0.12, 0.87, -0.39) @ rot(z=-90))
    # In the wheel's space: disk in the YZ plane, axle along X.
    b.add(vm.cylinder(0.43, 0.43, 0.05, 40, 0.008), STEEL + "+ink", wheel, at="_wheel", local=rot(z=90) @ tr(0, -0.025, 0))
    for k6 in range(6):
        a = 60 * k6
        b.add(vm.rbox(0.07, 0.78, 0.04, 0.3), DARK, wheel, at="_wheel", local=rot(x=a) @ tr(0.0, 0.0, 0.0) @ rot(y=90))
    b.add(vm.torus(0.48, 0.05, 48, 10), RIM, wheel, at="_wheel", local=rot(z=90), ao=False)
    b.add(vm.torus(0.43, 0.025, 48, 6), DARK, wheel, at="_wheel", local=rot(z=90) @ tr(0, 0.035, 0))
    b.add(vm.torus(0.43, 0.025, 48, 6), DARK, wheel, at="_wheel", local=rot(z=90) @ tr(0, -0.035, 0))
    b.add(vm.cylinder(0.11, 0.11, 0.14, 18, 0.015), LAMP, wheel, at="_wheel", local=rot(z=90) @ tr(0, -0.07, 0), ao=False)
    for k8 in range(8):
        a = math.radians(45 * k8)
        b.add(vm.ellipsoid(0.02, 0.02, 0.02, 8, 6), DARK, wheel, at="_wheel",
              local=tr(0.03, 0.39 * math.cos(a), 0.39 * math.sin(a)))

    # --- arms: orange shoulder blocks, pistoned arms, dark fists.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.62, 0.2, sleeve="trim+ink", elbow=0.46, n=3.2, end=0.82, rigid=True)
        b.add(vm.rbox(0.3, 0.2, 0.32, 0.3), "hull+ink", upper, at=name, local=tr(0.015 * side, 0.02, 0))
        b.add(vm.rbox(0.24, 0.05, 0.26, 0.3), "trim", upper, at=name, local=tr(0.015 * side, 0.125, 0))
        b.add(vm.rbox(0.18, 0.18, 0.2, 0.3), "hull+ink", upper, at=name, local=tr(0, -0.16, 0.0))
        b.add(vm.torus(0.1, 0.02, 20, 8), DARK, er, at=name, local=tr(0, -0.285, 0))
        b.add(vm.cylinder(0.018, 0.018, 0.22, 8), STEEL, er, at=name, local=tr(0, -0.4, 0.1))
        b.add(vm.band(-0.56, -0.5, 0.12, 0.12, 3.0, 0.03), "hull+ink", fore, at=name)
        k.claw(b, name, hand, fore, side, role=DARK + "+ink", joint=STEEL, size=1.25)

    # --- the cab in place of a head.
    cab = [(-0.11, 0.21, 0.17, 4.2), (0.0, 0.22, 0.18, 4.4), (0.08, 0.215, 0.175, 4.2), (0.11, 0.2, 0.16, 3.8)]
    b.add(vm.loft(cab, 28, cap0=0.1, cap1=0.1), "hull+ink", head, at="head")
    b.add(vm.rbox(0.38, 0.09, 0.04, 0.35), "trim", head, at="head", local=tr(0, 0.02, 0.17))
    b.add(vm.rbox(0.32, 0.045, 0.03, 0.4), LAMP, head, at="head", local=tr(0, 0.02, 0.186), ao=False)
    b.add(vm.rbox(0.44, 0.03, 0.36, 0.3), "trim", head, at="head", local=tr(0, 0.125, 0))
    # Roll bar and two work lights.
    bar = [(-0.19, 0.13, -0.12), (-0.19, 0.22, -0.08), (-0.12, 0.26, -0.06), (0.12, 0.26, -0.06), (0.19, 0.22, -0.08),
           (0.19, 0.13, -0.12)]
    b.add(vm.tube(bar, 0.02, 8), DARK, head, at="head")
    for sx in (-0.12, 0.12):
        k.lamp(b, DARK, LAMP, head, "head", tr(sx, 0.26, -0.03), r=0.03, depth=0.04)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.02, 0.1, 0.24, 0.3), "trim", head, at="head", local=tr(0.218 * sx, 0, 0))

    # --- the spanner (its space: handle along +Y from the grip).
    b.add(vm.cylinder(0.035, 0.035, 1.1, 6, 0.006, n=2.0), STEEL + "+ink", spanner, at="_spanner", local=tr(0, -0.05, 0))
    b.add(vm.cylinder(0.048, 0.048, 0.32, 14, 0.012), RUBBER, spanner, at="_spanner", local=tr(0, -0.2, 0))
    for y in (-0.15, -0.05, 0.05):
        b.add(vm.torus(0.048, 0.008, 14, 5), DARK, spanner, at="_spanner", local=tr(0, y, 0))
    b.add(vm.cylinder(0.055, 0.04, 0.06, 14, 0.01), DARK, spanner, at="_spanner", local=tr(0, -0.25, 0))
    # The open jaw: a C-shaped head with the amber glow strip.
    jaw = [(-0.06, 0.0), (0.06, 0.0), (0.18, 0.08), (0.2, 0.22), (0.15, 0.32), (0.08, 0.32), (0.08, 0.2),
           (0.0, 0.15), (-0.08, 0.2), (-0.08, 0.32), (-0.15, 0.32), (-0.2, 0.22), (-0.18, 0.08)]
    b.add(vm.slab(jaw, 0.08, 0.012), STEEL + "+ink", spanner, at="_spanner", local=tr(0, 1.02, 0))
    b.add(vm.rbox(0.2, 0.025, 0.085, 0.3), RIM, spanner, at="_spanner", local=tr(0, 1.07, 0), ao=False)
