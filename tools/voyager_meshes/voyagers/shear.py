"""Shear, Fighter (Kestrel industry): a lean welder with a plasma saw arm.

A leather welding jacket with a high collar, tan canvas shoulder guards and
a bib apron with riveted pockets over dark work trousers, tan shin wraps and
scuffed boots; a leather hood with the flip-down welding mask on its brow
hinge (a curved dark shield with a glowing slit); a heat glove on the left
hand. The right forearm ends in the saw: a ribbed housing with a cooling
collar and a long clipped blade with saw teeth on the back and a hot
glowing edge that runs to the point. The sparks stay as effects.
"""

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:2A2522"
STEEL = "rgb:8E8A86"
LEATHER = "rgb:4A3326"
BLADE = "var:_blade_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    mask = b.bone("_mask")
    edge = b.bone("_edge")
    waist = vm.split(torso, hips, 0.12, 0.12)
    for i in range(5):
        b.keep_part("_sparks[%d]" % i)

    # --- legs: work trousers, tan shin wraps, boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.95, 0.13, pants="trim+ink", boot=LEATHER + "+ink", sole="rgb:17130F",
                                knee=0.5, boot_top=0.8, toe=1.7, bulk=1.2, n=2.4, boot_n=2.8)
        wrap = [(-0.5, 0.08, 0.085, 2.4, 0.0, 0.004), (-0.6, 0.074, 0.078, 2.4, 0.0, 0.004),
                (-0.74, 0.07, 0.074, 2.4, 0.0, 0.004)]
        b.add(vm.loft(wrap, 18, cap0=0.0, cap1=0.0), "paint2+ink", shin, at=name)
        for y in (-0.56, -0.64, -0.71):
            b.add(vm.band(y - 0.008, y + 0.008, 0.078, 0.082, 2.4, 0.008), LEATHER, shin, at=name)
        b.add(vm.ellipsoid(0.07, 0.065, 0.04, 12, 6), LEATHER, kr, at=name, local=tr(0, -0.47, 0.065))

    k.pelvis(b, hips, 0.36, 0.24, role="trim+ink", y0=-0.05, y1=0.18)

    # --- torso: a lean leather jacket, leaning forward.
    tor = [(0.03, 0.17, 0.12, 2.6), (0.16, 0.18, 0.125, 2.8), (0.4, 0.215, 0.13, 3.0), (0.56, 0.225, 0.13, 3.0),
           (0.64, 0.2, 0.12, 2.8), (0.7, 0.12, 0.1, 2.4)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.25), "hull+ink", waist, at="torso")
    # Zip and jacket seam.
    pts, nrm = k.curve(tor, 0.035, 0.03, 0.66, 0.18, 10, lift=0.004)
    b.add(vm.ribbon(pts, nrm, 0.018, 0.008), DARK, torso, at="torso")
    # High collar.
    b.add(vm.band(0.64, 0.74, 0.12, 0.1, 2.4, 0.025), "hull+ink", torso, at="torso")
    # Bib apron: leather over the chest down past the hips.
    apron = [(0.6, 0.15, 0.02, 2.6, 0.0, 0.122), (0.4, 0.18, 0.025, 2.6, 0.0, 0.138), (0.18, 0.17, 0.025, 2.6, 0.0, 0.135),
             (-0.04, 0.19, 0.03, 2.6, 0.0, 0.14), (-0.3, 0.2, 0.03, 2.6, 0.0, 0.16)]

    def apron_rule(co):
        y = co[1]
        up = vm.smoothstep(0.0, 0.14, y)
        legs = vm.smoothstep(-0.05, -0.3, y) * 0.6
        s_l = vm.smoothstep(-0.1, 0.1, co[0])
        return {torso: up, hips: (1 - up) * (1 - legs), b.bone("leg_l", "thigh"): (1 - up) * legs * s_l,
                b.bone("leg_r", "thigh"): (1 - up) * legs * (1 - s_l)}
    b.add(vm.loft(apron, 24, cap0=0.1, cap1=0.1), LEATHER + "+ink", apron_rule, at="torso")
    b.add(vm.rbox(0.16, 0.1, 0.02, 0.3), LEATHER, apron_rule, at="torso", local=tr(0, 0.32, 0.165))
    for x in (-0.07, 0.07):
        b.add(k.rivet(0.012), STEEL, apron_rule, at="torso", local=tr(x, 0.36, 0.178))
    for x in (-0.16, 0.16):
        for y in (0.08, -0.12):
            b.add(k.rivet(0.012), STEEL, apron_rule, at="torso", local=tr(x, y, 0.16 + max(0.0, -y) * 0.08))
    # Team belt over the apron.
    b.add(vm.band(0.12, 0.18, 0.2, 0.16, 2.8, 0.03, 28), "team", waist, at="torso")
    b.add(vm.rbox(0.07, 0.06, 0.025, 0.3), STEEL, torso, at="torso", local=tr(0, 0.15, 0.165))
    # Fuel bottle on the back with a hose.
    b.add(vm.cylinder(0.06, 0.06, 0.34, 16, 0.025), "paint2+ink", torso, at="torso", local=tr(0.04, 0.26, -0.17))
    b.add(vm.cylinder(0.025, 0.02, 0.05, 10, 0.006), STEEL, torso, at="torso", local=tr(0.04, 0.6, -0.17))
    for y in (0.34, 0.52):
        b.add(vm.band(y, y + 0.025, 0.064, 0.064, 2.0, 0.01), LEATHER, torso, at="torso", local=tr(0.04, 0, -0.17))
    hose = [(0.04, 0.64, -0.17), (-0.06, 0.68, -0.14), (-0.2, 0.62, -0.08), (-0.25, 0.56, 0.0)]
    b.add(vm.tube(hose, 0.016, 8), "rgb:1C1816", torso, at="torso")

    # --- arms: jacket sleeves, tan shoulder guards.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.6, 0.1, sleeve="hull+ink", elbow=0.48, bulk=1.3, end=0.82, rigid=side < 0)
        guard = [(0.08, 0.1, 0.1, 2.6), (0.03, 0.115, 0.11, 2.6), (-0.1, 0.1, 0.098, 2.6)]
        b.add(vm.loft(guard, 18, cap0=0.5, cap1=None), "paint2+ink", upper, at=name, local=tr(0.008 * side, 0, 0))
        b.add(vm.band(-0.045, -0.015, 0.124, 0.12, 2.6, 0.012), LEATHER, upper, at=name)
        if side > 0:
            # Heat glove with a long cuff.
            b.add(vm.loft([(-0.42, 0.07, 0.07, 2.4), (-0.52, 0.064, 0.064, 2.4), (-0.56, 0.058, 0.058, 2.4)], 16,
                          cap0=0.0, cap1=None), LEATHER + "+ink", fore, at=name)
            k.glove(b, name, hand, fore, side, role=LEATHER + "+ink", size=1.25)

    # --- the saw arm (in the right arm's space; the hand node sits at -0.6).
    hy = k.hand_y(b, "arm_r", "hand_r")
    fore_r = b.bone("arm_r", "fore")
    housing = [(hy + 0.3, 0.06, 0.06, 2.6), (hy + 0.24, 0.085, 0.085, 3.0), (hy + 0.0, 0.09, 0.09, 3.2),
               (hy - 0.04, 0.078, 0.078, 3.0)]
    b.add(vm.loft(housing, 20, cap0=None, cap1=0.2), DARK + "+ink", fore_r, at="arm_r")
    for y in (0.08, 0.14, 0.2):
        b.add(vm.band(hy + y - 0.01, hy + y + 0.01, 0.094, 0.094, 3.2, 0.012), STEEL, fore_r, at="arm_r")
    # Cooling collar: a finned disk across the housing.
    b.add(vm.cylinder(0.14, 0.14, 0.035, 24, 0.008), STEEL + "+ink", fore_r, at="arm_r",
          local=tr(-0.07, hy + 0.22, -0.04) @ rot(z=90) @ tr(0, -0.0175, 0))
    b.add(vm.torus(0.14, 0.012, 24, 6), DARK, fore_r, at="arm_r", local=tr(-0.07, hy + 0.22, -0.04) @ rot(z=90))
    # The blade: thin across X, outline in (z, y) via rot(y=-90).
    place = tr(-0.07, hy, 0.0) @ rot(y=-90)
    blade = [(0.06, 0.24), (0.06, -0.73), (0.0, -0.87), (-0.12, -0.8), (-0.14, -0.74), (-0.14, 0.24)]
    b.add(vm.slab(blade, 0.03, 0.006), STEEL + "+ink", fore_r, at="arm_r", local=place)
    # Fuller groove and saw teeth along the back.
    b.add(vm.slab([(-0.02, 0.15), (-0.02, -0.65), (-0.06, -0.65), (-0.06, 0.15)], 0.034, 0.004), DARK, fore_r,
          at="arm_r", local=place)
    for i in range(7):
        y = 0.12 - i * 0.12
        b.add(vm.slab([(-0.135, y), (-0.135, y - 0.08), (-0.19, y - 0.075)], 0.026, 0.004), DARK, fore_r,
              at="arm_r", local=place)
    # The hot edge (rides the edge node, which blinks out on death).
    hot = [(0.062, 0.22), (0.062, -0.72), (0.002, -0.86), (-0.01, -0.86), (0.05, -0.72), (0.05, 0.22)]
    b.add(vm.slab(hot, 0.036, 0.004), BLADE, edge, at="arm_r", local=place, ao=False)

    # --- head: leather hood, the welding mask on its hinge.
    hood = [(-0.13, 0.1, 0.1, 2.4, 0.0, -0.01), (-0.04, 0.13, 0.135, 2.4), (0.06, 0.135, 0.14, 2.4), (0.13, 0.11, 0.12, 2.2)]
    b.add(vm.loft(hood, 24, cap0=0.4, cap1=0.6), "hull+ink", head, at="head")
    b.add(vm.band(0.0, 0.03, 0.138, 0.143, 2.4, 0.012), LEATHER, head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.03, 0.03, 0.03, 12, 0.006), STEEL, head, at="head", local=tr(0.138 * sx, 0.06, 0.04) @ rot(z=90 * sx))
    # Mask: a curved dark shield hanging from the brow hinge.
    def bend(co):
        return Vector((co.x, co.y, co.z - 2.2 * co.x * co.x))
    shield = vm.deform(vm.rbox(0.25, 0.28, 0.035, 0.35, 3), bend)
    b.add(shield, "trim+ink", mask, at="_mask", local=tr(0, -0.14, 0.012) @ rot(x=-8))
    b.add(vm.deform(vm.rbox(0.19, 0.05, 0.02, 0.4), bend), DARK, mask, at="_mask", local=tr(0, -0.1, 0.034) @ rot(x=-8))
    b.add(vm.deform(vm.rbox(0.15, 0.024, 0.02, 0.45), bend), "core", mask, at="_mask",
          local=tr(0, -0.1, 0.042) @ rot(x=-8), ao=False)
    b.add(vm.rbox(0.2, 0.025, 0.04, 0.3), DARK, mask, at="_mask", local=tr(0, -0.005, 0.0))
    for x in (-0.09, 0.09):
        b.add(k.rivet(0.012), STEEL, mask, at="_mask", local=tr(x, -0.22, 0.03))
