"""Keel, Warden (Castellan officers): a calm, bearded captain.

Peaked officer's cap with a brass band and badge; a glowing visor band over
the eyes; a long double-breasted greatcoat with a high collar, brass
buttons, epaulettes, the teal stripe and the team belt, its skirt swinging
with the legs; coat sleeves with turned-back cuffs and leather gloves;
trousers and tall boots. Over the right shoulder, the grav anchor: a metal
shaft with grav coils, a crossbar stock, the glowing shackle ring, a round
crown and curved arms ending in spade flukes with teal tips.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr

SKIN = "rgb:D7AE8A"
BEARD = "rgb:D2CCC0"
METAL = "rgb:A9AFA6+metal"
DARK_METAL = "rgb:5E645B+metal"
LEATHER = "rgb:2B2722"
BOOT = "rgb:1F1E1B+ink"
LAPEL = "rgb:46523F"


def coat_section(y):
    """(rx, rz) of the coat at torso height y."""
    pts = [(0.74, 0.2, 0.14), (0.66, 0.27, 0.168), (0.45, 0.262, 0.168), (0.32, 0.238, 0.158),
           (0.2, 0.252, 0.172), (0.0, 0.29, 0.2), (-0.3, 0.33, 0.23), (-0.57, 0.37, 0.258)]
    for a, b in zip(pts, pts[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return pts[-1][1], pts[-1][2]


def on_coat(x, y, n=3.0, lift=0.006):
    """A point on the coat's front surface at (x, y), with its normal."""
    rx, rz = coat_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    anchor = b.bone("_anchor")
    ring = b.bone("_ring")
    thigh_l, shin_l = b.leg("leg_l", -0.48, -0.88)
    thigh_r, shin_r = b.leg("leg_r", -0.48, -0.88)

    # --- legs: dark trousers and tall boots.
    for name, thigh, shin in (("leg_l", thigh_l, shin_l), ("leg_r", thigh_r, shin_r)):
        knee = vm.split(thigh, shin, -0.48, 0.14)
        trousers = [(0.05, 0.085, 0.09, 2.2), (-0.2, 0.082, 0.086, 2.2), (-0.45, 0.07, 0.075, 2.2),
                    (-0.6, 0.066, 0.07, 2.2)]
        b.add(vm.loft(trousers, 16, cap0=0.5, cap1=None), "trim", knee, at=name)
        boot = [(-0.95, 0.07, 0.13, 3.0, 0.0, 0.04), (-0.92, 0.078, 0.138, 3.0, 0.0, 0.04),
                (-0.86, 0.072, 0.1, 2.6, 0.0, 0.015), (-0.7, 0.07, 0.078, 2.2), (-0.56, 0.08, 0.085, 2.2)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), BOOT, knee, at=name)
        b.add(vm.band(-0.6, -0.56, 0.083, 0.088, 2.2, 0.015), "rgb:3A342C", knee, at=name)
        b.add(vm.loft([(-0.952, 0.074, 0.134, 4.0, 0.0, 0.04), (-0.935, 0.08, 0.14, 4.0, 0.0, 0.04)], 18,
                      cap0=0.0, cap1=0.0), "rgb:121210", shin, at=name)

    # --- the greatcoat. Above the waist it rides the torso; the skirt
    # follows the hips and, lower down, the legs (left half the left leg).
    def coat_rule(co):
        y = co[1]
        up = smoothstep(0.12, 0.32, y)
        low = 1.0 - up
        legs = smoothstep(0.0, -0.55, y) * 0.62
        s_l = smoothstep(-0.14, 0.14, co[0])
        return {torso: up, hips: low * (1.0 - legs), thigh_l: low * legs * s_l, thigh_r: low * legs * (1.0 - s_l)}
    coat = [(0.74, 0.2, 0.14, 2.6), (0.66, 0.27, 0.168, 3.0), (0.45, 0.262, 0.168, 3.0), (0.32, 0.238, 0.158, 3.0),
            (0.2, 0.252, 0.172, 3.0), (0.0, 0.29, 0.2, 3.0), (-0.3, 0.33, 0.23, 3.0), (-0.57, 0.37, 0.258, 3.0)]
    b.add(vm.loft(coat, 32, cap0=0.25, cap1=None), "hull+ink", coat_rule, at="torso")
    b.add(vm.band(-0.585, -0.54, 0.374, 0.262, 3.0, 0.02), "trim", coat_rule, at="torso")
    # High stand collar.
    b.add(vm.band(0.69, 0.78, 0.15, 0.13, 2.6, 0.03, cz=0.0), LAPEL + "+ink", torso, at="torso")
    # Lapels: two raised flaps folding open from the collar.
    for sx in (-1.0, 1.0):
        pts, nrm, widths = [], [], []
        for k in range(6):
            y = vm.lerp(0.7, 0.38, k / 5.0)
            x = sx * vm.lerp(0.06, 0.02, k / 5.0)
            p, n = on_coat(x + sx * 0.04, y, lift=0.01)
            pts.append(p)
            nrm.append(n)
            widths.append(vm.lerp(0.1, 0.03, (k / 5.0) ** 1.5))
        b.add(vm.ribbon(pts, nrm, 0.08, 0.014, widths), LAPEL, torso, at="torso")
    # Teal stripe down the front edge, belt to hem.
    pts, nrm = [], []
    for k in range(14):
        y = vm.lerp(0.38, -0.57, k / 13.0)
        p, n = on_coat(0.05, y, lift=0.008)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.04, 0.012), "tint", coat_rule, at="torso", ao=False)
    # Double row of brass buttons.
    for row in range(3):
        y = 0.62 - row * 0.1
        for sx in (-0.11, 0.11):
            p, n = on_coat(sx, y, lift=0.008)
            b.add(vm.ellipsoid(0.022, 0.022, 0.014, 10, 6), "accent", torso, at="torso",
                  local=tr(*p) @ vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4()))
    # Team belt with a brass buckle.
    b.add(vm.band(0.31, 0.36, 0.245, 0.165, 3.0, 0.03), "team", vm.split(torso, hips, 0.3, 0.1), at="torso")
    p, n = on_coat(0.0, 0.335, lift=0.012)
    b.add(vm.rbox(0.08, 0.06, 0.02, 0.3), "accent", torso, at="torso", local=tr(*p))
    # Pocket flaps.
    for sx in (-1.0, 1.0):
        p, n = on_coat(0.19 * sx, 0.05, lift=0.004)
        b.add(vm.rbox(0.13, 0.045, 0.02, 0.3), "trim", coat_rule, at="torso",
              local=tr(*p) @ vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4()))

    # --- arms: coat sleeves, turned-back cuffs, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.29)
        elbow = vm.split(upper, fore, -0.29, 0.14)
        sleeve = [(0.06, 0.07, 0.07, 2.0), (0.0, 0.088, 0.084, 2.2), (-0.15, 0.078, 0.076, 2.2),
                  (-0.29, 0.072, 0.072, 2.2), (-0.45, 0.068, 0.068, 2.2), (-0.5, 0.072, 0.072, 2.2)]
        b.add(vm.loft(sleeve, 18, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        b.add(vm.band(-0.53, -0.45, 0.079, 0.079, 2.2, 0.02), "trim", fore, at=name)
        for k in range(2):
            b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 4), "accent", fore, at=name,
                  local=tr(0.0, -0.475 - k * 0.03, 0.079))
        # Epaulette: brass-edged board on the shoulder.
        b.add(vm.rbox(0.13, 0.025, 0.15, 0.3), "trim+ink", upper, at=name, local=tr(0.01 * side, 0.075, 0))
        b.add(vm.band(0.06, 0.088, 0.075, 0.085, 4.0, 0.012), "accent", upper, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.07, 0.052, 0.055, 2.2), (hy + 0.02, 0.055, 0.062, 2.6),
                 (hy - 0.05, 0.05, 0.065, 2.8, 0.0, 0.01), (hy - 0.1, 0.04, 0.055, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), LEATHER, fore, at=name)
        thumb = vm.loft([(0.0, 0.02, 0.02, 2.0), (-0.055, 0.018, 0.018, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, LEATHER, fore, at=name, local=tr(-0.042 * side, hy + 0.0, 0.035) @ rot(z=-28 * side, x=-20))

    # --- head: a weathered face, short beard, visor band, peaked cap.
    b.add(vm.ellipsoid(0.12, 0.145, 0.13, 24, 14), SKIN + "+ink", head, at="head", local=tr(0, -0.005, 0))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.022, 0.035, 0.018, 10, 6), SKIN, head, at="head", local=tr(0.118 * sx, -0.01, -0.005))
    b.add(vm.ellipsoid(0.022, 0.03, 0.025, 10, 6), SKIN, head, at="head", local=tr(0, -0.015, 0.128))
    # Beard: a full, short beard over the jaw and chin, and a mustache.
    beard = vm.sphere_patch(0.128, -95, 95, -75, -10, 20, 8, ry=0.15, rz=0.138, center=(0, -0.01, 0.0))
    b.add(beard, BEARD + "+ink", head, at="head")
    b.add(vm.ellipsoid(0.08, 0.07, 0.06, 14, 8), BEARD, head, at="head", local=tr(0, -0.105, 0.075))
    must = vm.tube([(-0.055, -0.05, 0.115), (-0.025, -0.035, 0.13), (0.0, -0.038, 0.134), (0.025, -0.035, 0.13),
                    (0.055, -0.05, 0.115)], 0.013, 8)
    b.add(must, BEARD, head, at="head")
    # Visor band over the eyes (the old model's glowing eye line).
    b.add(vm.sphere_patch(0.134, -58, 58, 2, 13, 18, 2, ry=0.15, rz=0.142, center=(0, -0.005, 0.0)), "core", head,
          at="head", ao=False)
    # Peaked cap: olive crown, brass band, dark peak, teal badge.
    crown = [(0.06, 0.13, 0.138, 2.2), (0.1, 0.15, 0.16, 2.2, 0.0, 0.008), (0.155, 0.165, 0.178, 2.4, 0.0, 0.015),
             (0.175, 0.16, 0.172, 2.4, 0.0, 0.015)]
    b.add(vm.loft(crown, 26, cap0=None, cap1=0.12), "hull+ink", head, at="head")
    b.add(vm.band(0.06, 0.095, 0.135, 0.143, 2.2, 0.02), "accent", head, at="head")
    peak = vm.slab([(-0.12, 0.0), (0.12, 0.0), (0.1, 0.075), (0.05, 0.1), (-0.05, 0.1), (-0.1, 0.075)], 0.022, 0.008)
    b.add(peak, "rgb:1B1D18", head, at="head", local=tr(0, 0.068, 0.11) @ rot(x=100))
    b.add(vm.slab([(0.0, -0.028), (0.026, 0.0), (0.0, 0.028), (-0.026, 0.0)], 0.01, 0.003), "tint", head, at="head",
          local=tr(0, 0.125, 0.162) @ rot(x=-12))

    # --- the grav anchor (in the anchor's own space; it hangs along -Y).
    b.add(vm.cylinder(0.042, 0.042, 1.5, 14, 0.008), METAL + "+ink", anchor, at="_anchor", local=tr(0, -0.88, 0))
    for y in (-0.55, -0.48, -0.41):
        b.add(vm.torus(0.052, 0.012, 16, 6), "tint", anchor, at="_anchor", local=tr(0, y, 0), ao=False)
    for y in (-0.62, -0.34):
        b.add(vm.band(y, y + 0.04, 0.05, 0.05, 2.0, 0.01), "accent", anchor, at="_anchor")
    # Stock: crossbar with ball ends, near the top.
    b.add(vm.cylinder(0.028, 0.028, 0.5, 12, 0.006), DARK_METAL + "+ink", anchor, at="_anchor",
          local=tr(-0.25, 0.45, 0) @ rot(z=-90))
    for sx in (-0.25, 0.25):
        b.add(vm.ellipsoid(0.04, 0.04, 0.04, 12, 8), DARK_METAL, anchor, at="_anchor", local=tr(sx, 0.45, 0))
    # Socket at the top of the shaft, under the ring.
    b.add(vm.cylinder(0.055, 0.045, 0.09, 14, 0.01), DARK_METAL, anchor, at="_anchor", local=tr(0, 0.6, 0))
    # Shackle ring (it swells on the ultimate: it rides the ring's own node).
    b.add(vm.torus(0.125, 0.03, 28, 10), "var:_ring_mat", ring, at="_ring", ao=False)
    # Crown and curved arms down to the spade flukes.
    b.add(vm.ellipsoid(0.07, 0.065, 0.06, 16, 10), METAL + "+ink", anchor, at="_anchor", local=tr(0, -0.9, 0))
    for sx in (-1.0, 1.0):
        arc, radii = [], []
        for k in range(10):
            a = math.radians(vm.lerp(0, 66, k / 9.0))
            arc.append((sx * 0.36 * math.sin(a), -0.53 - 0.36 * math.cos(a), 0.0))
            radii.append(vm.lerp(0.05, 0.034, k / 9.0))
        b.add(vm.tube(arc, 0.045, 12, radii), METAL + "+ink", anchor, at="_anchor")
        tip = Vector(arc[-1])
        ang = math.degrees(math.atan2(arc[-1][0] - arc[-2][0], arc[-1][1] - arc[-2][1]))
        spade = vm.slab([(0.0, -0.06), (0.075, 0.02), (0.05, 0.09), (0.0, 0.16), (-0.05, 0.09), (-0.075, 0.02)], 0.03, 0.008)
        place = tr(*tip) @ rot(z=-ang)
        b.add(spade, METAL + "+ink", anchor, at="_anchor", local=place)
        b.add(vm.slab([(0.0, 0.0), (0.035, 0.07), (0.0, 0.17), (-0.035, 0.07)], 0.036, 0.006), "tint", anchor,
              at="_anchor", local=place @ tr(0, 0.0, 0), ao=False)
