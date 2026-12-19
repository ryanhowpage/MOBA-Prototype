"""Crucible, Warden (Kestrel foundry crew): a heavy foundry worker.

Furnace plate that has half melted: a bronze breastplate and pauldrons with
drips running off their edges and glowing cracks; the chest furnace grille
(three glowing bars in a dark riveted frame); the team belt and a heavy
leather foundry apron to the knees; armored legs and thick boots; a bucket
helm with a slit visor, a brow band and a leather neck guard. Her hands are
the ladles: deep bronze bowls with a thick rim, a pour spout and molten
metal inside, on gauntlets. The violet glass ring stays as it is.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr
from voyagers import kestrel_kit as kk

HIP = 0.95
LEATHER = "rgb:4A3326"
DARK = "rgb:231E1B"


def drip(b, bone, at, place, length, r=0.022, role="hull+ink"):
    """A melted drip hanging from a plate edge (down local -Y)."""
    rings = [(0.0, r, r, 2.0), (-length * 0.5, r * 0.75, r * 0.8, 2.0), (-length * 0.85, r * 0.9, r * 0.95, 2.0),
             (-length, r * 0.6, r * 0.6, 2.0)]
    b.add(vm.loft(rings, 10, cap0=0.4, cap1=0.9), role, bone, at=at, local=place)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    kk.keep_under(b, "_ring")

    # --- legs: armored legs, knee cops, thick boots.
    lg = kk.legs(b, HIP, 0.21, role="hull+ink", boot="trim+ink", bulk=1.05, boot_top=0.3, toe=1.05)
    thigh_l, shin_l, _ = lg["leg_l"]
    thigh_r, shin_r, _ = lg["leg_r"]
    for name, (thigh, shin, knee) in lg.items():
        b.add(vm.ellipsoid(0.09, 0.1, 0.055, 14, 8), "hull+ink+metal", knee, at=name, local=tr(0, -0.47, 0.1))
        b.add(vm.band(-0.62, -0.58, 0.12, 0.124, 2.4, 0.014), DARK, shin, at=name)
        b.add(vm.band(-0.25, -0.21, 0.122, 0.126, 2.4, 0.014), DARK, thigh, at=name)

    # --- pelvis and torso.
    b.add(vm.loft([(-0.12, 0.24, 0.17, 2.8), (0.0, 0.28, 0.2, 3.0), (0.12, 0.29, 0.2, 3.0)], 24, cap0=0.4, cap1=None),
          DARK + "+ink", hips, at="hips")
    rings = [(0.06, 0.28, 0.19, 3.0), (0.2, 0.3, 0.2, 3.0), (0.4, 0.34, 0.215, 3.2), (0.58, 0.35, 0.22, 3.2),
             (0.68, 0.32, 0.205, 3.0), (0.73, 0.24, 0.17, 2.6)]
    body = vm.split(torso, hips, 0.12, 0.14)
    b.add(vm.loft(rings, 30, cap0=None, cap1=0.12), "trim+ink", body, at="torso")
    # Breastplate, its lower edge melted into drips.
    chest = [(0.34, 0.3, 0.06, 3.0, 0.0, 0.17), (0.46, 0.33, 0.07, 3.0, 0.0, 0.185), (0.62, 0.33, 0.07, 3.0, 0.0, 0.18),
             (0.74, 0.27, 0.06, 3.0, 0.0, 0.16)]
    b.add(vm.loft(chest, 26, cap0=0.25, cap1=0.25), "hull+ink+metal", torso, at="torso")
    back = [(0.36, 0.3, 0.06, 3.0, 0.0, -0.16), (0.7, 0.3, 0.06, 3.0, 0.0, -0.16)]
    b.add(vm.loft(back, 26, cap0=0.25, cap1=0.25), "hull+ink+metal", torso, at="torso")
    for k, (x, ln) in enumerate(((-0.22, 0.1), (-0.1, 0.16), (0.05, 0.08), (0.17, 0.13), (0.26, 0.07))):
        drip(b, torso, "torso", tr(x, 0.35, 0.225 - abs(x) * 0.12), ln)
    # Glowing cracks in the plate.
    for (x, y, a) in ((-0.2, 0.66, 30), (0.15, 0.42, -40)):
        p, nn = kk.on_section(*kk.section_at(chest, y), x, y, lift=0.002)
        b.add(vm.rbox(0.07, 0.01, 0.012, 0.3), "var:_grill_mat", torso, at="torso",
              local=tr(p.x, p.y, p.z + 0.18) @ kk.facing(nn) @ rot(z=a), ao=False)
    # Furnace grille: dark riveted frame, three glowing bars.
    b.add(vm.rbox(0.38, 0.26, 0.05, 0.25), DARK + "+ink", torso, at="torso", local=tr(0, 0.55, 0.245))
    for i in range(3):
        b.add(vm.rbox(0.31, 0.04, 0.03, 0.4), "var:_grill_mat", torso, at="torso", local=tr(0, 0.48 + i * 0.07, 0.265),
              ao=False)
    for sx in (-0.17, 0.17):
        for y in (0.44, 0.66):
            b.add(vm.ellipsoid(0.014, 0.014, 0.009, 8, 6), "accent", torso, at="torso", local=tr(sx, y, 0.272))
    # Team belt.
    b.add(vm.band(0.27, 0.33, 0.315, 0.214, 3.0, 0.035), "team", body, at="torso")
    b.add(vm.rbox(0.1, 0.07, 0.035, 0.3), "hull+metal", torso, at="torso", local=tr(0, 0.3, 0.22))

    # Leather foundry apron from the belt to the knees (sways with the legs).
    def apron_rule(co):
        y = co[1]
        up = smoothstep(0.1, 0.25, y)
        low = 1.0 - up
        legs = smoothstep(0.0, -0.4, y) * 0.55
        s_l = smoothstep(-0.12, 0.12, co[0])
        return {torso: up, hips: low * (1.0 - legs), thigh_l: low * legs * s_l, thigh_r: low * legs * (1.0 - s_l)}
    pts, nrm, widths = [], [], []
    for k in range(11):
        y = vm.lerp(0.26, -0.5, k / 10.0)
        z = 0.215 + 0.02 * k / 10.0 if y > 0.0 else 0.22 + max(0.0, -y) * 0.05
        pts.append(Vector((0.0, y, z)))
        nrm.append(Vector((0, 0.05, 1)).normalized())
        widths.append(vm.lerp(0.42, 0.5, k / 10.0))
    b.add(vm.ribbon(pts, nrm, 0.45, 0.02, widths), LEATHER + "+ink", apron_rule, at="torso")
    for y in (0.0, -0.3):
        for sx in (-0.18, 0.18):
            b.add(vm.ellipsoid(0.013, 0.013, 0.008, 8, 6), "accent", apron_rule, at="torso",
                  local=tr(sx, y, 0.236 + max(0.0, -y) * 0.05))

    # --- pauldrons with drips.
    def pauldron(b, name, side, upper):
        dome = vm.sphere_patch(0.2, -180, 180, -15, 90, 26, 7, ry=0.15, rz=0.2)
        b.add(dome, "hull+ink+metal", upper, at=name, local=tr(0.0, 0.04, 0))
        b.add(vm.torus(0.195, 0.018, 28, 6, 1.0), DARK, upper, at=name, local=tr(0.0, -0.01, 0))
        for k in range(4):
            a = math.radians(-50 + k * 40)
            drip(b, upper, name, tr(0.19 * math.sin(a) * side * 0.6 + 0.08 * side, -0.02, 0.19 * math.cos(a)),
                 0.06 + 0.04 * (k % 2), r=0.018)
    # Rigid arms: the ladles tip on the hands (Q/W/E), so no elbow.
    arms = kk.sleeves(b, 0.6, 0.17, role="hull+ink", bulk=1.0, shoulder=pauldron, rigid=True)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        # Gauntlet up the forearm.
        b.add(vm.loft([(-0.32, 0.1, 0.1, 2.6), (-0.42, 0.11, 0.11, 2.6), (-0.56, 0.115, 0.115, 2.6)], 18, cap0=None,
                      cap1=None), "hull+ink+metal", fore, at=name)
        b.add(vm.ellipsoid(0.08, 0.06, 0.07, 12, 8), "hull+ink+metal", el, at=name, local=tr(0, -0.28, -0.05))
        lad = b.bone(hand)
        # The ladle bowl (hand space: rim at +0.01, bottom at -0.13).
        bowl = [(-0.14, 0.06, 0.06, 2.0), (-0.12, 0.11, 0.11, 2.0), (-0.07, 0.155, 0.155, 2.0), (-0.01, 0.175, 0.175, 2.0),
                (0.015, 0.18, 0.18, 2.0)]
        b.add(vm.loft(bowl, 28, cap0=0.0, cap1=None), "hull+ink+metal", lad, at=hand)
        b.add(vm.torus(0.175, 0.022, 32, 8), "hull+metal", lad, at=hand, local=tr(0, 0.015, 0))
        b.add(vm.cylinder(0.16, 0.16, 0.014, 28, 0.003), "var:_ladle_mat", lad, at=hand, local=tr(0, -0.005, 0), ao=False)
        spout = vm.slab([(-0.05, 0.0), (0.05, 0.0), (0.02, 0.06), (-0.02, 0.06)], 0.02, 0.006)
        b.add(spout, "hull+metal", lad, at=hand, local=tr(0, 0.015, 0.175) @ rot(x=-70))
        b.add(vm.band(-0.1, -0.07, 0.14, 0.14, 2.0, 0.012), DARK, lad, at=hand)

    # --- helm: bucket helm, slit visor, brow band, leather neck guard.
    helm = [(-0.15, 0.14, 0.14, 3.0), (-0.05, 0.14, 0.14, 3.2), (0.1, 0.135, 0.135, 3.2), (0.15, 0.12, 0.12, 3.0)]
    b.add(vm.loft(helm, 24, cap0=None, cap1=0.25), "hull+ink+metal", head, at="head", local=tr(0, 0.04, 0))
    b.add(vm.band(0.11, 0.15, 0.146, 0.146, 3.2, 0.014), DARK, head, at="head")
    b.add(vm.rbox(0.2, 0.032, 0.04, 0.4), "core", head, at="head", local=tr(0, 0.06, 0.143), ao=False)
    for k in range(3):
        b.add(vm.rbox(0.012, 0.06, 0.02, 0.3), DARK, head, at="head", local=tr(-0.04 + k * 0.04, -0.03, 0.145))
    b.add(vm.loft([(-0.06, 0.16, 0.16, 2.6), (-0.13, 0.2, 0.19, 2.4)], 24, cap0=None, cap1=None), LEATHER + "+ink",
          head, at="head")
    drip(b, head, "head", tr(0.09, 0.04, 0.12), 0.05, r=0.015)
