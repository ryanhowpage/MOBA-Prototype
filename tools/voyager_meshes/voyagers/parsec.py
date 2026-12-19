"""Parsec, Engage (Drifters): a long-jump trooper in a Corsa racing livery.

Bone-white suit (carbon weave), magenta armor, graphite frames, gold trim.
A round helmet with a magenta ram prow jutting from the face, a gold visor
slit over it and a graphite racing stripe; a magenta chest plate split by a
graphite stripe, rounded shoulder pads, a graphite belt; magenta thigh
plates and graphite shock-absorber shins with gold spring coils; racing
boots. On his back, the jump pack: a graphite case with the team strip, two
magenta thruster pods with gold bells and swept white wings with magenta
tips (the burning jets stay the model's own parts). On the left forearm,
the riot shield: magenta with a graphite rim, a white racing stripe, the
team stripe and a gold bar.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

SOLE = "rgb:1C1A20"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    pack = b.bone("_pack")
    shield = b.bone("_shield")
    b.keep_part("_jets[0]")
    b.keep_part("_jets[1]")

    # --- legs: white suit, magenta thigh plates, shock-absorber shins.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.96, 0.16, role="hull+ink", boot="trim+ink", sole=SOLE, boot_top=0.22,
                             toe=1.1, knee_pad="trim+ink")
        plate = vm.rbox(0.17, 0.24, 0.05, 0.35)
        plate = vm.deform(plate, lambda co: Vector((co.x, co.y, co.z - 1.5 * co.x * co.x)))
        b.add(plate, "paint2+ink", th, at=name, local=tr(0, -0.25, 0.1))
        b.add(vm.rbox(0.03, 0.2, 0.054, 0.3), "trim", th, at=name, local=tr(0, -0.25, 0.112))
        # Shock absorber: graphite sleeve with a gold coil spring round it.
        b.add(vm.cylinder(0.098, 0.09, 0.24, 18, 0.015), "trim+ink", sh, at=name, local=tr(0, -0.8, 0))
        coil = []
        for i in range(60):
            t = i / 59.0
            a = t * 2.0 * math.pi * 4.0
            coil.append((0.104 * math.sin(a), -0.78 + 0.2 * t, 0.104 * math.cos(a)))
        b.add(vm.tube(coil, 0.012, 6), "accent", sh, at=name)
        b.add(vm.band(-0.58, -0.54, 0.105, 0.105, 2.0, 0.02), "accent", sh, at=name)

    # --- torso: white suit, magenta chest plate, graphite belt.
    body = F.Section([(0.02, 0.19, 0.13, 2.8), (0.14, 0.2, 0.135, 2.9), (0.3, 0.225, 0.145, 3.1),
                      (0.5, 0.245, 0.155, 3.3), (0.64, 0.24, 0.15, 3.2), (0.73, 0.17, 0.12, 2.6)])
    rule = vm.split(torso, hips, 0.1, 0.14)
    b.add(body.loft(30, cap0=0.3, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.04, 0.13, 0.2, 0.138, 2.9, 0.03), "trim+ink", rule, at="torso")
    p, n = body.point(0.0, 0.085, lift=0.02)
    b.add(vm.rbox(0.09, 0.07, 0.03, 0.3), "accent", torso, at="torso", local=F.at_surface(p, n))
    chest = vm.rbox(0.42, 0.3, 0.07, 0.3, 4)
    chest = vm.deform(chest, lambda co: Vector((co.x, co.y, co.z - 0.7 * co.x * co.x)))
    b.add(chest, "paint2+ink", torso, at="torso", local=tr(0, 0.53, 0.16) @ rot(x=-6))
    b.add(vm.rbox(0.065, 0.31, 0.082, 0.3), "trim+ink", torso, at="torso", local=tr(0, 0.53, 0.17) @ rot(x=-6))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.014, 0.2, 0.02, 0.3), "accent", torso, at="torso", local=tr(0.16 * sx, 0.53, 0.2) @ rot(x=-6))
    # Shoulder pads: rounded magenta shells with gold edges.
    for sx in (-1.0, 1.0):
        pad = vm.sphere_patch(0.13, -90, 90, 0, 80, 16, 8, ry=0.09, rz=0.13)
        pad = vm.merge(pad, vm.sphere_patch(0.13, 90, 270, 0, 80, 16, 8, ry=0.09, rz=0.13))
        b.add(pad, "paint2+ink", torso, at="torso", local=tr(0.29 * sx, 0.66, 0) @ rot(z=-16 * sx))
        b.add(vm.torus(0.128, 0.012, 24, 6), "accent", torso, at="torso", local=tr(0.29 * sx, 0.66, 0) @ rot(z=-16 * sx))

    # --- arms: white sleeves, graphite gloves with gold cuffs.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.12, side, role="hull+ink", glove="trim+ink", cuff="accent", elbows=(name != "arm_l"))
        b.add(vm.loft([(hy + 0.24, 0.06, 0.06, 2.8), (hy + 0.12, 0.066, 0.064, 2.8)], 14, cap0=0.3, cap1=0.3),
              "paint2", fore, at=name)

    # --- helmet: round shell, ram prow, gold visor slit, racing stripe.
    b.add(vm.ellipsoid(0.16, 0.158, 0.165, 28, 18), "hull+ink", head, at="head")
    prow = [(0.04, 0.15, 0.125, 4.0), (0.15, 0.12, 0.095, 3.6), (0.28, 0.05, 0.04, 3.0), (0.35, 0.006, 0.006, 2.0)]
    b.add(vm.loft(prow, 16, cap0=0.0, cap1=0.0), "paint2", head, at="head", local=tr(0, -0.03, 0) @ rot(x=90))
    b.add(vm.sphere_patch(0.168, -52, 52, 14, 24, 18, 2), "accent", head, at="head", ao=False)
    pts = [(0.0, 0.168 * math.sin(math.radians(a)), 0.168 * math.cos(math.radians(a))) for a in range(18, 181, 12)]
    nrm = [Vector(p).normalized() for p in pts]
    b.add(vm.ribbon([Vector(p) * 1.02 for p in pts], nrm, 0.05, 0.012), "trim", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.036, 0.03, 14, 0.006), "trim+ink", head, at="head",
              local=tr(0.155 * sx, -0.01, -0.01) @ rot(z=-90 * sx))

    # --- jump pack (its own pivot).
    b.add(vm.rbox(0.48, 0.46, 0.2, 0.3, 4), "trim+ink", pack, at="_pack")
    b.add(vm.rbox(0.5, 0.05, 0.21, 0.3), "team", pack, at="_pack", local=tr(0, 0.12, 0))
    b.add(vm.rbox(0.3, 0.16, 0.02, 0.3), "hull", pack, at="_pack", local=tr(0, -0.06, -0.1))
    for sx in (-1.0, 1.0):
        pod = [(-0.24, 0.1, 0.1, 2.0), (-0.1, 0.12, 0.12, 2.0), (0.18, 0.12, 0.12, 2.0), (0.3, 0.085, 0.085, 2.0)]
        b.add(vm.loft(pod, 20, cap0=0.0, cap1=0.5), "paint2+ink", pack, at="_pack", local=tr(0.2 * sx, 0, -0.12))
        bell = [(-0.24, 0.09, 0.09, 2.0), (-0.3, 0.11, 0.11, 2.0), (-0.36, 0.13, 0.13, 2.0)]
        b.add(vm.loft(bell, 20, cap0=None, cap1=None), "accent+metal", pack, at="_pack", local=tr(0.2 * sx, 0, -0.12))
        b.add(vm.band(0.1, 0.14, 0.124, 0.124, 2.0, 0.02), "accent", pack, at="_pack", local=tr(0.2 * sx, 0, -0.12))
        # Swept wing: white blade with a magenta tip.
        outline = [(0.0, -0.03), (0.44, 0.1), (0.52, 0.2), (0.4, 0.17), (0.0, 0.12)]
        if sx < 0:
            outline = [(-x, y) for x, y in reversed(outline)]
        b.add(vm.slab(outline, 0.035, 0.01), "hull+ink", pack, at="_pack", local=tr(0.2 * sx, 0.06, -0.08))
        tip = [(0.36, 0.11), (0.52, 0.2), (0.4, 0.17), (0.3, 0.15)]
        if sx < 0:
            tip = [(-x, y) for x, y in reversed(tip)]
        b.add(vm.slab(tip, 0.04, 0.008), "paint2", pack, at="_pack", local=tr(0.2 * sx, 0.06, -0.08))

    # --- riot shield on the left forearm (its own pivot).
    b.add(vm.rbox(0.05, 0.48, 0.34, 0.25, 3), "paint2+ink", shield, at="_shield")
    for y, h in ((0.25, 0.035), (-0.25, 0.035)):
        b.add(vm.rbox(0.066, h, 0.37, 0.3), "trim", shield, at="_shield", local=tr(0, y, 0))
    for z in (0.175, -0.175):
        b.add(vm.rbox(0.066, 0.52, 0.035, 0.3), "trim", shield, at="_shield", local=tr(0, 0, z))
    b.add(vm.rbox(0.062, 0.47, 0.075, 0.3), "hull", shield, at="_shield", local=tr(0, 0, -0.06))
    b.add(vm.rbox(0.064, 0.42, 0.04, 0.3), "team", shield, at="_shield", local=tr(0, 0, 0.09))
    b.add(vm.rbox(0.068, 0.045, 0.32, 0.3), "accent", shield, at="_shield", local=tr(0, 0.13, 0))
    for y in (-0.2, 0.2):
        for z in (-0.13, 0.13):
            for sx in (-1.0, 1.0):
                b.add(vm.ellipsoid(0.014, 0.014, 0.014, 8, 5), "accent", shield, at="_shield", local=tr(0.03 * sx, y, z))
