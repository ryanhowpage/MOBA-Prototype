"""Bivouac, Tank (Home): a broad person in a quilted, inflated habitat suit.

Puffy quilted legs, arms and chest held together with orange seal tape, a
lit cream seam down the chest, a harness over the shoulders with the red
ripcord ring, a tool belt with pouches, an open-front helmet with the face
behind a gold visor and a headlamp on the brow, the tall dome canister on
the back with canvas folds under its lid, the stubby foam gun on the right
hip, hex patch panels clipped to the left forearm, an armband in team color
and the rubber seam mallet. The chest and shoulders follow the model's pads,
so they still breathe, sag, puff and deflate.
"""

import math

import vm
from vm import Vector, rot, scl, smoothstep, tr
from voyagers import _kit_home as kit

SUIT = "var:_mat_suit+ao"
SOFT = "var:_mat_soft+ao"
TAPE = "var:_mat_tape"
SEAM = "var:_mat_seam"
CANVAS = "var:_mat_canvas+ao"
FACE = "var:_mat_face+ao"


def cut(bm, drop):
    """Deletes the faces whose center `drop(center)` says to."""
    faces = [f for f in bm.faces if drop(f.calc_center_median())]
    vm.bmesh.ops.delete(bm, geom=faces, context='FACES')
    return bm


