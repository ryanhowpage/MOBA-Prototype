"""Orrery, Enchanter (The Scions of Time): a clockwork model of the home system.

A slender brass-jointed figure in dark periwinkle plating: a fitted
clockwork cuirass with brass seams and rivets, a brass collar, a waist of
stacked plates over the team belt with the glowing tint strip below the
chest; the glowing sun in her chest held in a brass bezel with rays
engraved round it. Brass ball joints at the shoulders and hips, brass
rings round the knees, plated limbs, brass-capped boots. A smooth head with
a glowing clock-dial face, brass bezel and hand; behind it the gear halo, a
toothed brass wheel with spokes turning slowly. Gloved brass hands, the
right one cupping a glowing orb. Three planets on brass arms orbit her: the
arms are sculpted rods with collars, the planets keep their own glow, and
the middle one wears a brass ring.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr

BRASS = "rgb:B8903F+metal"
BRASS_INK = "rgb:B8903F+metal+ink"
DARK = "rgb:3C3752"


def torso_section(y):
    pts = [(0.72, 0.12, 0.09), (0.66, 0.2, 0.13), (0.54, 0.215, 0.138), (0.4, 0.2, 0.13),
           (0.26, 0.17, 0.118), (0.12, 0.165, 0.115), (0.0, 0.17, 0.118)]
    for a, b in zip(pts, pts[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return (pts[0][1], pts[0][2]) if y > pts[0][0] else (pts[-1][1], pts[-1][2])


def on_torso(x, y, n=3.0, lift=0.006):
    rx, rz = torso_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def face(n):
    return vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    gear = b.bone("_gear")
    waist = vm.split(torso, hips, 0.1, 0.12)
    for p in ("1/1", "2/1", "3/1"):
        b.keep_part(p)

    # --- legs: plated, brass hip balls and knee rings, capped boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.48, -0.86)
        knee = vm.split(thigh, shin, -0.48, 0.14)
        leg = [(0.02, 0.07, 0.074, 2.6), (-0.12, 0.074, 0.078, 2.6), (-0.36, 0.062, 0.066, 2.6),
               (-0.48, 0.056, 0.06, 2.4), (-0.6, 0.058, 0.062, 2.6), (-0.76, 0.05, 0.054, 2.6), (-0.84, 0.048, 0.05, 2.4)]
        b.add(vm.loft(leg, 18, cap0=0.4, cap1=None), "hull+ink", knee, at=name)
        # Plate seams down the shin and thigh fronts.
        b.add(vm.ribbon([(0, -0.08, 0.081), (0, -0.22, 0.076), (0, -0.36, 0.068)],
                        [(0, 0, 1)] * 3, 0.016, 0.008), BRASS, thigh, at=name)
        b.add(vm.ribbon([(0, -0.6, 0.064), (0, -0.7, 0.06), (0, -0.78, 0.054)],
                        [(0, 0, 1)] * 3, 0.016, 0.008), BRASS, shin, at=name)
        b.add(vm.ellipsoid(0.075, 0.075, 0.075, 18, 12), BRASS_INK, thigh, at=name)
        b.add(vm.torus(0.068, 0.02, 20, 8), BRASS, knee, at=name, local=tr(0, -0.48, 0))
        for k in range(4):
            a = math.radians(90 * k + 45)
            b.add(vm.ellipsoid(0.012, 0.012, 0.012, 8, 4), "accent", knee, at=name,
                  local=tr(0.084 * math.sin(a), -0.48, 0.084 * math.cos(a)))
        boot = [(-0.97, 0.062, 0.11, 3.0, 0.0, 0.035), (-0.94, 0.066, 0.116, 3.0, 0.0, 0.035),
                (-0.88, 0.058, 0.08, 2.6, 0.0, 0.012), (-0.8, 0.054, 0.058, 2.4)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), DARK + "+ink", shin, at=name)
        b.add(vm.loft([(-0.975, 0.066, 0.114, 4.0, 0.0, 0.035), (-0.955, 0.07, 0.12, 4.0, 0.0, 0.035)], 18,
                      cap0=0.0, cap1=0.0), "rgb:1E1B2A", shin, at=name)
        b.add(vm.band(-0.82, -0.79, 0.058, 0.062, 2.4, 0.012), BRASS, shin, at=name)
        # Brass toe cap.
        b.add(vm.sphere_patch(0.07, -60, 60, -10, 50, 12, 5, ry=0.05, rz=0.07, center=(0, -0.94, 0.08)),
              BRASS, shin, at=name)

    # --- pelvis.
    b.add(vm.loft([(-0.12, 0.13, 0.1, 2.8), (-0.03, 0.17, 0.12, 3.0), (0.1, 0.165, 0.115, 3.0)], 24,
                  cap0=0.3, cap1=None), "hull+ink", hips, at="hips")
    b.add(vm.band(-0.05, -0.02, 0.172, 0.123, 3.0, 0.012), BRASS, hips, at="hips")

    # --- torso: stacked waist plates, a fitted cuirass, brass collar.
    for y0, rr in ((0.08, 0.172), (0.15, 0.168)):
        b.add(vm.band(y0, y0 + 0.06, rr, rr * 0.7, 3.0, 0.03), "hull+ink", waist, at="torso")
    b.add(vm.loft([(0.0, 0.16, 0.112, 3.0), (0.22, 0.16, 0.112, 3.0)], 24, cap0=None, cap1=None), DARK, waist,
          at="torso")
    rings = [(0.22, 0.17, 0.118, 3.0), (0.3, 0.182, 0.124, 3.0), (0.4, 0.2, 0.13, 3.2), (0.54, 0.215, 0.138, 3.2),
             (0.66, 0.2, 0.13, 3.0), (0.72, 0.12, 0.09, 2.4)]
    b.add(vm.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", torso, at="torso")
    # Brass seams: two curving down from the shoulders round the chest.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(8):
            t = k / 7.0
            y = vm.lerp(0.68, 0.24, t)
            x = sx * (0.06 + 0.1 * math.sin(math.pi * min(1.0, t * 1.2)))
            p, n = on_torso(x, y, lift=0.006)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.02, 0.01), BRASS, torso, at="torso")
        for k in (1, 3, 5):
            b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 4), "accent", torso, at="torso",
                  local=tr(*(pts[k] + nrm[k] * 0.004)) @ face(nrm[k]))
    # Chest sun: brass bezel, engraved rays, the glowing sun.
    p, n = on_torso(0.0, 0.48, lift=0.0)
    sun_at = tr(0, 0.48, p.z)
    b.add(vm.cylinder(0.12, 0.115, 0.035, 28, 0.01), BRASS_INK, torso, at="torso", local=sun_at @ rot(x=90) @ tr(0, -0.01, 0))
    b.add(vm.torus(0.1, 0.014, 28, 6), "accent", torso, at="torso", local=sun_at @ tr(0, 0, 0.026) @ rot(x=90))
    b.add(vm.ellipsoid(0.075, 0.075, 0.05, 18, 10), "var:_sun_mat", torso, at="torso",
          local=sun_at @ tr(0, 0, 0.028), ao=False)
    for k in range(8):
        a = math.radians(45 * k)
        ray = vm.slab([(-0.014, 0.0), (0.014, 0.0), (0.0, 0.05)], 0.012, 0.003)
        q, m = on_torso(0.15 * math.sin(a), 0.48 + 0.15 * math.cos(a), lift=0.004)
        b.add(ray, BRASS, torso, at="torso", local=tr(*q) @ face(m) @ rot(z=-math.degrees(a)) @ tr(0, -0.02, 0))
    # Glowing tint strip below the sun, over the team belt.
    pts = [on_torso(0.0, y, lift=0.008)[0] for y in (0.38, 0.3, 0.22, 0.17)]
    b.add(vm.ribbon(pts, [on_torso(0.0, q.y)[1] for q in pts], 0.035, 0.01), "tint", torso, at="torso", ao=False)
    b.add(vm.band(0.255, 0.305, 0.186, 0.13, 3.0, 0.03), "team", torso, at="torso")
    q, m = on_torso(0.0, 0.28, lift=0.018)
    b.add(vm.rbox(0.07, 0.07, 0.02, 0.3), BRASS, torso, at="torso", local=tr(*q))
    b.add(vm.ellipsoid(0.02, 0.02, 0.01, 10, 6), "tint", torso, at="torso", local=tr(q.x, q.y, q.z + 0.012), ao=False)
    # Collar.
    b.add(vm.band(0.68, 0.75, 0.11, 0.085, 2.4, 0.025), BRASS_INK, torso, at="torso")
    # Back: a winding key between the shoulder blades.
    b.add(vm.cylinder(0.02, 0.02, 0.1, 12, 0.004), BRASS, torso, at="torso", local=tr(0, 0.5, -0.12) @ rot(x=-90))
    key = vm.slab([(-0.09, -0.02), (-0.05, -0.035), (0.0, -0.015), (0.05, -0.035), (0.09, -0.02),
                   (0.09, 0.02), (0.05, 0.035), (0.0, 0.015), (-0.05, 0.035), (-0.09, 0.02)], 0.018, 0.006)
    b.add(key, BRASS_INK, torso, at="torso", local=tr(0, 0.5, -0.225))

    # --- arms: plated sleeves, brass shoulder balls and cuffs, brass gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.31)
        elbow = vm.split(upper, fore, -0.31, 0.12)
        sleeve = [(0.0, 0.056, 0.056, 2.4), (-0.12, 0.058, 0.056, 2.6), (-0.31, 0.048, 0.048, 2.4),
                  (-0.48, 0.046, 0.046, 2.6), (-0.54, 0.05, 0.05, 2.6)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        b.add(vm.ellipsoid(0.075, 0.075, 0.075, 18, 12), BRASS_INK, upper, at=name)
        b.add(vm.torus(0.05, 0.012, 16, 6), BRASS, elbow, at=name, local=tr(0, -0.31, 0))
        b.add(vm.band(-0.55, -0.5, 0.056, 0.056, 2.4, 0.014), BRASS, fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.07, 0.046, 0.05, 2.2), (hy + 0.02, 0.05, 0.058, 2.6),
                 (hy - 0.04, 0.046, 0.06, 2.8, 0.0, 0.01), (hy - 0.09, 0.036, 0.05, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), BRASS_INK, fore, at=name)
        thumb = vm.loft([(0.0, 0.018, 0.018, 2.0), (-0.05, 0.016, 0.016, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, BRASS, fore, at=name, local=tr(-0.04 * side, hy + 0.0, 0.032) @ rot(z=-28 * side, x=-20))
        if name == "arm_r":
            # The glowing orb cupped in the right palm.
            b.add(vm.ellipsoid(0.055, 0.055, 0.055, 16, 10), "var:_hand_mat", fore, at=name,
                  local=tr(0, hy - 0.06, 0.05), ao=False)

    # --- head: smooth plated head, clock-dial face.
    b.add(vm.ellipsoid(0.142, 0.155, 0.145, 26, 16), "hull+ink", head, at="head")
    b.add(vm.band(-0.02, 0.005, 0.146, 0.149, 2.0, 0.012), BRASS, head, at="head", local=rot(z=90))
    dial = tr(0, 0.01, 0.12) @ rot(x=90)
    b.add(vm.cylinder(0.085, 0.085, 0.03, 28, 0.008), BRASS, head, at="head", local=dial @ tr(0, -0.005, 0))
    b.add(vm.cylinder(0.07, 0.07, 0.006, 28, 0.0), "core", head, at="head", local=dial @ tr(0, 0.025, 0), ao=False)
    for k in range(12):
        a = math.radians(30 * k)
        L = 0.02 if k % 3 == 0 else 0.012
        b.add(vm.rbox(0.008, L, 0.006, 0.3), BRASS, head, at="head",
              local=tr(0.058 * math.sin(a), 0.01 + 0.058 * math.cos(a), 0.153) @ rot(z=-30 * k))
    b.add(vm.rbox(0.01, 0.05, 0.008, 0.3), "rgb:4A3A1A", head, at="head", local=tr(0, 0.03, 0.158))
    b.add(vm.rbox(0.01, 0.035, 0.008, 0.3), "rgb:4A3A1A", head, at="head",
          local=tr(0.012, 0.0, 0.158) @ rot(z=-120) @ tr(0, 0.015, 0))
    b.add(vm.ellipsoid(0.012, 0.012, 0.008, 10, 6), BRASS, head, at="head", local=tr(0, 0.01, 0.162))
    # Neck.
    b.add(vm.cylinder(0.06, 0.06, 0.08, 16, 0.01), DARK, head, at="head", local=tr(0, -0.19, 0))

    # --- gear halo: a toothed brass wheel with spokes (in the gear's space).
    b.add(vm.band(-0.016, 0.016, 0.27, 0.27, 2.0, 0.055, segs=48), BRASS_INK, gear, at="_gear",
          local=rot(x=90))
    b.add(vm.torus(0.235, 0.01, 48, 6), "accent", gear, at="_gear", local=tr(0, 0, 0.018) @ rot(x=90))
    for k in range(12):
        a = math.radians(30 * k)
        b.add(vm.rbox(0.06, 0.06, 0.03, 0.25), BRASS, gear, at="_gear",
              local=tr(0.29 * math.sin(a), 0.29 * math.cos(a), 0) @ rot(z=-30 * k))
    for k in range(5):
        a = math.radians(72 * k)
        b.add(vm.rbox(0.025, 0.17, 0.016, 0.3), BRASS, gear, at="_gear",
              local=rot(z=-72 * k) @ tr(0, 0.13, -0.01))
    b.add(vm.cylinder(0.05, 0.05, 0.03, 20, 0.008), BRASS_INK, gear, at="_gear", local=rot(x=90) @ tr(0, -0.025, 0))

    # --- planet arms: brass rods with collars (in each planet pivot's space,
    # pointing along +Z); the middle planet's brass ring.
    for i in range(3):
        node = "_planets[%d]" % i
        pb = b.bone(node)
        r = 0.6 + i * 0.17
        b.add(vm.cylinder(0.013, 0.01, r - 0.08, 10, 0.003), BRASS, pb, at=node,
              local=tr(0, 0, 0.05) @ rot(x=90))
        b.add(vm.cylinder(0.024, 0.024, 0.04, 12, 0.006), BRASS, pb, at=node, local=tr(0, 0, 0.18) @ rot(x=90))
        b.add(vm.cylinder(0.022, 0.016, 0.05, 12, 0.006), BRASS, pb, at=node,
              local=tr(0, 0, r - 0.13 + 0.03 * i) @ rot(x=90))
        if i == 1:
            b.add(vm.torus(0.135, 0.012, 32, 6, squash=1.0), BRASS, pb, at=node, local=tr(0, 0, r) @ rot(x=20))
