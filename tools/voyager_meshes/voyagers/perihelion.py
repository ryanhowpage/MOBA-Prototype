"""Perihelion, Fighter (Kestrel, Solar Tribe): a sun-grazer pilot.

A scorched copper flight suit with quilted heat panels, a chest harness
around the glowing diamond core, dark heat-shield pauldrons with team rims
and scorch ridges, and three curved back plates with glowing vents that fan
open; heavy armored gauntlets with white-hot knuckle bands; flight boots
with heat cuffs. A rounded pilot helmet with a cracked visor glowing across
the eyes and a breathing grille; behind the head, the broken flare halo of
nine blade-like prongs with a gap at the bottom.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:2A2320"
SCORCH = "rgb:4A3528"
STEEL = "rgb:8C8580"
HOT = "var:_hot"
VENT = "var:_vent"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    halo = b.bone("_halo")
    waist = vm.split(torso, hips, 0.12, 0.12)

    # --- legs: suit legs with quilted thigh panels, boots with heat cuffs.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.96, 0.17, pants="hull+ink", boot=DARK + "+ink", sole="rgb:15110E",
                                knee=0.5, boot_top=0.76, toe=1.45, bulk=1.05, n=2.4, boot_n=3.0,
                                pad=DARK + "+ink", cuff=SCORCH)
        for y in (-0.12, -0.22, -0.32):
            b.add(vm.band(y - 0.008, y + 0.008, 0.093, 0.095, 2.4, 0.01), "trim", thigh, at=name)
        b.add(vm.band(-0.735, -0.7, 0.096, 0.1, 3.0, 0.012), HOT, shin, at=name)

    k.pelvis(b, hips, 0.42, 0.3, role="hull+ink", y0=-0.05, y1=0.18)

    # --- torso: a fitted suit, chest harness and the diamond core.
    tor = [(0.03, 0.22, 0.15, 2.6), (0.16, 0.23, 0.155, 2.8), (0.4, 0.27, 0.165, 3.0), (0.58, 0.28, 0.165, 3.0),
           (0.68, 0.25, 0.155, 2.8), (0.74, 0.14, 0.11, 2.2)]
    b.add(vm.loft(tor, 30, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    for y in (0.28, 0.36):
        b.add(k.seam_ring(tor, y, 30, thick=0.01, height=0.012), "trim", waist, at="torso")
    # Harness: a dark plate round the core with straps to the shoulders.
    p, n = k.surf(tor, 0.0, 0.47, lift=0.004)
    face = k.facing(p, n)
    b.add(vm.slab([(0.0, -0.18), (0.17, 0.0), (0.0, 0.18), (-0.17, 0.0)], 0.03, 0.012), DARK + "+ink", torso,
          at="torso", local=face)
    b.add(vm.slab([(0.0, -0.11), (0.105, 0.0), (0.0, 0.11), (-0.105, 0.0)], 0.03, 0.008), HOT, torso, at="torso",
          local=face @ tr(0, 0, 0.012), ao=False)
    for sx in (-1.0, 1.0):
        pts, nrm = k.curve(tor, 0.12 * sx, 0.17 * sx, 0.56, 0.72, 6, lift=0.018)
        b.add(vm.ribbon(pts, nrm, 0.06, 0.012), DARK, torso, at="torso")
        pts, nrm = k.curve(tor, 0.1 * sx, 0.17 * sx, 0.38, 0.2, 6, lift=0.014)
        b.add(vm.ribbon(pts, nrm, 0.05, 0.012), DARK, torso, at="torso")
    # Belt and buckle.
    b.add(vm.band(0.13, 0.19, 0.24, 0.165, 2.8, 0.03, 30), DARK + "+ink", waist, at="torso")
    b.add(vm.rbox(0.08, 0.06, 0.025, 0.3), STEEL, torso, at="torso", local=tr(0, 0.16, 0.17))
    # Heat-shield pauldrons: dark domes with scorch ridges and team rims.
    for sx in (-1.0, 1.0):
        place = tr(0.36 * sx, 0.68, 0)
        b.add(vm.ellipsoid(0.21, 0.15, 0.21, 24, 12), "trim+ink", torso, at="torso", local=place)
        b.add(vm.torus(0.19, 0.022, 32, 8, 0.6), "team", torso, at="torso", local=place @ tr(0, -0.04, 0))
        for y, r in ((0.06, 0.17), (0.11, 0.12)):
            b.add(vm.torus(r, 0.012, 28, 6, 0.8), SCORCH, torso, at="torso", local=place @ tr(0, y, 0))
    # Neck seal.
    b.add(vm.band(0.7, 0.78, 0.13, 0.11, 2.4, 0.025), DARK + "+ink", torso, at="torso")

    # --- back plates: curved shields with glowing vents, each on its pivot.
    for i in range(3):
        name = "_plates[%d]" % i
        pb = b.bone(name)
        plate = vm.deform(vm.rbox(0.145, 0.44, 0.03, 0.3), lambda co: Vector((co.x, co.y, co.z - 1.6 * co.x * co.x)))
        b.add(plate, "hull+ink", pb, at=name, local=tr(0, -0.2, 0))
        b.add(vm.rbox(0.1, 0.32, 0.012, 0.3), VENT, pb, at=name, local=tr(0, -0.2, -0.02), ao=False)
        for y in (-0.1, -0.2, -0.3):
            b.add(vm.rbox(0.11, 0.012, 0.016, 0.3), DARK, pb, at=name, local=tr(0, y, -0.026))
        b.add(vm.cylinder(0.022, 0.022, 0.12, 10, 0.004), STEEL, pb, at=name, local=tr(-0.06, 0.0, 0.0) @ rot(z=-90))

    # --- arms: suit sleeves, heavy gauntlets with hot knuckles.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.62, 0.14, sleeve="hull+ink", elbow=0.48, bulk=1.05, end=0.7)
        b.add(vm.ellipsoid(0.06, 0.055, 0.05, 12, 6), DARK, er, at=name, local=tr(0, -0.3, -0.045))
        hy = k.hand_y(b, name, hand)
        g = [(hy + 0.2, 0.08, 0.08, 2.8), (hy + 0.12, 0.11, 0.11, 3.2), (hy - 0.02, 0.115, 0.115, 3.4),
             (hy - 0.1, 0.11, 0.11, 3.2), (hy - 0.15, 0.09, 0.09, 2.8)]
        b.add(vm.loft(g, 22, cap0=None, cap1=0.3), "trim+ink", fore, at=name)
        b.add(vm.band(hy - 0.12, hy - 0.07, 0.118, 0.118, 3.4, 0.02), HOT, fore, at=name)
        for kk in range(4):
            b.add(vm.ellipsoid(0.025, 0.02, 0.025, 8, 6), HOT, fore, at=name,
                  local=tr(-0.06 + kk * 0.04, hy - 0.13, 0.085), ao=False)
        b.add(vm.band(hy + 0.06, hy + 0.09, 0.12, 0.12, 3.4, 0.012), SCORCH, fore, at=name)

    # --- head: helmet, cracked visor, breathing grille.
    b.add(vm.ellipsoid(0.15, 0.155, 0.155, 26, 14), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.158, -62, 62, -6, 14, 18, 3, center=(0, 0.02, 0.0)), DARK, head, at="head")
    b.add(vm.sphere_patch(0.161, -56, 56, -1, 9, 18, 2, center=(0, 0.02, 0.0)), "core", head, at="head", ao=False)
    crack = [(0.035, 0.07, 0.15), (0.05, 0.03, 0.158), (0.042, 0.0, 0.16), (0.06, -0.03, 0.15)]
    b.add(vm.tube(crack, 0.008, 6), DARK, head, at="head")
    b.add(vm.rbox(0.09, 0.06, 0.04, 0.4), DARK + "+ink", head, at="head", local=tr(0, -0.08, 0.14) @ rot(x=20))
    for kk in range(3):
        b.add(vm.rbox(0.06, 0.008, 0.012, 0.3), STEEL, head, at="head", local=tr(0, -0.1 + kk * 0.018, 0.158) @ rot(x=20))
    b.add(vm.band(0.07, 0.1, 0.152, 0.152, 2.0, 0.012), SCORCH, head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.04, 0.025, 14, 0.006), DARK, head, at="head", local=tr(0.15 * sx, 0.0, 0.0) @ rot(z=-90 * sx))

    # --- the broken flare halo: nine tapered blades, a gap at the bottom.
    for i in range(9):
        a = -math.pi * 0.75 + i * math.pi * 1.5 / 8.0
        length = 0.16 + (i % 2) * 0.12
        blade = vm.slab([(-0.04, -length * 0.5), (0.04, -length * 0.5), (0.012, length * 0.5), (-0.012, length * 0.5)],
                        0.025, 0.006)
        b.add(blade, HOT, halo, at="_halo",
              local=tr(math.sin(a) * 0.3, math.cos(a) * 0.3, 0) @ rot(z=-math.degrees(a)), ao=False)