def foam_gun(b, bone, at):
    """The stubby foam gun on pivot `at` (pointing down -Y; the glowing teal
    tank stays a part of the model)."""
    b.add(vm.rbox(0.1, 0.21, 0.13, 0.35), SOFT + "+ink", bone, at=at)
    b.add(vm.cylinder(0.05, 0.034, 0.15, 16, 0.008), SUIT, bone, at=at, local=tr(0, -0.24, 0))
    b.add(vm.torus(0.042, 0.014, 16, 6), TAPE, bone, at=at, local=tr(0, -0.235, 0))
    b.add(vm.rbox(0.035, 0.09, 0.05, 0.3), SOFT, bone, at=at, local=tr(0, 0.06, 0.08) @ rot(x=-20))
    b.add(vm.band(0.05, 0.075, 0.055, 0.07, 2.4, 0.012), TAPE, bone, at=at)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    chest = b.bone("0/2/2/0")  # the chest pad: breathes, puffs, deflates
    head = b.bone("head")
    pack = b.bone("_pack")
    lid = b.bone("_lid")
    for keep in ("0/2/2/8/0", "0/2/3/4/1", "0/2/4/3", "0/2/6/4/2/3", "0/2/7/4/1/0", "0/2/8"):
        b.keep_part(keep)

    # --- legs: quilted, puffy thighs and shins, a taped knee, big boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.47, -0.8)
        knee = vm.split(thigh, shin, -0.47, 0.16)
        keys = [(0.06, 0.13, 0.13, 2.2), (-0.02, 0.158, 0.162, 2.2), (-0.2, 0.166, 0.17, 2.2),
                (-0.36, 0.142, 0.146, 2.2), (-0.47, 0.118, 0.122, 2.2), (-0.56, 0.13, 0.134, 2.2),
                (-0.66, 0.136, 0.14, 2.2), (-0.76, 0.112, 0.118, 2.2)]
        rings = kit.quilt(kit.smooth(keys, 0.019), (-0.12, -0.28, -0.62), 0.014, 0.016)
        b.add(vm.loft(rings, 18, cap0=0.5, cap1=None), SUIT + "+ink", knee, at=name)
        # Orange seal tape round the knee.
        b.add(kit.band_on(rings, -0.495, -0.445, 0.02), TAPE, knee, at=name)
        # Boot: a soft rounded boot with a ridged sole and an orange strap.
        boot = [(-0.9, 0.122, 0.19, 3.2, 0.0, 0.05), (-0.86, 0.13, 0.198, 3.2, 0.0, 0.05),
                (-0.8, 0.128, 0.175, 3.0, 0.0, 0.035), (-0.75, 0.12, 0.13, 2.6, 0.0, 0.012),
                (-0.72, 0.114, 0.118, 2.4)]
        b.add(vm.loft(kit.smooth(boot, 0.02), 24, cap0=0.0, cap1=0.0), SOFT + "+ink", shin, at=name)
        b.add(vm.loft([(-0.915, 0.126, 0.196, 4.0, 0.0, 0.05), (-0.892, 0.134, 0.204, 4.0, 0.0, 0.05)], 24,
                      cap0=0.0, cap1=0.0), "rgb:2A2622", shin, at=name)
        for k in range(5):
            b.add(vm.rbox(0.23, 0.014, 0.022, 0.3, 1), "rgb:3A342E", shin, at=name,
                  local=tr(0, -0.918, -0.1 + k * 0.06 + 0.05))
        b.add(vm.band(-0.79, -0.755, 0.136, 0.17, 3.0, 0.014, cz=0.025), TAPE, shin, at=name)
        # Toe cap.
        b.add(vm.ellipsoid(0.1, 0.06, 0.07, 16, 8), SUIT, shin, at=name, local=tr(0, -0.86, 0.17))

    # --- pelvis: soft trunks in the hips.
    pelvis = kit.smooth([(-0.16, 0.2, 0.15, 2.6), (-0.06, 0.255, 0.19, 2.8), (0.06, 0.262, 0.2, 2.8)], 0.02)
    b.add(vm.loft(pelvis, 28, cap0=0.4, cap1=None), SUIT + "+ink", hips, at="hips")

    # --- torso: soft waist into the big quilted chest pad, which breathes.
    tkeys = [(0.0, 0.262, 0.2, 2.6), (0.12, 0.275, 0.21, 2.6), (0.22, 0.3, 0.225, 2.5),
             (0.36, 0.34, 0.248, 2.4), (0.5, 0.345, 0.25, 2.4), (0.62, 0.315, 0.235, 2.4),
             (0.72, 0.24, 0.19, 2.4), (0.77, 0.16, 0.14, 2.2)]
    trings = kit.quilt(kit.smooth(tkeys, 0.018), (0.37, 0.53), 0.012, 0.016)
    body = vm.blend((vm.rigid(torso), lambda co: 1.0 - smoothstep(0.2, 0.3, co[1])),
                    (vm.rigid(chest), lambda co: smoothstep(0.2, 0.3, co[1])))
    b.add(vm.loft(trings, 28, cap0=None, cap1=0.5), SUIT + "+ink", body, at="torso")
    # Soft waist wrap under the chest.
    wkeys = kit.smooth([(-0.02, 0.27, 0.205, 2.6), (0.1, 0.283, 0.216, 2.6), (0.2, 0.29, 0.22, 2.6)], 0.02)
    b.add(vm.loft(wkeys, 32, cap0=None, cap1=None), SOFT, torso, at="torso")
    # Orange tape bands over the chest pad, the middle one a lit cream seam,
    # and the seam down the front.
    for y0, y1, role in ((0.28, 0.31, TAPE), (0.445, 0.465, SEAM), (0.6, 0.63, TAPE)):
        b.add(kit.band_on(trings, y0, y1, 0.014, 32), role, chest, at="torso")
    pts, nrm = kit.seam_line(trings, 0.0, 0.24, 0.7, 14, 0.004)
    b.add(vm.ribbon(pts, nrm, 0.026, 0.012), SEAM, chest, at="torso")
    # Vertical quilt stitches either side of the seam.
    for a in (-1.25, -0.75, 0.75, 1.25):
        pts, nrm = kit.seam_line(trings, a, 0.25, 0.68, 12, 0.0)
        b.add(vm.ribbon(pts, nrm, 0.012, 0.006), SOFT, chest, at="torso")
    # Home mission patch on the left shoulder.
    p, n = kit.on_surface(trings, 0.6, math.radians(70), 0.002)
    b.add(vm.cylinder(0.065, 0.065, 0.018, 20, 0.006), "tint", chest, at="torso",
          local=tr(*p) @ _face_to(n) @ rot(x=90))
    # Tool belt with pouches.
    b.add(kit.band_on(wkeys, 0.13, 0.2, 0.022, 32), TAPE, torso, at="torso")
    b.add(vm.rbox(0.07, 0.05, 0.03, 0.3), "trim", torso, at="torso", local=tr(0, 0.165, 0.24))
    for a in (-60, -100, 60, 100):
        p, n = kit.on_surface(wkeys, 0.13, math.radians(a), 0.03)
        yaw = math.degrees(math.atan2(n.x, n.z))
        b.add(vm.rbox(0.09, 0.1, 0.06, 0.35), SOFT + "+ink", torso, at="torso", local=tr(p.x, 0.1, p.z) @ rot(y=yaw))
        b.add(vm.rbox(0.094, 0.03, 0.064, 0.35), SUIT, torso, at="torso", local=tr(p.x, 0.15, p.z) @ rot(y=yaw))

    # --- harness: two soft straps from the front of the chest over the
    # shoulders to the canister.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(15):
            t = k / 14.0
            # Down the front (t<0.55), over the shoulder top, down the back.
            if t < 0.6:
                y = vm.lerp(0.3, 0.7, t / 0.6)
                p, n = kit.on_surface(trings, y, math.radians(22 * sx), 0.022 + 0.02 * max(0.0, (t - 0.4) / 0.2))
            else:
                u = (t - 0.6) / 0.4
                ang = math.radians(vm.lerp(22, 160, u) * sx)
                y = 0.7 + 0.06 * math.sin(u * math.pi) - 0.12 * u
                p, n = kit.on_surface(trings, y, ang, 0.042)
                n = (n + Vector((0, 0.6 * math.sin(u * math.pi), 0))).normalized()
            pts.append(tuple(p))
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.09, 0.03), "trim+ink", chest, at="torso")
        # Buckle on each strap.
        p, n = kit.on_surface(trings, 0.53, math.radians(22 * sx), 0.045)
        b.add(vm.rbox(0.11, 0.06, 0.026, 0.3), "accent", chest, at="torso", local=tr(*p) @ _face_to(n))

    # --- the dome canister on the back (pack space: base at 0.05, lid at 0.95).
    can = kit.smooth([(0.04, 0.2, 0.2, 2.0), (0.08, 0.245, 0.245, 2.0), (0.5, 0.25, 0.25, 2.0),
                      (0.9, 0.24, 0.24, 2.0), (0.95, 0.225, 0.225, 2.0)], 0.03)
    can = kit.quilt(can, (0.3, 0.42, 0.78), 0.01, 0.016)
    b.add(vm.loft(can, 32, cap0=0.25, cap1=None), SUIT + "+ink", pack, at="_pack")
    for y in (0.18, 0.62):
        b.add(kit.band_on(can, y - 0.025, y + 0.025, 0.016, 28), TAPE, pack, at="_pack")
    # Lit seam up the back of the canister.
    pts, nrm = kit.seam_line(can, math.pi, 0.12, 0.9, 12, 0.003)
    b.add(vm.ribbon(pts, nrm, 0.036, 0.012), SEAM, pack, at="_pack")
    # Pressure gauge and valve on the side.
    b.add(vm.cylinder(0.05, 0.05, 0.03, 18, 0.006), "trim+ink", pack, at="_pack",
          local=tr(0.245, 0.45, 0.0) @ rot(z=-90))
    b.add(vm.cylinder(0.04, 0.04, 0.01, 18), "core", pack, at="_pack", local=tr(0.276, 0.45, 0.0) @ rot(z=-90))
    b.add(vm.cylinder(0.025, 0.025, 0.05, 12, 0.004), "trim", pack, at="_pack", local=tr(-0.24, 0.3, 0.0) @ rot(z=90))
    b.add(vm.torus(0.032, 0.01, 12, 6), TAPE, pack, at="_pack", local=tr(-0.29, 0.3, 0.0) @ rot(z=90))
    # Lid: a domed cap with a tape rim (the red knob stays the model's part).
    b.add(vm.ellipsoid(0.245, 0.16, 0.245, 32, 12), SUIT + "+ink", lid, at="_lid", local=tr(0, 0.0, 0))
    b.add(vm.torus(0.24, 0.018, 28, 6), TAPE, lid, at="_lid", local=tr(0, -0.005, 0))
    # Canvas folds under the lid; they spring out on Inflate.
    for i in range(6):
        name = "_strips[%d]" % i
        strip = b.bone(name)
        fold = vm.rbox(0.035, 0.3, 0.14, 0.4)
        b.add(fold, CANVAS, strip, at=name, local=tr(0, 0.1, 0))
        b.add(vm.rbox(0.04, 0.035, 0.145, 0.35), TAPE, strip, at=name, local=tr(0, 0.24, 0))

    # --- foam gun on the right hip, and its twin held in Spray.
    foam_gun(b, b.bone("_hip_gun"), "_hip_gun")
    b.add(vm.rbox(0.06, 0.1, 0.05, 0.3), "trim", torso, at="torso", local=tr(-0.32, 0.12, 0.04))
    foam_gun(b, b.bone("_hand_gun"), "_hand_gun")

    # --- helmet: open-front shell, face behind a gold visor, headlamp.
    shell = vm.outward(vm.ellipsoid(0.255, 0.25, 0.25, 36, 20))
    vm.moved(shell, tr(0, 0.02, -0.03))

    def window(c):
        d = Vector((c.x, c.y - 0.0, c.z + 0.03))
        yaw = math.degrees(math.atan2(d.x, d.z))
        pitch = math.degrees(math.atan2(d.y, math.hypot(d.x, d.z)))
        return abs(yaw) < 52 and -34 < pitch < 26
    b.add(cut(shell, window), SUIT + "+ink", head, at="head")
    rim = []
    for k in range(49):
        a = 2.0 * math.pi * k / 48
        yaw = math.radians(53 * math.cos(a))
        pitch = math.radians(-4 + 31 * math.sin(a))
        rim.append((0.255 * math.cos(pitch) * math.sin(yaw), 0.02 + 0.25 * math.sin(pitch) - 0.02,
                    -0.03 + 0.25 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.02, 8), SOFT, head, at="head")
    # Inner lining so the shell has a thickness through the window.
    lining = vm.outward(vm.ellipsoid(0.24, 0.235, 0.235, 36, 20))
    vm.moved(lining, tr(0, 0.02, -0.03))
    vm.bmesh.ops.reverse_faces(lining, faces=lining.faces)
    b.add(cut(lining, lambda c: c.z > 0.12), SUIT, head, at="head", ao=False)
    # The face: rounded head, eyes, brows and a mouth.
    b.add(vm.ellipsoid(0.15, 0.17, 0.15, 24, 14), FACE, head, at="head", local=tr(0, -0.015, 0.06))
    b.add(vm.ellipsoid(0.03, 0.035, 0.03, 10, 6), FACE, head, at="head", local=tr(0, -0.03, 0.21))
    for s in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.022, 0.024, 0.012, 10, 6), "rgb:20242C", head, at="head", local=tr(0.055 * s, 0.025, 0.2))
        b.add(vm.rbox(0.05, 0.012, 0.016, 0.3), "rgb:5A3E2C", head, at="head",
              local=tr(0.055 * s, 0.065, 0.195) @ rot(z=-8 * s))
    b.add(vm.rbox(0.06, 0.012, 0.012, 0.3), "rgb:6A3A30", head, at="head", local=tr(0, -0.085, 0.19))
    # Gold visor glass over the window.
    def outside_rim(c):
        d = Vector((c.x, c.y, c.z + 0.03))
        yaw = math.degrees(math.atan2(d.x, d.z))
        pitch = math.degrees(math.atan2(d.y, math.hypot(d.x, d.z)))
        return (yaw / 51.0) ** 2 + ((pitch + 4.0) / 29.5) ** 2 > 1.0
    glass = vm.sphere_patch(0.262, -55, 55, -36, 28, 44, 26, center=(0, 0, -0.03))
    b.add(cut(glass, outside_rim), "var:_mat_visor", head, at="head", ao=False)
    # Collar seal (orange tape) on the suit.
    b.add(vm.torus(0.2, 0.045, 28, 8, 0.7), TAPE, head, at="head", local=tr(0, -0.2, 0))
    # Headlamp on the brow.
    b.add(vm.rbox(0.12, 0.07, 0.07, 0.35), SOFT + "+ink", head, at="head", local=tr(0, 0.215, 0.16) @ rot(x=-25))
    b.add(vm.cylinder(0.034, 0.034, 0.02, 16, 0.004), "core", head, at="head",
          local=tr(0, 0.215, 0.2) @ rot(x=65))
    # Side vents on the helmet.
    for s in (-1.0, 1.0):
        b.add(vm.cylinder(0.045, 0.045, 0.03, 16, 0.006), SOFT, head, at="head",
              local=tr(0.25 * s, 0.0, -0.04) @ rot(z=-90 * s))

    # --- arms: puffy shoulder pads, quilted sleeves, taped elbows, mitts.
    for side, name, hand, pad in ((1.0, "arm_l", "hand_l", "0/2/7/0"), (-1.0, "arm_r", "hand_r", "0/2/6/0")):
        upper, fore = b.arm(name, -0.36)
        elbow = vm.split(upper, fore, -0.36, 0.12)
        shoulder = b.bone(pad)
        b.add(vm.ellipsoid(0.165, 0.145, 0.16, 24, 14), SUIT + "+ink", shoulder, at=name)
        b.add(vm.torus(0.15, 0.012, 28, 6), SOFT, shoulder, at=name, local=tr(0, -0.02, 0) @ rot(z=-10 * side))
        keys = [(-0.06, 0.1, 0.1, 2.0), (-0.14, 0.118, 0.115, 2.0), (-0.26, 0.112, 0.11, 2.0),
                (-0.36, 0.088, 0.088, 2.0), (-0.44, 0.09, 0.088, 2.0), (-0.56, 0.08, 0.078, 2.0),
                (-0.6, 0.078, 0.076, 2.0)]
        rings = kit.quilt(kit.smooth(keys, 0.019), (-0.2,), 0.012, 0.016)
        b.add(vm.loft(rings, 16, cap0=0.4, cap1=None), SUIT + "+ink", elbow, at=name)
        b.add(kit.band_on(rings, -0.385, -0.335, 0.018), TAPE, elbow, at=name)
        b.add(kit.band_on(rings, -0.6, -0.56, 0.016), TAPE, fore, at=name)
        if side > 0:
            # Team armband on the left upper arm.
            b.add(kit.band_on(rings, -0.15, -0.09, 0.016), "team", upper, at=name)
        # Mitt: oversized soft glove with a thumb.
        hb = b.bone(hand)
        mitt = kit.smooth([(0.05, 0.068, 0.072, 2.4), (0.0, 0.082, 0.09, 2.6), (-0.06, 0.084, 0.1, 2.8, 0.0, 0.012),
                           (-0.11, 0.066, 0.086, 2.8, 0.0, 0.016), (-0.13, 0.04, 0.06, 2.6, 0.0, 0.016)], 0.015)
        b.add(vm.loft(mitt, 18, cap0=None, cap1=0.5), SOFT + "+ink", hb, at=hand)
        thumb = vm.loft([(0.0, 0.03, 0.03, 2.0), (-0.07, 0.026, 0.026, 2.0)], 12, cap0=0.5, cap1=0.7)
        b.add(thumb, SOFT, hb, at=hand, local=tr(-0.06 * side, -0.01, 0.055) @ rot(z=-30 * side, x=-25))
        b.add(vm.band(0.03, 0.06, 0.078, 0.082, 2.4, 0.014), TAPE, hb, at=hand)

    # --- hex patch panels clipped to the left forearm.
    stack = b.bone("_stack")
    for i in range(4):
        hexp = vm.cylinder(0.09, 0.09, 0.018, 6, 0.004)
        b.add(hexp, "tint", stack, at="_stack",
              local=tr(0.014 * i, 0.022 * i - 0.03, 0) @ rot(x=math.degrees(0.12 * i)) @ rot(z=-90) @ tr(0, -0.009, 0))
    b.add(vm.rbox(0.016, 0.034, 0.13, 0.3), TAPE, stack, at="_stack", local=tr(0.065, 0.0, 0.0))
    # Clip strap round the forearm.
    b.add(vm.band(-0.53, -0.49, 0.092, 0.09, 2.0, 0.012), SOFT, b.bone("arm_l", "fore"), at="arm_l")

    # --- the patch panel held in Patch (W).
    hp = b.bone("_hand_panel")
    b.add(vm.cylinder(0.09, 0.09, 0.018, 6, 0.004), "tint", hp, at="_hand_panel", local=rot(x=90) @ tr(0, -0.009, 0))
    b.add(vm.rbox(0.13, 0.02, 0.024, 0.3), TAPE, hp, at="_hand_panel", local=tr(0, 0, 0.012))

    # --- seam mallet: grippy handle, fat rubber head with tape rims.
    mal = b.bone("_mallet")
    b.add(vm.cylinder(0.024, 0.026, 0.44, 12, 0.006), SOFT, mal, at="_mallet", local=rot(x=90) @ tr(0, -0.02, 0))
    for z in (0.04, 0.09, 0.14):
        b.add(vm.torus(0.027, 0.006, 12, 5), "rgb:3A342E", mal, at="_mallet", local=tr(0, 0, z) @ rot(x=90))
    head_m = kit.smooth([(-0.12, 0.082, 0.082, 2.0), (-0.11, 0.092, 0.092, 2.0), (0.11, 0.092, 0.092, 2.0),
                         (0.12, 0.082, 0.082, 2.0)], 0.02)
    b.add(vm.loft(head_m, 24, cap0=0.25, cap1=0.25), SUIT + "+ink", mal, at="_mallet",
          local=tr(0, 0, 0.43) @ rot(z=90))
    for s in (-1.0, 1.0):
        b.add(vm.torus(0.094, 0.016, 24, 6), TAPE, mal, at="_mallet", local=tr(0.085 * s, 0, 0.43) @ rot(z=90))


def _face_to(n):
    """Rotation turning local +Z to face along normal `n`."""
    yaw = math.degrees(math.atan2(n.x, n.z))
    pitch = -math.degrees(math.asin(max(-1.0, min(1.0, n.y))))
    return rot(y=yaw) @ rot(x=pitch)
