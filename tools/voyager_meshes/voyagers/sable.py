"""Sable, Assassin (Vael, Halcyon's night watch): a hooded blade in the dark.

A tall pointed hood over a shadowed face with the single thin eye line; a
wrapped coat with a brass chest plate, crossed wraps and the team sash
slung across it; pauldrons of layered folded-wing plates; a belt with the
three glowing crescent charms; a ragged half-cloak of five tattered strips
(each swings on its own) flecked with star specks; cloth-wrapped thighs,
brass shin guards and soft wrapped boots. In the right hand, the long
crescent blade: a wrapped grip, a guard and a sweeping dark blade whose
outer edge is the bright line; in the left, the leaf-bladed throwing knife.
"""

import math

import vm
from vm import Matrix, Vector, rot, smoothstep, tr

WRAP = "rgb:3A302B"
BOOT = "rgb:2E2824"
SHADOW = "rgb:1A1620"
STEEL = "rgb:2C2730"

TORSO = [(-0.02, 0.17, 0.12, 2.8), (0.1, 0.16, 0.112, 2.6), (0.3, 0.166, 0.112, 2.6), (0.45, 0.182, 0.12, 2.8),
         (0.58, 0.19, 0.122, 3.0), (0.65, 0.17, 0.11, 2.6), (0.7, 0.11, 0.09, 2.2)]


def torso_section(y):
    for a, b in zip(TORSO, TORSO[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t), vm.lerp(a[3], b[3], t)
    r = TORSO[0] if y < TORSO[0][0] else TORSO[-1]
    return r[1], r[2], r[3]


def on_torso(x, y, lift=0.006, front=1.0):
    rx, rz, n = torso_section(y)
    x = max(-rx * 0.98, min(rx * 0.98, x))
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n) * front
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


# A slab outline drawn in (z, y) turned into a thin plate in the YZ plane
# (thickness along X): slab x -> model z, slab z -> model x.
YZ = Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))


