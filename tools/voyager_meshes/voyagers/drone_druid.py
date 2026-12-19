"""The Drone Druid, Enchanter (Drifters): a tall gardener-monk.

Long moss-green robes over brass plating: a deep pointed hood with a dark
face and two honey eye glints, a short mantle over the shoulders with a
brass clasp; the brass chest plate with its honey stripe; the team sash and
a rope belt hung with glowing honeycomb charms; a long robe skirt with cloth
folds and a brass hem (it leans with the legs on its own pivot); wide bell
sleeves, brass shoulder pads and leather gloves. In his right hand the
trellis staff: a knotted wooden pole with lattice crossbars and a brass
crook, the hive lantern hanging from it (brass cap, cage ribs, glowing
globe in the brood's color). The four drones keep their own shapes and
colors (they morph with the brood).
"""

import math

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

HOOD = "rgb:6E8550+ink"
BRASS = "rgb:B08E4A+metal"
WOOD = "rgb:5A3E22"
LEATHER = "rgb:3A2A1C+ink"
FACE = "rgb:07070A"
SOLE = "rgb:15120E"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    robe = b.bone("robe")
    staff = b.bone("_staff")
    lantern = b.bone("_lantern")
    h = 1.0
    # The drones (three shapes each, one shown per brood) keep their parts.
    for n in b.rig["nodes"]:
        if n["path"].startswith("1/") and "mesh" in n:
            b.keep_part(n["path"])

    # --- legs under the robe: dark trousers and soft boots.
    for name in ("leg_l", "leg_r"):
        kh.leg(b, name, h, 0.12, role="trim", boot=LEATHER, sole=SOLE, cuff=None, knee=0.5, boot_top=0.24,
               bulk=0.95, sole_ridges=False)

    # --- robe skirt (on the robe pivot): flared, folds, brass hem.
    skirt = [(0.0, 0.2, 0.15, 2.2), (-0.15, 0.24, 0.19, 2.2), (-0.45, 0.31, 0.25, 2.2), (-0.75, 0.37, 0.3, 2.2),
             (-0.94, 0.4, 0.33, 2.2)]
    b.add(vm.loft(skirt, 36, cap0=None, cap1=None), "hull+ink", robe, at="robe")
    inner = [(y, rx - 0.012, rz - 0.012, n) for (y, rx, rz, n) in skirt]
    inner_bm = vm.loft(inner, 36, cap0=None, cap1=None)
    vm.bmesh.ops.reverse_faces(inner_bm, faces=inner_bm.faces)
    b.add(inner_bm, "rgb:1C2416", robe, at="robe", ao=False)
    b.add(vm.band(-0.97, -0.92, 0.41, 0.34, 2.2, 0.025), BRASS, robe, at="robe")
    ssec = kh.Section(skirt)
    for a in (-150, -110, -60, -25, 25, 60, 110, 150, 180):
        pts, nrm = [], []
        for k in range(8):
            y = vm.lerp(-0.12, -0.9, k / 7.0)
            p, n = ssec.side_point(a, y, -0.004)
            pts.append(p)
            nrm.append(n)
        b.add(vm.tube(pts, 0.016, 6, radii=[0.006 + 0.016 * k / 7.0 for k in range(8)]), "hull", robe, at="robe")
    # Front split edged in brass.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(8):
            y = vm.lerp(-0.3, -0.92, k / 7.0)
            p, n = ssec.side_point(6 * sx, y, 0.004)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.022, 0.01), BRASS, robe, at="robe")

    # --- torso: robe bodice, brass chest plate, sash, rope belt, charms.
    b.add(vm.loft([(-0.08, 0.19, 0.14, 2.4), (0.06, 0.18, 0.13, 2.6)], 24, cap0=0.3, cap1=None), "hull+ink", hips, at="hips")
    rings = [(0.04, 0.18, 0.13, 2.6), (0.2, 0.18, 0.125, 2.6), (0.42, 0.2, 0.13, 2.8), (0.6, 0.215, 0.135, 3.0),
             (0.7, 0.19, 0.125, 2.8), (0.76, 0.11, 0.09, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.1, 0.12)
    b.add(vm.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.09, 0.15, 0.03), "team", waist, at="torso")
    b.add(kh.belt(sec, 0.04, 0.07, 0.02, 0.03), "rgb:8C7A55", waist, at="torso")
    for sx in (-1.0, 1.0):
        p, n = sec.point(0.14 * sx, 0.04, 0.03)
        b.add(vm.tube([tuple(p), (p.x, p.y - 0.06, p.z + 0.01)], 0.006, 5), "rgb:8C7A55", waist, at="torso")
        b.add(vm.cylinder(0.042, 0.042, 0.022, 6, 0.004), "var:_eye_mat", waist, at="torso",
              local=tr(p.x, p.y - 0.09, p.z + 0.012) @ rot(x=90), ao=False)
    b.add(kh.plate(sec, -0.15, 0.15, 0.44, 0.68, 0.03), BRASS + "+ink", torso, at="torso")
    pts, nrm = sec.strap((-0.15, 0.5), (0.15, 0.5), 10, lift=0.036)
    b.add(vm.ribbon(pts, nrm, 0.018, 0.01), "var:_eye_mat", torso, at="torso", ao=False)
    for k in range(3):
        p, n = sec.point(-0.08 + k * 0.08, 0.6, 0.036)
        b.add(vm.cylinder(0.024, 0.024, 0.012, 6, 0.003), "rgb:7A6232", torso, at="torso",
              local=tr(*p) @ kh.facing(n) @ rot(x=90))
    # Mantle over the shoulders, with a brass clasp.
    mantle = [(0.77, 0.12, 0.1, 2.2), (0.7, 0.23, 0.16, 2.4), (0.6, 0.27, 0.18, 2.4), (0.53, 0.275, 0.185, 2.4)]
    b.add(vm.loft(mantle, 32, cap0=None, cap1=None), HOOD, torso, at="torso")
    b.add(vm.band(0.52, 0.545, 0.28, 0.19, 2.4, 0.015), BRASS, torso, at="torso")
    b.add(vm.cylinder(0.035, 0.035, 0.02, 12, 0.005), BRASS, torso, at="torso", local=tr(0, 0.57, 0.19) @ rot(x=80))

    # --- arms: bell sleeves, brass pads, gloves.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.1, role="hull+ink", glove=LEATHER, cuff=None, bulk=1.0)
        bell = [(hy * 0.45, 0.07, 0.07, 2.0), (hy * 0.75, 0.095, 0.095, 2.0), (hy + 0.03, 0.125, 0.125, 2.0)]
        b.add(vm.loft(bell, 18, cap0=None, cap1=None), "hull+ink", fore, at=name)
        b.add(vm.band(hy + 0.02, hy + 0.05, 0.128, 0.128, 2.0, 0.02), BRASS, fore, at=name)
        b.add(vm.ellipsoid(0.12, 0.085, 0.12, 18, 10), BRASS + "+ink", upper, at=name, local=tr(0, 0.01, 0))
        for k in range(3):
            b.add(vm.band(-0.03 - k * 0.025, -0.02 - k * 0.025, 0.122 - k * 0.006, 0.122 - k * 0.006, 2.0, 0.008),
                  "rgb:7A6232", upper, at=name)

    # --- hood: deep cowl, pointed tip, dark face, honey eyes.
    b.add(vm.ellipsoid(0.17, 0.195, 0.187, 26, 16), HOOD, head, at="head", local=tr(0, 0.03, -0.02))
    tip = [(0.0, 0.1, 0.1, 2.0), (0.1, 0.07, 0.075, 2.0), (0.2, 0.035, 0.04, 2.0), (0.27, 0.01, 0.01, 2.0)]
    b.add(vm.loft(tip, 14, cap0=None, cap1=0.0), HOOD, head, at="head", local=tr(0, 0.06, -0.12) @ rot(x=-110))
    b.add(vm.sphere_patch(0.152, -50, 50, -45, 35, 16, 8, ry=0.17, rz=0.12, center=(0, 0.0, 0.07)), FACE, head,
          at="head", ao=False)
    b.add(vm.tube(kh.rim_loop(0.16, 56, 44, cy=0.0, ry=0.18, rz=0.205), 0.022, 8), HOOD, head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.024, 0.016, 0.012, 10, 6), "var:_eye_mat", head, at="head", local=tr(0.045 * sx, 0.015, 0.19),
              ao=False)

    # --- trellis staff (in the right hand) and the hive lantern.
    b.add(vm.cylinder(0.028, 0.022, 1.9, 10, 0.006), WOOD + "+ink", staff, at="_staff", local=tr(0, -0.6, 0))
    for y in (-0.3, 0.3, 0.55):
        b.add(vm.ellipsoid(0.034, 0.03, 0.034, 10, 6), WOOD, staff, at="_staff", local=tr(0, y, 0))
    for i in range(4):
        y = 0.75 + 0.14 * i
        w = 0.17 - 0.02 * i
        b.add(vm.cylinder(0.011, 0.011, w, 8, 0.003), WOOD, staff, at="_staff",
              local=tr(0, y, 0) @ rot(z=(18 if i % 2 == 0 else -18) - 90) @ tr(0, -w / 2, 0))
    for sx in (-1.0, 1.0):
        rail = [(sx * 0.085, 0.72, 0.0), (sx * 0.075, 0.9, 0.0), (sx * 0.06, 1.1, 0.0), (sx * 0.04, 1.22, 0.0)]
        b.add(vm.tube(rail, 0.009, 6), WOOD, staff, at="_staff")
    crook = []
    for k in range(15):
        a = math.radians(vm.lerp(180, -60, k / 14.0))
        crook.append((0.07 + 0.075 * math.cos(a), 1.33 + 0.075 * math.sin(a), 0.0))
    b.add(vm.tube([(0.0, 1.25, 0.0)] + crook, 0.018, 8), BRASS + "+ink", staff, at="_staff")
    b.add(vm.band(1.18, 1.24, 0.03, 0.03, 2.0, 0.01), BRASS, staff, at="_staff")
    b.add(vm.cylinder(0.006, 0.006, 0.1, 6, 0.0), BRASS, lantern, at="_lantern", local=tr(0, -0.1, 0))
    b.add(vm.cylinder(0.06, 0.04, 0.04, 14, 0.008), BRASS + "+ink", lantern, at="_lantern", local=tr(0, -0.12, 0))
    b.add(vm.ellipsoid(0.068, 0.085, 0.068, 16, 10), "var:_lantern_mat", lantern, at="_lantern", local=tr(0, -0.18, 0),
          ao=False)
    for k in range(6):
        a = math.radians(60 * k)
        rib = [(0.062 * math.cos(a) * f, -0.12 - 0.13 * t, 0.062 * math.sin(a) * f)
               for t, f in ((0.0, 0.9), (0.3, 1.18), (0.6, 1.18), (1.0, 0.6))]
        b.add(vm.tube(rib, 0.007, 5), BRASS, lantern, at="_lantern")
    b.add(vm.cylinder(0.02, 0.045, 0.035, 12, 0.006), BRASS, lantern, at="_lantern", local=tr(0, -0.29, 0))
