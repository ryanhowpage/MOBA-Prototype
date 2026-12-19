"""Drogue, Assassin (Drifters): a lean drop trooper.

Scorched charcoal ablative plates over a fitted suit, split by ember seams
(a ring round the chest and a seam down it); the team belt; a harness with
two chaff canisters (each on its own pivot, they pop off); shoulder plates
and forearm guards; the reinforced piton on the right forearm (housing,
ember band, steel spike). On the back a half-shell heat shield, scorched,
with a glowing rim, and the folded white drogue chute pack on top with its
straps and the ripcord handle. Heavy drop boots with shock pistons behind
the calves. Rounded drop helmet with the smoked visor glowing from below.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

PLATE = "rgb:4C4C57+ink"
DARK = "rgb:1F1F25"
SOLE = "rgb:141417"
SCORCH = "rgb:3A322E+ink"
CLOTH = "rgb:DCDCD4+ink"
STEEL = "rgb:9A9CA2+metal"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    chute = b.bone("_chute")
    piton = b.bone("_piton")
    h = 0.95
    b.keep_part("_chute_open")

    # --- legs: fitted suit, knee plates, heavy drop boots, shock pistons.
    for k, name in enumerate(("leg_r", "leg_l")):
        thigh, shin, kr = kh.leg(b, name, h, 0.12, role="hull+ink", boot=PLATE, sole=SOLE, cuff=DARK, knee=0.5,
                                 boot_top=0.22, bulk=1.0, knee_pad=PLATE, toe=1.1)
        # Boot armor: ankle plate and a heel block.
        b.add(vm.rbox(0.15, 0.12, 0.2, 0.35, 3), PLATE, shin, at=name, local=tr(0, -0.84, 0.04))
        b.add(vm.rbox(0.13, 0.025, 0.21, 0.3), "var:_seam_mat", shin, at=name, local=tr(0, -0.78, 0.04), ao=False)
        # Shock piston behind the calf: housing top and bottom, glowing rod.
        b.add(vm.cylinder(0.03, 0.03, 0.1, 12, 0.006), DARK, shin, at=name, local=tr(0, -0.58, -0.07))
        b.add(vm.cylinder(0.034, 0.034, 0.08, 12, 0.006), DARK, shin, at=name, local=tr(0, -0.82, -0.07))
        pn = "_pistons[%d]" % (1 - k)
        b.add(vm.cylinder(0.016, 0.016, 0.2, 10, 0.003), "var:_seam_mat", b.bone(pn), at=pn,
              local=tr(0, -0.1, 0), ao=False)

    # --- pelvis and torso.
    b.add(vm.loft([(-0.1, 0.14, 0.1, 2.6), (0.0, 0.16, 0.11, 2.8), (0.14, 0.158, 0.108, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.158, 0.108, 2.8), (0.25, 0.16, 0.108, 2.8), (0.4, 0.19, 0.122, 3.0), (0.58, 0.198, 0.126, 3.2),
             (0.66, 0.185, 0.118, 3.0), (0.72, 0.11, 0.085, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.15, 0.14)
    b.add(vm.loft(rings, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.175, 0.225), "team", waist, at="torso")
    b.add(vm.rbox(0.06, 0.05, 0.02, 0.3), STEEL, waist, at="torso", local=kh.on(sec, 0.0, 0.2, 0.026))
    # Ablative chest plates (upper and lower) with the ember seam ring
    # between them and a seam down the middle.
    b.add(kh.plate(sec, -0.17, -0.008, 0.45, 0.65, 0.026), PLATE, torso, at="torso")
    b.add(kh.plate(sec, 0.008, 0.17, 0.45, 0.65, 0.026), PLATE, torso, at="torso")
    b.add(kh.plate(sec, -0.16, 0.16, 0.3, 0.43, 0.022), PLATE, torso, at="torso")
    b.add(kh.belt(sec, 0.435, 0.447, 0.012, 0.012), "var:_seam_mat", torso, at="torso", ao=False)
    pts, nrm = sec.strap((0.0, 0.45), (0.0, 0.65), 6, lift=0.012)
    b.add(vm.ribbon(pts, nrm, 0.012, 0.012), "var:_seam_mat", torso, at="torso", ao=False)
    # Harness straps, the canisters on them and the ripcord handle.
    for sx in (-1.0, 1.0):
        pts, nrm = sec.strap((0.07 * sx, 0.7), (0.13 * sx, 0.25), 10, lift=0.032)
        b.add(vm.ribbon(pts, nrm, 0.04, 0.014), DARK, torso, at="torso")
    for k in range(2):
        cn = "_canisters[%d]" % k
        cb = b.bone(cn)
        b.add(vm.cylinder(0.03, 0.03, 0.09, 14, 0.008), STEEL, cb, at=cn, local=tr(0, -0.045, 0.012))
        b.add(vm.band(0.0, 0.02, 0.032, 0.032, 2.0, 0.008), "var:_seam_mat", cb, at=cn, local=tr(0, -0.01, 0.012),
              ao=False)
        b.add(vm.cylinder(0.012, 0.012, 0.03, 8, 0.003), DARK, cb, at=cn, local=tr(0, 0.04, 0.012))
    b.add(vm.rbox(0.05, 0.05, 0.035, 0.4), "var:_seam_mat", torso, at="torso", local=tr(-0.15, 0.62, 0.14), ao=False)
    b.add(vm.tube([(-0.15, 0.62, 0.13), (-0.17, 0.7, 0.08), (-0.12, 0.8, -0.05), (-0.06, 0.84, -0.14)], 0.008, 6),
          DARK, torso, at="torso")
    # Half-shell heat shield, scorched, with the glowing rim.
    shield = vm.sphere_patch(0.3, 90, 270, -88, 88, 24, 16, ry=0.345, rz=0.135)
    b.add(vm.moved(shield, tr(0, 0.48, -0.13)), SCORCH, torso, at="torso")
    b.add(vm.moved(vm.sphere_patch(0.29, 90, 270, -86, 86, 24, 16, ry=0.335, rz=0.125), tr(0, 0.48, -0.13)), DARK,
          torso, at="torso")
    b.add(vm.torus(0.295, 0.016, 40, 8), "var:_seam_mat", torso, at="torso",
          local=tr(0, 0.48, -0.135) @ rot(x=90) @ vm.scl(1.0, 1.0, 1.16), ao=False)
    for y in (0.36, 0.6):
        b.add(vm.rbox(0.3, 0.03, 0.02, 0.4), PLATE, torso, at="torso", local=tr(0, y, -0.26))
    # Chute pack (its own pivot): cloth bundle, straps, a pull tab.
    b.add(vm.rbox(0.28, 0.12, 0.18, 0.45, 4), CLOTH, chute, at="_chute")
    for x in (-0.07, 0.07):
        b.add(vm.rbox(0.025, 0.13, 0.19, 0.3), DARK, chute, at="_chute", local=tr(x, 0, 0))
    b.add(vm.rbox(0.05, 0.03, 0.06, 0.4), "var:_seam_mat", chute, at="_chute", local=tr(0, 0.0, 0.1), ao=False)

    # --- arms: sleeves, shoulder plates, forearm guards; piton on the right.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.09, role="hull+ink", glove=PLATE, cuff=DARK, bulk=1.05,
                                     pad=PLATE, pad_size=1.05)
        if name == "arm_l":
            b.add(vm.loft([(-0.32, 0.06, 0.062, 2.6), (-0.4, 0.066, 0.068, 2.6), (-0.5, 0.062, 0.064, 2.6)], 16,
                          cap0=0.0, cap1=0.0), PLATE, fore, at=name)
    b.add(vm.rbox(0.12, 0.21, 0.13, 0.35, 3), PLATE, piton, at="_piton")
    b.add(vm.rbox(0.125, 0.022, 0.135, 0.3), "var:_seam_mat", piton, at="_piton", local=tr(0, 0.06, 0), ao=False)
    for y in (-0.03, -0.07):
        b.add(vm.rbox(0.125, 0.012, 0.135, 0.3), DARK, piton, at="_piton", local=tr(0, y, 0))
    b.add(vm.cylinder(0.04, 0.012, 0.28, 10, 0.004), STEEL, piton, at="_piton", local=tr(0, -0.06, 0.02) @ rot(x=180))
    b.add(vm.band(-0.13, -0.1, 0.045, 0.045, 2.0, 0.01), DARK, piton, at="_piton", local=tr(0, 0, 0.02))

    # --- drop helmet: rounded shell, brow ridge, smoked visor, ember seam.
    b.add(vm.ellipsoid(0.145, 0.14, 0.155, 26, 16), PLATE, head, at="head", local=tr(0, 0.02, -0.01))
    b.add(vm.sphere_patch(0.15, -52, 52, -22, 14, 16, 5, ry=0.145, rz=0.162, center=(0, 0.02, -0.01)), "var:_visor_mat",
          head, at="head", ao=False)
    b.add(vm.tube(kh.rim_loop(0.152, 54, 18, cy=0.018, ry=0.146, rz=0.164), 0.012, 6), DARK, head, at="head")
    b.add(vm.rbox(0.18, 0.022, 0.04, 0.4), "var:_seam_mat", head, at="head", local=tr(0, -0.06, 0.12), ao=False)
    b.add(vm.rbox(0.2, 0.05, 0.06, 0.4), PLATE, head, at="head", local=tr(0, -0.1, 0.09) @ rot(x=-15))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.035, 0.03, 14, 0.008), DARK, head, at="head",
              local=tr(0.14 * sx, 0.0, 0.0) @ rot(z=-90 * sx))
    b.add(vm.tube([(0.0, 0.15, 0.08), (0.0, 0.17, -0.02), (0.0, 0.14, -0.12)], 0.016, 8), DARK, head, at="head")
