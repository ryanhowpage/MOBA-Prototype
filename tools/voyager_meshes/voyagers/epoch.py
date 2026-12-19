"""Epoch, The Master Clock (Mage, Home): a tall, upright walking clock.

A long ivory coat cut like a frock coat: a fitted body with a brass center
seam and hem, ceramic chest plates trimmed in brass, rounded ceramic
shoulder plates, a high standing collar, front panels that fall over the
thighs and two long tails that swing behind. Near-black suit legs and
sleeves, flared ivory cuffs with brass rings and dark gloves. A dark helm
with the round watch crystal in a thick brass bezel and a winding crown on
top; the caesium core in a brass bezel with the team ring; the brass winding
key at the hip. The dial halo, the core, the crystal's clock face and the
watch stay the model's own glowing parts.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr
from voyagers import _kit_home as kit

IVORY = "var:_ivory+ao"
SUIT = "var:_suit+ao"
BRASS = "var:_brass"


def face_to(n):
    yaw = math.degrees(math.atan2(n.x, n.z))
    pitch = -math.degrees(math.asin(max(-1.0, min(1.0, n.y))))
    return rot(y=yaw) @ rot(x=pitch)


def key(b, bone, at):
    """The brass winding key on pivot `at`, pointing down -Y."""
    b.add(vm.torus(0.036, 0.011, 18, 6), BRASS, bone, at=at, local=rot(x=90))
    b.add(vm.ellipsoid(0.014, 0.014, 0.014, 8, 6), BRASS, bone, at=at)
    b.add(vm.cylinder(0.012, 0.012, 0.13, 10, 0.003), BRASS, bone, at=at, local=tr(0, -0.145, 0))
    b.add(vm.rbox(0.045, 0.028, 0.014, 0.3), BRASS, bone, at=at, local=tr(0.018, -0.13, 0))
    b.add(vm.torus(0.016, 0.005, 10, 5), BRASS, bone, at=at, local=tr(0, -0.04, 0))


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    # The halo, its ticks and hands, the core, the watch and the crystal's
    # clock face stay the model's glowing parts.
    for p in ["0/2/21/%d" % i for i in range(15)] + ["0/2/21/15/0", "0/2/21/15/1", "0/2/21/16/0", "0/2/21/16/1",
                                                     "0/2/20", "0/2/4/1/3", "0/2/2/2", "0/2/2/3", "0/2/2/4",
                                                     "0/2/2/5", "0/2/2/6", "0/2/2/7", "0/2/2/8"]:
        b.keep_part(p)

    # --- legs: near-black suit trousers, polished boots with a brass band,
    # and the coat's front panels falling over the thighs.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.5, -0.92)
        knee = vm.split(thigh, shin, -0.5, 0.14)
        keys = [(0.06, 0.075, 0.08, 2.2), (-0.06, 0.08, 0.084, 2.2), (-0.3, 0.074, 0.078, 2.2),
                (-0.5, 0.064, 0.068, 2.2), (-0.66, 0.064, 0.068, 2.2), (-0.86, 0.054, 0.058, 2.2)]
        b.add(vm.loft(kit.smooth(keys, 0.03), 16, cap0=0.5, cap1=None), SUIT + "+ink", knee, at=name)
        boot = [(-1.02, 0.072, 0.14, 3.2, 0.0, 0.05), (-0.98, 0.076, 0.15, 3.2, 0.0, 0.05),
                (-0.92, 0.07, 0.11, 2.8, 0.0, 0.025), (-0.86, 0.064, 0.072, 2.4, 0.0, 0.006),
                (-0.8, 0.062, 0.066, 2.4)]
        b.add(vm.loft(kit.smooth(boot, 0.02), 18, cap0=0.0, cap1=0.0), "trim+ink", shin, at=name)
        b.add(vm.loft([(-1.03, 0.076, 0.148, 4.0, 0.0, 0.05), (-1.012, 0.08, 0.152, 4.0, 0.0, 0.05)], 18,
                      cap0=0.0, cap1=0.0), "rgb:16181D", shin, at=name)
        b.add(vm.band(-0.95, -0.925, 0.076, 0.13, 3.0, 0.012, cz=0.03), BRASS, shin, at=name)
        # Coat front panel: a curved ivory skirt panel from the hip to the knee.
        panel = kit.smooth([(-0.02, 0.1, 0.1, 2.4, 0.0, 0.0), (-0.25, 0.11, 0.115, 2.4, 0.0, 0.01),
                            (-0.52, 0.12, 0.125, 2.4, 0.0, 0.02)], 0.03)
        skirt = vm.loft(panel, 24, cap0=None, cap1=None)
        skirt = _cut(skirt, lambda c, s=side: c.z < 0.02 or c.x * s < -0.07)
        b.add(skirt, IVORY + "+ink", thigh, at=name)
        b.add(_cut(vm.loft([(-0.54, 0.124, 0.13, 2.4, 0.0, 0.02), (-0.5, 0.122, 0.128, 2.4, 0.0, 0.02)], 24,
                           cap0=None, cap1=None), lambda c, s=side: c.z < 0.02 or c.x * s < -0.07), BRASS, thigh, at=name)

    # --- pelvis.
    pelvis = kit.smooth([(-0.12, 0.15, 0.11, 2.6), (-0.02, 0.18, 0.125, 2.8), (0.12, 0.19, 0.13, 2.8)], 0.025)
    b.add(vm.loft(pelvis, 24, cap0=0.4, cap1=None), SUIT + "+ink", hips, at="hips")

    # --- the coat body.
    tkeys = [(0.08, 0.21, 0.145, 2.8), (0.16, 0.22, 0.15, 2.8), (0.34, 0.21, 0.145, 2.8),
             (0.52, 0.225, 0.155, 3.0), (0.7, 0.235, 0.155, 3.0), (0.78, 0.2, 0.13, 2.6), (0.82, 0.12, 0.1, 2.2)]
    trings = kit.smooth(tkeys, 0.02)
    waist = vm.split(torso, hips, 0.14, 0.12)
    b.add(vm.loft(trings, 30, cap0=None, cap1=0.3), IVORY + "+ink", waist, at="torso")
    # Brass hem band and center seam.
    b.add(kit.band_on(trings, 0.13, 0.17, 0.016, 32), BRASS, waist, at="torso")
    pts, nrm = kit.seam_line(trings, 0.0, 0.17, 0.76, 12, 0.003)
    b.add(vm.ribbon(pts, nrm, 0.03, 0.012), BRASS, torso, at="torso")
    # Ceramic chest plates with brass top edges.
    for sx in (-1.0, 1.0):
        p, n = kit.on_surface(trings, 0.6, math.radians(28 * sx), 0.012)
        b.add(vm.rbox(0.12, 0.22, 0.03, 0.35), IVORY + "+ink", torso, at="torso",
              local=tr(*p) @ face_to(n) @ rot(z=-6 * sx))
        p2, n2 = kit.on_surface(trings, 0.71, math.radians(28 * sx), 0.03)
        b.add(vm.rbox(0.13, 0.026, 0.04, 0.3), BRASS, torso, at="torso", local=tr(*p2) @ face_to(n2) @ rot(z=-6 * sx))
        # Brass buttons down the front.
        for y in (0.28, 0.38, 0.48):
            p3, n3 = kit.on_surface(trings, y, math.radians(9 * sx), 0.004)
            b.add(vm.ellipsoid(0.014, 0.014, 0.008, 10, 6), BRASS, torso, at="torso", local=tr(*p3) @ face_to(n3))
    # Caesium core bezel with the team ring (the core itself is the model's).
    p, n = kit.on_surface(trings, 0.56, 0.0, 0.0)
    b.add(vm.torus(0.082, 0.018, 28, 8), BRASS, torso, at="torso", local=tr(0, 0.56, 0.15) @ rot(x=90))
    b.add(vm.torus(0.1, 0.008, 28, 6), "team", torso, at="torso", local=tr(0, 0.56, 0.147) @ rot(x=90))
    for k in range(12):
        a = 2 * math.pi * k / 12
        b.add(vm.rbox(0.008, 0.02, 0.01, 0.3), BRASS, torso, at="torso",
              local=tr(0.1 * math.sin(a), 0.56 + 0.1 * math.cos(a), 0.156) @ rot(z=-math.degrees(a)))
    # High standing collar round the back and sides.
    collar = vm.loft([(0.76, 0.17, 0.14, 2.4), (0.88, 0.165, 0.135, 2.4), (0.93, 0.17, 0.14, 2.4)], 28,
                     cap0=None, cap1=None)
    collar = _cut(collar, lambda c: c.z > 0.07)
    b.add(collar, IVORY + "+ink", torso, at="torso", local=tr(0, 0, -0.02))
    b.add(_cut(vm.torus(0.168, 0.012, 32, 6), lambda c: c.z > 0.07), BRASS, torso, at="torso",
          local=tr(0, 0.93, -0.02))
    # Rounded ceramic shoulder plates with brass edges.
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.11, 0.05, 0.135, 22, 10), IVORY + "+ink", torso, at="torso",
              local=tr(0.25 * sx, 0.765, 0.0) @ rot(z=-14 * sx))
        b.add(vm.torus(0.115, 0.01, 24, 5, 1.0), BRASS, torso, at="torso",
              local=tr(0.25 * sx, 0.765, 0.0) @ rot(z=-14 * sx) @ vm.scl(0.9, 1.0, 1.15))

    # --- coat tails.
    for name in ("tail_l", "tail_r"):
        t = b.bone(name)
        tail = vm.slab([(-0.1, 0.0), (0.1, 0.0), (0.11, -0.4), (0.1, -0.62), (-0.1, -0.62), (-0.11, -0.4)], 0.045, 0.015)
        b.add(tail, IVORY + "+ink", t, at=name, local=tr(0, 0, -0.085) @ rot(x=-5))
        b.add(vm.rbox(0.215, 0.03, 0.055, 0.35), BRASS, t, at=name, local=tr(0, -0.6, -0.1) @ rot(x=-5))
        for sx in (-1.0, 1.0):
            b.add(vm.tube([(0.104 * sx, -0.02, -0.08), (0.112 * sx, -0.4, -0.115), (0.104 * sx, -0.59, -0.135)],
                          0.012, 6), BRASS, t, at=name)

    # --- head: dark helm, watch crystal bezel, winding crown on top.
    b.add(vm.ellipsoid(0.15, 0.158, 0.148, 26, 16), "hull+ink", head, at="head")
    b.add(vm.torus(0.1, 0.022, 32, 8), BRASS, head, at="head", local=tr(0, 0, 0.135) @ rot(x=90))
    b.add(vm.torus(0.124, 0.008, 32, 5), "trim", head, at="head", local=tr(0, 0, 0.122) @ rot(x=90))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        b.add(vm.ellipsoid(0.01, 0.01, 0.01, 8, 6), BRASS, head, at="head",
              local=tr(0.118 * math.sin(a), 0.118 * math.cos(a), 0.14))
    b.add(vm.cylinder(0.042, 0.032, 0.03, 16, 0.006), BRASS, head, at="head", local=tr(0, 0.145, 0))
    b.add(vm.cylinder(0.028, 0.028, 0.035, 16, 0.006), BRASS, head, at="head", local=tr(0, 0.172, 0))
    for k in range(10):
        a = 2 * math.pi * k / 10
        b.add(vm.rbox(0.008, 0.03, 0.008, 0.3), BRASS, head, at="head",
              local=tr(0.03 * math.sin(a), 0.19, 0.03 * math.cos(a)))
    b.add(vm.ellipsoid(0.034, 0.016, 0.034, 14, 6), BRASS, head, at="head", local=tr(0, 0.21, 0))
    # Side ear plates.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.05, 0.03, 18, 0.008), "trim+ink", head, at="head",
              local=tr(0.14 * sx, 0.0, -0.01) @ rot(z=-90 * sx))
        b.add(vm.torus(0.042, 0.007, 18, 5), BRASS, head, at="head",
              local=tr(0.172 * sx, 0.0, -0.01) @ rot(z=-90 * sx))
    # Neck.
    b.add(vm.cylinder(0.06, 0.055, 0.12, 14), SUIT, head, at="head", local=tr(0, -0.22, 0))

    # --- arms: suit sleeves, flared ivory cuffs with brass rings, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.32)
        elbow = vm.split(upper, fore, -0.32, 0.12)
        keys = [(0.05, 0.062, 0.062, 2.0), (-0.02, 0.064, 0.063, 2.0), (-0.2, 0.058, 0.057, 2.0),
                (-0.32, 0.052, 0.051, 2.0), (-0.44, 0.05, 0.049, 2.0), (-0.5, 0.048, 0.047, 2.0)]
        b.add(vm.loft(kit.smooth(keys, 0.03), 14, cap0=0.5, cap1=None), SUIT + "+ink", elbow, at=name)
        hb = b.bone(hand)
        cuff = kit.smooth([(0.2, 0.055, 0.055, 2.0), (0.16, 0.06, 0.06, 2.0), (0.11, 0.072, 0.072, 2.0),
                           (0.1, 0.074, 0.074, 2.0)], 0.02)
        b.add(vm.loft(cuff, 18, cap0=None, cap1=None), IVORY + "+ink", hb, at=hand)
        b.add(vm.torus(0.073, 0.01, 20, 5), BRASS, hb, at=hand, local=tr(0, 0.1, 0))
        glove = kit.smooth([(0.08, 0.046, 0.05, 2.2), (0.02, 0.05, 0.058, 2.4), (-0.05, 0.046, 0.06, 2.6, 0.0, 0.006),
                            (-0.09, 0.03, 0.046, 2.4, 0.0, 0.01)], 0.015)
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "trim+ink", hb, at=hand)
        thumb = vm.loft([(0.0, 0.018, 0.018, 2.0), (-0.05, 0.015, 0.015, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "trim", hb, at=hand, local=tr(-0.04 * side, -0.005, 0.032) @ rot(z=-30 * side, x=-25))
        if side < 0:
            for i in range(2):
                b.add(vm.torus(0.014, 0.006, 10, 5), BRASS, hb, at=hand, local=tr(-0.015 + 0.03 * i, -0.085, 0.03))

    # --- winding keys: at the hip, and in the hand for Wind Up.
    key(b, b.bone("_key_hip"), "_key_hip")
    key(b, b.bone("_key_air"), "_key_air")
    b.add(vm.rbox(0.05, 0.06, 0.04, 0.3), "trim", hips, at="hips", local=tr(0.21, 0.08, 0.02))


def _cut(bm, drop):
    faces = [f for f in bm.faces if drop(f.calc_center_median())]
    vm.bmesh.ops.delete(bm, geom=faces, context='FACES')
    return bm
