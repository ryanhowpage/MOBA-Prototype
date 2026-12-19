"""Magnetar, Mage (Kestrel gravity): a researcher fused with a dead star.

A navy containment suit with ribbed joints and magnetic-sole boots; a
heavy stepped collar with the team ring, open at the top where the head
should be; a chest containment window glowing through a bolted frame; a
long lab coat of six hanging armor plates, each with its glowing seam and
a hinge; wrist emitters (glowing rings in dark cuffs). Above the collar,
the blinding core with its two magnetic pole spikes, wrapped in three
tilted field-line rings, each with its riding charge bead.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:1E2230"
STEEL = "rgb:8A90A0"
BOOT = "rgb:262A38+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    core = b.bone("_core")
    waist = vm.split(torso, hips, 0.12, 0.12)

    # --- legs: suit legs with ribbed knees, magnetic-sole boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.97, 0.14, pants="hull+ink", boot=BOOT, sole="rgb:14161E",
                                knee=0.5, boot_top=0.74, toe=1.6, bulk=1.15, n=2.4, boot_n=3.0)
        for y in (-0.45, -0.485, -0.52):
            b.add(vm.torus(0.086, 0.01, 18, 6), "trim", kr, at=name, local=tr(0, y, 0.004))
        b.add(vm.rbox(0.17, 0.03, 0.24, 0.3), "tint", shin, at=name, local=tr(0, -0.955, 0.05), ao=False)
        b.add(vm.band(-0.72, -0.69, 0.088, 0.092, 3.0, 0.012), "trim", shin, at=name)

    k.pelvis(b, hips, 0.34, 0.26, role="hull+ink", y0=-0.05, y1=0.18)

    # --- torso: a containment suit, the chest window, the collar.
    tor = [(0.03, 0.18, 0.13, 2.8), (0.16, 0.19, 0.135, 3.0), (0.4, 0.21, 0.14, 3.2), (0.56, 0.215, 0.14, 3.2),
           (0.64, 0.2, 0.135, 3.0), (0.68, 0.17, 0.12, 2.8)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.1), "hull+ink", waist, at="torso")
    for y in (0.3, 0.56):
        b.add(k.seam_ring(tor, y, 28, thick=0.01, height=0.012), "trim", waist, at="torso")
    p, n = k.surf(tor, 0.0, 0.45, lift=0.0)
    face = k.facing(p, n)
    b.add(vm.rbox(0.26, 0.28, 0.035, 0.25), "trim+ink", torso, at="torso", local=face @ tr(0, 0, 0.008))
    b.add(vm.rbox(0.18, 0.2, 0.03, 0.3), "tint", torso, at="torso", local=face @ tr(0, 0, 0.02), ao=False)
    for x in (-0.05, 0.05):
        b.add(vm.rbox(0.012, 0.2, 0.034, 0.3), "trim", torso, at="torso", local=face @ tr(x, 0, 0.022))
    for sx in (-0.11, 0.11):
        for sy in (-0.12, 0.12):
            b.add(k.rivet(0.013), STEEL, torso, at="torso", local=face @ tr(sx, sy, 0.03))
    # Belt.
    b.add(vm.band(0.12, 0.18, 0.2, 0.14, 3.0, 0.03, 28), "trim+ink", waist, at="torso")
    # Heavy collar: stepped rings, the team ring, an open glowing throat.
    b.add(vm.lathe([(0.17, 0.62), (0.23, 0.66), (0.255, 0.7), (0.25, 0.74), (0.215, 0.77), (0.19, 0.78)], 32),
          "trim+ink", torso, at="torso")
    b.add(vm.torus(0.255, 0.02, 40, 8), "team", torso, at="torso", local=tr(0, 0.67, 0))
    b.add(vm.cylinder(0.17, 0.17, 0.02, 28, 0.004), "tint", torso, at="torso", local=tr(0, 0.765, 0), ao=False)
    for a in range(6):
        ang = math.radians(30 + 60 * a)
        b.add(vm.rbox(0.05, 0.05, 0.03, 0.3), STEEL, torso, at="torso",
              local=tr(0.24 * math.sin(ang), 0.72, 0.24 * math.cos(ang)) @ rot(y=math.degrees(ang)))

    # --- the coat: six hanging armor plates (each on its own pivot).
    for i in range(6):
        path = "0/2/%d" % (9 + i)
        pb = b.bone(path)
        front = i >= 3
        x = (i % 3 - 1)
        bend = (lambda f: (lambda co: Vector((co.x, co.y, co.z + (1.0 if f else -1.0) * (0.6 * co.x * co.x)))))(front)
        plate = vm.deform(vm.rbox(0.135, 0.44, 0.028, 0.3), bend)
        b.add(plate, "hull+ink", pb, at=path, local=tr(0, -0.21, 0.0) @ rot(y=x * (10 if front else -10)))
        sgn = 1.0 if front else -1.0
        b.add(vm.rbox(0.02, 0.36, 0.012, 0.3), "tint", pb, at=path, local=tr(0, -0.21, 0.018 * sgn), ao=False)
        b.add(vm.rbox(0.13, 0.03, 0.034, 0.3), "trim", pb, at=path, local=tr(0, -0.42, 0.0))
        b.add(vm.cylinder(0.018, 0.018, 0.12, 10, 0.004), STEEL, pb, at=path, local=tr(-0.06, 0.0, 0.0) @ rot(z=-90))

    # --- arms: suit sleeves, ribbed elbows, emitter cuffs, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.62, 0.11, sleeve="hull+ink", elbow=0.48, bulk=1.25, end=0.86, rigid=True)
        b.add(vm.loft([(0.07, 0.085, 0.085, 2.6), (0.02, 0.095, 0.092, 2.6), (-0.07, 0.085, 0.082, 2.6)], 16,
                      cap0=0.5, cap1=None), "trim+ink", upper, at=name)
        for y in (-0.27, -0.3, -0.33):
            b.add(vm.torus(0.07, 0.009, 16, 5), "trim", er, at=name, local=tr(0, y, 0.0))
        em = b.bone("_emitters[%d]" % (0 if side > 0 else 1))
        hy = k.hand_y(b, name, hand)
        b.add(vm.band(hy + 0.02, hy + 0.11, 0.075, 0.075, 2.6, 0.02), DARK + "+ink", fore, at=name)
        b.add(vm.torus(0.085, 0.016, 24, 8), "var:_emit_mat", em, at=name, local=tr(0, hy + 0.065, 0), ao=False)
        k.glove(b, name, hand, fore, side, role=DARK + "+ink", size=1.0, at_y=hy - 0.02)

    # --- the core, its poles and the field rings (on the head node).
    b.add(vm.ellipsoid(0.13, 0.13, 0.13, 24, 14), "var:_core_mat", core, at="_core", ao=False)
    for s in (1.0, -1.0):
        spike = vm.lathe([(0.055, 0.0), (0.04, 0.12), (0.022, 0.3), (0.004, 0.5)], 12, cap0=True, cap1=True)
        b.add(spike, "core", head, at="head", local=tr(0, 0.11 * s, 0) @ rot(x=0 if s > 0 else 180), ao=False)
        b.add(vm.torus(0.05, 0.012, 16, 6), STEEL, head, at="head", local=tr(0, 0.13 * s, 0))
    for i in range(3):
        name = "_fields[%d]" % i
        fb = b.bone(name)
        r = 0.3075 + i * 0.07
        b.add(vm.moved(vm.torus(r, 0.012, 48, 6), vm.scl(1, 1, 1.5)), "tint", fb, at=name, ao=False)
        b.add(vm.ellipsoid(0.035, 0.035, 0.035, 12, 6), "core", fb, at=name, local=tr(0.31 + i * 0.07, 0, 0), ao=False)
