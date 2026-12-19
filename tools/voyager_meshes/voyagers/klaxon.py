"""Klaxon, Engage (Kestrel industry): a hulking refinery alarm robot.

A barrel-chested graphite body with a speaker grille over its glowing alarm
panel, bolted seams and amber hazard livery on the shoulders and shins; a
squat head with a strobe visor slit under a caged rotating beacon dome; two
flared alarm horns on the shoulders with glowing mouths; heavy pistoned arms
ending in three-fingered block fists; thick legs on wide hazard-toed feet;
a stubby antenna mast and a battery pack on the back.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

STEEL = "rgb:8C8E96"
DARK = "rgb:2B2A2B+metal"
RUBBER = "rgb:1A1A1C"
HORN = "var:_horn_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    beacon = b.bone("_beacon")
    waist = vm.split(torso, hips, 0.14, 0.26)

    # --- legs: thick pistoned legs, amber shin guards, wide hazard feet.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.78, 0.26, pants="hull+ink", boot=DARK + "+ink", sole=RUBBER,
                                knee=0.48, boot_top=0.8, toe=1.55, bulk=1.05, n=3.6, boot_n=4.0, rigid=True)
        # Knee cap and a piston down the back of the shin.
        b.add(vm.ellipsoid(0.1, 0.09, 0.06, 16, 8), DARK + "+ink", kr, at=name, local=tr(0, -0.37, 0.125))
        b.add(vm.cylinder(0.022, 0.022, 0.26, 10, 0.005), STEEL, kr, at=name, local=tr(0, -0.6, -0.12) @ rot(x=4))
        b.add(vm.cylinder(0.034, 0.034, 0.12, 10, 0.006), DARK, shin, at=name, local=tr(0, -0.64, -0.122))
        # Amber shin guard (livery) with two rivets.
        shin_r = [(-0.42, 0.12, 0.14, 3.6, 0.0, 0.01), (-0.6, 0.118, 0.138, 3.6, 0.0, 0.01)]
        b.add(vm.slab([(-0.13, -0.13), (0.13, -0.13), (0.14, 0.1), (0.0, 0.14), (-0.14, 0.1)], 0.05, 0.014),
              "paint2", shin, at=name, local=tr(0, -0.52, 0.13))
        b.add(vm.band(-0.66, -0.56, 0.145, 0.15, 4.0, 0.03, cz=0.004), "paint2", shin, at=name)
        for x in (-0.06, 0.06):
            b.add(k.rivet(0.014), STEEL, shin, at=name, local=tr(x, -0.46, 0.158))
        # Hazard toe strip (the old glowing toe line).
        b.add(vm.rbox(0.3, 0.04, 0.05, 0.3), HORN, shin, at=name, local=tr(0, -0.7, 0.3), ao=False)

    k.pelvis(b, hips, 0.66, 0.46, role=DARK + "+ink", y0=-0.06, y1=0.16, n=4.0)

    # --- torso: a barrel chest, wider at the top, soft-square.
    tor = [(0.02, 0.36, 0.25, 4.0), (0.14, 0.38, 0.26, 4.0), (0.38, 0.43, 0.285, 4.2), (0.6, 0.45, 0.29, 4.4),
           (0.7, 0.43, 0.28, 4.2), (0.76, 0.36, 0.25, 3.6)]
    # Low shoulders so the squat head and its strobe slit sit clear on top.
    b.add(vm.loft(tor, 32, cap0=None, cap1=0.06), "hull+ink", waist, at="torso")
    for y in (0.3, 0.66):
        b.add(k.seam_ring(tor, y, 32), "trim", waist, at="torso")
    # Team band at the waist.
    b.add(vm.band(0.09, 0.15, 0.395, 0.272, 4.0, 0.03, 32), "team", waist, at="torso")
    # Speaker grille: a glowing panel under five dark slats, in a bolted frame.
    p, n = k.surf(tor, 0.0, 0.4, lift=0.0)
    face = k.facing(p, n)
    b.add(vm.rbox(0.56, 0.36, 0.03, 0.3), DARK + "+ink", torso, at="torso", local=face @ tr(0, 0, 0.004))
    b.add(vm.rbox(0.48, 0.28, 0.02, 0.3), HORN, torso, at="torso", local=face @ tr(0, 0, 0.012), ao=False)
    for i in range(5):
        b.add(vm.cylinder(0.018, 0.018, 0.48, 10, 0.004), DARK, torso, at="torso",
              local=face @ tr(-0.24, -0.11 + i * 0.055, 0.03) @ rot(z=-90))
    for sx in (-0.25, 0.25):
        for sy in (-0.15, 0.15):
            b.add(k.rivet(0.016), STEEL, torso, at="torso", local=face @ tr(sx, sy, 0.02))
    # Back: a battery pack with vents and cables.
    b.add(vm.rbox(0.56, 0.48, 0.16, 0.25), DARK + "+ink", torso, at="torso", local=tr(0, 0.5, -0.32))
    for i in range(4):
        b.add(vm.rbox(0.42, 0.03, 0.03, 0.3), "trim", torso, at="torso", local=tr(0, 0.38 + i * 0.07, -0.405))
    b.add(vm.rbox(0.2, 0.08, 0.04, 0.3), "paint2", torso, at="torso", local=tr(0.12, 0.69, -0.4))
    for sx in (-1.0, 1.0):
        cable = [(0.2 * sx, 0.3, -0.38), (0.3 * sx, 0.22, -0.32), (0.36 * sx, 0.18, -0.2)]
        b.add(vm.tube(cable, 0.022, 8), RUBBER, torso, at="torso")
    # Antenna mast on the back with the beacon tip.
    b.add(vm.cylinder(0.035, 0.028, 0.12, 10, 0.006), DARK, torso, at="torso", local=tr(-0.24, 0.66, -0.24))
    b.add(vm.cylinder(0.02, 0.014, 0.44, 8), STEEL, torso, at="torso", local=tr(-0.24, 0.72, -0.24) @ rot(x=-10))
    b.add(vm.ellipsoid(0.045, 0.045, 0.045, 12, 8), "var:_beacon_mat", torso, at="torso",
          local=tr(-0.24, 1.17, -0.32), ao=False)
    # Neck collar under the head.
    b.add(vm.cylinder(0.2, 0.18, 0.1, 24, 0.02, n=3.0), DARK + "+ink", torso, at="torso", local=tr(0, 0.82, 0.02))

    # --- horns: flared trumpets on the shoulders, glowing mouths.
    for name in ("_horns[0]", "_horns[1]"):
        hb = b.bone(name)
        bell = [(0.05, -0.06), (0.06, 0.04), (0.07, 0.12), (0.1, 0.2), (0.15, 0.26), (0.2, 0.3)]
        b.add(vm.lathe(bell, 24, cap0=True, cap1=False), STEEL + "+ink", hb, at=name, local=rot(x=90))
        # Speaker inside the mouth: a steel diaphragm with ridges and a glowing cap.
        b.add(vm.cylinder(0.17, 0.17, 0.02, 24, 0.004), STEEL, hb, at=name, local=tr(0, 0, 0.24) @ rot(x=90))
        for r in (0.07, 0.12):
            b.add(vm.torus(r, 0.012, 24, 6), DARK, hb, at=name, local=tr(0, 0, 0.262) @ rot(x=90))
        b.add(vm.ellipsoid(0.04, 0.04, 0.03, 14, 6), HORN, hb, at=name, local=tr(0, 0, 0.262), ao=False)
        b.add(vm.torus(0.19, 0.022, 28, 8), HORN, hb, at=name, local=tr(0, 0, 0.3) @ rot(x=90), ao=False)
        b.add(vm.rbox(0.14, 0.1, 0.16, 0.3), DARK + "+ink", hb, at=name, local=tr(0, -0.07, -0.05))
        for z in (0.07, 0.15):
            b.add(vm.torus(0.068 if z < 0.1 else 0.085, 0.01, 18, 6), DARK, hb, at=name, local=tr(0, 0, z) @ rot(x=90))

    # --- arms: shoulder blocks with amber caps, pistoned arms, block fists.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.66, 0.22, sleeve="hull+ink", elbow=0.46, n=3.2, end=0.8)
        b.add(vm.rbox(0.32, 0.22, 0.34, 0.3), "hull+ink", upper, at=name, local=tr(0.01 * side, 0.0, 0))
        b.add(vm.rbox(0.33, 0.06, 0.35, 0.35), "paint2", upper, at=name, local=tr(0.01 * side, 0.12, 0))
        for z in (-0.12, 0.12):
            b.add(k.rivet(0.014), STEEL, upper, at=name, local=tr(0.17 * side, 0.0, z) @ rot(y=90 * side))
        b.add(vm.torus(0.115, 0.022, 20, 8), DARK, er, at=name, local=tr(0, -0.3, 0))
        b.add(vm.cylinder(0.02, 0.02, 0.24, 8), STEEL, er, at=name, local=tr(0, -0.42, -0.11))
        # Wrist ring with the glowing hazard band, then the fist.
        b.add(vm.band(-0.6, -0.54, 0.13, 0.13, 3.0, 0.03), DARK + "+ink", fore, at=name)
        b.add(vm.band(-0.585, -0.555, 0.135, 0.135, 3.0, 0.01), HORN, fore, at=name)
        k.claw(b, name, hand, fore, side, role=DARK + "+ink", joint=STEEL, size=1.35)

    # --- head: squat box with a strobe slit, caged beacon on top.
    head_r = [(-0.1, 0.19, 0.17, 4.0), (0.0, 0.205, 0.185, 4.2), (0.08, 0.2, 0.18, 4.0), (0.11, 0.18, 0.16, 3.6)]
    b.add(vm.loft(head_r, 28, cap0=0.1, cap1=0.15), "hull+ink", head, at="head")
    b.add(vm.rbox(0.36, 0.08, 0.04, 0.35), DARK, head, at="head", local=tr(0, 0.0, 0.175))
    b.add(vm.rbox(0.3, 0.04, 0.03, 0.4), "var:_strobe_mat", head, at="head", local=tr(0, 0.0, 0.192), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.04, 0.03, 14, 0.006), DARK, head, at="head", local=tr(0.205 * sx, 0.0, 0.0) @ rot(z=90))
    # Beacon base, then the dome cage (stationary, on the head).
    b.add(vm.cylinder(0.17, 0.16, 0.07, 24, 0.012), DARK + "+ink", head, at="head", local=tr(0, 0.1, 0))
    b.add(vm.torus(0.165, 0.014, 28, 6), STEEL, head, at="head", local=tr(0, 0.175, 0))
    for a in range(4):
        ang = math.radians(45 + 90 * a)
        arc = []
        for j in range(9):
            t = j / 8.0
            ph = math.radians(t * 90)
            r = 0.165 * math.cos(ph)
            arc.append((r * math.cos(ang), 0.175 + 0.15 * math.sin(ph), r * math.sin(ang)))
        b.add(vm.tube(arc, 0.011, 6), STEEL, head, at="head")
    # The spinning dome and its strobe reflector.
    b.add(vm.ellipsoid(0.15, 0.13, 0.15, 24, 12), "var:_beacon_mat", beacon, at="_beacon", ao=False)
    b.add(vm.rbox(0.04, 0.16, 0.2, 0.3), "var:_strobe_mat", beacon, at="_beacon", local=tr(0.08, 0, 0), ao=False)
    b.add(vm.cylinder(0.04, 0.035, 0.06, 12, 0.008), DARK, beacon, at="_beacon", local=tr(0, 0.12, 0))
