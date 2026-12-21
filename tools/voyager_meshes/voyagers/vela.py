"""Vela, Marksman: a slim Halcyon gunner with two folding light-sails.

A white flight suit with pale-blue side panels and gold piping, the team
belt, a harness over the shoulders holding the back rig; slim boots and
gloves. A face under a navigator's cap with a short brim, a gold cap band,
goggles pushed up on it and an ash ponytail. The back rig: a rounded pack
with a short mast and spars out to the two sail hinges. Each sail is a foil
triangle (the model's own glowing foil) in a gold frame with three battens.
The long rifle: slim receiver, gold seam along the top, a small scope, a
long barrel with a muzzle brake, and the sail-shaped stock.
"""

import math

import vm
from vm import Matrix, Vector, rot, tr

GOLD = "rgb:E8BC55+metal"
SKIN = "rgb:E4C0A0"
HAIR = "rgb:C9D3DC"
STRAP = "rgb:56616C"
DARK = "rgb:2C333B"
GUNMETAL = "rgb:56636E+metal"

# Suit cross sections (torso space): y, rx, rz, n, cx, cz.
SUIT = [(0.12, 0.135, 0.095, 2.6), (0.22, 0.125, 0.09, 2.6), (0.32, 0.135, 0.095, 2.6),
        (0.44, 0.16, 0.105, 2.8, 0.0, 0.006), (0.54, 0.172, 0.105, 3.0, 0.0, 0.004), (0.6, 0.165, 0.098, 3.0),
        (0.65, 0.11, 0.075, 2.4)]


