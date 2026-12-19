"""Hush, Assassin (Vael): a small comms tech in warm-gray wraps.

A low, slight figure in linen wraps: wrapped legs with bone-colored bands,
bone shin guards and split-toe soft boots; a fitted wrap top with crossing
straps, the team strap across the chest, a scarf collar and a belt with a
comms box and stub antenna; bone shoulder pads and forearm wraps, dark
gloves; a hooded head with a dark face mask and a glowing visor slit under
an oversized headset: a padded band over the top, two big earcups (their own
nodes, so they snap open) with cushion rings and glowing cracks, and a mic
boom. Twin short tanto blades with wrapped grips and guards. The static
dashes and after-images stay the model's own parts.
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

BONE = "paint2+ink"
DARK = "rgb:1D1A22"
BLADE = "var:_blade_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    for i in range(6):
        b.keep_part("_static[%d]" % i)
    for p in ("1/0", "1/1", "2/0", "2/1"):
        b.keep_part(p)
    waist = vm.split(torso, hips, 0.12, 0.12)

    # --- legs: wrapped legs, bone wrap bands, shin guards, soft boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 0.82, 0.11, "hull+ink", "trim+ink", knee_role=BONE, d=0.12, boot_h=0.2,
                            toe=0.05)
        for y in (-0.12, -0.26):
            # Built around y=0 and tilted about its own center, so the band
            # stays on the thigh instead of swinging out around the hip.
            b.add(vm.band(-0.02, 0.02, 0.058, 0.062, 2.4, 0.012), BONE, thigh, at=name,
                  local=tr(0, y, 0) @ rot(z=6) if y < -0.2 else tr(0, y, 0))
        b.add(vm.loft([(-0.46, 0.056, 0.064, 2.6, 0.0, 0.008), (-0.56, 0.058, 0.066, 2.6, 0.0, 0.01),
                       (-0.62, 0.055, 0.062, 2.6, 0.0, 0.008)], 16, cap0=0.3, cap1=0.3), BONE, shin, at=name)
        b.add(vm.rbox(0.008, 0.04, 0.06, 0.3), DARK, shin, at=name, local=tr(0.012, -0.8, 0.07))

    # --- wrap top, straps, scarf, belt with comms box.
    b.add(vm.loft([(-0.1, 0.12, 0.1, 2.6), (0.0, 0.15, 0.11, 2.8), (0.12, 0.15, 0.11, 2.8)], 20, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    tor = [(0.1, 0.14, 0.1, 2.8), (0.24, 0.14, 0.1, 2.8), (0.4, 0.165, 0.11, 3.0), (0.52, 0.17, 0.112, 3.0),
           (0.6, 0.14, 0.095, 2.6), (0.64, 0.09, 0.07, 2.2)]
    b.add(vm.loft(tor, 24, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for j in range(6):
            t = j / 5.0
            y = vm.lerp(0.58, 0.16, t)
            x = sx * vm.lerp(0.1, -0.1, t)
            rx = 0.17 if y > 0.38 else vm.lerp(0.14, 0.165, (y - 0.1) / 0.3)
            p, n = k.soft_point(rx, 0.112 if y > 0.38 else 0.105, 3.0, x, y, lift=0.006)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.04, 0.01), BONE, torso, at="torso")
    b.add(vm.band(0.53, 0.575, 0.178, 0.12, 3.0, 0.025), "team", torso, at="torso")
    b.add(vm.band(0.14, 0.18, 0.15, 0.108, 2.8, 0.02), "trim", waist, at="torso")
    b.add(vm.rbox(0.08, 0.1, 0.05, 0.35), "trim+ink", hips, at="torso", local=tr(-0.1, 0.12, 0.1))
    b.add(vm.rbox(0.04, 0.02, 0.02, 0.3), "core", hips, at="torso", local=tr(-0.1, 0.14, 0.126), ao=False)
    b.add(vm.tube([(-0.12, 0.17, 0.09), (-0.14, 0.32, 0.07)], 0.006, 5), "trim", hips, at="torso")
    scarf = [(0.56, 0.12, 0.09, 2.4), (0.62, 0.115, 0.09, 2.4), (0.68, 0.09, 0.075, 2.2), (0.71, 0.075, 0.068, 2.2)]
    b.add(vm.loft(scarf, 20, cap0=None, cap1=None), BONE, torso, at="torso")
    tail = vm.slab([(-0.04, 0.0), (0.04, 0.0), (0.05, -0.24), (0.0, -0.28), (-0.03, -0.22)], 0.018, 0.006)
    b.add(tail, BONE, torso, at="torso", local=tr(0.05, 0.6, -0.1) @ rot(x=-12, z=-8))

    # --- arms: wrapped sleeves, bone shoulder pads and wraps, dark gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.5, 0.08, "hull+ink")
        b.add(vm.ellipsoid(0.07, 0.055, 0.08, 16, 8), BONE, upper, at=name, local=tr(0.015 * side, 0.02, 0))
        for y in (-0.33, -0.37, -0.41):
            b.add(vm.band(-0.015, 0.015, 0.045, 0.045, 2.2, 0.01), BONE, fore, at=name,
                  local=tr(0, y, 0) @ rot(z=8 * side))
        k.glove(b, name, hand, side, fore, "trim+ink", r=0.036)

    # --- hooded head, face mask, visor, headset band and mic.
    b.add(vm.ellipsoid(0.13, 0.145, 0.132, 22, 12), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.136, -62, 62, -55, 14, 16, 6, ry=0.15, rz=0.138), DARK, head, at="head")
    b.add(vm.sphere_patch(0.14, -42, 42, -2, 8, 12, 2, ry=0.153, rz=0.142), "core", head, at="head", ao=False)
    hood = vm.sphere_patch(0.146, 70, 290, -50, 85, 18, 8, ry=0.162, rz=0.148)
    b.add(hood, "hull+ink", head, at="head")
    arc = []
    for j in range(15):
        a = math.radians(vm.lerp(-80, 80, j / 14.0))
        arc.append((0.175 * math.sin(a), 0.04 + 0.16 * math.cos(a), 0.0))
    b.add(vm.tube(arc, 0.022, 8), "trim+ink", head, at="head")
    b.add(vm.rbox(0.08, 0.03, 0.06, 0.4), "hull+ink", head, at="head", local=tr(0, 0.205, 0))
    for i, sx in ((0, -1.0), (1, 1.0)):
        name = "_cups[%d]" % i
        cup = b.bone(name)
        place = rot(z=-90 * sx)
        b.add(vm.cylinder(0.095, 0.09, 0.085, 22, 0.02), "hull+ink", cup, at=name, local=place @ tr(0, -0.04, 0))
        b.add(vm.torus(0.075, 0.018, 20, 6), "trim", cup, at=name, local=place @ tr(0, -0.045, 0))
        crack = [(0.04 * sx + 0.0, 0.06, 0.02), (0.045 * sx, 0.02, 0.0), (0.046 * sx, -0.01, 0.035), (0.045 * sx, -0.05, 0.01)]
        crack = [(0.045 * sx, y, z) for _, y, z in crack]
        b.add(vm.tube(crack, 0.008, 5), "core", cup, at=name, ao=False)
        b.add(vm.cylinder(0.03, 0.03, 0.01, 12, 0.003), "accent", cup, at=name, local=place @ tr(0, 0.045, 0))
        if sx > 0:
            boom = [(0.04, -0.03, 0.04), (0.02, -0.08, 0.11), (-0.04, -0.1, 0.15)]
            b.add(vm.tube(boom, 0.008, 6), "trim", cup, at=name)
            b.add(vm.ellipsoid(0.016, 0.016, 0.016, 10, 6), "core", cup, at=name, local=tr(-0.045, -0.1, 0.152),
                  ao=False)

    # --- twin tanto blades.
    for i in range(2):
        name = "_blades[%d]" % i
        bl = b.bone(name)
        b.add(vm.cylinder(0.022, 0.02, 0.15, 12, 0.004), DARK, bl, at=name, local=tr(0, -0.02, 0.06) @ rot(x=-90))
        for j in range(3):
            b.add(vm.torus(0.023, 0.006, 12, 6), "trim", bl, at=name, local=tr(0, -0.02, 0.02 - j * 0.04) @ rot(x=90))
        b.add(vm.ellipsoid(0.032, 0.032, 0.032, 10, 6), "trim+ink", bl, at=name, local=tr(0, -0.02, -0.1))
        b.add(vm.rbox(0.13, 0.04, 0.035, 0.4), "trim+ink", bl, at=name, local=tr(0, -0.02, 0.075))
        m = vm.Matrix.Identity(4)
        m[0][0], m[1][0], m[2][0] = 0.0, 1.0, 0.0
        m[0][1], m[1][1], m[2][1] = 0.0, 0.0, 1.0
        m[0][2], m[1][2], m[2][2] = 1.0, 0.0, 0.0
        tanto = [(-0.026, 0.09), (0.03, 0.09), (0.03, 0.44), (-0.01, 0.5), (-0.026, 0.42)]
        b.add(vm.slab(tanto, 0.016, 0.004), BLADE, bl, at=name, local=tr(0, -0.02, 0) @ m, ao=False)
