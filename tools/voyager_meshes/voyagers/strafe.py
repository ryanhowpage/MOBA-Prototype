"""Strafe, Marksman / Fighter (Drifters): a lean pilot with twin SMGs.

A fitted pressure suit with seam lines, knee pads and flight boots; a
cropped ochre flight jacket with a stand collar, a zip, a glowing hem
stripe and elbow-length sleeves with stripe cuffs; a strap of four spare
mags across the chest; the team belt; magnetic rigs on both thighs with
glowing catches; armored gloves. The head: a balaclava face with a chin
guard, a cropped hair cap, a glowing earpiece and the half-visor (the ammo
digits on it and the muzzle flashes stay the model's own parts). Two compact
SMGs (their own pivots): receiver with a glowing side stripe, rail sight,
pistol grip, fore-grip, vented shroud round the heat-glowing barrel, and a
drop-out mag (its own pivot).
"""

import vm
import vm_figure as F
from vm import Vector, rot, tr

JACKET = "rgb:9A7118"


def smg(b, gun, mag, gname, mname):
    g = b.bone(gun)
    m = b.bone(mag)
    b.add(vm.rbox(0.075, 0.32, 0.1, 0.25, 3), "hull+ink", g, at=gname, local=tr(0, -0.12, 0.03))
    b.add(vm.rbox(0.078, 0.22, 0.016, 0.3), "var:_stripe_mat", g, at=gname, local=tr(0, -0.12, 0.084), ao=False)
    b.add(vm.rbox(0.03, 0.26, 0.02, 0.3), "trim", g, at=gname, local=tr(0, -0.12, 0.09))
    for y in (-0.03, -0.21):
        b.add(vm.rbox(0.028, 0.025, 0.04, 0.3), "trim", g, at=gname, local=tr(0, y, 0.1))
    b.add(vm.rbox(0.055, 0.075, 0.085, 0.3), "trim+ink", g, at=gname, local=tr(0, 0.0, -0.04) @ rot(x=-12))
    b.add(vm.rbox(0.04, 0.05, 0.08, 0.3), "trim+ink", g, at=gname, local=tr(0, -0.22, -0.05))
    shroud = vm.cylinder(0.034, 0.034, 0.12, 14, 0.006)
    b.add(shroud, "trim+ink", g, at=gname, local=tr(0, -0.27, 0.04) @ rot(x=180))
    for k in range(3):
        b.add(vm.rbox(0.072, 0.014, 0.02, 0.3), "rgb:0E0F12", g, at=gname, local=tr(0, -0.3 - k * 0.03, 0.04))
    b.add(vm.cylinder(0.02, 0.02, 0.1, 10, 0.004), "var:_heat_mat", g, at=gname, local=tr(0, -0.33, 0.04) @ rot(x=180),
          ao=False)
    b.add(vm.rbox(0.05, 0.06, 0.16, 0.3), "trim+ink", m, at=mname, local=tr(0, 0, -0.08) @ rot(x=-12))
    b.add(vm.rbox(0.054, 0.018, 0.05, 0.3), "hull", m, at=mname, local=tr(0, 0, -0.15) @ rot(x=-12))


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    b.keep_part("_flash_l")
    b.keep_part("_flash_r")
    for n in b.rig["nodes"]:
        if n.get("role", "").startswith("var:_digit_mat"):
            b.keep_part(n["path"])

    # --- legs: suit with seams and knee pads, thigh rigs, flight boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.92, 0.11, role="hull+ink", boot="trim+ink", boot_top=0.26, toe=1.1,
                             knee_pad="trim+ink", cuff="trim")
        b.add(vm.rbox(0.035, 0.22, 0.13, 0.3), "trim+ink", th, at=name, local=tr(0.07 * side, -0.2, 0.0))
        b.add(vm.rbox(0.038, 0.035, 0.08, 0.3), "var:_stripe_mat", th, at=name, local=tr(0.073 * side, -0.13, 0.0), ao=False)
        b.add(vm.band(-0.1, -0.08, 0.064, 0.068, 2.3, 0.012), "trim", th, at=name)
        b.add(vm.band(-0.3, -0.28, 0.06, 0.064, 2.3, 0.012), "trim", th, at=name)

    # --- torso: suit, team belt, cropped jacket.
    body = F.Section([(0.0, 0.14, 0.095, 2.6), (0.14, 0.142, 0.096, 2.7), (0.3, 0.155, 0.1, 2.9),
                      (0.48, 0.172, 0.108, 3.0), (0.6, 0.17, 0.106, 3.0), (0.67, 0.13, 0.088, 2.6)])
    rule = vm.split(torso, hips, 0.1, 0.12)
    b.add(body.loft(28, cap0=0.4, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.18, 0.225, 0.146, 0.1, 2.8, 0.03), "team", rule, at="torso")
    p, n = body.point(0.0, 0.2, lift=0.02)
    b.add(vm.rbox(0.06, 0.045, 0.02, 0.3), "trim", torso, at="torso", local=F.at_surface(p, n))
    jacket = [(0.4, 0.182, 0.123, 2.9), (0.5, 0.19, 0.126, 3.0), (0.62, 0.188, 0.124, 3.0), (0.68, 0.15, 0.106, 2.6)]
    b.add(vm.loft(jacket, 30, cap0=0.0, cap1=0.3), JACKET + "+ink", torso, at="torso")
    b.add(vm.band(0.39, 0.42, 0.185, 0.125, 2.9, 0.012), "var:_stripe_mat", torso, at="torso", ao=False)
    b.add(vm.band(0.67, 0.74, 0.135, 0.11, 2.4, 0.025), JACKET + "+ink", torso, at="torso")
    pts, nrm = F.Section(jacket).strap(F.polyline((0.02, 0.67), (0.02, 0.41), 6), 0.012, lift=0.004)
    b.add(vm.ribbon(pts, nrm, 0.014, 0.01), "trim", torso, at="torso")
    # Spare mags on a strap.
    sec = F.Section(jacket)
    pts, nrm = sec.strap(F.polyline((0.15, 0.66), (-0.14, 0.41), 9), 0.04, lift=0.008)
    b.add(vm.ribbon(pts, nrm, 0.04, 0.014), "trim+ink", torso, at="torso")
    for i in range(4):
        x = -0.1 + i * 0.065
        y = 0.44 + i * 0.065
        p, n = sec.point(x, y, lift=0.02)
        b.add(vm.rbox(0.045, 0.07, 0.032, 0.3), "hull+ink", torso, at="torso", local=F.at_surface(p, n) @ rot(z=38))

    # --- arms: suit, jacket sleeves to the elbow, armored gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.085, side, role="hull+ink", glove="trim+ink", elbows=False)
        sleeve = [(0.07, 0.06, 0.06, 2.0), (0.0, 0.066, 0.064, 2.2), (-0.16, 0.06, 0.058, 2.2), (-0.25, 0.058, 0.056, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=0.0), JACKET + "+ink", up, at=name)
        b.add(vm.band(-0.26, -0.24, 0.06, 0.058, 2.2, 0.014), "var:_stripe_mat", up, at=name, ao=False)
        b.add(vm.loft([(hy + 0.14, 0.048, 0.048, 2.6), (hy + 0.04, 0.052, 0.05, 2.6)], 14, cap0=0.3, cap1=0.3), "trim+ink",
              fore, at=name)

    # --- head: balaclava face, hair cap, earpiece, chin guard.
    b.add(vm.ellipsoid(0.112, 0.13, 0.12, 24, 14), "hull+ink", head, at="head", local=tr(0, -0.005, 0))
    b.add(vm.ellipsoid(0.02, 0.028, 0.02, 10, 6), "hull", head, at="head", local=tr(0, -0.03, 0.118))
    cap = vm.sphere_patch(0.124, -180, 180, 5, 88, 24, 8, ry=0.12, rz=0.13, center=(0, 0.02, -0.012))
    b.add(cap, "trim+ink", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.02, 0.06, 0.04, 0.3), "trim", head, at="head", local=tr(0.108 * sx, 0.0, 0.03))
    b.add(vm.rbox(0.05, 0.055, 0.035, 0.4), "var:_stripe_mat", head, at="head", local=tr(0.12, -0.01, 0.0), ao=False)
    b.add(vm.tube([(0.12, -0.03, 0.02), (0.1, -0.07, 0.07), (0.06, -0.08, 0.11)], 0.006, 5), "trim", head, at="head")
    b.add(vm.sphere_patch(0.126, -58, 58, -6, 16, 18, 3, ry=0.144, rz=0.134), "var:_visor_mat", head, at="head", ao=False)
    chin = vm.sphere_patch(0.118, -65, 65, -62, -28, 16, 4, ry=0.135, rz=0.128)
    b.add(chin, "hull+ink", head, at="head", local=tr(0, -0.004, 0.006))

    # --- the SMGs.
    smg(b, "_gun_r", "_mag_r", "_gun_r", "_mag_r")
    smg(b, "_gun_l", "_mag_l", "_gun_l", "_mag_l")
