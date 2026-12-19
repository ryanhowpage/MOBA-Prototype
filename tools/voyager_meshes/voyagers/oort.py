"""Oort, Warden (Drifters): an ice-hauler from the cold edge of the system.

A broad frame in a quilted hauling parka: puffy quilt ridges, toggle clasps
down the front, the team band, a dark hem skirt with a frost fur edge;
crystal clusters on both shoulders; the thick frost collar (it spins) hung
with icicles; a domed helmet with a brim ring, side vents, the pale visor
and a crest of four icicles. On her back, the tow-ring harness: straps over
the shoulders to a clamp, the ring itself, two frozen chains. Quilted
trousers, big fur-cuffed frost boots, a frost mitt on the left hand, and
the great crystal gauntlet on the right with its glowing core.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

FROST = "rgb:D3DDE4"
FUR = "rgb:EEF3F6"
ICE = "rgb:BFE4F4"
SOLE = "rgb:2A3038"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    collar = b.bone("_collar")
    ring = b.bone("_ring")

    # --- legs: quilted trousers, big frost boots with fur cuffs.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.92, 0.19, role="hull+ink", boot=FROST + "+ink", sole=SOLE, boot_top=0.24,
                             boot_w=1.12, toe=1.0, segs=20)
        for y in (-0.2, -0.32, -0.58):
            b.add(vm.torus(0.1 if y > -0.4 else 0.092, 0.014, 22, 6), "hull", knee, at=name, local=tr(0, y, 0.004))
        b.add(vm.torus(0.128, 0.034, 24, 8, 0.9), FUR + "+ink", sh, at=name, local=tr(0, -0.7, 0.0))
        for k in range(2):
            b.add(vm.rbox(0.16, 0.022, 0.03, 0.4), "trim", sh, at=name, local=tr(0, -0.86 + k * 0.06, 0.17 - k * 0.03))

    # --- parka: a long body flaring over the hips to a dark hem skirt.
    body = F.Section([(-0.08, 0.31, 0.215, 2.6), (0.04, 0.3, 0.205, 2.7), (0.16, 0.285, 0.19, 2.9),
                      (0.36, 0.295, 0.19, 3.1), (0.58, 0.3, 0.19, 3.1), (0.7, 0.27, 0.175, 2.9), (0.77, 0.17, 0.13, 2.4)])
    rule = vm.split(torso, hips, 0.14, 0.16)
    b.add(body.loft(34, cap0=None, cap1=0.3), "hull+ink", rule, at="torso")
    skirt = [(0.18, 0.29, 0.195, 2.8), (0.04, 0.305, 0.21, 2.7), (-0.1, 0.325, 0.225, 2.6)]
    b.add(F.fold_loft(skirt, 34, folds=10, depth=0.008, cap0=None, cap1=0.0), "trim+ink", rule, at="torso")
    b.add(vm.torus(0.27, 0.035, 34, 8, 0.8), FUR + "+ink", hips, at="torso", local=tr(0, -0.1, 0) @ vm.scl(1.2, 1, 0.83))
    # Quilt ridges and the team band.
    for y in (0.36, 0.48, 0.6):
        rx, rz, n, cz = body.at(y)
        b.add(vm.band(y - 0.018, y + 0.018, rx + 0.012, rz + 0.012, n, 0.03, 34), "trim", torso, at="torso")
    b.add(vm.band(0.2, 0.26, 0.296, 0.2, 2.9, 0.035, 34), "team", rule, at="torso")
    # Front placket and three toggle clasps.
    pts, nrm = body.strap(F.polyline((0.0, 0.74), (0.0, -0.06), 10), 0.04, lift=0.006)
    b.add(vm.ribbon(pts, nrm, 0.05, 0.014), "trim", rule, at="torso")
    for y in (0.42, 0.54, 0.66):
        p, n = body.point(0.0, y, lift=0.026)
        m = F.at_surface(p, n)
        b.add(vm.cylinder(0.018, 0.018, 0.11, 10, 0.006), "tint", torso, at="torso", local=m @ rot(z=90) @ tr(0, -0.055, 0))
        b.add(vm.torus(0.022, 0.006, 12, 5), "trim", torso, at="torso", local=m @ rot(x=90) @ tr(0, 0, 0))
    # Pockets.
    for sx in (-1.0, 1.0):
        p, n = body.point(0.17 * sx, 0.06, lift=0.006)
        F.pouch(b, "trim+ink", hips, "torso", p, n, 0.14, 0.11, 0.04, flap="hull")
    # Crystal clusters on both shoulders.
    for sx in (-1.0, 1.0):
        for k, (dx, dz, ln, tilt) in enumerate(((0.0, 0.0, 0.22, 20), (0.06, 0.07, 0.15, 38), (0.05, -0.07, 0.13, 32))):
            spike = vm.loft([(0.0, 0.05, 0.045, 2.0), (ln * 0.6, 0.04, 0.036, 2.0), (ln, 0.004, 0.004, 2.0)], 6, cap0=0.0, cap1=0.0)
            b.add(spike, ICE + "+ink", torso, at="torso",
                  local=tr(sx * (0.27 + dx), 0.7, dz) @ rot(z=-tilt * sx, x=dz * 200))

    # --- the frost collar (spins) with icicles.
    b.add(vm.torus(0.24, 0.085, 32, 12, 0.95), FUR + "+ink", collar, at="_collar")
    for k in range(10):
        a = 2.0 * math.pi * k / 10
        ln = 0.13 if k % 2 else 0.09
        ic = vm.loft([(0.0, 0.03, 0.026, 2.0), (-ln * 0.6, 0.02, 0.018, 2.0), (-ln, 0.003, 0.003, 2.0)], 6, cap0=0.0, cap1=0.0)
        b.add(ic, ICE, collar, at="_collar", local=tr(0.29 * math.sin(a), -0.05, 0.27 * math.cos(a)))

    # --- helmet: dome, brim ring, visor, side vents.
    b.add(vm.ellipsoid(0.185, 0.19, 0.19, 28, 18), "hull+ink", head, at="head")
    b.add(vm.torus(0.18, 0.024, 30, 8), "trim+ink", head, at="head", local=tr(0, -0.07, 0.005))
    b.add(vm.sphere_patch(0.193, -52, 52, -12, 16, 18, 4), "var:_visor_mat", head, at="head", ao=False)
    vr = []
    for k in range(29):
        a = 2.0 * math.pi * k / 28
        yaw = math.radians(55 * math.cos(a))
        pitch = math.radians(2 + 16 * math.sin(a))
        vr.append((0.196 * math.cos(pitch) * math.sin(yaw), 0.196 * math.sin(pitch), 0.196 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(vr, 0.012, 6), "trim", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.055, 0.05, 0.04, 16, 0.008), FROST + "+ink", head, at="head",
              local=tr(0.175 * sx, 0.0, -0.02) @ rot(z=-90 * sx))
        for k in range(3):
            b.add(vm.rbox(0.008, 0.07, 0.012, 0.3), "trim", head, at="head",
                  local=tr(0.218 * sx, 0.0, -0.045 + k * 0.025))
    # Crest: four icicles riding their own pivots.
    for i in range(4):
        name = "_crest[%d]" % i
        c = b.bone(name)
        ln = 0.18 if i % 2 == 0 else 0.24
        ic = vm.loft([(-0.04, 0.03, 0.04, 2.0), (ln * 0.55, 0.024, 0.032, 2.0), (ln, 0.003, 0.003, 2.0)], 6, cap0=0.4, cap1=0.0)
        b.add(ic, ICE + "+ink", c, at=name, local=rot(x=-10 - i * 8))

    # --- tow-ring harness on the back.
    for sx in (-1.0, 1.0):
        pts, nrm = body.strap([(0.15 * sx, 0.74), (0.12 * sx, 0.6), (0.07 * sx, 0.5)], 0.05, lift=0.01, back=True)
        b.add(vm.ribbon(pts, nrm, 0.055, 0.016), "trim+ink", torso, at="torso")
        pts, nrm = body.strap([(0.16 * sx, 0.74), (0.18 * sx, 0.6), (0.2 * sx, 0.46)], 0.05, lift=0.01)
        b.add(vm.ribbon(pts, nrm, 0.055, 0.016), "trim+ink", torso, at="torso")
    b.add(vm.torus(0.265, 0.028, 40, 10), "tint", ring, at="_ring", local=rot(x=90))
    b.add(vm.rbox(0.09, 0.09, 0.1, 0.3), "trim+ink", ring, at="_ring", local=tr(0, 0, 0.05))
    b.add(vm.rbox(0.1, 0.04, 0.07, 0.3), FROST, ring, at="_ring", local=tr(0, -0.265, 0))
    for i in range(2):
        name = "_chains[%d]" % i
        ch = b.bone(name)
        for k in range(3):
            b.add(vm.torus(0.03, 0.01, 12, 6, 1.0), ICE + "+ink", ch, at=name,
                  local=tr(0, -k * 0.07, 0) @ rot(z=90) @ rot(x=90 * (k % 2)) @ vm.scl(1, 1, 1.5))

    # --- arms: quilted sleeves, frost mitt on the left, crystal gauntlet on the right.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        hy = F.hand_y(b, name, hand)
        ey = hy * 0.48
        up, fore = b.arm(name, ey)
        elbow = vm.split(up, fore, ey, 0.12)
        sleeve = [(0.08, 0.095, 0.095, 2.0), (0.0, 0.112, 0.108, 2.2), (-0.2, 0.1, 0.098, 2.2), (ey, 0.092, 0.09, 2.2),
                  (hy + 0.12, 0.09, 0.088, 2.2), (hy + 0.05, 0.096, 0.094, 2.2)]
        b.add(vm.loft(sleeve, 18, cap0=0.8, cap1=0.0), "hull+ink", elbow, at=name)
        for y in (-0.12, ey - 0.12):
            b.add(vm.torus(0.102 if y > ey else 0.092, 0.013, 20, 6), "hull", elbow, at=name, local=tr(0, y, 0))
        b.add(vm.torus(0.095, 0.03, 22, 8), FUR + "+ink", fore, at=name, local=tr(0, hy + 0.05, 0))
        if name == "arm_l":
            mitt = [(hy + 0.06, 0.07, 0.07, 2.4), (hy - 0.02, 0.09, 0.085, 2.6), (hy - 0.11, 0.075, 0.07, 2.6)]
            b.add(vm.loft(mitt, 16, cap0=None, cap1=0.6), FROST + "+ink", fore, at=name)
            b.add(vm.loft([(0.0, 0.03, 0.03, 2.0), (-0.07, 0.026, 0.026, 2.0)], 10, cap0=0.5, cap1=0.8), FROST, fore,
                  at=name, local=tr(-0.07, hy - 0.01, 0.04) @ rot(z=-30, x=-20))
        else:
            b.add(vm.loft([(hy + 0.2, 0.1, 0.1, 3.0), (hy + 0.06, 0.112, 0.11, 3.0)], 16, cap0=0.3, cap1=0.3), "trim+ink",
                  fore, at=name)
    # The gauntlet crystal, a faceted block, two spikes, the core. Built in its
    # pivot's space but weighted to the right forearm (the pivot never moves on
    # its own), so it stays on the fist as the elbow bends.
    gaunt = fore
    block = vm.ellipsoid(0.13, 0.12, 0.13, 6, 6)
    b.add(block, "var:_gauntlet_mat", gaunt, at="_gauntlet", local=tr(0, -0.07, 0) @ rot(y=30), ao=False)
    for (x, z, ln, tz) in ((0.07, 0.03, 0.27, 15), (-0.06, -0.02, 0.23, -12), (0.0, 0.07, 0.2, 4)):
        sp = vm.loft([(0.0, 0.05, 0.05, 2.0), (-ln * 0.5, 0.04, 0.04, 2.0), (-ln, 0.004, 0.004, 2.0)], 5, cap0=0.0, cap1=0.0)
        b.add(sp, "var:_gauntlet_mat", gaunt, at="_gauntlet", local=tr(x, -0.1, z) @ rot(z=tz), ao=False)
    b.add(vm.ellipsoid(0.055, 0.055, 0.055, 14, 10), "core", gaunt, at="_gauntlet", local=tr(0, -0.07, 0.1), ao=False)
