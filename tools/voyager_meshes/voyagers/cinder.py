"""Cinder, Assassin (Drifters): a courier who came in too steep and never
cooled down.

Lean scorched heat-shield armor: curved chest plates split by glowing
seams and a seam down the middle, the team belt, armored shoulders and
hips; a narrow swept re-entry helmet with a white-hot visor slit and a
swept crest; forearm housings carrying long curved heat blades; plated
shins with a seam, and thruster heels (nozzle bells with glowing cores).
The swept fin of ember shards down her back rides its own pivots.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

PLATE = "rgb:3B302A+ink"
DARK = "rgb:241D1A"
SOLE = "rgb:181311"


def shard(length, width, thick):
    """A swept ember shard (outline in the Y-Z plane, along +Y)."""
    out = [(-width * 0.5, -0.02), (width * 0.5, -0.02), (width * 0.3, length * 0.55), (-width * 0.05, length),
           (-width * 0.55, length * 0.5)]
    return vm.moved(vm.slab(out, thick, 0.008), rot(y=-90))


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    h = 0.98

    # --- legs: armored suit, plated shins with a seam, thruster heels.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.13, role="hull+ink", boot=PLATE, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.2, bulk=0.95, knee_pad=PLATE)
        guard = kh.loft([(-0.47, 0.072, 0.03, 4.0), (-0.6, 0.078, 0.034, 4.0), (-0.76, 0.07, 0.03, 4.0)], 16,
                        cap0=0.4, cap1=0.4)
        b.add(guard, PLATE, shin, at=name, local=tr(0, 0, 0.07))
        b.add(vm.rbox(0.016, 0.24, 0.014, 0.4), "var:_seam_mat", shin, at=name, local=tr(0, -0.61, 0.106), ao=False)
        # Thigh plate.
        b.add(kh.loft([(-0.1, 0.07, 0.025, 4.0), (-0.22, 0.075, 0.028, 4.0), (-0.32, 0.065, 0.024, 4.0)], 14,
                      cap0=0.4, cap1=0.4), PLATE, thigh, at=name, local=tr(0, 0, 0.065))
        # Thruster heel: bell and glowing core, pointing down and back.
        place = tr(0, -0.9, -0.1) @ rot(x=-70)
        b.add(kh.loft([(-0.05, 0.062, 0.062, 2.0), (0.0, 0.055, 0.055, 2.0), (0.05, 0.045, 0.045, 2.0)], 16,
                      cap0=None, cap1=0.0), PLATE, shin, at=name, local=place)
        b.add(vm.cylinder(0.048, 0.048, 0.02, 16, 0.004), "var:_heel_mat", shin, at=name,
              local=place @ tr(0, -0.06, 0), ao=False)

    # --- pelvis and lean torso.
    b.add(kh.loft([(-0.1, 0.15, 0.105, 2.6), (0.0, 0.17, 0.115, 2.8), (0.14, 0.165, 0.112, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="hips")
    for sx in (-1.0, 1.0):
        b.add(vm.sphere_patch(0.1, -60, 60, -50, 40, 12, 6, ry=0.1, rz=0.09, center=(0, 0, 0)), PLATE, hips, at="hips",
              local=tr(0.16 * sx, -0.02, 0) @ rot(y=90 * sx))
    rings = [(0.1, 0.165, 0.112, 2.8), (0.25, 0.16, 0.112, 2.8), (0.42, 0.185, 0.12, 3.0), (0.58, 0.2, 0.125, 3.2),
             (0.66, 0.19, 0.118, 3.0), (0.72, 0.12, 0.09, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.15, 0.14)
    b.add(kh.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.155, 0.205), "team", waist, at="torso")
    # Heat-shield plates with glowing seams between them (front and back).
    for back in (False, True):
        for i in range(4):
            y = 0.26 + i * 0.12
            pts, nrm = [], []
            for k in range(13):
                x = vm.lerp(-0.165, 0.165, k / 12.0)
                p, n = sec.point(x, y, 0.012, back)
                pts.append(p)
                nrm.append(n)
            b.add(vm.ribbon(pts, nrm, 0.1, 0.02), PLATE, torso, at="torso")
            if i < 4:
                pts2 = [(p[0], p[1] + 0.06, p[2]) for p in pts]
                b.add(vm.ribbon(pts2, nrm, 0.016, 0.014), "var:_seam_mat", torso, at="torso", ao=False)
    pts, nrm = sec.strap((0.0, 0.2), (0.0, 0.68), 10, lift=0.03)
    b.add(vm.ribbon(pts, nrm, 0.02, 0.012), "var:_seam_mat", torso, at="torso", ao=False)
    b.add(vm.torus(0.085, 0.022, 20, 8, 0.8), PLATE, torso, at="torso", local=tr(0, 0.7, 0))

    # --- swept fin of ember shards (each on its own pivot), with mounts.
    for i in range(5):
        name = "_fin[%d]" % i
        f = b.bone(name)
        L = 0.32 - i * 0.04
        b.add(shard(L + 0.04, 0.075, 0.035), "var:_blade_mat", f, at=name, local=rot(x=-40) @ tr(0, -0.03, 0),
              ao=False)
        b.add(vm.rbox(0.05, 0.04, 0.06, 0.3), PLATE, f, at=name, local=tr(0, -0.01, 0.02))

    # --- arms: sleeves, plated shoulders, forearm blade housings.
    for name, hand, k in (("arm_l", "hand_l", 0), ("arm_r", "hand_r", 1)):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.1, role="hull+ink", glove=PLATE, cuff=DARK, bulk=1.0,
                                     pad=PLATE, pad_size=0.95)
        bn = "_blades[%d]" % k
        bl = b.bone(bn)
        blade = vm.slab([(-0.02, 0.1), (0.035, 0.08), (0.06, -0.08), (0.04, -0.28), (0.0, -0.44), (-0.022, -0.22),
                         (-0.03, 0.0)], 0.026, 0.006)
        b.add(vm.moved(blade, rot(y=-90)), "var:_blade_mat", bl, at=bn, local=rot(x=10), ao=False)
        b.add(vm.rbox(0.07, 0.16, 0.09, 0.35), PLATE, bl, at=bn, local=tr(0, 0.08, -0.02))
        for y in (0.04, 0.12):
            b.add(vm.rbox(0.075, 0.012, 0.095, 0.3), "var:_seam_mat", bl, at=bn, local=tr(0, y, -0.02), ao=False)

    # --- re-entry helmet: narrow, swept back, visor slit, crest.
    b.add(vm.ellipsoid(0.135, 0.15, 0.185, 26, 16), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.142, -50, 50, -36, 12, 16, 6, ry=0.155, rz=0.19), PLATE, head, at="head")
    b.add(kh.visor_band(0.146, 34, -6, 3, ry=0.16, rz=0.195), "var:_visor_mat", head, at="head", ao=False)
    crest = vm.slab([(0.0, -0.02), (0.06, 0.0), (0.2, 0.06), (0.32, 0.03), (0.06, -0.06)], 0.04, 0.01)
    b.add(vm.moved(crest, rot(y=90)), PLATE, head, at="head", local=tr(0, 0.12, 0.02) @ rot(x=-12))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.05, 0.12, 0.4), PLATE, head, at="head", local=tr(0.13 * sx, -0.02, -0.02))
