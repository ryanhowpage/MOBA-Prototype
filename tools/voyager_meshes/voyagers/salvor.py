"""Salvor, Engage (Drifters): a short, stocky salvage hauler.

A barrel-chested work suit with a padded chest, a reinforced belly plate,
utility belt pouches and the team band; thick padded arms with elbow pads
and heavy work gloves; short legs with knee pads and big magnetized boots
whose soles glow. The fishbowl EVA helmet stays the model's own glass; in
it sits a small hooded head with a lamp eye, a neck ring below and the brass
reflection arc banded round the bowl. On the back, the winch drum (it
spins): a ribbed drum wound with cable between two flanged wheels, the tint
bar across it, on a frame to the shoulders. In the right hand, the heavy
cargo hook (its own pivot) on the glowing line.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    drum = b.bone("_drum")
    hook = b.bone("_hook")
    b.keep_part("0/2/2/1")
    b.keep_part("_line")

    # --- legs: short, knee pads, mag boots with glowing soles.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.75, 0.18, role="hull+ink", boot="trim+ink", sole="tint", boot_top=0.32,
                             boot_w=1.15, toe=1.05, knee_pad="trim+ink", thigh=1.05, segs=20, cuff="accent")
        F.wraps(b, "trim", th, name, -0.25, -0.12, 0.108, 0.112, count=1, thick=0.016)
        # Second-paint shin plate (the Kestrel recolor's livery shins).
        plate = vm.rbox(0.21, 0.17, 0.035, 0.35, 3)
        plate = vm.deform(plate, lambda co: Vector((co.x, co.y, co.z - 2.2 * co.x * co.x)))
        b.add(plate, "paint2+ink", sh, at=name, local=tr(0, -0.47, 0.118))

    # --- barrel torso: padded chest, belly plate, belt with pouches.
    body = F.Section([(0.02, 0.255, 0.168, 2.7), (0.14, 0.268, 0.178, 2.8), (0.32, 0.29, 0.19, 3.0),
                      (0.5, 0.3, 0.195, 3.1), (0.62, 0.285, 0.185, 3.0), (0.7, 0.22, 0.15, 2.6)])
    rule = vm.split(torso, hips, 0.12, 0.14)
    b.add(body.loft(32, cap0=0.3, cap1=0.3), "hull+ink", rule, at="torso")
    b.add(vm.band(0.27, 0.33, 0.294, 0.194, 3.0, 0.035, 32), "team", rule, at="torso")
    b.add(vm.band(0.04, 0.14, 0.27, 0.18, 2.8, 0.03, 32), "trim+ink", rule, at="torso")
    for k, sx in enumerate((-0.2, -0.08, 0.12, 0.22)):
        p, n = body.point(sx, 0.09, lift=0.022)
        F.pouch(b, "trim+ink", hips, "torso", p, n, 0.075, 0.08, 0.045, flap="hull")
    # Padded chest: two quilted pads, a center zip.
    for sx in (-1.0, 1.0):
        pad = vm.rbox(0.2, 0.2, 0.06, 0.45, 3)
        pad = vm.deform(pad, lambda co: Vector((co.x, co.y, co.z - 1.2 * co.x * co.x)))
        b.add(pad, "hull+ink", torso, at="torso", local=tr(0.12 * sx, 0.5, 0.18))
        for y in (0.46, 0.54):
            b.add(vm.rbox(0.18, 0.01, 0.02, 0.4), "trim", torso, at="torso", local=tr(0.12 * sx, y, 0.21))
    pts, nrm = body.strap(F.polyline((0.0, 0.68), (0.0, 0.34), 6), 0.03, lift=0.008)
    b.add(vm.ribbon(pts, nrm, 0.03, 0.014), "trim", torso, at="torso")
    # Belly plate with rivets.
    p, n = body.point(0.0, 0.21, lift=0.004)
    b.add(vm.rbox(0.3, 0.11, 0.03, 0.3), "trim+ink", torso, at="torso", local=F.at_surface(p, n))
    F.rivets(b, "accent", torso, "torso", [body.point(x, 0.21, lift=0.022) for x in (-0.12, -0.04, 0.04, 0.12)], 0.013)
    # Winch frame: two struts from the shoulders back to the drum axle.
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(0.18 * sx, 0.66, -0.12), (0.3 * sx, 0.58, -0.25), (0.38 * sx, 0.5, -0.32)], 0.025, 8), "trim+ink",
              torso, at="torso")
        b.add(vm.tube([(0.18 * sx, 0.3, -0.16), (0.3 * sx, 0.4, -0.26), (0.38 * sx, 0.5, -0.32)], 0.022, 8), "trim+ink",
              torso, at="torso")

    # --- arms: padded, elbow pads, heavy gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.14, side, role="hull+ink", glove="trim+ink", cuff="accent",
                                    shoulder="paint2+ink", upper=1.05, fore=1.05, elbows=(name != "arm_r"))
        b.add(vm.ellipsoid(0.06, 0.055, 0.05, 12, 8), "trim+ink", elbow, at=name, local=tr(0, hy * 0.48, -0.06))

    # --- head in the bowl: neck ring, hooded head, lamp eye, brass arc.
    b.add(vm.torus(0.2, 0.04, 32, 8, 0.8), "trim+ink", head, at="head", local=tr(0, -0.22, 0))
    b.add(vm.torus(0.215, 0.014, 32, 6), "accent", head, at="head", local=tr(0, -0.19, 0))
    b.add(vm.ellipsoid(0.13, 0.14, 0.13, 20, 12), "trim+ink", head, at="head", local=tr(0, -0.03, 0))
    b.add(vm.sphere_patch(0.134, -50, 50, -25, 20, 14, 6, ry=0.144, rz=0.134, center=(0, -0.03, 0)), "rgb:1A1E26", head,
          at="head", ao=False)
    b.add(vm.ellipsoid(0.032, 0.032, 0.02, 12, 8), "core", head, at="head", local=tr(0, -0.02, 0.13), ao=False)
    arc = []
    for k in range(49):
        a = 2.0 * math.pi * k / 48
        arc.append(Vector((0.252 * math.cos(a), 0.252 * math.sin(a), 0.0)))
    m = tr(0, 0.04, 0.02) @ rot(x=70, z=20)
    arc = [m @ p for p in arc]
    b.add(vm.tube(arc, 0.018, 8), "tint", head, at="head")

    # --- winch drum (spins round X).
    b.add(vm.cylinder(0.2, 0.2, 0.86, 28, 0.02), "hull+ink", drum, at="_drum", local=rot(z=90) @ tr(0, -0.43, 0))
    for k in range(9):
        x = -0.36 + k * 0.09
        b.add(vm.torus(0.215, 0.022, 28, 6), "rgb:3A3530", drum, at="_drum", local=tr(x, 0, 0) @ rot(z=90))
    for sx in (-0.46, 0.46):
        b.add(vm.cylinder(0.28, 0.28, 0.05, 32, 0.012), "trim+ink", drum, at="_drum", local=tr(sx, 0, 0) @ rot(z=90) @ tr(0, -0.025, 0))
        for k in range(6):
            a = 2.0 * math.pi * k / 6
            b.add(vm.ellipsoid(0.02, 0.02, 0.02, 8, 5), "accent", drum, at="_drum",
                  local=tr(sx * 1.06, 0.2 * math.sin(a), 0.2 * math.cos(a)))
        b.add(vm.cylinder(0.06, 0.06, 0.06, 14, 0.01), "accent+metal", drum, at="_drum",
              local=tr(sx * 1.08, 0, 0) @ rot(z=90) @ tr(0, -0.03, 0))
    b.add(vm.rbox(0.8, 0.04, 0.05, 0.4), "tint", drum, at="_drum", local=tr(0, 0.24, 0), ao=False)

    # --- cargo hook (its own pivot): eye, shank, the J of the hook.
    b.add(vm.torus(0.045, 0.016, 16, 8), "trim+ink", hook, at="_hook", local=tr(0, 0.17, 0) @ rot(x=90))
    b.add(vm.cylinder(0.035, 0.03, 0.17, 12, 0.008), "trim+ink", hook, at="_hook", local=tr(0, -0.02, 0))
    j, radii = [(0.0, 0.0, 0.0)], [0.032]
    for k in range(18):
        th = math.radians(vm.lerp(180, 395, k / 17.0))
        j.append((0.0, -0.12 + 0.085 * math.sin(th), 0.085 + 0.085 * math.cos(th)))
        radii.append(vm.lerp(0.032, 0.012, (k / 17.0) ** 1.5))
    b.add(vm.tube(j, 0.03, 10, radii), "hull+ink+metal", hook, at="_hook")
    b.add(vm.band(0.04, 0.07, 0.04, 0.04, 2.0, 0.01), "accent", hook, at="_hook")
