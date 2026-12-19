"""Ansible, Enchanter (Drifters): a comms rig in a body.

A slim violet comms suit: smooth helmet with a ribbed three-ring collar,
the glowing visor slit in a dark rim and a whip antenna with the team tip;
a fitted suit with a chest signal line in a raised channel, shoulder
caps, a harness over the chest, the team belt with a buckle, knee pads and
signal lines down the legs; slim boots. On her back a rounded comms pack
with fins and the folding dish (glowing rim, ribs, feed arm). Her left
glove is plain, her right one glows as a ping charges. The paired orbs
keep their own glow, now in gimbal cages.
"""

import math

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:2A2238"
SOLE = "rgb:15131C"
BOOT = "rgb:35304A+ink"
PAD = "rgb:40395A"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    dish = b.bone("_dish")
    h = 0.98
    for p in ("_orb_l", "_orb_r", "_orb_line"):
        b.keep_part(p)

    # --- legs: slim suit legs, knee pads, signal lines, boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.13, role="hull+ink", boot=BOOT, sole=SOLE, cuff="trim",
                                 knee_pad=PAD, boot_top=0.26, bulk=0.95)
        pts = [(0.0, -0.18 - k * 0.04, 0.0) for k in range(12)]
        r = 0.13 * 0.56 * 0.95
        line = [(0.0, y, r * 0.98 - 0.002) for (_, y, _) in pts if y > -0.6 and not (-0.54 < y < -0.42)]
        for seg in (line[:6], line[6:]):
            if len(seg) > 1:
                b.add(vm.ribbon(seg, [(0, 0, 1)] * len(seg), 0.026, 0.012), "tint", kr, at=name, ao=False)

    # --- pelvis and fitted torso.
    b.add(kh.loft([(-0.1, 0.15, 0.11, 2.6), (0.0, 0.17, 0.12, 2.8), (0.14, 0.168, 0.118, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.17, 0.12, 2.8), (0.25, 0.165, 0.118, 2.8), (0.42, 0.19, 0.128, 3.0), (0.58, 0.215, 0.135, 3.2),
             (0.68, 0.2, 0.128, 3.0), (0.74, 0.14, 0.105, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.2, 0.14)
    b.add(kh.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    # Team belt with a buckle.
    b.add(kh.belt(sec, 0.28, 0.325), "team", waist, at="torso")
    b.add(vm.rbox(0.07, 0.055, 0.025, 0.3), "trim", torso, at="torso", local=kh.on(sec, 0.0, 0.302, 0.02))
    # Chest signal line in a raised channel.
    pts, nrm = sec.strap((0.0, 0.34), (0.0, 0.68), 10, lift=0.012)
    b.add(vm.ribbon(pts, nrm, 0.07, 0.014), "trim", torso, at="torso")
    pts, nrm = sec.strap((0.0, 0.35), (0.0, 0.67), 10, lift=0.02)
    b.add(vm.ribbon(pts, nrm, 0.032, 0.012), "tint", torso, at="torso", ao=False)
    # Harness: two straps over the shoulders to a chest ring.
    for sx in (-1.0, 1.0):
        pts, nrm = sec.strap((0.13 * sx, 0.71), (0.06 * sx, 0.5), 8, lift=0.01)
        b.add(vm.ribbon(pts, nrm, 0.04, 0.012), DARK, torso, at="torso")
        pts, nrm = sec.strap((0.06 * sx, 0.5), (0.15 * sx, 0.34), 6, lift=0.01)
        b.add(vm.ribbon(pts, nrm, 0.04, 0.012), DARK, torso, at="torso")
        # Side panels (seams) down the ribs.
        pts, nrm = [], []
        for k in range(8):
            p, n = sec.side_point(62 * sx, vm.lerp(0.36, 0.64, k / 7.0), 0.004)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.018, 0.01), "trim", torso, at="torso")
    b.add(vm.torus(0.045, 0.014, 18, 6), "accent", torso, at="torso", local=kh.on(sec, 0.0, 0.5, 0.025) @ rot(x=90))

    # --- comms pack and the folding dish.
    b.add(vm.rbox(0.32, 0.34, 0.13, 0.35, 4), "trim+ink", torso, at="torso", local=tr(0, 0.48, -0.19))
    b.add(vm.rbox(0.26, 0.05, 0.02, 0.4), DARK, torso, at="torso", local=tr(0, 0.56, -0.26))
    b.add(vm.rbox(0.26, 0.05, 0.02, 0.4), DARK, torso, at="torso", local=tr(0, 0.44, -0.26))
    for sx in (-1.0, 1.0):
        fin = vm.slab([(0.0, -0.14), (0.05, -0.1), (0.06, 0.12), (0.0, 0.16)], 0.02, 0.006)
        b.add(fin, "hull+ink", torso, at="torso", local=tr(0.17 * sx, 0.48, -0.19) @ rot(y=90 * sx) @ rot(y=-90))
        b.add(vm.cylinder(0.02, 0.02, 0.06, 10, 0.005), "tint", torso, at="torso",
              local=tr(0.1 * sx, 0.33, -0.2) @ rot(x=180), ao=False)
    # Dish: thick painted back shell, the lighter face, ribs, a glowing rim
    # and a feed arm (it folds on its own pivot).
    place = rot(x=-70)
    prof = [(0.04, 0.0), (0.12, 0.01), (0.2, 0.028), (0.26, 0.048), (0.29, 0.062)]
    b.add(kh.loft([(y - 0.014, r + 0.005, r + 0.005, 2.0) for r, y in prof], 28, cap0=0.0, cap1=None), "trim+ink", dish,
          at="_dish", local=place @ tr(0, -0.03, 0))
    face = kh.loft([(y + 0.002, r - 0.004, r - 0.004, 2.0) for r, y in prof], 28, cap0=None, cap1=None)
    if sum(f.normal.y for f in face.faces) < 0:
        vm.bmesh.ops.reverse_faces(face, faces=face.faces)
    b.add(face, "hull", dish, at="_dish", local=place @ tr(0, -0.03, 0))
    b.add(vm.torus(0.29, 0.016, 36, 8), "var:_dish_mat", dish, at="_dish", local=place @ tr(0, 0.034, 0), ao=False)
    for j in range(4):
        rib = [(0.0, -0.016, 0.04), (0.0, -0.01, 0.14), (0.0, 0.012, 0.23), (0.0, 0.03, 0.28)]
        b.add(vm.tube(rib, 0.01, 6), "trim", dish, at="_dish", local=place @ tr(0, -0.03, 0) @ rot(y=45 + 90 * j))
    b.add(vm.tube([(0.0, 0.0, 0.0), (0.0, 0.05, -0.06), (0.0, 0.09, -0.17)], 0.012, 6), "trim", dish, at="_dish")
    b.add(vm.ellipsoid(0.045, 0.045, 0.045, 12, 8), "tint", dish, at="_dish", local=tr(0, 0.09, -0.19), ao=False)
    b.add(vm.cylinder(0.05, 0.035, 0.06, 14, 0.01), "trim+ink", dish, at="_dish", local=tr(0, -0.05, 0.02) @ rot(x=-70))

    # --- arms: slim sleeves, shoulder caps, cuffs; plain left glove,
    # glowing right one.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        glove = BOOT if name == "arm_l" else "var:_hand_mat"
        upper, fore, er, hy = kh.arm(b, name, hand, 0.1, role="hull+ink", glove=glove, cuff=DARK, bulk=1.05, pad="trim+ink", pad_size=0.9,
               glove_ao=name == "arm_l")
        r = 0.1 * 0.6 * 1.05
        line = [(0.0, -0.08 - k * 0.04, r * 0.98) for k in range(10)]
        b.add(vm.ribbon(line, [(0, 0, 1)] * len(line), 0.02, 0.01), "tint", er, at=name, ao=False)

    # --- helmet: smooth shell, dark visor rim, glowing slit, ribbed collar.
    b.add(vm.ellipsoid(0.152, 0.158, 0.152, 28, 16), "hull+ink", head, at="head", local=tr(0, 0.01, 0))
    b.add(vm.sphere_patch(0.158, -66, 66, -14, 16, 22, 6, center=(0, 0.012, 0)), DARK, head, at="head")
    b.add(kh.visor_band(0.164, 56, -5, 8, center=(0, 0.02, 0)), "var:_visor_mat", head, at="head", ao=False)
    b.add(vm.tube(kh.rim_loop(0.162, 68, 16, cy=0.012), 0.011, 6), "trim", head, at="head")
    # Crest ridge over the top of the helmet.
    crest = [(0.0, 0.08, 0.13), (0.0, 0.15, 0.06), (0.0, 0.165, -0.03), (0.0, 0.14, -0.11), (0.0, 0.08, -0.15)]
    b.add(vm.tube(crest, 0.016, 8), "trim", head, at="head")
    # Ear pods where the antenna roots.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.045, 0.04, 0.035, 16, 0.008), "trim+ink", head, at="head",
              local=tr(0.145 * sx, 0.0, 0.0) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.022, 0.022, 0.01, 12, 0.003), "tint", head, at="head",
              local=tr(0.18 * sx, 0.0, 0.0) @ rot(z=-90 * sx), ao=False)
    for i in range(3):
        r = 0.125 + i * 0.016
        b.add(vm.torus(r, 0.016, 28, 8, 0.8), "trim+ink" if i == 1 else "trim", head, at="head",
              local=tr(0, -0.125 + i * 0.035, 0))
    # Whip antenna with the team tip.
    ant = [(0.09, 0.07, -0.02), (0.1, 0.2, -0.02), (0.115, 0.3, -0.02), (0.12, 0.36, -0.02)]
    b.add(vm.tube(ant, 0.009, 6, radii=[0.014, 0.01, 0.008, 0.007]), "trim", head, at="head")
    b.add(vm.ellipsoid(0.03, 0.03, 0.03, 10, 8), "team", head, at="head", local=tr(0.12, 0.37, -0.02), ao=False)

    # --- orb gimbals (each orb keeps its own glow; the cage spins with it).
    for name in ("_orb_l", "_orb_r"):
        orb = b.bone(name)
        b.add(vm.torus(0.115, 0.012, 28, 6), "trim+ink", orb, at=name, local=rot(x=90))
        b.add(vm.torus(0.115, 0.009, 28, 6), "trim", orb, at=name, local=rot(z=90))
        for k in range(4):
            a = math.radians(90 * k)
            b.add(vm.ellipsoid(0.02, 0.02, 0.02, 8, 6), "accent", orb, at=name,
                  local=tr(0.115 * math.cos(a), 0.115 * math.sin(a), 0))
