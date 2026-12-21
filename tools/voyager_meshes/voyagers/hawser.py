"""Hawser, Fighter (Halcyon): a tall, lean dock rigger in a canvas hard suit.

Rope-tan hard suit with white dock chevrons on the chest and a white stripe
down each thigh, sea-green back plate, shin guards and forearm bands; a
rigging harness with steel D-rings, the team belt with tool pouches, a
winch pack on the back; padded shoulder blocks, work gloves and toe-capped
boots; a rounded helmet with a dark visor recess, the cyan visor slit, a
white crest ridge and a neck ring; a coil of worn steel cable slung over the
left shoulder with a cyan tracer strand and clamps; the working line from
the right hand to a weighted grapnel head (glowing core, collar, ring and
three curved barbed flukes); and the Belay anchor spike with its glowing
ring (shown only while it is planted).
"""

import math

import vm
from vm import rot, tr
from voyagers import h1kit as k

WHITE = "rgb:DCE0E6"
STEEL = "rgb:858990+metal"
WORN = "rgb:8C8F96+metal"
STRAP = "rgb:2B2A28"
GLOW = "var:_glow_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    waist = vm.split(torso, hips, 0.12, 0.12)

    # --- legs: suit legs, white stripe, sea-green shin guards, work boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 1.0, 0.13, "hull+ink", "trim+ink", knee_role="paint2+ink", d=0.14,
                            boot_h=0.2, toe=0.06, cuff_role=STRAP)
        b.add(vm.rbox(0.032, 0.42, 0.02, 0.4), WHITE, thigh, at=name, local=tr(0, -0.27, 0.07))
        b.add(vm.loft([(-0.56, 0.066, 0.076, 2.6, 0.0, 0.01), (-0.7, 0.068, 0.078, 2.6, 0.0, 0.012),
                       (-0.8, 0.064, 0.074, 2.6, 0.0, 0.01)], 16, cap0=0.3, cap1=0.3), "paint2+ink", shin, at=name)
        b.add(vm.ellipsoid(0.06, 0.04, 0.05, 12, 6), "trim", shin, at=name, local=tr(0, -0.96, 0.1))
        # Thigh pocket.
        b.add(vm.rbox(0.05, 0.1, 0.06, 0.35), "hull+ink", thigh, at=name, local=tr(0.06 if name == "leg_l" else -0.06,
                                                                                    -0.2, 0.02))

    # --- suit body: hips, torso, chevrons, harness, belt, winch pack.
    b.add(vm.loft([(-0.12, 0.14, 0.11, 2.8), (0.0, 0.17, 0.12, 3.0), (0.14, 0.17, 0.12, 3.0)], 20, cap0=0.3, cap1=None),
          "hull+ink", hips, at="hips")
    tor = [(0.1, 0.17, 0.115, 3.0), (0.28, 0.172, 0.118, 3.0), (0.46, 0.192, 0.125, 3.2), (0.62, 0.2, 0.126, 3.2),
           (0.7, 0.17, 0.11, 2.6), (0.74, 0.11, 0.08, 2.2)]
    b.add(vm.loft(tor, 26, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    for sx in (-1.0, 1.0):
        for y in (0.44, 0.53):
            p, n = k.soft_point(0.192, 0.125, 3.2, 0.065 * sx, y, lift=0.004)
            b.add(vm.rbox(0.15, 0.04, 0.02, 0.4), WHITE, torso, at="torso", local=tr(*p) @ k.face_to(n) @ rot(z=28 * sx))
    # Harness: shoulder straps down to the belt, a chest bar, D-rings.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for y in (0.7, 0.62, 0.5, 0.38, 0.24):
            p, n = k.soft_point(0.2 if y > 0.45 else 0.18, 0.126 if y > 0.45 else 0.118, 3.2, 0.12 * sx, y, lift=0.006)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.035, 0.012), STRAP, torso, at="torso")
        b.add(vm.torus(0.022, 0.006, 12, 6), STEEL, torso, at="torso",
              local=tr(pts[2].x, pts[2].y - 0.04, pts[2].z + 0.01) @ rot(x=90))
    b.add(vm.band(0.18, 0.235, 0.18, 0.122, 3.0, 0.03), "team", waist, at="torso")
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.07, 0.08, 0.05, 0.35), STRAP, hips, at="torso", local=tr(0.13 * sx, 0.18, 0.11))
        b.add(vm.rbox(0.072, 0.025, 0.055, 0.35), "trim", hips, at="torso", local=tr(0.13 * sx, 0.215, 0.112))
    # Sea-green back plate with the winch pack on it.
    b.add(vm.rbox(0.3, 0.38, 0.05, 0.3), "paint2+ink", torso, at="torso", local=tr(0, 0.48, -0.13))
    b.add(vm.rbox(0.26, 0.24, 0.1, 0.3), "trim+ink", torso, at="torso", local=tr(0, 0.46, -0.2))
    b.add(vm.cylinder(0.07, 0.07, 0.24, 16, 0.008), WORN, torso, at="torso", local=tr(-0.12, 0.46, -0.27) @ rot(z=-90))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.08, 0.08, 0.02, 16, 0.005), "trim", torso, at="torso",
              local=tr(0.12 * sx, 0.46, -0.27) @ rot(z=-90))

    # --- arms: shoulder blocks, sleeves, sea-green bands, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.64, 0.1, "hull+ink")
        b.add(vm.rbox(0.16, 0.13, 0.17, 0.4), "hull+ink", upper, at=name, local=tr(0.01 * side, 0.0, 0))
        b.add(vm.rbox(0.17, 0.03, 0.18, 0.3), STRAP, upper, at=name, local=tr(0.01 * side, -0.07, 0))
        b.add(vm.loft([(-0.44, 0.058, 0.058, 2.6), (-0.54, 0.06, 0.06, 2.6)], 14, cap0=0.3, cap1=0.3), "paint2+ink",
              fore, at=name)
        k.glove(b, name, hand, side, fore, "trim+ink", r=0.05)

    # --- helmet.
    b.add(vm.ellipsoid(0.17, 0.184, 0.17, 26, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.176, -48, 48, -6, 16, 14, 3, ry=0.19, rz=0.176), "rgb:1A1C20", head, at="head")
    b.add(vm.sphere_patch(0.181, -40, 40, 0, 10, 12, 2, ry=0.195, rz=0.181), "var:_visor_mat", head, at="head",
          ao=False)
    crest = vm.slab([(-0.12, 0.0), (0.1, 0.0), (0.06, 0.04), (-0.12, 0.03)], 0.034, 0.01)
    b.add(crest, WHITE, head, at="head", local=tr(0, 0.165, 0.0) @ rot(y=-90) @ rot(x=0))
    b.add(vm.torus(0.14, 0.03, 22, 8, 0.7), "trim+ink", head, at="head", local=tr(0, -0.15, 0))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.045, 0.04, 0.03, 16, 0.008), "paint2+ink", head, at="head",
              local=tr(0.162 * sx, 0.0, 0.0) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.02, 0.02, 0.01, 10, 0.003), GLOW, head, at="head",
              local=tr(0.19 * sx, 0.0, 0.0) @ rot(z=-90 * sx), ao=False)

    # --- coil of spare cable over the left shoulder (the model's coil pivot).
    coil = tr(0, 0.47, 0) @ rot(z=52)
    for j in range(3):
        ring = vm.torus(0.315 + 0.024 * j, 0.024, 40, 8)
        vm.moved(ring, vm.scl(1.0, 1.0, 0.5))
        b.add(ring, WORN, torso, at="torso", local=coil @ tr(0, 0.014 * j - 0.014, 0))
    tracer = vm.torus(0.326, 0.01, 40, 6)
    vm.moved(tracer, vm.scl(1.0, 1.0, 0.5))
    b.add(tracer, GLOW, torso, at="torso", local=coil @ tr(0, 0.03, 0), ao=False)
    for a in (40, 140, 250):
        r = math.radians(a)
        b.add(vm.rbox(0.05, 0.08, 0.04, 0.3), STRAP, torso, at="torso",
              local=coil @ tr(0.335 * math.cos(r), 0.0, 0.168 * math.sin(r)) @ rot(y=-a))

    # --- working line (stretches with its node) and the grapnel head.
    cable = b.bone("_cable")
    b.add(vm.cylinder(0.02, 0.02, 1.0, 8, 0.002), STEEL, cable, at="_cable", local=tr(0, -0.5, 0), ao=False)
    gr = b.bone("_grapnel")
    b.add(vm.ellipsoid(0.075, 0.075, 0.075, 16, 10), GLOW, gr, at="_grapnel", local=tr(0, -0.02, 0), ao=False)
    b.add(vm.cylinder(0.05, 0.065, 0.08, 14, 0.01), STEEL + "+ink", gr, at="_grapnel", local=tr(0, 0.0, 0))
    b.add(vm.torus(0.08, 0.014, 18, 6), STEEL, gr, at="_grapnel", local=tr(0, -0.02, 0))
    b.add(vm.torus(0.022, 0.008, 12, 6), STEEL, gr, at="_grapnel", local=tr(0, 0.09, 0) @ rot(x=90))
    for j in range(3):
        f = rot(y=120 * j)
        arc = []
        for i in range(7):
            t = i / 6.0
            arc.append((0.0, -0.04 - 0.1 * math.sin(t * 1.3), 0.05 + 0.08 * t - 0.02 * t * t))
        b.add(vm.tube(arc, 0.016, 8, [vm.lerp(0.02, 0.012, i / 6.0) for i in range(7)]), STEEL + "+ink", gr,
              at="_grapnel", local=f)
        tip = arc[-1]
        barb = vm.slab([(-0.02, 0.0), (0.02, 0.0), (0.0, 0.06)], 0.014, 0.004)
        b.add(barb, STEEL, gr, at="_grapnel", local=f @ tr(tip[0], tip[1], tip[2]) @ rot(y=90) @ rot(z=-30))

    # --- Belay anchor spike (hidden until planted).
    an = b.bone("_anchor")
    b.add(vm.loft([(-0.1, 0.005, 0.005, 2.0), (0.0, 0.035, 0.035, 2.4), (0.4, 0.03, 0.03, 2.4)], 12, cap0=0.0,
                  cap1=0.3), STEEL + "+ink", an, at="_anchor")
    b.add(vm.rbox(0.3, 0.05, 0.06, 0.4), STEEL + "+ink", an, at="_anchor")
    b.add(vm.torus(0.065, 0.015, 16, 6), GLOW, an, at="_anchor", local=tr(0, 0.42, 0) @ rot(x=90), ao=False)
