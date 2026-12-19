"""Zerus, Mage / Assassin (Drifters): a lean skimmer pilot.

The pressure suit both forms share, in sun-worn khaki canvas: a fitted
suit with seam lines, rust patches (chest, back, left thigh, right arm),
the black harness strap and the team belt; tall black pilot boots with
buckles; gloves; a canvas pilot hood with ear flaps, the lilac goggle visor
(the model's own glass) and the scoop-intake mask: a black snout with a
ribbed hose and the glowing intake ring. Everything of the two forms (the
Shroud haze coat, sleeves, hood and puffs; the Condensed plates, cracks and
glass blades; the burst ring) stays the model's own parts, since the form
swap scales, hides and shatters them piece by piece.
"""

import vm
import vm_figure as F
from vm import Vector, rot, tr


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    # Both forms, the burst and the haze puffs stay as they are.
    roots = [b.joints[k] for k in b.joints if k.startswith("_s_roots") or k.startswith("_c_roots")]
    roots.append(b.joints["_burst"])
    for n in b.rig["nodes"]:
        p = n["path"]
        if not n["class"].startswith("Mesh"):
            continue
        under = any(p.startswith(r + "/") for r in roots)
        if under or n.get("role", "").startswith("var:_haze"):
            b.keep_part(p)
    # The goggle visor: the lilac glass box on the head.
    for n in b.rig["nodes"]:
        p = n["path"]
        aabb = n.get("aabb", [0] * 6)
        if p.startswith(b.joints["head"] + "/") and p.count("/") == 3 and abs(aabb[3] - 0.2) < 0.01 and abs(aabb[4] - 0.045) < 0.01:
            b.keep_part(p)

    # --- legs: canvas suit, rust patch on the left thigh, tall boots. No knee
    # joints: the rig rests in the Shroud hover, so its floor sits a hand-width
    # up and a knee would fold whenever he bobs or lands (the parts had none).
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.95, 0.11, role="hull+ink", boot="trim+ink", boot_top=0.36, toe=1.1,
                             cuff="trim", knees=False)
        b.add(vm.band(-0.32, -0.3, 0.064, 0.068, 2.3, 0.01), "trim", th, at=name)
        for k in range(2):
            b.add(vm.band(-0.84 + k * 0.1, -0.82 + k * 0.1, 0.07, 0.074, 2.3, 0.012), "rgb:5A4A3A", sh, at=name)
            b.add(vm.rbox(0.03, 0.03, 0.02, 0.3), "rgb:C9B48A+metal", sh, at=name, local=tr(0.066 * side, -0.83 + k * 0.1, 0.02))
        if side > 0:
            patch = vm.sphere_patch(0.068, -60, 60, -45, 45, 12, 8, ry=0.07, rz=0.072)
            b.add(patch, "paint2+ink", th, at=name, local=tr(0, -0.3, 0.0) @ rot(z=10))

    # --- torso: canvas suit, patches, harness, team belt.
    body = F.Section([(0.0, 0.14, 0.09, 2.6), (0.14, 0.142, 0.092, 2.7), (0.3, 0.156, 0.097, 2.9),
                      (0.48, 0.172, 0.104, 3.0), (0.6, 0.17, 0.102, 3.0), (0.68, 0.13, 0.085, 2.6)])
    rule = vm.split(torso, hips, 0.1, 0.12)
    b.add(body.loft(28, cap0=0.4, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.18, 0.225, 0.146, 0.096, 2.8, 0.03), "team", rule, at="torso")
    for (x, y, w, h, tilt, back) in ((0.08, 0.5, 0.11, 0.1, 12, False), (-0.1, 0.33, 0.08, 0.07, -8, False),
                                     (-0.06, 0.55, 0.13, 0.11, 6, True)):
        p, n = body.point(x, y, lift=0.004, back=back)
        patch = vm.rbox(w, h, 0.018, 0.25)
        patch = vm.deform(patch, lambda co: Vector((co.x, co.y, co.z - 2.0 * co.x * co.x)))
        m = F.at_surface(p, n) @ rot(z=tilt)
        b.add(patch, "paint2+ink", torso, at="torso", local=m)
        for k in range(4):
            b.add(vm.rbox(0.006, 0.02, 0.008, 0.3), "trim", torso, at="torso",
                  local=m @ tr(-w * 0.5 + 0.01, -h * 0.35 + k * h * 0.23, 0.01))
    # Seam lines down the sides.
    for sx in (-1.0, 1.0):
        pts = []
        nrm = []
        for k in range(6):
            y = vm.lerp(0.62, 0.24, k / 5.0)
            p, n = body.side_point(sx, y, frac=0.995, lift=0.002)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.014, 0.008), "trim", torso, at="torso")
    # Harness strap from the left shoulder, front and back.
    for back in (False, True):
        pts, nrm = body.strap(F.polyline((0.12, 0.66), (-0.13, 0.2), 9), 0.05, lift=0.012, back=back)
        b.add(vm.ribbon(pts, nrm, 0.05, 0.014), "trim+ink", torso, at="torso")
    p, n = body.point(0.0, 0.43, lift=0.026)
    b.add(vm.rbox(0.055, 0.055, 0.02, 0.3), "rgb:C9B48A+metal", torso, at="torso", local=F.at_surface(p, n) @ rot(z=-18))
    # Collar ring the hood seals to.
    b.add(vm.torus(0.09, 0.024, 24, 8, 0.9), "trim+ink", torso, at="torso", local=tr(0, 0.69, 0))

    # --- arms: canvas sleeves, rust patch on the right arm, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.08, side, role="hull+ink", glove="trim+ink", cuff="trim", elbows=False)
        if name == "arm_r":
            patch = vm.sphere_patch(0.05, -70, 70, -60, 60, 12, 8, ry=0.06, rz=0.05)
            b.add(patch, "paint2+ink", up, at=name, local=tr(0, -0.2, 0.0) @ rot(z=-6))

    # --- head: canvas hood with ear flaps, scoop-intake mask.
    b.add(vm.ellipsoid(0.13, 0.142, 0.124, 24, 14), "hull+ink", head, at="head", local=tr(0, 0.0, -0.01))
    for sx in (-1.0, 1.0):
        flap = vm.rbox(0.03, 0.1, 0.08, 0.45)
        b.add(flap, "hull+ink", head, at="head", local=tr(0.125 * sx, -0.04, -0.01) @ rot(z=6 * sx))
        b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 5), "trim", head, at="head", local=tr(0.142 * sx, -0.06, -0.01))
    b.add(vm.band(0.02, 0.06, 0.136, 0.14, 2.2, 0.012), "trim", head, at="head")
    snout = [(0.0, 0.07, 0.065, 2.2), (0.05, 0.065, 0.06, 2.2), (0.1, 0.052, 0.05, 2.0)]
    b.add(vm.loft(snout, 18, cap0=None, cap1=None), "trim+ink", head, at="head", local=tr(0, -0.045, 0.08) @ rot(x=90))
    for k in range(3):
        b.add(vm.torus(0.062 - k * 0.005, 0.009, 18, 5), "rgb:3A3530", head, at="head",
              local=tr(0, -0.045, 0.11 + k * 0.022) @ rot(x=90))
    b.add(vm.torus(0.048, 0.01, 20, 6), "core", head, at="head", local=tr(0, -0.045, 0.172) @ rot(x=90), ao=False)
    b.add(vm.cylinder(0.04, 0.04, 0.01, 18, 0.003), "rgb:120F16", head, at="head",
          local=tr(0, -0.045, 0.17) @ rot(x=90))
    hose = [(0.05, -0.08, 0.13), (0.11, -0.13, 0.08), (0.14, -0.2, -0.02), (0.13, -0.26, -0.08)]
    b.add(vm.tube(hose, 0.018, 8), "trim", head, at="head")
