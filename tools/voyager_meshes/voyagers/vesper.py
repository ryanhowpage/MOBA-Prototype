"""Vesper, Marksman (Castellan): a sentry gunner behind a long coil cannon.

A rounded combat helmet with a brow ridge, the glowing visor slit and a
headset boom; fatigues under a plated tactical vest with magazine pouches,
the team belt and a holster; a radio backpack with a whip antenna and its
lit tip; shoulder pads, gloves, knee pads and combat boots. The coil cannon:
a skeleton stock with a cheek rest, a slab receiver with a pistol grip,
trigger guard and a battery magazine, a long scope on a rail with its lens,
a heavy barrel through glowing charge coils and a heat shroud, a charge
line down its side, a slotted muzzle brake, and a folding bipod. At her
feet, the proximity mine with its blinking eye.

Vesper kneels at rest, so the legs' "floor" is their standing ankle height
(see SculptedBody: the knee fit would otherwise fold them in every walk).
"""

import math

import vm
from vm import Vector, rot, tr

BOOT = "rgb:24271F+ink"
STRAP = "rgb:3A3A30"
GUN = "rgb:3E4448"
GUN_DARK = "rgb:2A2E33"

TORSO = [(0.06, 0.19, 0.14, 2.8), (0.2, 0.188, 0.135, 2.8), (0.35, 0.205, 0.145, 3.0), (0.5, 0.215, 0.15, 3.2),
         (0.6, 0.208, 0.142, 3.0), (0.68, 0.16, 0.115, 2.6), (0.72, 0.1, 0.09, 2.2)]


