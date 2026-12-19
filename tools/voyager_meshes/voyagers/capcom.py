"""Capcom, Enchanter (Home): mission control on the ground.

A light flight-director suit: slim trousers into short boots, a pale
quilted vest with chest pockets, the team stripe, a mission patch and a lit
name tag, rounded shoulder pads and a utility belt. A face under a wrap-round
gold visor, hair in a bun, a headset with ear cups and the boom mic. On the
back, the comms pack with a team strip and three lights, the whip antenna and
the folding dish. The glowing tablet in the left hand and the supply crate
drone with four ducted rotors at the shoulder.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr
from voyagers import _kit_home as kit

VEST = "rgb:F2E8C2"
SKIN = "rgb:E2AE8A"
HAIR = "rgb:6B3A26"


def face_to(n):
    yaw = math.degrees(math.atan2(n.x, n.z))
    pitch = -math.degrees(math.asin(max(-1.0, min(1.0, n.y))))
    return rot(y=yaw) @ rot(x=pitch)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")

    # --- legs: slim suit trousers with a knee seam, short boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.48, -0.87)
        knee = vm.split(thigh, shin, -0.48, 0.14)
        keys = [(0.06, 0.085, 0.09, 2.2), (-0.04, 0.09, 0.094, 2.2), (-0.22, 0.082, 0.086, 2.2),
                (-0.42, 0.068, 0.072, 2.2), (-0.5, 0.066, 0.07, 2.2), (-0.62, 0.07, 0.074, 2.2),
                (-0.78, 0.058, 0.062, 2.2), (-0.84, 0.06, 0.064, 2.2)]
        rings = kit.smooth(keys, 0.03)
        b.add(vm.loft(rings, 16, cap0=0.5, cap1=None), "hull+ink", knee, at=name)
        # Knee pad.
        b.add(vm.ellipsoid(0.055, 0.06, 0.03, 12, 8), "trim", shin, at=name, local=tr(0, -0.49, 0.06))
        # Side pocket on the thigh.
        b.add(vm.rbox(0.03, 0.12, 0.09, 0.3), "trim", thigh, at=name, local=tr(0.085 * side, -0.22, 0.0))
        boot = [(-0.96, 0.076, 0.14, 3.0, 0.0, 0.045), (-0.92, 0.08, 0.146, 3.0, 0.0, 0.045),
                (-0.86, 0.074, 0.11, 2.6, 0.0, 0.02), (-0.8, 0.068, 0.075, 2.4, 0.0, 0.005),
                (-0.76, 0.068, 0.072, 2.4)]
        b.add(vm.loft(kit.smooth(boot, 0.02), 18, cap0=0.0, cap1=0.0), "trim+ink", shin, at=name)
        b.add(vm.loft([(-0.972, 0.08, 0.148, 4.0, 0.0, 0.045), (-0.952, 0.084, 0.152, 4.0, 0.0, 0.045)], 18,
                      cap0=0.0, cap1=0.0), "rgb:22252C", shin, at=name)
        b.add(vm.band(-0.79, -0.77, 0.072, 0.077, 2.4, 0.01), "accent", shin, at=name)

    # --- pelvis.
    pelvis = kit.smooth([(-0.12, 0.15, 0.11, 2.6), (-0.02, 0.19, 0.13, 2.8), (0.1, 0.19, 0.13, 2.8)], 0.025)
    b.add(vm.loft(pelvis, 24, cap0=0.4, cap1=None), "hull+ink", hips, at="hips")

    # --- torso: suit under a pale quilted vest.
    tkeys = [(0.04, 0.18, 0.125, 2.6), (0.18, 0.19, 0.13, 2.6), (0.36, 0.2, 0.135, 2.6),
             (0.52, 0.215, 0.142, 2.8), (0.64, 0.205, 0.135, 2.8), (0.71, 0.15, 0.11, 2.4), (0.76, 0.07, 0.07, 2.0)]
    trings = kit.smooth(tkeys, 0.025)
    waist = vm.split(torso, hips, 0.12, 0.12)
    b.add(vm.loft(trings, 26, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    vkeys = [(0.3, 0.212, 0.148, 2.8), (0.42, 0.22, 0.152, 2.8), (0.56, 0.232, 0.158, 3.0),
             (0.66, 0.222, 0.15, 3.0), (0.7, 0.19, 0.13, 2.6)]
    vrings = kit.quilt(kit.smooth(vkeys, 0.012), (0.4, 0.5, 0.6), 0.006, 0.012)
    vest = vm.loft(vrings, 28, cap0=None, cap1=None)
    # Open the vest at the collar front (a V neck).
    vest = _cut(vest, lambda c: c.z > 0.05 and c.y > 0.62 - 0.6 * abs(c.x) and abs(c.x) < 0.09)
    b.add(vest, VEST + "+ink", torso, at="torso")
    b.add(vm.loft([(0.29, 0.216, 0.152, 2.8), (0.31, 0.216, 0.152, 2.8)], 28, cap0=None, cap1=None), VEST,
          torso, at="torso")
    # Team stripe across the vest hem.
    b.add(kit.band_on(vrings, 0.32, 0.37, 0.012, 32), "team", torso, at="torso")
    # Chest pockets, mission patch, lit name tag.
    for sx in (-1.0, 1.0):
        p, n = kit.on_surface(vrings, 0.44, math.radians(28 * sx), 0.012)
        b.add(vm.rbox(0.1, 0.085, 0.03, 0.35), "trim+ink", torso, at="torso", local=tr(*p) @ face_to(n))
        b.add(vm.rbox(0.104, 0.025, 0.034, 0.35), "trim", torso, at="torso", local=tr(*(p + Vector((0, 0.04, 0)))) @ face_to(n))
    p, n = kit.on_surface(vrings, 0.585, math.radians(-30), 0.004)
    b.add(vm.cylinder(0.055, 0.055, 0.014, 20, 0.004), "tint", torso, at="torso", local=tr(*p) @ face_to(n) @ rot(x=90))
    b.add(vm.torus(0.055, 0.008, 20, 5), "accent", torso, at="torso", local=tr(*(p + n * 0.012)) @ face_to(n) @ rot(x=90))
    p, n = kit.on_surface(vrings, 0.585, math.radians(30), 0.004)
    b.add(vm.rbox(0.085, 0.03, 0.012, 0.3), "core", torso, at="torso", local=tr(*p) @ face_to(n))
    # Rounded shoulder pads.
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.085, 0.035, 0.1, 18, 8), "trim+ink", torso, at="torso",
              local=tr(0.2 * sx, 0.685, 0.0) @ rot(z=-14 * sx))
    # Utility belt with a pouch and a buckle.
    b.add(kit.band_on(trings, 0.06, 0.12, 0.02, 32), "trim+ink", waist, at="torso")
    b.add(vm.rbox(0.07, 0.05, 0.02, 0.3), "accent", torso, at="torso", local=tr(0, 0.09, 0.15))
    b.add(vm.rbox(0.08, 0.075, 0.05, 0.35), "tint", torso, at="torso", local=tr(0.15, 0.08, 0.135) @ rot(y=30))
    b.add(vm.rbox(0.07, 0.08, 0.045, 0.35), "trim", torso, at="torso", local=tr(-0.16, 0.075, 0.125) @ rot(y=-30))

    # --- comms pack, whip antenna, folding dish.
    b.add(vm.rbox(0.31, 0.33, 0.15, 0.3, 3), "hull+ink", torso, at="torso", local=tr(0, 0.48, -0.205))
    b.add(vm.rbox(0.33, 0.06, 0.16, 0.35), "trim", torso, at="torso", local=tr(0, 0.63, -0.205))
    b.add(vm.rbox(0.27, 0.035, 0.02, 0.3), "team", torso, at="torso", local=tr(0, 0.4, -0.282))
    for i in range(3):
        b.add(vm.cylinder(0.018, 0.018, 0.014, 12, 0.003), "core", torso, at="torso",
              local=tr(-0.08 + i * 0.08, 0.53, -0.282) @ rot(x=-90))
    for sx in (-1.0, 1.0):
        # Straps over the shoulders.
        pts, nrm = [], []
        for k in range(9):
            t = k / 8.0
            ang = math.radians(vm.lerp(160, 25, t) * sx)
            y = 0.66 + 0.05 * math.sin(t * math.pi) - 0.22 * max(0.0, t - 0.55) / 0.45
            pp, nn = kit.on_surface(vrings, min(y, 0.69), ang, 0.008)
            pp.y = y
            pts.append(tuple(pp))
            nrm.append((nn + Vector((0, 0.8 * math.sin(t * math.pi), 0))).normalized())
        b.add(vm.ribbon(pts, nrm, 0.05, 0.016), "trim", torso, at="torso")
    ant = b.bone("_antenna")
    b.add(vm.cylinder(0.03, 0.026, 0.05, 12, 0.005), "trim", ant, at="_antenna", local=tr(0, -0.02, 0))
    b.add(vm.tube([(0, 0.02, 0), (0, 0.3, 0), (0, 0.55, 0)], 0.01, 6, radii=[0.013, 0.01, 0.007]), "trim", ant,
          at="_antenna")
    b.add(vm.ellipsoid(0.028, 0.028, 0.028, 10, 6), "core", ant, at="_antenna", local=tr(0, 0.56, 0))
    arm = b.bone("_dish_arm")
    b.add(vm.cylinder(0.035, 0.03, 0.04, 12, 0.006), "trim", arm, at="_dish_arm", local=tr(0, -0.02, 0))
    b.add(vm.cylinder(0.017, 0.017, 0.17, 8, 0.004), "trim", arm, at="_dish_arm")
    dish = b.bone("_dish")
    tilt = rot(x=-60)
    bowl = vm.lathe([(0.04, -0.03), (0.1, -0.012), (0.15, 0.012), (0.175, 0.035), (0.17, 0.04), (0.145, 0.022),
                     (0.095, 0.002), (0.035, -0.012)], 28)
    b.add(bowl, "trim+ink", dish, at="_dish", local=tilt)
    b.add(vm.ellipsoid(0.15, 0.012, 0.15, 28, 6), "tint", dish, at="_dish", local=tilt @ tr(0, 0.012, 0), ao=False)
    b.add(vm.torus(0.168, 0.008, 28, 5), "accent", dish, at="_dish", local=tilt @ tr(0, 0.038, 0))
    for k in range(3):
        a = math.radians(90 + 120 * k)
        b.add(vm.tube([(0.15 * math.cos(a), 0.03, 0.15 * math.sin(a)), (0.0, 0.12, 0.0)], 0.005, 5), "trim", dish,
              at="_dish", local=tilt)
    b.add(vm.ellipsoid(0.022, 0.022, 0.022, 10, 6), "core", dish, at="_dish", local=tilt @ tr(0, 0.125, 0))

    # --- head: face under a wrap-round gold visor, hair bun, headset.
    b.add(vm.ellipsoid(0.13, 0.155, 0.14, 24, 16), SKIN, head, at="head", local=tr(0, -0.01, 0.01))
    b.add(vm.ellipsoid(0.035, 0.03, 0.04, 10, 6), SKIN, head, at="head", local=tr(0, -0.03, 0.14))
    b.add(vm.rbox(0.05, 0.012, 0.012, 0.3), "rgb:8A4A40", head, at="head", local=tr(0, -0.085, 0.13))
    # Neck.
    b.add(vm.cylinder(0.06, 0.055, 0.1, 14), SKIN, head, at="head", local=tr(0, -0.2, -0.01))
    # Hair: a cap over the top and back, and a bun.
    hair = vm.outward(vm.ellipsoid(0.142, 0.16, 0.152, 26, 16))
    vm.moved(hair, tr(0, 0.01, -0.008))
    hair = _cut(hair, lambda c: c.z > 0.02 and c.y < 0.09 - 0.25 * max(0.0, c.z - 0.02))
    b.add(hair, HAIR + "+ink", head, at="head")
    b.add(vm.ellipsoid(0.07, 0.065, 0.06, 14, 10), HAIR + "+ink", head, at="head", local=tr(0, 0.05, -0.15))
    b.add(vm.torus(0.045, 0.012, 14, 5), "accent", head, at="head", local=tr(0, 0.05, -0.12) @ rot(x=80))
    # Gold visor wrapping the eyes.
    b.add(vm.sphere_patch(0.152, -62, 62, -6, 16, 24, 6, center=(0, 0.0, 0.0)), "tint", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.149, -64, 64, -8, 18, 24, 6, center=(0, 0.0, 0.0)), "trim", head, at="head")
    # Headset band over the top and ear cups.
    band = []
    for k in range(13):
        a = math.radians(-90 + 180 * k / 12)
        band.append((0.165 * math.sin(a), 0.165 * math.cos(a) * 1.04 - 0.0, -0.01))
    b.add(vm.tube(band, 0.014, 8), "trim", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.062, 0.062, 0.05, 20, 0.012), "trim+ink", head, at="head",
              local=tr(0.14 * sx, 0, -0.01) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.045, 0.045, 0.012, 20, 0.003), "tint", head, at="head",
              local=tr(0.19 * sx, 0, -0.01) @ rot(z=-90 * sx))
    boom = b.bone("_boom")
    b.add(vm.tube([(0.0, 0.0, 0.0), (0.0, -0.03, 0.08), (-0.03, -0.06, 0.16)], 0.01, 6), "trim", boom, at="_boom")
    b.add(vm.ellipsoid(0.026, 0.022, 0.03, 10, 6), "core", boom, at="_boom", local=tr(-0.035, -0.062, 0.17))

    # --- arms: suit sleeves with an elbow seam, cuffs, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.3)
        elbow = vm.split(upper, fore, -0.3, 0.12)
        keys = [(0.05, 0.062, 0.062, 2.0), (-0.02, 0.066, 0.064, 2.0), (-0.2, 0.06, 0.058, 2.0),
                (-0.3, 0.054, 0.053, 2.0), (-0.42, 0.054, 0.052, 2.0), (-0.52, 0.048, 0.047, 2.0)]
        rings = kit.smooth(keys, 0.03)
        b.add(vm.loft(rings, 14, cap0=0.5, cap1=None), "hull+ink", elbow, at=name)
        b.add(kit.band_on(rings, -0.53, -0.5, 0.012, 16), "trim", fore, at=name)
        hb = b.bone(hand)
        glove = kit.smooth([(0.06, 0.05, 0.052, 2.2), (0.01, 0.054, 0.06, 2.4), (-0.05, 0.05, 0.064, 2.6, 0.0, 0.006),
                            (-0.09, 0.034, 0.05, 2.4, 0.0, 0.01)], 0.015)
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "trim+ink", hb, at=hand)
        thumb = vm.loft([(0.0, 0.02, 0.02, 2.0), (-0.05, 0.017, 0.017, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "trim", hb, at=hand, local=tr(-0.04 * side, -0.005, 0.035) @ rot(z=-30 * side, x=-25))

    # --- tablet in the left hand.
    tab = b.bone("_tablet")
    b.add(vm.rbox(0.27, 0.024, 0.2, 0.35, 3), "hull+ink", tab, at="_tablet")
    b.add(vm.rbox(0.226, 0.008, 0.156, 0.3), "var:_tablet_glow", tab, at="_tablet", local=tr(0, 0.012, 0), ao=False)
    b.add(vm.rbox(0.08, 0.01, 0.02, 0.3), "core", tab, at="_tablet", local=tr(-0.05, 0.018, 0.04))
    b.add(vm.rbox(0.25, 0.012, 0.03, 0.3), "trim", tab, at="_tablet", local=tr(0, -0.004, -0.098))

    # --- supply crate drone: rounded crate, tint bands, ducted rotors.
    spin = b.bone("_crate_spin")
    b.add(vm.rbox(0.3, 0.26, 0.3, 0.25, 3), "hull+ink", spin, at="_crate_spin")
    for y in (-0.06, 0.06):
        b.add(vm.band(y - 0.022, y + 0.022, 0.165, 0.165, 6.0, 0.018), "tint", spin, at="_crate_spin")
    # Hazard cross and handle on the lid.
    b.add(vm.rbox(0.12, 0.022, 0.035, 0.3), "core", spin, at="_crate_spin", local=tr(0, 0.135, 0))
    b.add(vm.rbox(0.035, 0.022, 0.12, 0.3), "core", spin, at="_crate_spin", local=tr(0, 0.135, 0))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.02, 0.06, 0.12, 0.3), "trim", spin, at="_crate_spin", local=tr(0.155 * sx, 0, 0))
    for i in range(4):
        a = 2.0 * math.pi * (i + 0.5) / 4.0
        d = Vector((math.sin(a), 0.0, math.cos(a)))
        b.add(vm.tube([tuple(d * 0.12 + Vector((0, 0.11, 0))), tuple(d * 0.27 + Vector((0, 0.145, 0)))], 0.016, 8),
              "trim", spin, at="_crate_spin")
        c = d * 0.27 + Vector((0, 0.15, 0))
        b.add(vm.band(-0.025, 0.025, 0.095, 0.095, 2.0, 0.014, segs=24), "trim+ink", spin, at="_crate_spin",
              local=tr(*c))
        b.add(vm.ellipsoid(0.082, 0.012, 0.082, 20, 6), "team", spin, at="_crate_spin", local=tr(*c) @ tr(0, 0.018, 0), ao=False)
        b.add(vm.cylinder(0.02, 0.02, 0.03, 10, 0.004), "trim", spin, at="_crate_spin", local=tr(*c) @ tr(0, -0.01, 0))


def _cut(bm, drop):
    faces = [f for f in bm.faces if drop(f.calc_center_median())]
    vm.bmesh.ops.delete(bm, geom=faces, context='FACES')
    return bm
