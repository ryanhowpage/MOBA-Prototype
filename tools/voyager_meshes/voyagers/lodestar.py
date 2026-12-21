"""Lodestar, Enchanter (Halcyon): the navigation beacon in a body.

Tall and calm in softly lit white Halcyon plating with gold: a long, slim
plated torso with a gold gorget and a compass rose on the chest, the team
band; a long gold tabard front and back with glowing light lines and a
star-point hem; compass-needle fins on the shoulders; slim plated limbs with
gold knee rings, elbow cuffs and wrist cuffs, boots with gold toe caps; an
orb for the left hand and the starlight orb glowing in the right; and in
place of a face a slim collar under the slowly turning four-pointed star
(long faceted rays round a bright core) with the team halo behind it.
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

GOLD = "rgb:EDCB78"
STAR = "var:_star_mat"


def tabard_rule(torso, hips, thigh_l, thigh_r):
    def fn(co):
        y = co[1]
        up = vm.smoothstep(0.12, 0.26, y)
        low = (1.0 - up) * vm.smoothstep(0.1, -0.4, y) * 0.5
        return {torso: up, hips: (1.0 - up) - low, thigh_l: low * 0.5, thigh_r: low * 0.5}
    return fn


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    star = b.bone("_star")
    halo = b.bone("_halo")
    waist = vm.split(torso, hips, 0.14, 0.14)
    thighs = {}

    # --- legs: slim plated legs, gold knee rings, gold-capped boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 1.0, 0.14, "hull+ink", "trim+ink", knee_role="hull", d=0.15, boot_h=0.24,
                            toe=0.06, cuff_role=GOLD)
        thighs[name] = thigh
        b.add(vm.torus(0.074, 0.016, 18, 6), GOLD, shin, at=name, local=tr(0, -0.5, 0))
        b.add(vm.torus(0.076, 0.007, 18, 6), "tint", shin, at=name, local=tr(0, -0.5, 0.0), ao=False)
        b.add(vm.ellipsoid(0.06, 0.035, 0.05, 12, 6), GOLD, shin, at=name, local=tr(0, -0.97, 0.12))

    # --- torso: slim plated body, gold gorget, compass rose, team band.
    b.add(vm.loft([(-0.12, 0.14, 0.11, 2.6), (0.0, 0.18, 0.13, 2.8), (0.14, 0.18, 0.13, 2.8)], 22, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    tor = [(0.1, 0.17, 0.125, 2.8), (0.3, 0.18, 0.13, 2.8), (0.5, 0.215, 0.145, 3.0), (0.7, 0.22, 0.145, 3.0),
           (0.8, 0.17, 0.115, 2.6), (0.84, 0.1, 0.08, 2.2)]
    b.add(vm.loft(tor, 26, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    b.add(vm.band(0.6, 0.65, 0.222, 0.15, 3.0, 0.025), "team", torso, at="torso")
    gorget = [(0.72, 0.2, 0.14, 2.8), (0.8, 0.16, 0.12, 2.6), (0.86, 0.11, 0.09, 2.2)]
    b.add(vm.loft(gorget, 22, cap0=None, cap1=None), GOLD, torso, at="torso")
    p, n = k.soft_point(0.215, 0.145, 3.0, 0.0, 0.46, lift=0.004)
    rose = vm.slab([(0.0, 0.09), (0.02, 0.02), (0.09, 0.0), (0.02, -0.02), (0.0, -0.09), (-0.02, -0.02), (-0.09, 0.0),
                    (-0.02, 0.02)], 0.016, 0.004)
    b.add(rose, GOLD, torso, at="torso", local=tr(*p) @ k.face_to(n))
    b.add(vm.torus(0.06, 0.008, 20, 6), "tint", torso, at="torso", local=tr(*p) @ k.face_to(n) @ rot(x=90), ao=False)
    b.add(vm.band(0.12, 0.17, 0.178, 0.132, 2.8, 0.02), GOLD, waist, at="torso")

    # --- the long gold tabard, front and back, with light lines.
    rule = tabard_rule(torso, hips, thighs["leg_l"], thighs["leg_r"])
    for zs in (1.0, -1.0):
        outline = [(-0.15, 0.25), (0.15, 0.25), (0.16, -0.38), (0.0, -0.48), (-0.16, -0.38)]
        panel = vm.slab(outline, 0.022, 0.008)
        b.add(panel, GOLD + "+ink", rule, at="torso", local=tr(0, 0, 0.165 * zs) @ rot(x=-3 * zs))
        for x in (-0.09, 0.0, 0.09):
            line = vm.rbox(0.014, 0.58 if x == 0.0 else 0.5, 0.012, 0.4)
            b.add(line, "tint", rule, at="torso", local=tr(x, -0.08 - (0.03 if x == 0.0 else 0.0), 0.178 * zs), ao=False)

    # --- arms: plated sleeves, compass-needle fins, cuffs, orb hands.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.66, 0.11, "hull+ink")
        needle = vm.slab([(0.0, -0.06), (0.035, 0.1), (0.0, 0.3), (-0.035, 0.1)], 0.05, 0.01)
        b.add(needle, GOLD + "+ink", upper, at=name, local=tr(0.03 * side, 0.02, 0) @ rot(z=-30 * side) @ rot(y=90))
        b.add(vm.rbox(0.012, 0.2, 0.056, 0.4), "tint", upper, at=name,
              local=tr(0.03 * side, 0.02, 0) @ rot(z=-30 * side) @ tr(0, 0.12, 0), ao=False)
        b.add(vm.ellipsoid(0.075, 0.06, 0.08, 16, 8), "hull+ink", upper, at=name, local=tr(0.01 * side, 0.0, 0))
        b.add(vm.band(-0.36, -0.32, 0.06, 0.06, 2.4, 0.012), GOLD, fore, at=name)
        b.add(vm.loft([(-0.5, 0.058, 0.058, 2.4), (-0.6, 0.064, 0.064, 2.4)], 16, cap0=0.3, cap1=0.3), GOLD, fore,
              at=name)
    hl = b.bone("hand_l")
    b.add(vm.ellipsoid(0.085, 0.085, 0.085, 16, 10), "trim+ink", hl, at="hand_l", local=tr(0, -0.04, 0))
    b.add(vm.torus(0.087, 0.008, 20, 6), GOLD, hl, at="hand_l", local=tr(0, -0.04, 0) @ rot(x=90))
    hr = b.bone("hand_r")
    b.add(vm.ellipsoid(0.095, 0.095, 0.095, 16, 10), "var:_hand_mat", hr, at="hand_r", local=tr(0, -0.04, 0), ao=False)

    # --- head: collar and the four-pointed star with its team halo.
    head = b.bone("head")
    b.add(vm.cylinder(0.13, 0.1, 0.12, 20, 0.015), "trim+ink", head, at="head", local=tr(0, -0.22, 0))
    b.add(vm.band(-0.12, -0.1, 0.104, 0.104, 2.0, 0.012), GOLD, head, at="head")
    for i in range(4):
        a = 90.0 * i
        ray = vm.loft([(0.0, 0.045, 0.026, 2.0), (0.1, 0.028, 0.018, 2.0), (0.26, 0.004, 0.004, 2.0)], 4,
                      cap0=0.0, cap1=0.0)
        b.add(ray, STAR, star, at="_star", local=rot(z=a) @ tr(0, 0.05, 0), ao=False)
    for i in range(4):
        a = 45.0 + 90.0 * i
        ray = vm.loft([(0.0, 0.024, 0.016, 2.0), (0.12, 0.003, 0.003, 2.0)], 4, cap0=0.0, cap1=0.0)
        b.add(ray, STAR, star, at="_star", local=rot(z=a) @ tr(0, 0.04, 0), ao=False)
    b.add(vm.ellipsoid(0.07, 0.07, 0.05, 16, 10), "core", star, at="_star", ao=False)
    b.add(vm.torus(0.255, 0.016, 36, 8), "team", halo, at="_halo", ao=False)
    for i in range(8):
        a = math.radians(45.0 * i)
        b.add(vm.ellipsoid(0.02, 0.02, 0.02, 8, 6), GOLD, halo, at="_halo",
              local=tr(0.255 * math.cos(a), 0.0, 0.255 * math.sin(a)))