def torso_section(y):
    for a, b in zip(TORSO, TORSO[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t), vm.lerp(a[3], b[3], t)
    r = TORSO[0] if y < TORSO[0][0] else TORSO[-1]
    return r[1], r[2], r[3]


def on_torso(x, y, lift=0.006, front=1.0):
    rx, rz, n = torso_section(y)
    x = max(-rx * 0.98, min(rx * 0.98, x))
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n) * front
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def facing(n):
    return vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    gun = b.bone("_gun")
    bipod = b.bone("_bipod")
    mine = b.bone("_mine")
    waist = vm.split(torso, hips, 0.12, 0.14)
    hip_h = b.rig["hip_height"]

    # --- legs: fatigues, knee pads, combat boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.45, -0.82)
        # She kneels at rest: the knee fit measures sinking from her standing
        # ankle height, not from the kneeling rest pose.
        # (A little under it: as she springs up from the kneel into a walk her
        # hips lag the legs for a frame or two, which would flick the knees.)
        b.bones[shin]["floor"] = hip_h - 0.82 - 0.03
        knee = vm.split(thigh, shin, -0.45, 0.14)
        leg = [(0.07, 0.088, 0.09, 2.3), (-0.06, 0.09, 0.095, 2.3), (-0.28, 0.078, 0.082, 2.3), (-0.45, 0.066, 0.07, 2.3),
               (-0.58, 0.066, 0.07, 2.3), (-0.68, 0.06, 0.064, 2.3)]
        b.add(vm.loft(leg, 18, cap0=0.6, cap1=None), "hull+ink", knee, at=name)
        # Thigh cargo pocket on the outside.
        b.add(vm.rbox(0.035, 0.11, 0.1, 0.35), "trim+ink", thigh, at=name, local=tr(0.085 * side, -0.24, 0.005))
        b.add(vm.rbox(0.04, 0.025, 0.105, 0.35), "trim", thigh, at=name, local=tr(0.088 * side, -0.18, 0.005))
        # Knee pad.
        b.add(vm.sphere_patch(0.074, -62, 62, -42, 42, 12, 8, ry=0.09, rz=0.078, center=(0, -0.45, 0.0)), "trim+ink",
              knee, at=name)
        b.add(vm.band(-0.43, -0.415, 0.072, 0.076, 2.3, 0.01), STRAP, knee, at=name)
        # Combat boot: chunky toe, thick sole, laced shaft.
        boot = [(-0.9, 0.07, 0.13, 3.2, 0.0, 0.045), (-0.87, 0.076, 0.136, 3.2, 0.0, 0.046),
                (-0.82, 0.072, 0.1, 2.8, 0.0, 0.02), (-0.74, 0.068, 0.074, 2.4), (-0.64, 0.07, 0.074, 2.4)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), BOOT, shin, at=name)
        b.add(vm.loft([(-0.905, 0.074, 0.136, 4.0, 0.0, 0.046), (-0.885, 0.079, 0.142, 4.0, 0.0, 0.047)], 18,
                      cap0=0.0, cap1=0.0), "rgb:141612", shin, at=name)
        for k in range(3):
            y = -0.7 - k * 0.04
            b.add(vm.rbox(0.07, 0.012, 0.014, 0.3, 1), "accent", shin, at=name, local=tr(0, y, 0.076 + 0.006 * k))

    # --- pelvis.
    b.add(vm.loft([(-0.12, 0.16, 0.12, 2.6, 0.0, 0.005), (-0.03, 0.2, 0.14, 2.8), (0.1, 0.195, 0.14, 2.8)], 24,
                  cap0=0.35, cap1=None), "hull+ink", hips, at="hips")

    # --- torso: fatigues under a plated vest.
    b.add(vm.loft(TORSO, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    vest = [(0.24, 0.205, 0.15, 3.2), (0.35, 0.222, 0.162, 3.4), (0.5, 0.232, 0.166, 3.6), (0.6, 0.224, 0.158, 3.4),
            (0.64, 0.19, 0.14, 3.0)]
    b.add(vm.loft(vest, 28, cap0=None, cap1=None), "paint2+ink", torso, at="torso")
    # Shoulder straps of the vest.
    for sx in (-1.0, 1.0):
        strap = [(sx * 0.12, 0.62, 0.15), (sx * 0.13, 0.69, 0.07), (sx * 0.13, 0.7, -0.04), (sx * 0.12, 0.63, -0.15)]
        b.add(vm.tube(strap, 0.03, 8), "trim+ink", torso, at="torso")
    # Magazine pouches across the front, with brass snaps.
    for i in range(3):
        x = -0.12 + i * 0.12
        p, n = on_torso(x, 0.42, lift=0.045)
        b.add(vm.rbox(0.09, 0.12, 0.06, 0.3), STRAP + "+ink", torso, at="torso", local=tr(*p) @ facing(n))
        b.add(vm.rbox(0.095, 0.035, 0.065, 0.3), "trim", torso, at="torso", local=tr(*(p + Vector((0, 0.05, 0.003)))) @ facing(n))
        b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 4), "accent", torso, at="torso",
              local=tr(*(p + n * 0.034 + Vector((0, 0.045, 0)))))
    # Chest plate with a rank stripe.
    p, n = on_torso(0.0, 0.55, lift=0.02)
    b.add(vm.rbox(0.24, 0.08, 0.03, 0.35), "hull+ink", torso, at="torso", local=tr(*p) @ facing(n))
    b.add(vm.rbox(0.12, 0.015, 0.034, 0.3), "accent", torso, at="torso", local=tr(*(p + Vector((0, 0.0, 0.002)))) @ facing(n))
    # Team belt with a buckle, and a holster on the left hip.
    b.add(vm.band(0.26, 0.305, 0.198, 0.143, 2.8, 0.03), "team", waist, at="torso")
    p, n = on_torso(0.0, 0.282, lift=0.03)
    b.add(vm.rbox(0.07, 0.05, 0.02, 0.3), "accent", torso, at="torso", local=tr(*p))
    b.add(vm.rbox(0.05, 0.15, 0.1, 0.35), STRAP + "+ink", hips, at="hips", local=tr(0.19, -0.04, 0.02) @ rot(x=-8))
    b.add(vm.rbox(0.035, 0.05, 0.06, 0.35), GUN_DARK, hips, at="hips", local=tr(0.19, 0.05, 0.02))
    # Collar.
    b.add(vm.loft([(0.66, 0.15, 0.12, 2.4), (0.72, 0.13, 0.11, 2.3), (0.78, 0.095, 0.09, 2.0)], 24, cap0=None,
                  cap1=None), "hull+ink", torso, at="torso")

    # --- radio backpack and whip antenna.
    b.add(vm.rbox(0.32, 0.36, 0.14, 0.3, 4), "hull+ink", torso, at="torso", local=tr(0, 0.45, -0.21))
    b.add(vm.rbox(0.26, 0.1, 0.03, 0.35), "trim", torso, at="torso", local=tr(0, 0.38, -0.29))
    b.add(vm.rbox(0.33, 0.05, 0.15, 0.35), "trim+ink", torso, at="torso", local=tr(0, 0.61, -0.21))
    for k in range(3):
        b.add(vm.rbox(0.02, 0.06, 0.015, 0.3, 1), "core", torso, at="torso", local=tr(-0.08 + k * 0.035, 0.53, -0.284),
              ao=False)
    b.add(vm.cylinder(0.03, 0.03, 0.02, 14, 0.005), "accent", torso, at="torso", local=tr(0.08, 0.54, -0.285) @ rot(x=90))
    b.add(vm.cylinder(0.03, 0.026, 0.06, 12, 0.008), GUN_DARK, torso, at="torso", local=tr(0.1, 0.63, -0.22))
    b.add(vm.tube([(0.1, 0.66, -0.22), (0.1, 0.95, -0.22), (0.1, 1.27, -0.22)], 0.012, 6, [0.016, 0.012, 0.008]), GUN,
          torso, at="torso")
    for y in (0.8, 1.0):
        b.add(vm.band(y - 0.01, y + 0.01, 0.018, 0.018, 2.0, 0.006), "accent", torso, at="torso", local=tr(0.1, 0, -0.22))
    b.add(vm.ellipsoid(0.034, 0.034, 0.034, 12, 8), "tint", torso, at="torso", local=tr(0.1, 1.3, -0.22), ao=False)

    # --- arms: sleeves, shoulder pads, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.27)
        elbow = vm.split(upper, fore, -0.27, 0.12)
        sleeve = [(0.06, 0.066, 0.066, 2.0), (0.0, 0.074, 0.072, 2.2), (-0.14, 0.064, 0.062, 2.2),
                  (-0.27, 0.058, 0.058, 2.2), (-0.42, 0.054, 0.054, 2.2), (-0.47, 0.056, 0.056, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        b.add(vm.sphere_patch(0.09, -180, 180, 5, 90, 18, 6, ry=0.06, center=(0, -0.03, 0)), "trim+ink", upper, at=name)
        b.add(vm.band(-0.5, -0.45, 0.062, 0.062, 2.2, 0.016), STRAP, fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.07, 0.052, 0.055, 2.2), (hy + 0.02, 0.055, 0.062, 2.6),
                 (hy - 0.05, 0.05, 0.065, 2.8, 0.0, 0.01), (hy - 0.1, 0.04, 0.055, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), BOOT, fore, at=name)
        thumb = vm.loft([(0.0, 0.02, 0.02, 2.0), (-0.055, 0.018, 0.018, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "rgb:24271F", fore, at=name, local=tr(-0.042 * side, hy, 0.035) @ rot(z=-28 * side, x=-20))

    # --- head: face, combat helmet, visor slit, headset.
    b.add(vm.ellipsoid(0.12, 0.14, 0.125, 22, 14), "rgb:C9A586+ink", head, at="head", local=tr(0, -0.02, 0.01))
    helmet = [(0.055, 0.168, 0.174, 2.4, 0.0, -0.01), (0.1, 0.168, 0.172, 2.4, 0.0, -0.01),
              (0.15, 0.148, 0.152, 2.3, 0.0, -0.015), (0.2, 0.09, 0.095, 2.1, 0.0, -0.02), (0.225, 0.03, 0.035, 2.0, 0.0, -0.02)]
    b.add(vm.loft(helmet, 28, cap0=None, cap1=0.3), "hull+ink", head, at="head")
    # Brim and a neck guard flaring down the back.
    b.add(vm.band(0.045, 0.075, 0.18, 0.186, 2.4, 0.03, cz=-0.01), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.18, 110, 250, -40, 8, 14, 6, ry=0.2, rz=0.19, center=(0, 0.05, -0.01)), "hull+ink", head,
          at="head")
    b.add(vm.rbox(0.25, 0.035, 0.05, 0.4), "trim+ink", head, at="head", local=tr(0, 0.1, 0.16) @ rot(x=-10))
    # Visor slit (glows) in a dark goggle frame.
    b.add(vm.sphere_patch(0.142, -50, 50, -12, 16, 16, 4, ry=0.14, rz=0.142, center=(0, 0.0, 0.01)), GUN_DARK + "+ink",
          head, at="head")
    b.add(vm.sphere_patch(0.148, -40, 40, -3, 9, 14, 2, ry=0.148, rz=0.148, center=(0, 0.0, 0.01)), "core", head,
          at="head", ao=False)
    # Headset: ear cup on the right with a mic boom.
    b.add(vm.cylinder(0.05, 0.045, 0.04, 16, 0.01), GUN_DARK + "+ink", head, at="head",
          local=tr(-0.165, -0.02, 0.0) @ rot(z=90))
    b.add(vm.tube([(-0.2, -0.03, 0.02), (-0.17, -0.08, 0.09), (-0.08, -0.1, 0.13)], 0.008, 6), GUN_DARK, head, at="head")
    b.add(vm.ellipsoid(0.018, 0.018, 0.018, 8, 6), "accent", head, at="head", local=tr(-0.075, -0.1, 0.133))

    # --- the coil cannon (gun space: barrel along +Z, sight on top).
    # Skeleton stock: butt plate, two struts, cheek rest.
    b.add(vm.rbox(0.1, 0.22, 0.05, 0.35), GUN_DARK + "+ink", gun, at="_gun", local=tr(0, -0.06, -0.77) @ rot(x=6))
    for y0, y1 in ((0.04, 0.02), (-0.13, -0.08)):
        b.add(vm.tube([(0.0, y0, -0.76), (0.0, y1, -0.42)], 0.024, 8), GUN + "+ink", gun, at="_gun")
    b.add(vm.rbox(0.09, 0.05, 0.22, 0.4), "hull+ink", gun, at="_gun", local=tr(0, 0.07, -0.56))
    # Receiver: a slab body, ejection port, rail.
    b.add(vm.rbox(0.13, 0.17, 0.62, 0.25, 3), GUN + "+ink", gun, at="_gun", local=tr(0, -0.01, -0.12))
    b.add(vm.rbox(0.135, 0.04, 0.5, 0.3), "hull", gun, at="_gun", local=tr(0, -0.075, -0.1))
    b.add(vm.rbox(0.02, 0.05, 0.12, 0.3), GUN_DARK, gun, at="_gun", local=tr(-0.066, 0.02, 0.02))
    b.add(vm.rbox(0.05, 0.025, 0.5, 0.3), GUN_DARK, gun, at="_gun", local=tr(0, 0.085, -0.04))
    for k in range(8):
        b.add(vm.rbox(0.056, 0.012, 0.022, 0.2, 1), GUN, gun, at="_gun", local=tr(0, 0.1, -0.26 + k * 0.055))
    # Pistol grip and trigger guard.
    b.add(vm.rbox(0.06, 0.17, 0.075, 0.4), GUN_DARK + "+ink", gun, at="_gun", local=tr(0, -0.16, -0.14) @ rot(x=-15))
    guard = [(0.0, -0.09, -0.08), (0.0, -0.15, -0.06), (0.0, -0.16, 0.0), (0.0, -0.11, 0.04)]
    b.add(vm.tube(guard, 0.01, 6), GUN_DARK, gun, at="_gun")
    b.add(vm.rbox(0.012, 0.05, 0.015, 0.3), "accent", gun, at="_gun", local=tr(0, -0.12, -0.03) @ rot(x=-20))
    # Battery magazine with a glowing cell window.
    b.add(vm.rbox(0.075, 0.19, 0.12, 0.3), "hull+ink", gun, at="_gun", local=tr(0, -0.16, 0.2) @ rot(x=10))
    b.add(vm.rbox(0.08, 0.1, 0.03, 0.3), "var:_charge_mat", gun, at="_gun", local=tr(0, -0.15, 0.2) @ rot(x=10)
          @ tr(0, 0, 0.0) @ vm.scl(1.0, 1.0, 1.0), ao=False)
    # Scope on its rings, lens front and back.
    b.add(vm.cylinder(0.045, 0.045, 0.34, 18, 0.01), GUN_DARK + "+ink", gun, at="_gun",
          local=tr(0, 0.15, -0.13) @ rot(x=90))
    for z in (-0.13, 0.21):
        b.add(vm.cylinder(0.056, 0.056, 0.05, 18, 0.01), GUN_DARK, gun, at="_gun", local=tr(0, 0.15, z - 0.025) @ rot(x=90))
    for z in (-0.04, 0.12):
        b.add(vm.rbox(0.03, 0.06, 0.03, 0.3), GUN, gun, at="_gun", local=tr(0, 0.11, z))
    b.add(vm.cylinder(0.044, 0.044, 0.012, 18, 0.003), "core", gun, at="_gun", local=tr(0, 0.15, 0.236) @ rot(x=90),
          ao=False)
    b.add(vm.cylinder(0.03, 0.03, 0.01, 14, 0.003), "core", gun, at="_gun", local=tr(0, 0.15, -0.162) @ rot(x=90),
          ao=False)
    b.add(vm.cylinder(0.015, 0.015, 0.03, 10, 0.004), GUN, gun, at="_gun", local=tr(0, 0.2, -0.05))
    # Barrel: heavy tube through a heat shroud and the charge coils.
    b.add(vm.cylinder(0.05, 0.045, 1.6, 14, 0.008), GUN_DARK + "+ink", gun, at="_gun",
          local=tr(0, 0.0, 0.18) @ rot(x=90))
    b.add(vm.cylinder(0.072, 0.072, 0.34, 20, 0.012), GUN + "+ink", gun, at="_gun", local=tr(0, 0.0, 0.2) @ rot(x=90))
    for k in range(6):
        b.add(vm.rbox(0.16, 0.012, 0.03, 0.3, 1), GUN_DARK, gun, at="_gun", local=tr(0, 0.0, 0.25 + k * 0.05))
    for k in range(5):
        z = 0.7 + k * 0.17
        b.add(vm.torus(0.068, 0.02, 16, 6), "var:_charge_mat", gun, at="_gun", local=tr(0, 0, z) @ rot(x=90),
              ao=False)
        b.add(vm.cylinder(0.058, 0.058, 0.04, 14, 0.006), GUN, gun, at="_gun", local=tr(0, 0, z - 0.02) @ rot(x=90))
    # Charge line down the right side.
    b.add(vm.rbox(0.022, 0.024, 1.7, 0.3), "var:_charge_mat", gun, at="_gun", local=tr(0.07, 0.03, 0.62), ao=False)
    # Muzzle brake: a slotted block with glowing ports.
    b.add(vm.rbox(0.18, 0.13, 0.17, 0.3), GUN + "+ink", gun, at="_gun", local=tr(0, 0, 1.84))
    for z in (1.8, 1.88):
        for sx in (-1.0, 1.0):
            b.add(vm.rbox(0.02, 0.08, 0.03, 0.3, 1), "core", gun, at="_gun", local=tr(0.09 * sx, 0, z), ao=False)
    # Bipod: two splayed legs with feet, on the bipod pivot.
    for sx in (-1.0, 1.0):
        leg_pts = []
        for k in range(5):
            t = k / 4.0
            leg_pts.append((sx * (0.02 + 0.19 * t), -0.04 - 0.55 * t, 0.0))
        b.add(vm.tube(leg_pts, 0.016, 8), GUN_DARK + "+ink", bipod, at="_bipod")
        b.add(vm.band(-0.25, -0.2, 0.024, 0.024, 2.0, 0.008), "accent", bipod, at="_bipod",
              local=tr(sx * 0.1, 0, 0) @ rot(z=-19 * sx) @ tr(0, 0.0, 0))
        b.add(vm.ellipsoid(0.03, 0.02, 0.04, 10, 6), "rgb:141612", bipod, at="_bipod",
              local=tr(sx * 0.21, -0.6, 0.0))
    b.add(vm.rbox(0.1, 0.05, 0.08, 0.3), GUN_DARK, bipod, at="_bipod", local=tr(0, 0.0, 0.0))

    # --- the proximity mine.
    b.add(vm.lathe([(0.0, -0.03), (0.12, -0.03), (0.125, -0.015), (0.11, 0.02), (0.06, 0.034), (0.0, 0.034)], 24),
          "hull+ink", mine, at="_mine")
    for k in range(4):
        a = math.radians(45 + 90 * k)
        b.add(vm.rbox(0.05, 0.025, 0.03, 0.3, 1), STRAP, mine, at="_mine",
              local=tr(0.1 * math.sin(a), 0.0, 0.1 * math.cos(a)) @ rot(y=math.degrees(a)))
    b.add(vm.cylinder(0.04, 0.04, 0.02, 16, 0.004), GUN_DARK, mine, at="_mine", local=tr(0, 0.03, 0))
    b.add(vm.ellipsoid(0.03, 0.03, 0.03, 12, 8), "var:_mine_mat", mine, at="_mine", local=tr(0, 0.05, 0), ao=False)
