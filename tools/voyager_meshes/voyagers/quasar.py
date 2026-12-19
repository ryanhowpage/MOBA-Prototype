"""Quasar, Mage (Drifters): a beam artillerist wired to a salvaged galactic core.

A deep hood over a dark faceplate with the glowing slit; a layered shoulder
mantle with a high collar; a fitted robe top with a sash belt and the white
core set in a team-lit housing on the chest (four clamps, radial vents);
the robe falling to the floor in soft folds with the team hem and a tint
stripe down the front; long sleeves with banded bracers and the emitter
gauntlets (graphite cuffs, team rings, glowing palms). Behind her, the two
accretion rings (flat banded rings set with glowing beads) turn against
each other; the core and the jet lance stay the model's own parts.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    robe = b.bone("robe")
    for p in ("_core", "0/2/15/0", "0/2/15/1"):
        b.keep_part(p)

    # --- legs (mostly under the robe): leggings and soft boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        F.leg(b, name, 0.98, 0.12, role="hull+ink", boot="trim+ink", boot_top=0.24, boot_w=1.1)

    # --- robe to the floor (its own pivot).
    skirt = [(0.05, 0.2, 0.15, 2.4), (-0.1, 0.235, 0.18, 2.3), (-0.45, 0.3, 0.255, 2.2), (-0.87, 0.375, 0.335, 2.1)]
    b.add(F.fold_loft(skirt, 44, folds=11, depth=0.016, cap0=0.2, cap1=0.0), "hull+ink", robe, at="robe")
    b.add(vm.band(-0.88, -0.82, 0.385, 0.345, 2.1, 0.03, 44), "team", robe, at="robe")
    b.add(vm.band(-0.77, -0.75, 0.37, 0.33, 2.1, 0.012, 44), "trim", robe, at="robe")
    pts = []
    nrm = []
    for k in range(10):
        y = vm.lerp(-0.02, -0.8, k / 9.0)
        rx, rz = vm.lerp(0.21, 0.37, k / 9.0), vm.lerp(0.16, 0.33, k / 9.0)
        p, n = F.on_section(rx, rz, 2.15, 0.0, y, lift=0.02)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.06, 0.012, [vm.lerp(0.05, 0.09, k / 9.0) for k in range(10)]), "tint", robe, at="robe",
          ao=False)

    # --- robe top, sash belt.
    body = F.Section([(0.0, 0.18, 0.13, 2.6), (0.14, 0.18, 0.13, 2.7), (0.32, 0.2, 0.14, 2.9),
                      (0.5, 0.215, 0.145, 3.0), (0.62, 0.21, 0.14, 3.0), (0.7, 0.15, 0.11, 2.5)])
    rule = vm.split(torso, hips, 0.08, 0.12)
    b.add(body.loft(30, cap0=None, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.06, 0.15, 0.188, 0.138, 2.7, 0.03), "trim+ink", rule, at="torso")
    p, n = body.point(0.0, 0.105, lift=0.022)
    b.add(vm.torus(0.035, 0.012, 16, 6), "accent", torso, at="torso", local=F.at_surface(p, n) @ rot(x=90))
    # Core housing: a trim plate, team ring, four clamps and radial vents.
    b.add(vm.cylinder(0.17, 0.165, 0.035, 28, 0.01), "trim+ink", torso, at="torso",
          local=tr(0, 0.46, 0.115) @ rot(x=90))
    b.add(vm.torus(0.14, 0.024, 32, 8), "team", torso, at="torso", local=tr(0, 0.46, 0.155) @ rot(x=90))
    for i in range(4):
        a = math.pi * 0.5 * i + math.pi * 0.25
        b.add(vm.rbox(0.04, 0.085, 0.05, 0.3), "trim+ink", torso, at="torso",
              local=tr(math.sin(a) * 0.17, 0.46 + math.cos(a) * 0.17, 0.15) @ rot(z=-math.degrees(a)))
    for i in range(8):
        a = math.pi * 0.25 * i
        b.add(vm.rbox(0.012, 0.03, 0.012, 0.3), "accent", torso, at="torso",
              local=tr(math.sin(a) * 0.192, 0.46 + math.cos(a) * 0.192, 0.135) @ rot(z=-math.degrees(a)))
    # Layered mantle and high collar.
    for k, (top, bot, r0, r1) in enumerate(((0.74, 0.58, 0.13, 0.3), (0.74, 0.64, 0.12, 0.25))):
        cape = [(top, r0, r0 * 0.8, 2.2), ((top + bot) * 0.5, (r0 + r1) * 0.52, (r0 + r1) * 0.4, 2.4), (bot, r1, r1 * 0.66, 2.5)]
        b.add(F.fold_loft(cape, 36, folds=8, depth=0.008, cap0=None, cap1=0.0, phase=k), "trim+ink", torso, at="torso")
    b.add(vm.band(0.56, 0.585, 0.305, 0.2, 2.5, 0.012, 36), "accent", torso, at="torso")
    b.add(vm.loft([(0.7, 0.12, 0.1, 2.2), (0.8, 0.13, 0.11, 2.2), (0.86, 0.145, 0.125, 2.2)], 24, cap0=None, cap1=None),
          "hull+ink", torso, at="torso")

    # --- arms: sleeves, banded bracers, emitter gauntlets.
    for i, (side, name, hand) in enumerate(((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r"))):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.1, side, role="hull+ink", glove="trim+ink", fingers=True)
        cuff = [(hy + 0.17, 0.062, 0.062, 2.0), (hy + 0.1, 0.066, 0.066, 2.0), (hy + 0.03, 0.07, 0.07, 2.0)]
        b.add(vm.loft(cuff, 18, cap0=0.3, cap1=0.3), "trim+ink", fore, at=name)
        b.add(vm.torus(0.068, 0.012, 20, 6), "team", fore, at=name, local=tr(0, hy + 0.05, 0))
        b.add(vm.band(hy + 0.12, hy + 0.14, 0.066, 0.066, 2.0, 0.01), "accent", fore, at=name)
        b.add(vm.ellipsoid(0.045, 0.045, 0.03, 14, 8), "var:_gaunt_mats[%d]" % i, fore, at=name,
              local=tr(0, hy - 0.035, 0.035), ao=False)

    # --- hood with a dark faceplate and the slit.
    b.add(vm.ellipsoid(0.175, 0.19, 0.195, 26, 16), "hull+ink", head, at="head", local=tr(0, 0.02, -0.025))
    peak = [(0.12, 0.13, 0.15, 2.0, 0.0, -0.05), (0.2, 0.06, 0.08, 2.0, 0.0, -0.1), (0.24, 0.01, 0.02, 2.0, 0.0, -0.14)]
    b.add(vm.loft(peak, 18, cap0=None, cap1=0.5), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.178, -50, 50, -46, 34, 18, 10, ry=0.193, rz=0.198, center=(0, 0.02, -0.025)), "rgb:15141C",
          head, at="head", ao=False)
    b.add(vm.ellipsoid(0.115, 0.125, 0.08, 20, 12), "trim+ink", head, at="head", local=tr(0, 0.0, 0.115))
    b.add(vm.sphere_patch(0.119, -42, 42, 0, 10, 14, 2, ry=0.129, rz=0.085, center=(0, 0.0, 0.117)), "core", head,
          at="head", ao=False)
    rim = []
    for k in range(37):
        a = 2.0 * math.pi * k / 36
        yaw = math.radians(52 * math.cos(a))
        pitch = math.radians(-6 + 40 * math.sin(a))
        rim.append((0.181 * math.cos(pitch) * math.sin(yaw), 0.02 + 0.196 * math.sin(pitch),
                    -0.025 + 0.201 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.02, 8), "trim+ink", head, at="head")

    # --- accretion rings (their own pivots; they spin).
    for k in range(2):
        name = "_rings[%d]" % k
        r = b.bone(name)
        rad = 0.445 + k * 0.12
        role = "tint" if k == 0 else "trim+ink"
        b.add(vm.torus(rad, 0.03, 64, 8, 0.45), role, r, at=name, ao=False)
        b.add(vm.torus(rad - 0.04, 0.008, 64, 5), "accent", r, at=name)
        b.add(vm.torus(rad + 0.04, 0.008, 64, 5), "accent", r, at=name)
        for j in range(3):
            a = 2.0 * math.pi * j / 3.0 + k
            b.add(vm.ellipsoid(0.04, 0.04, 0.04, 12, 8), "core", r, at=name,
                  local=tr(math.sin(a) * rad, 0, math.cos(a) * rad), ao=False)
            b.add(vm.cylinder(0.05, 0.05, 0.03, 14, 0.006), "trim", r, at=name,
                  local=tr(math.sin(a) * rad, -0.015, math.cos(a) * rad))