def suit_at(y):
    for a, b in zip(SUIT, SUIT[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t), vm.lerp(a[3], b[3], t)
    return SUIT[-1][1], SUIT[-1][2], SUIT[-1][3]


def on_suit(x, y, lift=0.006, back=False):
    rx, rz, n = suit_at(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def strap(b, rule, pts_xy, back=False, width=0.04, role=STRAP):
    pts, nrm = [], []
    for x, y in pts_xy:
        p, n = on_suit(x, y, 0.008, back)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, width, 0.014), role, rule, at="torso")


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    rifle = b.bone("_rifle")
    waist = vm.split(torso, hips, 0.15, 0.12)

    # --- legs: white suit legs with pale-blue side panels, slim boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.43, -0.77)
        knee = vm.split(thigh, shin, -0.43, 0.13)
        leg = [(0.04, 0.066, 0.07, 2.2), (-0.15, 0.064, 0.068, 2.2), (-0.36, 0.052, 0.056, 2.2),
               (-0.43, 0.054, 0.058, 2.2, 0.0, 0.004), (-0.52, 0.05, 0.053, 2.2), (-0.66, 0.044, 0.047, 2.2),
               (-0.7, 0.045, 0.048, 2.2)]
        b.add(vm.loft(leg, 16, cap0=0.4, cap1=None), "hull+ink", knee, at=name)
        # Side panel stripe down the outside of the leg.
        pts, nrm = [], []
        for k in range(10):
            y = vm.lerp(-0.02, -0.66, k / 9.0)
            r = vm.lerp(0.066, 0.045, k / 9.0)
            pts.append((side * (r + 0.004), y, 0.0))
            nrm.append((side, 0.0, 0.0))
        b.add(vm.ribbon(pts, nrm, 0.045, 0.012), "trim", knee, at=name)
        # Knee pad.
        b.add(vm.ellipsoid(0.045, 0.055, 0.03, 14, 8), "trim+ink", knee, at=name, local=tr(0, -0.43, 0.045))
        # Boot with a gold cuff.
        boot = [(-0.855, 0.05, 0.1, 3.0, 0.0, 0.042), (-0.825, 0.055, 0.106, 3.0, 0.0, 0.042),
                (-0.78, 0.052, 0.08, 2.6, 0.0, 0.02), (-0.7, 0.05, 0.054, 2.4, 0.0, 0.004), (-0.6, 0.054, 0.058, 2.4)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), "trim+ink", shin, at=name)
        b.add(vm.loft([(-0.868, 0.052, 0.102, 4.0, 0.0, 0.042), (-0.852, 0.056, 0.108, 4.0, 0.0, 0.042)], 18,
                      cap0=0.0, cap1=0.0), DARK, shin, at=name)
        b.add(vm.band(-0.63, -0.6, 0.058, 0.062, 2.4, 0.012), GOLD, shin, at=name)

    # --- hips and the suit body.
    b.add(vm.loft([(-0.09, 0.115, 0.08, 2.6), (0.02, 0.14, 0.095, 2.8), (0.14, 0.137, 0.096, 2.8)], 22,
                  cap0=0.4, cap1=None), "hull+ink", waist, at="torso")
    b.add(vm.loft(SUIT, 28, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    # Pale-blue side panels with gold piping.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(9):
            y = vm.lerp(0.26, 0.56, k / 8.0)
            rx, rz, n = suit_at(y)
            pts.append(Vector((sx * (rx + 0.003), y, 0.0)))
            nrm.append(Vector((sx, 0.0, 0.0)))
        b.add(vm.ribbon(pts, nrm, 0.09, 0.012), "trim", torso, at="torso")
    for sx in (-0.06, 0.06):
        pts = []
        nrm = []
        for k in range(9):
            y = vm.lerp(0.27, 0.6, k / 8.0)
            p, n = on_suit(sx + (0.02 * sx / 0.06) * (k / 8.0), y, 0.004)
            pts.append(p)
            nrm.append(n)
        b.add(vm.tube(pts, 0.008, 6), GOLD, torso, at="torso")
    # Front zip.
    pts, nrm = [], []
    for k in range(8):
        p, n = on_suit(0.0, vm.lerp(0.27, 0.62, k / 7.0), 0.004)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.02, 0.01), "trim", torso, at="torso")
    # Team belt with a gold buckle.
    b.add(vm.band(0.215, 0.26, 0.133, 0.098, 2.6, 0.028), "team", waist, at="torso")
    p, n = on_suit(0.0, 0.237, 0.02)
    b.add(vm.rbox(0.06, 0.05, 0.022, 0.3), GOLD, torso, at="torso", local=tr(*p))
    # Collar.
    b.add(vm.band(0.62, 0.69, 0.11, 0.085, 2.4, 0.02), "trim+ink", torso, at="torso")
    # Harness: two straps over the shoulders down to the belt, a chest strap.
    for sx in (-1.0, 1.0):
        strap(b, torso, [(0.1 * sx, 0.62), (0.095 * sx, 0.52), (0.085 * sx, 0.4), (0.08 * sx, 0.28)])
        strap(b, torso, [(0.1 * sx, 0.62), (0.095 * sx, 0.52), (0.085 * sx, 0.4), (0.08 * sx, 0.28)], back=True)
        b.add(vm.rbox(0.035, 0.03, 0.02, 0.3), GOLD, torso, at="torso", local=tr(*on_suit(0.088 * sx, 0.44, 0.024)[0]))
    strap(b, torso, [(x, 0.45) for x in (-0.1, -0.05, 0.0, 0.05, 0.1)], width=0.03)

    # --- back rig: pack, mast and spars out to the sail hinges.
    b.add(vm.rbox(0.18, 0.36, 0.08, 0.35, 4), "hull+ink", torso, at="torso", local=tr(0, 0.42, -0.14))
    b.add(vm.rbox(0.12, 0.2, 0.02, 0.3), "trim", torso, at="torso", local=tr(0, 0.42, -0.183))
    b.add(vm.cylinder(0.022, 0.02, 0.28, 12, 0.005), GOLD + "+ink", torso, at="torso", local=tr(0, 0.5, -0.19))
    b.add(vm.ellipsoid(0.03, 0.03, 0.03, 12, 8), "var:_seam_mat", torso, at="torso", local=tr(0, 0.79, -0.19), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(0.0, 0.6, -0.185), (0.06 * sx, 0.6, -0.17)], 0.016, 8), GOLD, torso, at="torso")
        b.add(vm.cylinder(0.026, 0.026, 0.05, 12, 0.006), "trim+ink", torso, at="torso",
              local=tr(0.06 * sx, 0.575, -0.17))
        for y in (0.3, 0.52):
            b.add(vm.rbox(0.02, 0.04, 0.02, 0.3), GOLD, torso, at="torso", local=tr(0.085 * sx, y, -0.15))

    # --- the sails (hinge space: a triangle reaching up and out).
    for i, side in ((0, -1.0), (1, 1.0)):
        name = "_sails[%d]" % i
        sail = b.bone(name)
        place = tr(0.24 * side, 0.12, 0.0) @ rot(z=-28 * side)
        tri = [(-0.275, -0.4), (0.275, -0.4), (0.0, 0.4)]
        b.add(vm.slab(tri, 0.012, 0.0), "var:_sail_mats[%d]" % i, sail, at=name, local=place, ao=False)
        corners = [Vector((x, y, -0.004)) for x, y in tri]
        edge = []
        for k in range(3):
            a, c = corners[k], corners[(k + 1) % 3]
            for j in range(8):
                edge.append(a.lerp(c, j / 8.0))
        edge.append(corners[0])
        b.add(vm.tube([tuple(p) for p in edge], 0.016, 8), "var:_seam_mat", sail, at=name, local=place, ao=False)
        # Battens from the root corner across the foil.
        root = Vector((-0.275 * side * -1.0 if side < 0 else -0.275, -0.4, -0.006))
        root = Vector((0.0, -0.4, -0.006))
        for t in (0.25, 0.55):
            tip = corners[2].lerp(corners[0] if side > 0 else corners[1], t)
            b.add(vm.tube([tuple(root.lerp(corners[2], 0.0)), tuple(tip)], 0.007, 6), "var:_seam_mat", sail, at=name,
                  local=place, ao=False)
        b.add(vm.tube([(0.0, -0.4, -0.006), (0.0, 0.32, -0.006)], 0.008, 6), "var:_seam_mat", sail, at=name,
              local=place, ao=False)
        # Root fitting at the hinge.
        b.add(vm.ellipsoid(0.035, 0.035, 0.03, 12, 8), GOLD, sail, at=name, local=tr(0, 0, 0))

    # --- arms: white sleeves with a pale-blue stripe, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.27)
        elbow = vm.split(upper, fore, -0.27, 0.12)
        sleeve = [(0.04, 0.05, 0.05, 2.0), (-0.08, 0.05, 0.048, 2.2), (-0.26, 0.042, 0.042, 2.2),
                  (-0.42, 0.038, 0.038, 2.2), (-0.47, 0.04, 0.04, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.7, cap1=None), "hull+ink", elbow, at=name)
        b.add(vm.ellipsoid(0.07, 0.05, 0.065, 16, 8), "trim+ink", upper, at=name, local=tr(0.01 * side, 0.02, 0))
        b.add(vm.band(-0.46, -0.42, 0.043, 0.043, 2.2, 0.012), GOLD, fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.07, 0.04, 0.042, 2.4), (hy + 0.02, 0.044, 0.05, 2.6),
                 (hy - 0.045, 0.04, 0.053, 2.8, 0.0, 0.01), (hy - 0.085, 0.032, 0.045, 2.8, 0.0, 0.01)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "trim+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.016, 0.016, 2.0), (-0.045, 0.014, 0.014, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "trim", fore, at=name, local=tr(-0.036 * side, hy, 0.028) @ rot(z=-28 * side, x=-20))

    # --- head: face, ponytail, navigator's cap with goggles pushed up.
    b.add(vm.ellipsoid(0.112, 0.135, 0.12, 24, 14), SKIN + "+ink", head, at="head", local=tr(0, -0.01, 0.005))
    b.add(vm.ellipsoid(0.022, 0.03, 0.02, 10, 6), SKIN, head, at="head", local=tr(0, -0.02, 0.122))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.018, 0.028, 0.014, 8, 6), SKIN, head, at="head", local=tr(0.11 * sx, -0.01, 0.0))
        b.add(vm.ellipsoid(0.016, 0.01, 0.008, 8, 4), DARK, head, at="head", local=tr(0.042 * sx, 0.005, 0.116))
    # Hair under the cap and a ponytail down the back.
    b.add(vm.sphere_patch(0.124, 55, 305, -40, 40, 24, 8, ry=0.14, rz=0.13, center=(0, 0.0, 0.0)), HAIR + "+ink", head,
          at="head")
    tail = [(0.0, 0.05, -0.12), (0.0, -0.02, -0.16), (0.0, -0.12, -0.17), (0.0, -0.22, -0.15), (0.0, -0.28, -0.13)]
    b.add(vm.tube(tail, 0.04, 12, [0.03, 0.042, 0.038, 0.028, 0.012]), HAIR + "+ink", head, at="head")
    b.add(vm.torus(0.032, 0.012, 14, 6), GOLD, head, at="head", local=tr(0, 0.0, -0.155) @ rot(x=20))
    # Cap: crown, gold band, brim.
    crown = [(0.06, 0.14, 0.145, 2.2), (0.11, 0.152, 0.158, 2.2), (0.15, 0.145, 0.15, 2.2)]
    b.add(vm.loft(crown, 26, cap0=None, cap1=0.25), "trim+ink", head, at="head")
    b.add(vm.band(0.06, 0.085, 0.143, 0.148, 2.2, 0.016), GOLD, head, at="head")
    brim = vm.slab([(-0.11, 0.0), (0.11, 0.0), (0.09, 0.07), (0.0, 0.09), (-0.09, 0.07)], 0.018, 0.006)
    b.add(brim, "trim+ink", head, at="head", local=tr(0, 0.07, 0.115) @ rot(x=96))
    # Goggles pushed up on the cap: frames and glowing foil lenses.
    for sx in (-1.0, 1.0):
        place = tr(0.05 * sx, 0.13, 0.13) @ rot(x=80)
        b.add(vm.cylinder(0.045, 0.045, 0.035, 16, 0.008), DARK + "+ink", head, at="head", local=place @ tr(0, -0.02, 0))
        b.add(vm.cylinder(0.034, 0.034, 0.02, 16, 0.0), "var:_goggle_mat", head, at="head", local=place @ tr(0, 0.005, 0), ao=False)
    b.add(vm.band(0.11, 0.135, 0.152, 0.158, 2.2, 0.012, cz=-0.004), STRAP, head, at="head")

    # --- the long rifle (rifle space: muzzle along +Z).
    recv = [(-0.04, 0.032, 0.042, 3.0), (0.06, 0.034, 0.046, 3.0), (0.4, 0.03, 0.04, 3.0), (0.52, 0.026, 0.032, 2.6)]
    b.add(vm.loft(recv, 16, cap0=0.2, cap1=0.2), "hull+ink", rifle, at="_rifle", local=rot(x=90))
    b.add(vm.rbox(0.03, 0.016, 0.4, 0.3), "var:_seam_mat", rifle, at="_rifle", local=tr(0, 0.044, 0.24), ao=False)
    b.add(vm.cylinder(0.024, 0.024, 0.36, 14, 0.004), "trim+ink", rifle, at="_rifle", local=tr(0, 0.02, 0.5) @ rot(x=90))
    b.add(vm.cylinder(0.034, 0.034, 0.07, 14, 0.008), GUNMETAL + "+ink", rifle, at="_rifle", local=tr(0, 0.02, 0.84) @ rot(x=90))
    for z in (0.855, 0.885):
        b.add(vm.rbox(0.08, 0.012, 0.014, 0.3), GUNMETAL, rifle, at="_rifle", local=tr(0, 0.02, z))
    b.add(vm.band(-0.02, 0.02, 0.03, 0.03, 2.0, 0.008), GOLD, rifle, at="_rifle", local=tr(0, 0.02, 0.6) @ rot(x=90))
    # Small scope.
    b.add(vm.cylinder(0.022, 0.022, 0.16, 12, 0.005), GUNMETAL + "+ink", rifle, at="_rifle", local=tr(0, 0.085, 0.08) @ rot(x=90))
    b.add(vm.ellipsoid(0.02, 0.02, 0.006, 10, 6), "tint", rifle, at="_rifle", local=tr(0, 0.085, 0.242), ao=False)
    b.add(vm.rbox(0.02, 0.04, 0.02, 0.3), GUNMETAL, rifle, at="_rifle", local=tr(0, 0.06, 0.15))
    # Grip.
    b.add(vm.rbox(0.036, 0.1, 0.045, 0.35), "trim", rifle, at="_rifle", local=tr(0, -0.06, -0.0) @ rot(x=-15))
    # Sail-shaped stock: a foil-colored fin with a gold edge.
    stock = vm.slab([(0.0, 0.03), (0.0, -0.05), (-0.22, -0.11), (-0.2, 0.04)], 0.04, 0.01)
    b.add(stock, "tint+ink", rifle, at="_rifle", local=tr(0, -0.0, -0.03) @ rot(y=90) @ rot(y=180))
    b.add(vm.tube([(0.0, 0.035, -0.03), (0.0, 0.045, -0.24)], 0.01, 6), GOLD, rifle, at="_rifle")