def yz_slab(outline, depth, bevel=0.006):
    return vm.moved(vm.slab(outline, depth, bevel), YZ)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    cloak = b.bone("_cloak")
    blade = b.bone("_blade")
    knife = b.bone("_knife")
    waist = vm.split(torso, hips, 0.06, 0.14)
    for i in range(5):
        b.keep_part("_specks[%d]" % i)

    # --- legs: slim legs, cloth thigh wraps, brass shin guards, soft boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.49, -0.95)
        knee = vm.split(thigh, shin, -0.49, 0.14)
        leg = [(0.07, 0.075, 0.078, 2.3), (-0.06, 0.077, 0.082, 2.3), (-0.3, 0.066, 0.07, 2.3), (-0.49, 0.054, 0.058, 2.3),
               (-0.62, 0.056, 0.06, 2.3), (-0.72, 0.048, 0.052, 2.3)]
        b.add(vm.loft(leg, 18, cap0=0.6, cap1=None), "hull+ink", knee, at=name)
        # Cloth thigh wrap: a loose sleeve with three wrap ridges.
        wrap = [(-0.05, 0.086, 0.09, 2.4), (-0.12, 0.09, 0.094, 2.4), (-0.3, 0.08, 0.084, 2.4), (-0.4, 0.07, 0.074, 2.4)]
        b.add(vm.loft(wrap, 18, cap0=None, cap1=None), "paint2+ink", thigh, at=name)
        for k, y in enumerate((-0.1, -0.2, -0.3)):
            r = vm.lerp(0.093, 0.082, k / 2.0)
            b.add(vm.band(-0.012, 0.012, r, r + 0.004, 2.4, 0.012), WRAP, thigh, at=name,
                  local=tr(0, y, 0) @ rot(z=10 * side, x=-8))
        # Shin guard: a curved brass plate over the front of the shin.
        b.add(vm.sphere_patch(0.066, -85, 85, -60, 60, 16, 10, ry=0.2, rz=0.07, center=(0, -0.66, 0.004)),
              "paint2+ink", shin, at=name)
        b.add(vm.ellipsoid(0.016, 0.016, 0.01, 10, 6), "accent", shin, at=name, local=tr(0, -0.6, 0.07))
        # Soft wrapped boot with a pointed toe and two straps.
        boot = [(-0.98, 0.055, 0.11, 3.0, 0.0, 0.05), (-0.955, 0.062, 0.118, 3.0, 0.0, 0.052),
                (-0.91, 0.058, 0.09, 2.6, 0.0, 0.026), (-0.84, 0.053, 0.06, 2.2, 0.0, 0.004), (-0.76, 0.054, 0.058, 2.2)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), BOOT + "+ink", shin, at=name)
        for y in (-0.8, -0.86):
            b.add(vm.band(y - 0.013, y + 0.013, 0.06, 0.064, 2.2, 0.012), WRAP, shin, at=name)

    # --- pelvis and a short split skirt of coat flaps.
    b.add(vm.loft([(-0.12, 0.14, 0.1, 2.6, 0.0, 0.005), (-0.03, 0.17, 0.118, 2.8), (0.1, 0.165, 0.116, 2.8)], 24,
                  cap0=0.35, cap1=None), "hull+ink", hips, at="hips")
    for sx in (-1.0, 1.0):
        flap = [(-0.07, 0.0), (0.07, 0.0), (0.065, -0.2), (0.0, -0.25), (-0.06, -0.19)]
        b.add(vm.slab(flap, 0.02, 0.006), "hull+ink",
              lambda co, s=sx: {hips: 1.0 - smoothstep(0.0, -0.2, co[1]) * 0.5,
                                b.bone("leg_l" if s > 0 else "leg_r", "thigh"): smoothstep(0.0, -0.2, co[1]) * 0.5},
              at="hips", local=tr(0.09 * sx, -0.02, 0.105) @ rot(x=-8, y=14 * sx))

    # --- torso: wrapped coat, brass chest plate, crossed wraps, sash.
    b.add(vm.loft(TORSO, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    plate = vm.sphere_patch(1.0, -50, 50, -25, 25, 14, 8)

    def to_chest(co):
        yaw = math.atan2(co.x, co.z)
        p, n = on_torso(math.sin(yaw) * 0.18, 0.47 + co.y * 0.26, lift=0.016)
        return p
    b.add(vm.deform(plate, to_chest), "paint2+ink", torso, at="torso")
    # Crossed wraps over the stomach, under the plate.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(9):
            t = k / 8.0
            p, n = on_torso(sx * vm.lerp(-0.16, 0.16, t), vm.lerp(0.36, 0.08, t), lift=0.008)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.045, 0.014), WRAP, waist, at="torso")
    # Team sash slung across the chest (left shoulder to right hip), front and back.
    for front in (1.0, -1.0):
        pts, nrm = [], []
        for k in range(11):
            t = k / 10.0
            p, n = on_torso(vm.lerp(0.17, -0.17, t), vm.lerp(0.62, 0.14, t), lift=0.022, front=front)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.05, 0.02), "team", waist, at="torso")
    # Belt with a brass clasp, and the three crescent charms hanging from it.
    b.add(vm.band(-0.01, 0.05, 0.178, 0.128, 2.7, 0.03), "trim+ink", waist, at="torso")
    p, n = on_torso(0.0, 0.02, lift=0.03)
    b.add(vm.rbox(0.07, 0.055, 0.02, 0.3), "accent", torso, at="torso", local=tr(*p))
    for i in range(3):
        x = -0.1 + i * 0.1
        p, n = on_torso(x, -0.02, lift=0.025)
        c = p + Vector((0, -0.05, 0.004))
        arc = []
        for k in range(11):
            a = math.radians(vm.lerp(-140, 140, k / 10.0))
            arc.append((c.x + 0.032 * math.sin(a), c.y - 0.032 * math.cos(a), c.z))
        radii = [0.004 + 0.009 * math.sin(math.pi * k / 10.0) for k in range(11)]
        b.add(vm.tube(arc, 0.01, 8, radii), "var:_charm_mat", hips, at="torso", ao=False)
        b.add(vm.tube([(p.x, p.y + 0.01, p.z), (c.x, c.y + 0.03, c.z)], 0.004, 5), "accent", hips, at="torso")
    # High collar.
    b.add(vm.loft([(0.64, 0.15, 0.11, 2.4), (0.7, 0.13, 0.105, 2.3), (0.78, 0.1, 0.095, 2.0)], 24, cap0=None,
                  cap1=None), "hull+ink", torso, at="torso")

    # Pauldrons: three layered folded-wing plates on each shoulder.
    for sx in (-1.0, 1.0):
        for k in range(3):
            feather = [(-0.02, 0.06), (0.1, 0.05), (0.2, 0.0), (0.24 - k * 0.03, -0.05), (0.1, -0.035), (-0.02, -0.03)]
            b.add(vm.slab(feather, 0.02, 0.006), "hull+ink" if k != 1 else "paint2+ink", torso, at="torso",
                  local=tr(0.15 * sx, 0.66 - k * 0.045, 0.02 - k * 0.01) @ rot(y=0 if sx > 0 else 180)
                  @ rot(z=-28 - k * 10, x=-10 + k * 8) @ rot(x=90) @ rot(x=-90))

    # --- the half-cloak: a mantle on the cloak pivot and five ragged strips.
    mantle = [(0.05, 0.2, 0.06, 2.4, -0.06, 0.06), (0.0, 0.22, 0.08, 2.4, -0.06, 0.06),
              (-0.12, 0.24, 0.09, 2.4, -0.06, 0.05)]
    b.add(vm.loft(mantle, 24, cap0=0.2, cap1=None), "paint2+ink", cloak, at="_cloak")
    for i in range(5):
        path = "_cloak_strips[%d]" % i
        strip = b.bone(path)
        h = 0.86 - i * 0.12
        # The strip node sits at the strip's middle and is turned upside down
        # (rot z 180): local +Y points down the cloak.
        top, bot = -h * 0.5 - 0.03, h * 0.5
        w = 0.085
        out = [(-w, top), (w, top), (w * 0.95, bot * 0.55), (w * 0.6, bot * 0.85), (w * 0.3, bot * 0.72),
               (0.0, bot), (-w * 0.35, bot * 0.8), (-w * 0.7, bot * 0.93), (-w * 0.95, bot * 0.6)]
        out = [(x, -y) for x, y in out]
        out.reverse()
        cloth = vm.slab(out, 0.018, 0.005)
        # A gentle curl so the strips wrap round the back.
        vm.deform(cloth, lambda co: Vector((co.x, co.y, co.z + 0.12 * (co.x / 0.1) ** 2 * 0.1)))
        b.add(cloth, "paint2+ink", strip, at=path, local=rot(z=180))

    # --- arms: sleeves, forearm wraps, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.3)
        elbow = vm.split(upper, fore, -0.3, 0.12)
        sleeve = [(0.05, 0.058, 0.058, 2.0), (0.0, 0.066, 0.064, 2.2), (-0.15, 0.056, 0.055, 2.2),
                  (-0.3, 0.05, 0.05, 2.2), (-0.46, 0.046, 0.046, 2.2), (-0.53, 0.044, 0.044, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        for k, y in enumerate((-0.37, -0.42, -0.47, -0.52)):
            b.add(vm.band(y - 0.022, y + 0.022, 0.052, 0.054, 2.2, 0.014), WRAP, fore, at=name,
                  local=rot(z=6 * (-1 if k % 2 else 1)))
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.07, 0.044, 0.046, 2.2), (hy + 0.02, 0.046, 0.054, 2.6),
                 (hy - 0.05, 0.042, 0.056, 2.8, 0.0, 0.008), (hy - 0.1, 0.032, 0.048, 2.8, 0.0, 0.01)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), BOOT + "+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.017, 0.017, 2.0), (-0.05, 0.015, 0.015, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, BOOT, fore, at=name, local=tr(-0.038 * side, hy, 0.032) @ rot(z=-28 * side, x=-20))

    # --- head: the pointed hood over a shadowed face and the eye line.
    hood = [(-0.2, 0.17, 0.15, 2.4, 0.0, -0.02), (-0.1, 0.19, 0.18, 2.4, 0.0, -0.01), (0.02, 0.18, 0.18, 2.3, 0.0, -0.015),
            (0.12, 0.15, 0.155, 2.2, 0.0, -0.04), (0.2, 0.095, 0.1, 2.0, 0.0, -0.08), (0.27, 0.04, 0.045, 2.0, 0.0, -0.12),
            (0.31, 0.008, 0.01, 2.0, 0.0, -0.15)]
    b.add(vm.loft(hood, 28, cap0=None, cap1=0.3), "hull+ink", head, at="head")
    # The opening: a shadowed oval with a rolled brass-stitched rim.
    b.add(vm.sphere_patch(0.192, -42, 42, -40, 30, 16, 10, ry=0.2, rz=0.17, center=(0, -0.02, 0.0)), SHADOW, head,
          at="head", ao=False)
    rim = []
    for k in range(33):
        a = 2.0 * math.pi * k / 32
        yaw = math.radians(44 * math.sin(a))
        pitch = math.radians(-5 + 36 * math.cos(a))
        rim.append((0.195 * math.cos(pitch) * math.sin(yaw), -0.02 + 0.2 * math.sin(pitch),
                    0.172 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.022, 8), "hull+ink", head, at="head")
    eye = vm.sphere_patch(0.195, -26, 26, -1.5, 2.5, 12, 1, ry=0.2, rz=0.172, center=(0, -0.0, 0.0))
    b.add(eye, "var:_eye", head, at="head", ao=False)

    # --- the crescent blade (in the blade pivot's space: grip along +Z, the
    # arc sweeping forward and up round (0, 0.55, 0.16)).
    b.add(vm.cylinder(0.022, 0.022, 0.24, 12, 0.006), WRAP + "+ink", blade, at="_blade",
          local=tr(0, 0, -0.08) @ rot(x=90))
    for z in (-0.04, 0.02, 0.08):
        b.add(vm.band(-0.008, 0.008, 0.025, 0.025, 2.0, 0.006), "accent", blade, at="_blade", local=tr(0, 0, z) @ rot(x=90))
    b.add(vm.ellipsoid(0.032, 0.032, 0.032, 12, 8), "accent", blade, at="_blade", local=tr(0, 0, -0.095))
    # Guard: a short crescent bar across the base.
    b.add(yz_slab([(-0.025, -0.06), (0.025, -0.06), (0.035, 0.0), (0.025, 0.06), (-0.025, 0.06), (-0.035, 0.0)], 0.05),
          "accent+ink", blade, at="_blade", local=tr(0, 0.0, 0.165))
    c = Vector((0.16, 0.55))  # (z, y) center of the arc
    amax = 1.62
    outer, inner, e_out, e_in = [], [], [], []
    n = 18
    for k in range(n + 1):
        t = k / n
        a = amax * t
        w = 0.035 + 0.075 * math.sin(math.pi * min(t / 0.8, 1.0) * 0.5) * (1.0 - smoothstep(0.75, 1.0, t))
        ro = 0.6 - 0.035 * t
        ri = ro - w
        outer.append((c.x + ro * math.sin(a), c.y - ro * math.cos(a)))
        inner.append((c.x + ri * math.sin(a), c.y - ri * math.cos(a)))
        e_out.append((c.x + (ro + 0.014) * math.sin(a), c.y - (ro + 0.014) * math.cos(a)))
        e_in.append((c.x + (ro - 0.022) * math.sin(a), c.y - (ro - 0.022) * math.cos(a)))
    tip = (c.x + 0.56 * math.sin(amax + 0.12), c.y - 0.56 * math.cos(amax + 0.12))
    base_o = (0.16, -0.035)
    body = [base_o] + outer[1:] + [tip] + list(reversed(inner[1:])) + [(0.16, 0.03)]
    # Godot axes: outline must be counter-clockwise in (z, y).
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(body, body[1:] + body[:1]))
    if area < 0:
        body.reverse()
    b.add(yz_slab(body, 0.026, 0.008), "hull+ink", blade, at="_blade")
    edge = e_out + [tip] + list(reversed(e_in))
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(edge, edge[1:] + edge[:1]))
    if area < 0:
        edge.reverse()
    b.add(yz_slab(edge, 0.016, 0.004), "var:_edge", blade, at="_blade", ao=False)
    # A fuller groove line along the blade.
    groove = [(0.0, c.y - 0.5 * math.cos(a), c.x + 0.5 * math.sin(a)) for a in [amax * k / 10 * 0.8 + 0.08 for k in range(11)]]
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(sx * 0.013, p[1], p[2]) for p in groove], 0.006, 6), STEEL, blade, at="_blade")

    # --- the throwing knife (points down from the left hand).
    b.add(vm.cylinder(0.016, 0.018, 0.075, 10, 0.004), WRAP + "+ink", knife, at="_knife", local=tr(0, -0.015, 0))
    b.add(vm.ellipsoid(0.02, 0.02, 0.02, 10, 6), "accent", knife, at="_knife", local=tr(0, 0.065, 0))
    b.add(vm.rbox(0.075, 0.018, 0.03, 0.3), "accent+ink", knife, at="_knife", local=tr(0, -0.022, 0))
    leaf = [(0.0, 0.0), (0.024, -0.03), (0.03, -0.1), (0.018, -0.18), (0.0, -0.24), (-0.018, -0.18), (-0.03, -0.1),
            (-0.024, -0.03)]
    leaf.reverse()
    b.add(vm.slab(leaf, 0.012, 0.003), "var:_edge", knife, at="_knife", local=tr(0, -0.03, 0) @ rot(y=90), ao=False)
