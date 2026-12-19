"""Stowaway, Assassin (Drifters): a small hooded scavenger.

A patchwork suit of faded purple and grey panels sewn on with glowing
magenta stitches; a deep hood pulled forward with a stiff peak, a dark face
and the two magenta eye-lights; a hood drape over the shoulders; a
cargo-strap harness across the chest with a buckle and the team band at the
waist; grey shoulder caps and mag-grip gloves with glowing palm pads; on her
back two crossed knife sheaths over a small patched cargo pack; soft
wrapped boots with patched toes. A hooked knife in each hand (their own
pivots): wrapped grip, a silver blade with a glowing edge and hook.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

GREY = "rgb:6B6B75"
FADED = "rgb:614570"
SILVER = "rgb:C7C2D1+metal"
THREAD = "var:_thread_mat"
PAD = "var:_pad_mat"


def stitches(b, bone, at, pts, nrm, every=2):
    """Short glowing stitch dashes across a seam line."""
    for i in range(0, len(pts), every):
        b.add(vm.rbox(0.008, 0.026, 0.01, 0.3), THREAD, bone, at=at, local=F.at_surface(pts[i], nrm[i]), ao=False)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")

    # --- legs: suit, wrapped soft boots with patched toes.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.78, 0.11, role="hull+ink", boot=GREY + "+ink", boot_top=0.24, boot_w=1.2,
                             toe=1.05)
        F.wraps(b, "trim", sh, name, -0.74, -0.6, 0.074, 0.076, count=3, thick=0.012)
        b.add(vm.sphere_patch(0.07, -60, 60, -50, 30, 10, 6, ry=0.04, rz=0.12, center=(0, -0.74, 0.05)), FADED, sh, at=name)
        if side > 0:
            b.add(vm.sphere_patch(0.068, -50, 50, -50, 50, 10, 6, ry=0.08, rz=0.072), FADED, th, at=name,
                  local=tr(0, -0.2, 0.004))

    # --- torso: suit, patches, stitches, harness, team band.
    body = F.Section([(0.0, 0.13, 0.092, 2.6), (0.12, 0.135, 0.095, 2.7), (0.28, 0.15, 0.1, 2.8),
                      (0.44, 0.165, 0.105, 3.0), (0.54, 0.16, 0.1, 2.9), (0.61, 0.11, 0.08, 2.5)])
    rule = vm.split(torso, hips, 0.1, 0.12)
    b.add(body.loft(28, cap0=0.4, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.16, 0.2, 0.142, 0.1, 2.75, 0.03), "team", rule, at="torso")
    # Patches.
    for (x, y, w, h, tilt, role) in ((-0.07, 0.46, 0.15, 0.15, 6, GREY), (0.08, 0.34, 0.12, 0.11, -8, FADED),
                                     (0.1, 0.5, 0.08, 0.08, 12, GREY)):
        p, n = body.point(x, y, lift=0.004)
        patch = vm.rbox(w, h, 0.02, 0.25)
        patch = vm.deform(patch, lambda co, x=x: Vector((co.x, co.y, co.z - 2.0 * co.x * co.x)))
        b.add(patch, role + "+ink", torso, at="torso", local=F.at_surface(p, n) @ rot(z=tilt))
    pts, nrm = body.strap(F.polyline((0.005, 0.53), (0.01, 0.35), 8), 0.01, lift=0.01)
    stitches(b, torso, "torso", pts, [Vector((0, 0, 1))] * len(pts), 1)
    pts, nrm = body.strap(F.polyline((-0.15, 0.39), (0.0, 0.39), 6), 0.01, lift=0.01)
    for p in pts:
        b.add(vm.rbox(0.026, 0.008, 0.01, 0.3), THREAD, torso, at="torso", local=tr(*p), ao=False)
    # Harness strap and buckle.
    pts, nrm = body.strap(F.polyline((0.14, 0.57), (-0.13, 0.2), 9), 0.05, lift=0.014)
    b.add(vm.ribbon(pts, nrm, 0.05, 0.016), "trim+ink", torso, at="torso")
    p, n = body.point(0.0, 0.4, lift=0.026)
    b.add(vm.rbox(0.06, 0.06, 0.02, 0.3), GREY, torso, at="torso", local=F.at_surface(p, n) @ rot(z=36))
    # Hood drape over the shoulders.
    drape = [(0.66, 0.1, 0.085, 2.2), (0.6, 0.19, 0.12, 2.4), (0.53, 0.21, 0.135, 2.5)]
    b.add(F.fold_loft(drape, 30, folds=7, depth=0.008, cap0=None, cap1=0.0), FADED + "+ink", torso, at="torso")
    # Back: crossed sheaths over a patched cargo pack.
    b.add(vm.rbox(0.18, 0.16, 0.08, 0.3), GREY + "+ink", torso, at="torso", local=tr(0, 0.3, -0.14))
    b.add(vm.rbox(0.19, 0.05, 0.085, 0.3), "trim", torso, at="torso", local=tr(0, 0.36, -0.14))
    for k in range(4):
        b.add(vm.rbox(0.01, 0.024, 0.012, 0.3), THREAD, torso, at="torso", local=tr(0.03, 0.25 + k * 0.03, -0.185), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.05, 0.34, 0.035, 0.4), "trim+ink", torso, at="torso", local=tr(0, 0.44, -0.12) @ rot(z=35 * sx))
        b.add(vm.cylinder(0.016, 0.016, 0.08, 8, 0.004), "trim", torso, at="torso",
              local=tr(0, 0.44, -0.12) @ rot(z=35 * sx) @ tr(0, 0.17, 0))

    # --- arms: suit, grey shoulder caps, mag-grip gloves with pads.
    fores = {}
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = fores[name] = F.arm(b, name, hand, 0.08, side, role="hull+ink", glove="trim+ink", shoulder=GREY + "+ink",
                                    cuff=GREY)
        b.add(vm.rbox(0.07, 0.016, 0.07, 0.3), PAD, fore, at=name, local=tr(0, hy - 0.035, 0.025), ao=False)
    # Hook knives (their own pivots, along -Y), weighted to their forearms
    # (the pivots never move on their own) so they stay in the hands.
    for name, arm in (("_knife_l", "arm_l"), ("_knife_r", "arm_r")):
        k = fores[arm][1]
        s = 1.25
        b.add(vm.cylinder(0.017, 0.019, 0.125, 10, 0.004), "trim+ink", k, at=name, local=tr(0, -0.125, 0))
        for j in range(3):
            b.add(vm.torus(0.019, 0.005, 10, 5), GREY, k, at=name, local=tr(0, -0.03 - j * 0.035, 0))
        b.add(vm.rbox(0.05, 0.02, 0.06, 0.3), GREY, k, at=name, local=tr(0, -0.13, 0.0))
        blade = vm.slab([(-0.03, 0.0), (0.035, 0.0), (0.04, -0.2), (0.055, -0.28), (0.02, -0.3), (0.0, -0.22), (-0.028, -0.12)],
                        0.018, 0.004)
        b.add(blade, SILVER + "+ink", k, at=name, local=tr(0, -0.13, 0) @ rot(y=-90))
        edge = vm.slab([(0.035, 0.0), (0.044, 0.0), (0.049, -0.2), (0.064, -0.285), (0.055, -0.28), (0.04, -0.2)], 0.02, 0.003)
        b.add(edge, PAD, k, at=name, local=tr(0, -0.13, 0) @ rot(y=-90), ao=False)

    # --- hood: deep cowl, stiff peak, rim, dark face, eyes.
    b.add(vm.ellipsoid(0.16, 0.165, 0.165, 24, 14), FADED + "+ink", head, at="head", local=tr(0, 0.02, -0.04))
    peak = [(0.04, 0.13, 0.13, 2.0, 0.0, -0.1), (0.1, 0.08, 0.08, 2.0, 0.0, -0.16), (0.13, 0.012, 0.015, 2.0, 0.0, -0.22)]
    b.add(vm.loft(peak, 16, cap0=None, cap1=0.5), FADED + "+ink", head, at="head")
    b.add(vm.torus(0.115, 0.032, 24, 8, 1.0), FADED + "+ink", head, at="head",
          local=tr(0, 0.0, 0.085) @ rot(x=90) @ vm.scl(1.0, 1.0, 1.15))
    b.add(vm.ellipsoid(0.1, 0.11, 0.07, 18, 10), "trim", head, at="head", local=tr(0, -0.01, 0.06), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.024, 0.017, 0.012, 10, 6), "var:_eye_mat", head, at="head", local=tr(0.042 * sx, 0.0, 0.125),
              ao=False)
