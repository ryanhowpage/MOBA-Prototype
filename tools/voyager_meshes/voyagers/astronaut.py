"""Astronaut, Warden (The Star Command): a chunky retro-future EVA suit.

Bubble helmet with a gold visor, lamp pods and a little antenna; a padded
suit with accordion knees and elbows and bearing rings at the shoulders; a
chest control box with team status lights over the team belt; the sample
vial strap; a life-support pack with side tanks, vent bells and burning
vents; moon boots with ridged soles; the tether spool on the right hip.
"""

import math

import vm
from vm import Vector, rot, scl, smoothstep, tr


def suit_normal(rx, rz, x, z):
    """Outward normal of a soft-square torso section at (x, z)."""
    return Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    spool = b.bone("_spool")
    antenna = b.bone("_antenna")

    # --- legs: padded suit legs with an accordion knee, moon boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.47, -0.82)
        knee = vm.split(thigh, shin, -0.47, 0.16)
        rings = [(0.06, 0.108, 0.112, 2.4), (-0.08, 0.118, 0.122, 2.4), (-0.3, 0.108, 0.11, 2.4),
                 (-0.41, 0.098, 0.103, 2.4), (-0.47, 0.11, 0.118, 2.4, 0.0, 0.012), (-0.53, 0.096, 0.1, 2.4),
                 (-0.68, 0.094, 0.097, 2.4), (-0.76, 0.09, 0.093, 2.4)]
        b.add(vm.loft(rings, 20, cap0=0.6, cap1=None), "hull+ink", knee, at=name)
        # Accordion ribs over the knee.
        for y in (-0.43, -0.47, -0.51):
            b.add(vm.torus(0.1 if y != -0.47 else 0.111, 0.012, 20, 6), "hull", knee, at=name,
                  local=tr(0, y, 0.006))
        # Moon boot: a fat rounded boot, a ridged dark sole and a gold cuff.
        boot = [(-0.905, 0.1, 0.165, 3.2, 0.0, 0.045), (-0.87, 0.108, 0.172, 3.2, 0.0, 0.045),
                (-0.82, 0.104, 0.155, 3.0, 0.0, 0.035), (-0.76, 0.098, 0.115, 2.6, 0.0, 0.012),
                (-0.7, 0.096, 0.1, 2.4)]
        b.add(vm.loft(boot, 22, cap0=0.0, cap1=0.0), "trim+ink", shin, at=name)
        b.add(vm.loft([(-0.92, 0.104, 0.172, 4.0, 0.0, 0.045), (-0.895, 0.112, 0.18, 4.0, 0.0, 0.045)], 22,
                      cap0=0.0, cap1=0.0), "rgb:20232B", shin, at=name)
        for k in range(4):
            z = -0.07 + k * 0.065
            b.add(vm.rbox(0.2, 0.012, 0.018, 0.3), "rgb:2B2F38", shin, at=name, local=tr(0, -0.896, z + 0.045))
        b.add(vm.band(-0.735, -0.7, 0.1, 0.104, 2.4, 0.02), "accent", shin, at=name)
        # Ankle strap.
        b.add(vm.band(-0.8, -0.775, 0.108, 0.16, 3.0, 0.012, cz=0.03), "rgb:3A3F4A", shin, at=name)

    # --- pelvis: the suit's trunks, in the hips.
    b.add(vm.loft([(-0.13, 0.18, 0.12, 2.8, 0.0, 0.01), (-0.04, 0.222, 0.145, 3.0), (0.1, 0.218, 0.155, 3.0)], 24,
                  cap0=0.3, cap1=None), "hull+ink", hips, at="hips")

    # --- torso: a padded suit torso, wider at the chest.
    tor_rings = [(0.06, 0.205, 0.15, 3.0), (0.2, 0.218, 0.158, 3.0), (0.38, 0.255, 0.17, 3.2),
                 (0.55, 0.27, 0.172, 3.4), (0.66, 0.255, 0.16, 3.2), (0.73, 0.2, 0.135, 2.6)]
    b.add(vm.loft(tor_rings, 28, cap0=None, cap1=0.35), "hull+ink", vm.split(torso, hips, 0.12, 0.14), at="torso")
    # Team belt round the waist, with a buckle.
    b.add(vm.band(0.185, 0.235, 0.226, 0.165, 3.0, 0.03), "team", vm.split(torso, hips, 0.12, 0.14), at="torso")
    b.add(vm.rbox(0.1, 0.07, 0.03, 0.3), "trim", torso, at="torso", local=tr(0, 0.21, 0.172))
    # Chest control box: slate case, three team status lights, two gold dials.
    b.add(vm.rbox(0.27, 0.16, 0.07, 0.25), "trim+ink", torso, at="torso", local=tr(0, 0.5, 0.17) @ rot(x=-6))
    for i in range(3):
        b.add(vm.rbox(0.035, 0.028, 0.02, 0.3), "team", torso, at="torso",
              local=tr(-0.075 + i * 0.05, 0.53, 0.207) @ rot(x=-6))
    for sx in (-0.085, 0.085):
        b.add(vm.cylinder(0.022, 0.02, 0.025, 12, 0.004), "accent", torso, at="torso",
              local=tr(sx, 0.47, 0.2) @ rot(x=84))
    # Sample-vial strap from the left shoulder to the right hip.
    pts, nrm = [], []
    for k in range(9):
        t = k / 8.0
        y = vm.lerp(0.66, 0.24, t)
        x = vm.lerp(0.2, -0.2, t)
        rx = 0.27 if y > 0.5 else vm.lerp(0.218, 0.27, (y - 0.2) / 0.3)
        rz = 0.172 if y > 0.5 else vm.lerp(0.158, 0.172, (y - 0.2) / 0.3)
        z = rz * (max(0.0, 1.0 - abs(x / rx) ** 3.2)) ** (1.0 / 3.2) + 0.008
        pts.append((x, y, z))
        nrm.append(suit_normal(rx, rz, x, z))
    b.add(vm.ribbon(pts, nrm, 0.055, 0.014), "tint", torso, at="torso")
    for k in (2, 4, 6):
        p = Vector(pts[k])
        n = nrm[k]
        b.add(vm.cylinder(0.022, 0.022, 0.085, 10, 0.006), "core", torso, at="torso",
              local=tr(*(p + n * 0.022)) @ rot(z=-45) @ tr(0, -0.0425, 0))
        b.add(vm.cylinder(0.026, 0.026, 0.02, 10, 0.004), "trim", torso, at="torso",
              local=tr(*(p + n * 0.022)) @ rot(z=-45) @ tr(0, 0.035, 0))

    # --- life-support pack.
    b.add(vm.rbox(0.44, 0.5, 0.21, 0.3, 4), "hull+ink", torso, at="torso", local=tr(0, 0.47, -0.27))
    b.add(vm.rbox(0.4, 0.06, 0.22, 0.4), "tint", torso, at="torso", local=tr(0, 0.66, -0.27))
    b.add(vm.rbox(0.3, 0.2, 0.02, 0.3), "trim", torso, at="torso", local=tr(0, 0.45, -0.38))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.055, 0.055, 0.42, 14, 0.02), "trim+ink", torso, at="torso",
              local=tr(0.245 * sx, 0.25, -0.27))
        b.add(vm.band(0.3, 0.33, 0.058, 0.058, 2.0, 0.01), "accent", torso, at="torso", local=tr(0.245 * sx, 0.0, -0.27))
        b.add(vm.band(0.56, 0.59, 0.058, 0.058, 2.0, 0.01), "accent", torso, at="torso", local=tr(0.245 * sx, 0.0, -0.27))
        # Vent bell under the pack.
        bell = [(0.24, 0.04, 0.04, 2.0), (0.2, 0.05, 0.05, 2.0), (0.15, 0.072, 0.072, 2.0), (0.14, 0.074, 0.074, 2.0)]
        b.add(vm.loft(bell, 16, cap0=None, cap1=None), "trim", torso, at="torso", local=tr(0.12 * sx, 0, -0.28))
        b.add(vm.loft([(0.145, 0.062, 0.062, 2.0), (0.16, 0.062, 0.062, 2.0)], 16, cap0=0.0, cap1=0.0),
              "rgb:121419", torso, at="torso", local=tr(0.12 * sx, 0, -0.28))
    # Burning vents: rooted at the bell, the tip follows the vent's flare.
    for name in ("_vents[0]", "_vents[1]"):
        vent = b.bone(name)
        # Vent local +Y points down (the part is turned over): nozzle at -0.11.
        flame = [(-0.115, 0.042, 0.042, 2.0), (-0.07, 0.04, 0.04, 2.0), (0.0, 0.03, 0.03, 2.0), (0.07, 0.016, 0.016, 2.0), (0.11, 0.004, 0.004, 2.0)]
        rule = (lambda v, t=torso: (lambda co: {t: 1.0 - smoothstep(-0.11, 0.0, co[1]), v: smoothstep(-0.11, 0.0, co[1])}))(vent)
        b.add(vm.loft(flame, 14, cap0=0.0, cap1=None), "var:_vent_mat", rule, at=name, ao=False)

    # Hose from the pack round the right side into the chest box.
    hose = [(-0.2, 0.36, -0.17), (-0.25, 0.33, -0.06), (-0.245, 0.36, 0.07), (-0.17, 0.44, 0.16), (-0.12, 0.47, 0.185)]
    b.add(vm.tube(hose, 0.024, 10), "rgb:30343E", torso, at="torso")
    for t in (0.25, 0.5, 0.75):
        i = int(t * (len(hose) - 1))
        p = Vector(hose[i]).lerp(Vector(hose[i + 1]), t * (len(hose) - 1) - i)
        b.add(vm.ellipsoid(0.03, 0.03, 0.03, 10, 6), "accent", torso, at="torso", local=tr(*p))

    # --- arms: padded sleeves, bearing ring, accordion elbow, gauntlets.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.3)
        elbow = vm.split(upper, fore, -0.3, 0.14)
        sleeve = [(0.07, 0.075, 0.075, 2.0), (0.0, 0.094, 0.09, 2.2), (-0.12, 0.086, 0.083, 2.2), (-0.24, 0.077, 0.077, 2.2),
                  (-0.3, 0.087, 0.087, 2.2, 0.0, 0.008), (-0.36, 0.073, 0.073, 2.2), (-0.5, 0.066, 0.066, 2.2),
                  (-0.55, 0.068, 0.068, 2.2)]
        b.add(vm.loft(sleeve, 18, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        # Shoulder bearing (slate ring with a gold lip) at the top of the arm.
        b.add(vm.torus(0.083, 0.024, 20, 8), "trim", upper, at=name, local=tr(0, -0.05, 0))
        b.add(vm.torus(0.086, 0.01, 20, 6), "accent", upper, at=name, local=tr(0, -0.075, 0))
        for y in (-0.265, -0.3, -0.335):
            b.add(vm.torus(0.078 if y != -0.3 else 0.086, 0.011, 18, 6), "hull", elbow, at=name, local=tr(0, y, 0.005))
        b.add(vm.band(-0.55, -0.515, 0.074, 0.074, 2.0, 0.015), "accent", fore, at=name)
        # Gauntlet: a chunky mitten with a thumb, below the wrist ring.
        hm = b.mat(hand)
        am = b.mat(name)
        hy = (am.inverted() @ hm.translation).y
        glove_role = "var:_glove_mat" if name == "arm_r" else "trim+ink"
        mitt = [(hy + 0.07, 0.062, 0.066, 2.4), (hy + 0.03, 0.07, 0.078, 2.6), (hy - 0.04, 0.066, 0.08, 2.8, 0.0, 0.01),
                (hy - 0.1, 0.05, 0.07, 2.8, 0.0, 0.012)]
        b.add(vm.loft(mitt, 16, cap0=None, cap1=0.5), glove_role, fore, at=name, ao=name != "arm_r")
        thumb = vm.loft([(0.0, 0.024, 0.024, 2.0), (-0.065, 0.021, 0.021, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, glove_role, fore, at=name, local=tr(-0.05 * side, hy + 0.005, 0.045) @ rot(z=-28 * side, x=-20),
              ao=name != "arm_r")
        b.add(vm.band(hy + 0.06, hy + 0.09, 0.07, 0.074, 2.4, 0.012), "trim", fore, at=name)

    # --- helmet.
    b.add(vm.ellipsoid(0.235, 0.24, 0.235, 28, 16), "hull+ink", head, at="head")
    # Gold visor: a raised patch of a slightly larger sphere, slate rim round it.
    b.add(vm.sphere_patch(0.246, -62, 62, -30, 30, 20, 10, center=(0, 0.01, 0.0)), "var:_visor_mat", head, at="head", ao=False)
    rim = []
    for k in range(41):
        a = 2.0 * math.pi * k / 40
        yaw = math.radians(64 * math.cos(a))
        pitch = math.radians(32 * math.sin(a))
        r = 0.25
        rim.append((r * math.cos(pitch) * math.sin(yaw), 0.01 + r * math.sin(pitch), r * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.016, 8), "trim", head, at="head")
    # A curved highlight across the visor glass.
    b.add(vm.sphere_patch(0.249, -40, -8, 8, 20, 6, 2, center=(0, 0.01, 0.0)), "rgb:FFF6E0", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.249, -4, 6, 9, 17, 2, 2, center=(0, 0.01, 0.0)), "rgb:FFF6E0", head, at="head", ao=False)
    # Lamp pods on both sides, with core lenses.
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.06, 0.09, 0.11, 0.35), "trim+ink", head, at="head", local=tr(0.235 * sx, 0.02, -0.01))
        b.add(vm.cylinder(0.026, 0.026, 0.02, 12, 0.004), "core", head, at="head", local=tr(0.235 * sx, 0.02, 0.045) @ rot(x=90))
    # Neck ring: slate collar with a gold lip, sitting on the suit.
    b.add(vm.torus(0.19, 0.04, 28, 8, 0.8), "trim+ink", head, at="head", local=tr(0, -0.2, 0))
    b.add(vm.torus(0.2, 0.014, 28, 6), "accent", head, at="head", local=tr(0, -0.17, 0))
    # Antenna with a team light.
    b.add(vm.tube([(0.0, 0.0, 0.0), (0.02, 0.1, 0.0), (0.04, 0.2, 0.0)], 0.009, 6), "trim", antenna, at="_antenna")
    b.add(vm.ellipsoid(0.026, 0.026, 0.026, 10, 6), "team", antenna, at="_antenna", local=tr(0.04, 0.205, 0))
    b.add(vm.cylinder(0.024, 0.018, 0.03, 10, 0.004), "trim", antenna, at="_antenna", local=tr(0, -0.015, 0))

    # --- tether spool on the right hip (spins round its X axis).
    drum = vm.cylinder(0.075, 0.075, 0.07, 18, 0.006)
    b.add(drum, "tint", spool, at="_spool", local=rot(z=90) @ tr(0, -0.035, 0))
    for sx in (-0.042, 0.042):
        b.add(vm.cylinder(0.1, 0.1, 0.016, 20, 0.005), "trim", spool, at="_spool", local=tr(sx, 0, 0) @ rot(z=90) @ tr(0, -0.008, 0))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        b.add(vm.ellipsoid(0.012, 0.012, 0.012, 8, 4), "accent", spool, at="_spool",
              local=tr(-0.052, 0.07 * math.sin(a), 0.07 * math.cos(a)))
    # Mount bracket from the belt to the spool axle (rides the hips).
    b.add(vm.rbox(0.05, 0.06, 0.05, 0.3), "trim", torso, at="torso", local=tr(-0.25, 0.1, 0.02))
