"""Albedo, Tank (Halcyon): a mirror knight.

Polished white plate over a slate undersuit: a sculpted breastplate with a
center ridge and the inverted mirror triangle, the team belt and a skirt of
plate lames; domed pauldrons with mirror strips; cuisses, knee cops, greaves
and sabatons; a great helm with a crested ridge and the glowing cross slit;
a tall mirror shield with a raised rim and team edge strips on the left arm;
a heavy gauntlet with a glowing knuckle band on the right; and four mirror
reflector panels in plate frames fanned behind the shoulders on a back hub.
"""

import vm
from vm import Vector, rot, tr
from voyagers import h1kit as k

PLATE = "var:_plate+ao+metal"
MIRROR = "var:_mirror"
VISOR = "var:_visor"
UNDER = "trim+ink"
DARK = "rgb:2A3038"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    shield = b.bone("_shield")
    hub = b.bone("_panels")
    waist = vm.split(torso, hips, 0.14, 0.14)

    # --- legs: slate undersuit, plate cuisses, knee cops, greaves, sabatons.
    for name in ("leg_l", "leg_r"):
        thigh, shin = k.leg(b, name, 0.94, 0.19, UNDER, PLATE, knee_role=PLATE, d=0.2, boot_h=0.22, toe=0.08)
        b.add(vm.loft([(-0.04, 0.112, 0.118, 2.6, 0.0, 0.01), (-0.2, 0.108, 0.114, 2.6, 0.0, 0.012),
                       (-0.38, 0.096, 0.1, 2.6, 0.0, 0.012)], 20, cap0=0.3, cap1=0.3), PLATE, thigh, at=name)
        b.add(vm.band(-0.39, -0.355, 0.1, 0.104, 2.6, 0.015), DARK, thigh, at=name)
        # Greave over the shin, with a raised front ridge.
        b.add(vm.loft([(-0.54, 0.096, 0.104, 2.6, 0.0, 0.01), (-0.64, 0.104, 0.11, 2.6, 0.0, 0.014),
                       (-0.74, 0.096, 0.104, 2.6, 0.0, 0.012)], 20, cap0=0.3, cap1=None), PLATE, shin, at=name)
        b.add(vm.tube([(0, -0.53, 0.122), (0, -0.64, 0.13), (0, -0.74, 0.122)], 0.014, 8), PLATE, shin, at=name)
        # Knee cop wings.
        for sx in (-1.0, 1.0):
            b.add(vm.ellipsoid(0.03, 0.05, 0.035, 10, 6), PLATE, shin, at=name, local=tr(0.07 * sx, -0.48, 0.07))
        # Sabaton lames over the toes.
        for j in range(3):
            b.add(vm.band(-0.94 + 0.05 + j * 0.03, -0.94 + 0.065 + j * 0.03, 0.1, 0.15 - j * 0.02, 3.0, 0.012,
                          cz=0.06 - j * 0.02), DARK, shin, at=name)

    # --- pelvis: slate trunks and a skirt of plate lames under the belt.
    b.add(vm.loft([(-0.12, 0.2, 0.15, 3.0), (0.0, 0.25, 0.18, 3.0), (0.12, 0.25, 0.18, 3.0)], 24, cap0=0.3, cap1=None),
          UNDER, hips, at="hips")
    for j in range(3):
        y = 0.24 - j * 0.085
        r = 0.262 + j * 0.016
        b.add(vm.loft([(y, r - 0.012, 0.19 + j * 0.014, 3.2), (y - 0.1, r + 0.012, 0.2 + j * 0.016, 3.2)], 28,
                      cap0=None, cap1=None), PLATE, waist if j == 0 else hips, at="torso")
        b.add(vm.band(y - 0.105, y - 0.09, r + 0.014, 0.202 + j * 0.016, 3.2, 0.01), DARK, waist if j == 0 else hips,
              at="torso")

    # --- breastplate: broad, sculpted, with a center ridge.
    chest = [(0.24, 0.255, 0.18, 3.2), (0.36, 0.28, 0.19, 3.4), (0.52, 0.31, 0.205, 3.6),
             (0.66, 0.31, 0.2, 3.6), (0.76, 0.26, 0.17, 3.0), (0.8, 0.18, 0.13, 2.4)]
    b.add(vm.loft(chest, 32, cap0=None, cap1=0.25), PLATE + "+ink", torso, at="torso")
    b.add(vm.loft([(0.12, 0.24, 0.17, 3.0), (0.26, 0.25, 0.175, 3.0)], 28, cap0=None, cap1=None), UNDER, torso, at="torso")
    ridge = []
    for y in (0.33, 0.37, 0.41):
        p, n = k.soft_point(0.31 if y > 0.45 else 0.28, 0.205 if y > 0.45 else 0.19, 3.6, 0.0, y, lift=0.004)
        ridge.append(tuple(p))
    b.add(vm.tube(ridge, 0.016, 8), PLATE, torso, at="torso")
    # Mirror triangle on the chest, in a plate frame.
    tri = vm.slab([(-0.17, 0.12), (0.17, 0.12), (0.0, -0.13)], 0.024, 0.01)
    b.add(tri, MIRROR, torso, at="torso", local=tr(0, 0.56, 0.212) @ rot(x=-6), ao=False)
    b.add(vm.tube([(-0.19, 0.69, 0.205), (0.19, 0.69, 0.205), (0.0, 0.415, 0.212), (-0.19, 0.69, 0.205)], 0.013, 8),
          DARK, torso, at="torso")
    # Team belt with a plate buckle.
    b.add(vm.band(0.265, 0.33, 0.29, 0.212, 3.2, 0.035), "team", waist, at="torso")
    b.add(vm.rbox(0.12, 0.085, 0.035, 0.3), PLATE + "+ink", torso, at="torso", local=tr(0, 0.297, 0.215))
    # Gorget round the neck.
    b.add(vm.loft([(0.74, 0.16, 0.13, 2.6), (0.82, 0.13, 0.11, 2.4), (0.86, 0.11, 0.095, 2.2)], 20, cap0=None, cap1=0.0),
          PLATE, torso, at="torso")
    # Back hub that carries the reflector panels.
    b.add(vm.rbox(0.08, 0.3, 0.05, 0.3), PLATE, torso, at="torso", local=tr(0, 0.76, -0.2))
    b.add(vm.cylinder(0.1, 0.085, 0.07, 20, 0.012), PLATE + "+ink", hub, at="_panels",
          local=tr(0, -0.02, 0.07) @ rot(x=-90))
    b.add(vm.torus(0.085, 0.013, 20, 6), DARK, hub, at="_panels", local=tr(0, -0.02, 0.0) @ rot(x=90))

    # --- arms: slate sleeves, plate pauldrons, couters, vambraces.
    # The left forearm runs into the shield's back and stops there (the
    # shield rides the forearm), so no fist pokes out of the mirror face.
    shield_end = k.arm_reach(b, "arm_l", "_shield", -0.035)
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        reach = shield_end if side > 0 else None
        upper, fore, elbow = k.sleeve(b, name, 0.62, 0.15, UNDER, end=reach)
        # Domed pauldron of three lames, a mirror strip on top.
        b.add(vm.ellipsoid(0.17, 0.12, 0.19, 22, 12), PLATE + "+ink", upper, at=name, local=tr(0.03 * side, 0.03, 0))
        for j, (y, rr) in enumerate(((-0.07, 0.15), (-0.13, 0.135))):
            b.add(vm.loft([(y + 0.03, rr - 0.01, rr + 0.01, 2.4), (y - 0.03, rr, rr + 0.02, 2.4)], 22, cap0=None,
                          cap1=None), PLATE, upper, at=name, local=tr(0.02 * side, 0, 0))
        b.add(vm.rbox(0.07, 0.022, 0.24, 0.4), MIRROR, upper, at=name,
              local=tr(0.06 * side, 0.135, 0) @ rot(z=-22 * side), ao=False)
        # Rerebrace, couter, vambrace.
        b.add(vm.loft([(-0.14, 0.084, 0.084, 2.4), (-0.27, 0.08, 0.08, 2.4)], 18, cap0=None, cap1=None), PLATE, upper,
              at=name)
        b.add(vm.ellipsoid(0.06, 0.065, 0.055, 12, 8), PLATE, fore, at=name, local=tr(0, -0.3, -0.06))
        if name == "arm_l":
            # Short vambrace up to the shield.
            b.add(vm.loft([(-0.36, 0.078, 0.078, 2.4), (-(reach - 0.01), 0.074, 0.074, 2.4)], 18,
                          cap0=None, cap1=None), PLATE, fore, at=name)
        else:
            b.add(vm.loft([(-0.36, 0.078, 0.078, 2.4), (-0.5, 0.074, 0.074, 2.4), (-0.54, 0.082, 0.082, 2.4)], 18,
                          cap0=None, cap1=None), PLATE, fore, at=name)
            # Heavy right gauntlet: a flared cuff and a big plated fist with
            # the glowing knuckle band.
            hy = k.hand_y(b, name, hand)
            b.add(vm.loft([(hy + 0.12, 0.09, 0.09, 2.6), (hy + 0.05, 0.12, 0.12, 2.8)], 20, cap0=None, cap1=0.0), PLATE,
                  fore, at=name)
            fist = [(hy + 0.06, 0.1, 0.105, 3.0), (hy + 0.0, 0.112, 0.118, 3.2), (hy - 0.08, 0.105, 0.12, 3.2, 0.0, 0.01),
                    (hy - 0.15, 0.085, 0.1, 3.0, 0.0, 0.012)]
            b.add(vm.loft(fist, 20, cap0=None, cap1=0.4), PLATE + "+ink", fore, at=name)
            b.add(vm.band(hy - 0.03, hy + 0.01, 0.118, 0.124, 3.2, 0.02), "core", fore, at=name, ao=False)
            for j in range(4):
                b.add(vm.ellipsoid(0.026, 0.02, 0.018, 8, 6), DARK, fore, at=name,
                      local=tr(-0.06 + j * 0.04, hy - 0.11, 0.115))
            b.add(vm.loft([(0.0, 0.035, 0.035, 2.0), (-0.08, 0.03, 0.03, 2.0)], 10, cap0=0.5, cap1=0.7), PLATE, fore,
                  at=name, local=tr(0.1, hy - 0.03, 0.06) @ rot(z=28, x=-20))

    # --- great helm: crested dome, cross slit, breaths and a gorget lip.
    helm = [(-0.18, 0.15, 0.155, 3.2), (-0.1, 0.162, 0.168, 3.4), (0.06, 0.165, 0.17, 3.4),
            (0.15, 0.15, 0.158, 3.0), (0.22, 0.1, 0.11, 2.4)]
    b.add(vm.loft(helm, 28, cap0=0.0, cap1=0.6), PLATE + "+ink", head, at="head")
    crest = vm.slab([(-0.2, 0.0), (-0.16, 0.06), (0.0, 0.1), (0.16, 0.06), (0.2, 0.0), (0.0, -0.02)], 0.03, 0.008)
    b.add(crest, PLATE, head, at="head", local=tr(0, 0.2, 0) @ rot(y=90))
    # Recessed slit frame and the glowing cross.
    b.add(vm.rbox(0.08, 0.24, 0.03, 0.3), DARK, head, at="head", local=tr(0, -0.01, 0.158))
    b.add(vm.rbox(0.26, 0.075, 0.03, 0.3), DARK, head, at="head", local=tr(0, 0.03, 0.158))
    b.add(vm.rbox(0.05, 0.2, 0.03, 0.3), VISOR, head, at="head", local=tr(0, -0.01, 0.168), ao=False)
    b.add(vm.rbox(0.22, 0.045, 0.03, 0.3), VISOR, head, at="head", local=tr(0, 0.03, 0.168), ao=False)
    for sx in (-1.0, 1.0):
        for j in range(3):
            b.add(vm.ellipsoid(0.01, 0.01, 0.008, 6, 6), DARK, head, at="head",
                  local=tr(0.08 * sx, -0.08 - j * 0.03, 0.15) @ rot(y=25 * sx))
        b.add(vm.ellipsoid(0.03, 0.03, 0.02, 10, 6), PLATE, head, at="head", local=tr(0.165 * sx, 0.0, 0.0) @ rot(y=90))
    b.add(vm.band(-0.18, -0.14, 0.158, 0.163, 3.2, 0.015), DARK, head, at="head")

    # --- the mirror shield (its own node; face toward +Z).
    outline = [(-0.3, 0.5), (-0.3, -0.38), (-0.18, -0.5), (0.18, -0.5), (0.3, -0.38), (0.3, 0.5)]
    b.add(vm.slab(outline, 0.06, 0.018), PLATE + "+ink", shield, at="_shield", ao=False)
    inner = [(-0.25, 0.44), (-0.25, -0.34), (-0.15, -0.44), (0.15, -0.44), (0.25, -0.34), (0.25, 0.44)]
    b.add(vm.slab(inner, 0.02, 0.006), MIRROR, shield, at="_shield", local=tr(0, 0, 0.034), ao=False)
    rim = [(x, y, 0.032) for x, y in outline] + [(outline[0][0], outline[0][1], 0.032)]
    b.add(vm.tube(rim, 0.02, 8), PLATE, shield, at="_shield")
    for y in (0.5, -0.5):
        b.add(vm.rbox(0.62 if y > 0 else 0.4, 0.045, 0.07, 0.3), "team", shield, at="_shield", local=tr(0, y, 0))
    # A center spine and boss studs on the mirror.
    b.add(vm.rbox(0.035, 0.8, 0.02, 0.4), PLATE, shield, at="_shield", local=tr(0, 0.0, 0.048))
    for x, y in ((-0.22, 0.42), (0.22, 0.42), (-0.22, -0.32), (0.22, -0.32)):
        b.add(vm.ellipsoid(0.02, 0.02, 0.014, 8, 6), DARK, shield, at="_shield", local=tr(x, y, 0.045))
    # Grip on the back.
    b.add(vm.rbox(0.08, 0.3, 0.06, 0.3), DARK, shield, at="_shield", local=tr(0, 0.0, -0.05))

    # --- four reflector panels in plate frames, team strips at the base.
    for i in range(4):
        name = "_panel_nodes[%d]" % i
        p = b.bone(name)
        b.add(vm.slab([(-0.11, 0.02), (0.11, 0.02), (0.11, 0.34), (0.0, 0.38), (-0.11, 0.34)], 0.02, 0.006), MIRROR, p,
              at=name, ao=False)
        b.add(vm.tube([(-0.12, 0.01, 0), (-0.12, 0.345, 0), (0.0, 0.39, 0), (0.12, 0.345, 0), (0.12, 0.01, 0)], 0.016, 8),
              PLATE, p, at=name)
        b.add(vm.rbox(0.27, 0.035, 0.04, 0.3), "team", p, at=name)
        b.add(vm.rbox(0.04, 0.12, 0.03, 0.3), DARK, p, at=name, local=tr(0, -0.06, -0.01))
