"""Tachyon, Marksman (Kestrel celestial): a slim gunner a beat ahead.

A white carbon flight suit with violet livery on the thighs, shins and
forearms; a short flight coat with amber-trimmed shoulder plates, a high
collar and two long tails split at the back; a belt with holster loops and
the team strip; the chest chronometer (dark case, team bezel, the hand that
runs backwards); a slim helmet-cap with a visor that sets one lens ahead of
the other and a side sensor; the halo of twelve clock ticks behind the head.
Twin long-barrel pistols: slide, frame, trigger guard, grip, top rib with
an amber sight line and a muzzle shroud. The glassy afterimage and the
muzzle flashes stay as effects.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:2E2A3A"
STEEL = "rgb:9C9AA6"
SKIN = "rgb:D9B49A"
BOOT = "rgb:2E2A3A+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    dial = b.bone("_dial")
    ticks = b.bone("_ticks")
    waist = vm.split(torso, hips, 0.12, 0.12)
    ghost = b.path("_ghost")
    for path, n in b.nodes.items():
        if path.startswith(ghost + "/") and n["class"] == "MeshInstance3D":
            b.keep_part(path)
    b.keep_part("_flashes[0]")
    b.keep_part("_flashes[1]")

    # --- legs: slim suit legs, violet thigh and shin panels, flight boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.97, 0.15, pants="hull+ink", boot=BOOT, sole="rgb:15131C",
                                knee=0.5, boot_top=0.72, toe=1.5, bulk=1.0, n=2.4, boot_n=2.8)
        b.add(vm.loft([(-0.08, 0.078, 0.04, 2.6, 0.0, 0.045), (-0.36, 0.068, 0.036, 2.6, 0.0, 0.04)], 16, cap0=0.25,
                      cap1=0.25), "paint2+ink", thigh, at=name)
        b.add(vm.loft([(-0.52, 0.064, 0.03, 2.6, 0.0, 0.04), (-0.66, 0.062, 0.03, 2.6, 0.0, 0.04)], 16, cap0=0.25,
                      cap1=0.25), "paint2+ink", shin, at=name)
        b.add(vm.band(-0.71, -0.68, 0.07, 0.073, 2.6, 0.012), "accent", shin, at=name)
        side = 1.0 if name == "leg_l" else -1.0
        # Holster on the thigh.
        b.add(vm.rbox(0.04, 0.16, 0.09, 0.3), DARK + "+ink", thigh, at=name, local=tr(0.085 * side, -0.16, -0.01))

    k.pelvis(b, hips, 0.32, 0.24, role="hull+ink", y0=-0.05, y1=0.18)

    # --- torso: a slim suit; coat body over the chest and back.
    tor = [(0.03, 0.16, 0.12, 2.6), (0.18, 0.165, 0.12, 2.8), (0.4, 0.19, 0.125, 3.0), (0.56, 0.195, 0.125, 3.0),
           (0.62, 0.17, 0.115, 2.8), (0.68, 0.1, 0.085, 2.2)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    # Coat fronts: two panels from the collar down to the belt, open in the middle.
    for sx in (-1.0, 1.0):
        pts, nrm = k.curve(tor, 0.11 * sx, 0.09 * sx, 0.64, 0.2, 10, lift=0.006)
        b.add(vm.ribbon(pts, nrm, 0.13, 0.016, [vm.lerp(0.09, 0.15, t / 10.0) for t in range(11)]), "trim+ink", torso,
              at="torso")
        pts2, nrm2 = k.curve(tor, 0.04 * sx, 0.04 * sx, 0.62, 0.22, 8, lift=0.02)
        b.add(vm.ribbon(pts2, nrm2, 0.012, 0.008), "accent", torso, at="torso")
    # High collar.
    b.add(vm.band(0.6, 0.72, 0.12, 0.1, 2.4, 0.025), "trim+ink", torso, at="torso")
    b.add(vm.band(0.7, 0.72, 0.122, 0.102, 2.4, 0.01), "accent", torso, at="torso")
    # Shoulder plates with amber trim.
    for sx in (-1.0, 1.0):
        place = tr(0.21 * sx, 0.655, 0) @ rot(z=-14 * sx)
        b.add(vm.rbox(0.17, 0.06, 0.25, 0.35), "trim+ink", torso, at="torso", local=place)
        b.add(vm.rbox(0.16, 0.015, 0.23, 0.35), "tint", torso, at="torso", local=place @ tr(0, 0.03, 0), ao=False)
    # Belt with holster loops and the team strip.
    b.add(vm.band(0.13, 0.19, 0.175, 0.13, 2.8, 0.03, 28), "trim+ink", waist, at="torso")
    b.add(vm.band(0.152, 0.168, 0.178, 0.133, 2.8, 0.01, 28), "team", waist, at="torso")
    b.add(vm.rbox(0.06, 0.05, 0.025, 0.3), "accent", torso, at="torso", local=tr(0, 0.16, 0.135))
    # Chronometer: dark case, team bezel, the backwards hand.
    b.add(vm.cylinder(0.1, 0.1, 0.035, 28, 0.008), DARK + "+ink", torso, at="torso", local=tr(0, 0.48, 0.115) @ rot(x=90))
    b.add(vm.torus(0.095, 0.012, 28, 6), "team", torso, at="torso", local=tr(0, 0.48, 0.15) @ rot(x=90))
    b.add(vm.cylinder(0.08, 0.08, 0.01, 28, 0.003), "rgb:EDE7D2", torso, at="torso", local=tr(0, 0.48, 0.15) @ rot(x=90), ao=False)
    for i in range(12):
        a = math.radians(30 * i)
        b.add(vm.rbox(0.008, 0.016 if i % 3 else 0.026, 0.006, 0.3), DARK, torso, at="torso",
              local=tr(0.066 * math.sin(a), 0.48 + 0.066 * math.cos(a), 0.155) @ rot(z=-30 * i))
    b.add(vm.rbox(0.012, 0.07, 0.008, 0.3), "core", dial, at="_dial", local=tr(0, 0.035, 0.012), ao=False)
    b.add(vm.cylinder(0.014, 0.014, 0.014, 10, 0.004), "accent", dial, at="_dial", local=tr(0, 0, 0.006) @ rot(x=90))

    # --- coat tails (each on its own pivot).
    for i, name in enumerate(("_coat[0]", "_coat[1]")):
        cb = b.bone(name)
        tail = vm.slab([(-0.065, 0.02), (0.065, 0.02), (0.07, -0.5), (0.0, -0.56), (-0.07, -0.52)], 0.03, 0.008)
        b.add(tail, "trim+ink", cb, at=name)
        b.add(vm.slab([(-0.07, -0.47), (0.07, -0.47), (0.0, -0.545)], 0.036, 0.004), "tint", cb, at=name, ao=False)
        b.add(vm.rbox(0.13, 0.04, 0.035, 0.3), "trim", cb, at=name)

    # --- arms: suit sleeves, violet forearm bands, slim gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.58, 0.12, sleeve="hull+ink", elbow=0.48, bulk=1.0, end=0.84, cap=0.4, rigid=True)
        b.add(vm.band(-0.48, -0.38, 0.066, 0.066, 2.4, 0.02), "paint2", fore, at=name)
        b.add(vm.band(-0.36, -0.35, 0.066, 0.066, 2.4, 0.01), "accent", fore, at=name)
        k.glove(b, name, hand, fore, side, role=DARK + "+ink", size=1.0)

    # --- head: face, a slim helmet-cap, the stepped visor.
    b.add(vm.ellipsoid(0.12, 0.14, 0.13, 22, 12), SKIN + "+ink", head, at="head", local=tr(0, -0.01, 0.0))
    b.add(vm.ellipsoid(0.02, 0.025, 0.02, 8, 6), SKIN, head, at="head", local=tr(0, -0.035, 0.13))
    cap = vm.sphere_patch(0.152, -180, 180, 5, 88, 28, 8, ry=0.155, rz=0.158, center=(0, 0.0, -0.01))
    b.add(cap, "hull+ink", head, at="head")
    b.add(vm.loft([(0.0, 0.153, 0.159, 2.2, 0.0, -0.01), (0.03, 0.154, 0.16, 2.2, 0.0, -0.01)], 28, cap0=0.0, cap1=0.0),
          "paint2", head, at="head")
    # Visor: dark band with one lens a step ahead of the other.
    b.add(vm.rbox(0.25, 0.065, 0.04, 0.35), DARK + "+ink", head, at="head", local=tr(0, 0.03, 0.12))
    b.add(vm.rbox(0.09, 0.042, 0.03, 0.4), "core", head, at="head", local=tr(0.06, 0.03, 0.142), ao=False)
    b.add(vm.rbox(0.085, 0.04, 0.06, 0.35), DARK, head, at="head", local=tr(-0.06, 0.03, 0.16))
    b.add(vm.rbox(0.08, 0.036, 0.02, 0.4), "core", head, at="head", local=tr(-0.06, 0.03, 0.19), ao=False)
    b.add(vm.rbox(0.04, 0.12, 0.12, 0.35), DARK + "+ink", head, at="head", local=tr(0.16, 0.0, 0.02))
    b.add(vm.cylinder(0.022, 0.022, 0.02, 12, 0.004), "tint", head, at="head", local=tr(0.18, 0.0, 0.02) @ rot(z=-90), ao=False)

    # --- the halo of twelve clock ticks.
    for i in range(12):
        a = 2.0 * math.pi * i / 12.0
        big = i % 3 == 0
        tick = vm.slab([(-0.016, -0.03), (0.016, -0.03), (0.012, 0.03), (-0.012, 0.03)] if not big else
                       [(-0.02, -0.05), (0.02, -0.05), (0.014, 0.05), (-0.014, 0.05)], 0.022, 0.005)
        b.add(tick, "var:_tick_mat", ticks, at="_ticks",
              local=tr(math.sin(a) * 0.27, math.cos(a) * 0.27, 0) @ rot(z=-math.degrees(a)), ao=False)

    # --- twin long-barrel pistols (each in its gun's space: barrel along +Z).
    for name in ("_guns[0]", "_guns[1]"):
        g = b.bone(name)
        b.add(vm.rbox(0.075, 0.12, 0.28, 0.25), "hull+ink", g, at=name, local=tr(0, 0, 0.08))
        b.add(vm.rbox(0.07, 0.17, 0.08, 0.35), DARK + "+ink", g, at=name, local=tr(0, -0.12, -0.02) @ rot(x=-15))
        for kk in range(3):
            b.add(vm.rbox(0.074, 0.012, 0.082, 0.3), STEEL, g, at=name, local=tr(0, -0.08 - kk * 0.04, -0.01 - kk * 0.01) @ rot(x=-15))
        b.add(vm.rbox(0.07, 0.08, 0.38, 0.3), "hull+ink", g, at=name, local=tr(0, 0.03, 0.36))
        for z in (0.3, 0.38, 0.46):
            b.add(vm.rbox(0.074, 0.05, 0.012, 0.3), DARK, g, at=name, local=tr(0, 0.03, z))
        b.add(vm.rbox(0.08, 0.04, 0.3, 0.3), DARK, g, at=name, local=tr(0, 0.085, 0.12))
        b.add(vm.rbox(0.014, 0.016, 0.3, 0.3), "tint", g, at=name, local=tr(0, 0.083, 0.36), ao=False)
        b.add(vm.torus(0.045, 0.01, 14, 6), DARK, g, at=name, local=tr(0, -0.09, 0.08) @ rot(z=90))
        b.add(vm.cylinder(0.03, 0.03, 0.08, 14, 0.006), DARK + "+ink", g, at=name, local=tr(0, 0.03, 0.55) @ rot(x=90))
        b.add(vm.torus(0.031, 0.008, 14, 5), "tint", g, at=name, local=tr(0, 0.03, 0.6) @ rot(x=90), ao=False)
