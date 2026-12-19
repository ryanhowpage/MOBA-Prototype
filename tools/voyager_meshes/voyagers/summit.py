"""Summit, Engage (Home): the Highpoint Surveyor in a cream and gold
climbing suit.

Slate softshell trousers with padded cream knees, crampon boots with steel
teeth and a gold cuff; a cream jacket with a gold zip, gold shoulder yokes,
the team stripe across the chest and a slate climbing harness with steel
carabiners and the red charge pouch; a face under a close cream helmet with
the amber glacier visor folded up on the brim and the breath mask hanging
at the neck; slate gloves; the ice axe; the tall alpine pack, its cream
outer shell (dropped by Second Wind), the red rope coil, the beacon and the
grapple launcher. Death props and the grapple line stay the model's parts.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import _kit_home as kit

CREAM = "var:_cream+ao"
GOLD = "var:_gold"
ROPE = "var:_rope_mat"
STEEL = "rgb:B4BCC8+metal"
SKIN = "rgb:B98A6C"
DARK = "rgb:1E1A1A"


def face_to(n):
    yaw = math.degrees(math.atan2(n.x, n.z))
    pitch = -math.degrees(math.asin(max(-1.0, min(1.0, n.y))))
    return rot(y=yaw) @ rot(x=pitch)


def _cut(bm, drop):
    faces = [f for f in bm.faces if drop(f.calc_center_median())]
    vm.bmesh.ops.delete(bm, geom=faces, context='FACES')
    return bm


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    # World props (the dropped axe, the rope on the ground, the falling pack
    # shell), the grapple line and the beacon lamp stay the model's parts.
    for p in ("1/0", "1/1", "1/2", "1/3/0", "1/3/1", "1/3/2", "2/0", "2/1",
              "3/0", "3/1", "3/2", "3/3", "3/4", "0/2/17/6/5/0", "0/2/17/4"):
        b.keep_part(p)

    # --- legs: softshell trousers, padded knees, crampon boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.46, -0.8)
        knee = vm.split(thigh, shin, -0.46, 0.14)
        keys = [(0.06, 0.092, 0.096, 2.2), (-0.04, 0.098, 0.1, 2.2), (-0.26, 0.09, 0.094, 2.2),
                (-0.44, 0.076, 0.08, 2.2), (-0.56, 0.078, 0.082, 2.2), (-0.72, 0.072, 0.076, 2.2)]
        b.add(vm.loft(kit.smooth(keys, 0.03), 16, cap0=0.5, cap1=None), "hull+ink", knee, at=name)
        b.add(vm.ellipsoid(0.08, 0.065, 0.04, 16, 10), CREAM + "+ink", shin, at=name, local=tr(0, -0.47, 0.07))
        b.add(vm.rbox(0.035, 0.14, 0.1, 0.35), "hull", thigh, at=name, local=tr(0.095 * side, -0.24, 0.0))
        boot = [(-0.92, 0.095, 0.17, 3.2, 0.0, 0.05), (-0.88, 0.1, 0.178, 3.2, 0.0, 0.05),
                (-0.81, 0.094, 0.14, 2.8, 0.0, 0.03), (-0.76, 0.086, 0.1, 2.4, 0.0, 0.01),
                (-0.7, 0.082, 0.086, 2.4)]
        b.add(vm.loft(kit.smooth(boot, 0.02), 20, cap0=0.0, cap1=0.0), "hull+ink", shin, at=name)
        b.add(vm.band(-0.775, -0.745, 0.098, 0.112, 2.6, 0.014, cz=0.01), GOLD, shin, at=name)
        b.add(vm.loft([(-0.932, 0.1, 0.176, 4.0, 0.0, 0.05), (-0.91, 0.104, 0.18, 4.0, 0.0, 0.05)], 20,
                      cap0=0.0, cap1=0.0), DARK, shin, at=name)
        # Crampon frame and teeth, and the front spikes.
        b.add(vm.rbox(0.17, 0.012, 0.32, 0.3), STEEL, shin, at=name, local=tr(0, -0.94, 0.05))
        for i in range(3):
            for s in (-1.0, 1.0):
                tooth = vm.cylinder(0.016, 0.002, 0.05, 6)
                b.add(tooth, STEEL, shin, at=name, local=tr(0.065 * s, -0.94, -0.06 + i * 0.1) @ rot(x=180))
        for s in (-1.0, 1.0):
            b.add(vm.cylinder(0.014, 0.002, 0.06, 6), STEEL, shin, at=name,
                  local=tr(0.03 * s, -0.92, 0.215) @ rot(x=90))

    # --- pelvis.
    pelvis = kit.smooth([(-0.12, 0.17, 0.13, 2.6), (-0.02, 0.21, 0.155, 2.8), (0.12, 0.215, 0.158, 2.8)], 0.025)
    b.add(vm.loft(pelvis, 24, cap0=0.4, cap1=None), "hull+ink", hips, at="hips")

    # --- cream jacket.
    tkeys = [(0.08, 0.225, 0.158, 2.8), (0.18, 0.232, 0.162, 2.8), (0.36, 0.236, 0.162, 2.8),
             (0.52, 0.248, 0.17, 3.0), (0.66, 0.24, 0.165, 3.0), (0.73, 0.18, 0.13, 2.6), (0.79, 0.09, 0.08, 2.2)]
    trings = kit.smooth(tkeys, 0.02)
    waist = vm.split(torso, hips, 0.14, 0.12)
    b.add(vm.loft(trings, 30, cap0=None, cap1=0.3), CREAM + "+ink", waist, at="torso")
    # Gold zip and pocket tab.
    pts, nrm = kit.seam_line(trings, math.radians(-6), 0.16, 0.74, 12, 0.003)
    b.add(vm.ribbon(pts, nrm, 0.022, 0.01), GOLD, torso, at="torso")
    p, n = kit.on_surface(trings, 0.6, math.radians(-26), 0.006)
    b.add(vm.rbox(0.1, 0.09, 0.02, 0.3), CREAM + "+ink", torso, at="torso", local=tr(*p) @ face_to(n))
    b.add(vm.rbox(0.104, 0.024, 0.026, 0.3), GOLD, torso, at="torso", local=tr(*(p + Vector((0, 0.04, 0)))) @ face_to(n))
    # Team stripe across the chest.
    b.add(kit.band_on(trings, 0.475, 0.525, 0.012, 32), "team", torso, at="torso")
    # Collar.
    b.add(vm.loft([(0.72, 0.16, 0.13, 2.4), (0.8, 0.12, 0.105, 2.4), (0.84, 0.125, 0.11, 2.4)], 26, cap0=None,
                  cap1=None), CREAM + "+ink", torso, at="torso")
    # Gold shoulder yokes.
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.11, 0.045, 0.165, 22, 10), GOLD, torso, at="torso",
              local=tr(0.2 * sx, 0.715, 0.0) @ rot(z=-12 * sx))
    # Harness: slate waist belt, leg-loop buckles, straps up the front, steel
    # carabiners at the hips.
    b.add(kit.band_on(trings, 0.08, 0.15, 0.022, 32), "hull+ink", waist, at="torso")
    b.add(vm.rbox(0.08, 0.06, 0.03, 0.3), STEEL, torso, at="torso", local=tr(0, 0.115, 0.18))
    for sx in (-1.0, 1.0):
        pts, nrm = kit.seam_line(trings, math.radians(24 * sx), 0.15, 0.62, 10, 0.012)
        b.add(vm.ribbon(pts, nrm, 0.05, 0.016), "hull", torso, at="torso")
        p, n = kit.on_surface(trings, 0.1, math.radians(62 * sx), 0.04)
        b.add(vm.torus(0.032, 0.008, 16, 5, 1.0), STEEL, torso, at="torso",
              local=tr(*(p - Vector((0, 0.04, 0)))) @ face_to(n) @ vm.scl(0.7, 1.0, 1.0))
    # Red blasting-charge pouch with a gold flap on the left hip.
    b.add(vm.rbox(0.11, 0.13, 0.1, 0.35), ROPE, torso, at="torso", local=tr(0.26, 0.07, 0.06) @ rot(y=20))
    b.add(vm.rbox(0.12, 0.035, 0.11, 0.35), GOLD, torso, at="torso", local=tr(0.26, 0.14, 0.06) @ rot(y=20))

    # --- head: face, close cream helmet, amber visor up, breath mask.
    b.add(vm.cylinder(0.07, 0.065, 0.12, 14), SKIN, head, at="head", local=tr(0, -0.2, 0))
    b.add(vm.ellipsoid(0.126, 0.142, 0.132, 24, 16), SKIN, head, at="head", local=tr(0, 0.0, 0.01))
    b.add(vm.ellipsoid(0.022, 0.03, 0.026, 10, 6), SKIN, head, at="head", local=tr(0, -0.02, 0.14))
    for s in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.02, 0.02, 0.01, 10, 6), DARK, head, at="head", local=tr(0.05 * s, 0.015, 0.128))
        b.add(vm.rbox(0.05, 0.012, 0.018, 0.3), "rgb:4A3328", head, at="head",
              local=tr(0.05 * s, 0.05, 0.128) @ rot(z=-8 * s))
        b.add(vm.ellipsoid(0.02, 0.035, 0.03, 8, 6), SKIN, head, at="head", local=tr(0.125 * s, -0.005, 0.0))
    b.add(vm.rbox(0.05, 0.01, 0.012, 0.3), "rgb:7A4436", head, at="head", local=tr(0, -0.075, 0.122))
    helm = vm.outward(vm.ellipsoid(0.158, 0.135, 0.165, 28, 16))
    vm.moved(helm, tr(0, 0.05, -0.02))
    helm = _cut(helm, lambda c: c.y < 0.04 and c.z > -0.04)
    b.add(helm, CREAM + "+ink", head, at="head")
    b.add(vm.torus(0.152, 0.012, 32, 6), CREAM, head, at="head", local=tr(0, 0.045, -0.02) @ vm.scl(1.0, 1.0, 1.06))
    # Brim and gold ridge.
    b.add(vm.slab([(-0.14, 0.0), (0.14, 0.0), (0.12, 0.08), (-0.12, 0.08)], 0.02, 0.008), CREAM + "+ink", head,
          at="head", local=tr(0, 0.07, 0.11) @ rot(x=-84))
    b.add(vm.rbox(0.032, 0.04, 0.26, 0.35), GOLD, head, at="head", local=tr(0, 0.18, -0.02))
    # Amber glacier visor folded up on the brim.
    vis = vm.sphere_patch(0.2, -42, 42, -8, 8, 16, 3)
    b.add(vm.merge(vis), "rgb:F0A030+metal", head, at="head", local=tr(0, 0.12, -0.04) @ rot(x=-30), ao=False)
    b.add(vm.rbox(0.3, 0.09, 0.03, 0.4), "rgb:F0A030+metal", head, at="head", local=tr(0, 0.128, 0.14) @ rot(x=-30))
    b.add(vm.rbox(0.31, 0.02, 0.036, 0.3), "hull", head, at="head", local=tr(0, 0.088, 0.155) @ rot(x=-30))
    # Breath mask hanging at the neck, with its strap.
    b.add(vm.ellipsoid(0.065, 0.045, 0.04, 14, 8), "hull+ink", head, at="head", local=tr(0, -0.175, 0.1) @ rot(x=25))
    b.add(vm.cylinder(0.022, 0.022, 0.02, 10, 0.004), STEEL, head, at="head", local=tr(0, -0.19, 0.14) @ rot(x=115))
    b.add(vm.torus(0.09, 0.008, 22, 5), "hull", head, at="head", local=tr(0, -0.18, 0.0) @ rot(x=-10))

    # --- arms: cream sleeves, slate cuffs and gloves, the mission patch.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.3)
        elbow = vm.split(upper, fore, -0.3, 0.12)
        keys = [(0.05, 0.074, 0.074, 2.0), (-0.02, 0.078, 0.076, 2.0), (-0.2, 0.07, 0.068, 2.0),
                (-0.3, 0.064, 0.062, 2.0), (-0.42, 0.064, 0.062, 2.0), (-0.5, 0.058, 0.056, 2.0)]
        rings = kit.smooth(keys, 0.03)
        b.add(vm.loft(rings, 14, cap0=0.5, cap1=None), CREAM + "+ink", elbow, at=name)
        b.add(kit.band_on(rings, -0.53, -0.48, 0.014, 16), "hull", fore, at=name)
        if side > 0:
            b.add(vm.cylinder(0.048, 0.048, 0.016, 18, 0.004), GOLD, upper, at=name,
                  local=tr(0.072, -0.12, 0) @ rot(z=-90))
        hb = b.bone(hand)
        glove = kit.smooth([(0.06, 0.058, 0.06, 2.2), (0.0, 0.066, 0.072, 2.4), (-0.06, 0.062, 0.076, 2.6, 0.0, 0.008),
                            (-0.1, 0.04, 0.056, 2.4, 0.0, 0.012)], 0.015)
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "hull+ink", hb, at=hand)
        thumb = vm.loft([(0.0, 0.024, 0.024, 2.0), (-0.06, 0.02, 0.02, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "hull", hb, at=hand, local=tr(-0.05 * side, -0.005, 0.04) @ rot(z=-30 * side, x=-25))

    # --- ice axe: tapered shaft, gold grip, spike; steel head with pick and adze.
    axe = b.bone("_axe")
    b.add(vm.tube([(0, -0.12, 0), (0, 0.3, 0), (0, 0.66, 0)], 0.024, 10, radii=[0.022, 0.025, 0.027]), "hull+ink",
          axe, at="_axe")
    b.add(vm.cylinder(0.031, 0.031, 0.13, 14, 0.006), GOLD, axe, at="_axe", local=tr(0, -0.06, 0))
    b.add(vm.cylinder(0.024, 0.003, 0.09, 8), STEEL, axe, at="_axe", local=tr(0, -0.12, 0) @ rot(x=180))
    b.add(vm.torus(0.03, 0.007, 14, 5), STEEL, axe, at="_axe", local=tr(0, 0.12, 0))
    ah = b.bone("0/2/3/1/1/3")
    b.add(vm.rbox(0.05, 0.07, 0.13, 0.35), STEEL, ah, at="0/2/3/1/1/3")
    pick = vm.slab([(0.0, 0.03), (0.0, -0.03), (0.12, -0.06), (0.24, -0.11), (0.22, -0.08), (0.1, -0.02)], 0.034, 0.006)
    b.add(pick, "var:_axe_glint", ah, at="0/2/3/1/1/3", local=rot(y=-90) @ tr(-0.03, 0.0, 0))
    adze = vm.slab([(0.0, 0.025), (0.0, -0.025), (0.12, -0.035), (0.13, 0.0), (0.12, 0.03)], 0.09, 0.006)
    b.add(adze, "var:_axe_glint", ah, at="0/2/3/1/1/3", local=rot(y=90) @ tr(-0.03, 0.0, 0))

    # --- the charge Rockfall lobs.
    ch = b.bone("_charge")
    b.add(vm.ellipsoid(0.06, 0.06, 0.06, 14, 10), ROPE, ch, at="_charge")
    b.add(vm.band(-0.012, 0.012, 0.062, 0.062, 2.0, 0.01), GOLD, ch, at="_charge")
    b.add(vm.tube([(0, 0.05, 0), (0.01, 0.09, 0), (0.025, 0.11, 0)], 0.008, 5), GOLD, ch, at="_charge")

    # --- alpine pack: inner pack, outer shell, rope coil, beacon, launcher.
    pack = b.bone("_pack")
    b.add(vm.rbox(0.3, 0.66, 0.17, 0.35, 3), "hull+ink", pack, at="_pack", local=tr(0, 0.02, -0.1))
    b.add(vm.rbox(0.31, 0.04, 0.18, 0.35), GOLD, pack, at="_pack", local=tr(0, -0.2, -0.1))
    b.add(vm.cylinder(0.012, 0.012, 0.1, 8, 0.003), STEEL, pack, at="_pack", local=tr(0.1, 0.2, -0.02))
    for sx in (-1.0, 1.0):
        pts = [(0.11 * sx, 0.3, -0.02), (0.12 * sx, 0.36, 0.06), (0.13 * sx, 0.36, 0.14), (0.14 * sx, 0.3, 0.17)]
        b.add(vm.tube(pts, 0.022, 8), "hull", pack, at="_pack")
    shell = b.bone("_shell")
    sh = vm.rbox(0.36, 0.7, 0.09, 0.4, 3)
    vm.deform(sh, lambda v: Vector((v.x, v.y, v.z - 0.04 * (v.x / 0.18) ** 2)))
    b.add(sh, CREAM + "+ink", shell, at="_shell", local=tr(0, 0.03, -0.22))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.05, 0.7, 0.2, 0.4), CREAM + "+ink", shell, at="_shell", local=tr(0.17 * sx, 0.03, -0.12))
    b.add(vm.rbox(0.37, 0.05, 0.09, 0.35), GOLD, shell, at="_shell", local=tr(0, 0.12, -0.25))
    b.add(vm.rbox(0.2, 0.18, 0.06, 0.4), CREAM + "+ink", shell, at="_shell", local=tr(0, -0.12, -0.285))
    b.add(vm.rbox(0.204, 0.03, 0.064, 0.35), GOLD, shell, at="_shell", local=tr(0, -0.04, -0.285))
    coil = b.bone("_coil")
    for k in range(3):
        ring = vm.torus(0.135 - 0.008 * k, 0.034, 28, 8)
        b.add(ring, ROPE, coil, at="_coil", local=tr(0, 0.03 * k, 0) @ rot(z=4 * k - 4) @ vm.scl(1.0, 1.6, 1.0))
    b.add(vm.rbox(0.06, 0.13, 0.06, 0.35), "hull", coil, at="_coil", local=tr(0, -0.04, 0))
    launcher = b.bone("_launcher")
    b.add(vm.cylinder(0.05, 0.046, 0.3, 18, 0.01), STEEL, launcher, at="_launcher", local=tr(0, -0.15, 0))
    b.add(vm.cylinder(0.057, 0.057, 0.05, 18, 0.008), GOLD, launcher, at="_launcher", local=tr(0, 0.135, 0))
    for i in range(3):
        a = 2 * math.pi * i / 3
        b.add(vm.slab([(-0.015, 0.0), (0.015, 0.0), (0.0, 0.08)], 0.02, 0.004), STEEL, launcher, at="_launcher",
              local=tr(math.cos(a) * 0.04, 0.185, math.sin(a) * 0.04) @ rot(y=-math.degrees(a) + 90))
