"""Roche, Enchanter (Ouros): a slender tide-caller in a fitted gravity suit.

A smooth round helm with a two-part crescent visor and a silver orbit ridge;
a soft moon-gray cowl collar; a fitted suit with panel seams, a sculpted
chest plate and slim pauldrons; the team belt with a crescent buckle and a
long tabard hanging from it, a crescent sigil on its front; silver bracers
over slim gloves; sleek boots with knee guards. Round her waist, the broken
ring of moon debris: faceted rocks, most of them glowing silver-teal (they
fill with light as her Tidal Mass grows), the dark ones split by a glowing
seam.
"""

import math
import random

import vm
from vm import Vector, rot, smoothstep, tr

SEAM = "rgb:2A3042"
GLOVE = "rgb:3C445C"
BOOT = "rgb:323A50"


TORSO = [(0.06, 0.15, 0.115, 2.8), (0.2, 0.142, 0.106, 2.6), (0.3, 0.15, 0.11, 2.6), (0.42, 0.178, 0.122, 2.8),
         (0.54, 0.19, 0.125, 3.0), (0.62, 0.182, 0.118, 2.8), (0.68, 0.13, 0.1, 2.4)]


def torso_section(y):
    for a, b in zip(TORSO, TORSO[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t), vm.lerp(a[3], b[3], t)
    r = TORSO[0] if y < TORSO[0][0] else TORSO[-1]
    return r[1], r[2], r[3]


def on_torso(x, y, lift=0.006, front=1.0):
    """A point on the torso's front (or back, front=-1) at (x, y) and its normal."""
    rx, rz, n = torso_section(y)
    x = max(-rx * 0.98, min(rx * 0.98, x))
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n) * front
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def facet(bm):
    """Splits every edge so each face shades flat (cut stone)."""
    vm.bmesh.ops.split_edges(bm, edges=bm.edges[:])
    return bm


def rock(rng, rx, ry, rz, segs=7, rings=5, rough=0.28):
    bm = vm.ellipsoid(rx, ry, rz, segs, rings)
    for v in bm.verts:
        k = 1.0 + rng.uniform(-rough, rough * 0.6)
        v.co = Vector((v.co.x * k, v.co.y * (1.0 + rng.uniform(-rough, rough) * 0.5), v.co.z * k))
    return facet(bm)


def crescent(r, half, lo, hi, tip_lo, tip_hi, center, segs=24, rings=3):
    """A crescent strip on a sphere of radius r: pitch from lo to hi at the
    middle, narrowing to tip_lo..tip_hi at yaw +-half (degrees)."""
    bm = vm.sphere_patch(r, -half, half, 0.0, 1.0, segs, rings, center=center)
    c = Vector(center)
    for v in bm.verts:
        d = v.co - c
        yaw = math.degrees(math.atan2(d.x, d.z))
        t = d.y / (r * math.sin(math.radians(1.0)) + 1e-9)
        u = (yaw / half) ** 2
        p = math.radians(vm.lerp(vm.lerp(lo, tip_lo, u), vm.lerp(hi, tip_hi, u), min(max(t, 0.0), 1.0)))
        y = math.radians(yaw)
        v.co = c + Vector((r * math.cos(p) * math.sin(y), r * math.sin(p), r * math.cos(p) * math.cos(y)))
    return bm


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    waist = vm.split(torso, hips, 0.14, 0.14)

    # --- legs: slim suit legs, knee guards, sleek boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.44, -0.81)
        knee = vm.split(thigh, shin, -0.44, 0.14)
        leg = [(0.07, 0.078, 0.08, 2.3), (-0.06, 0.08, 0.084, 2.3), (-0.25, 0.068, 0.072, 2.3), (-0.44, 0.056, 0.06, 2.3),
               (-0.55, 0.058, 0.062, 2.3, 0.0, -0.004), (-0.66, 0.05, 0.054, 2.3)]
        b.add(vm.loft(leg, 18, cap0=0.6, cap1=None), "hull+ink", knee, at=name)
        # Outer seam down the leg.
        pts = [(side * 0.079, 0.0, 0.0), (side * 0.07, -0.2, 0.0), (side * 0.058, -0.42, 0.0), (side * 0.057, -0.55, 0.0)]
        b.add(vm.tube(pts, 0.009, 6), SEAM, knee, at=name)
        # Knee guard: a rounded shell over the knee.
        b.add(vm.sphere_patch(0.066, -60, 60, -38, 40, 12, 8, ry=0.085, rz=0.07, center=(0, -0.44, 0.0)), "trim+ink",
              knee, at=name)
        b.add(vm.ellipsoid(0.016, 0.016, 0.01, 10, 6), "accent", shin, at=name, local=tr(0, -0.44, 0.072))
        # Sleek boot: pointed toe, thin dark sole, a cuff.
        boot = [(-0.88, 0.055, 0.105, 3.0, 0.0, 0.045), (-0.86, 0.06, 0.112, 3.0, 0.0, 0.048),
                (-0.82, 0.056, 0.09, 2.6, 0.0, 0.026), (-0.74, 0.054, 0.062, 2.2, 0.0, 0.004), (-0.62, 0.056, 0.06, 2.2)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), BOOT + "+ink", shin, at=name)
        b.add(vm.loft([(-0.885, 0.057, 0.108, 4.0, 0.0, 0.046), (-0.872, 0.062, 0.115, 4.0, 0.0, 0.048)], 18,
                      cap0=0.0, cap1=0.0), "rgb:121520", shin, at=name)
        b.add(vm.band(-0.64, -0.61, 0.061, 0.066, 2.2, 0.014), "accent", shin, at=name)

    # --- pelvis.
    b.add(vm.loft([(-0.12, 0.13, 0.1, 2.6, 0.0, 0.005), (-0.03, 0.17, 0.115, 2.8), (0.1, 0.16, 0.115, 2.8)], 24,
                  cap0=0.35, cap1=None), "hull+ink", hips, at="hips")

    # --- torso: fitted suit, narrow waist, chest plate, seams.
    b.add(vm.loft(TORSO, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    # Chest plate: a raised, slightly darker shell over the upper chest.
    plate = vm.sphere_patch(1.0, -55, 55, -18, 22, 14, 8)
    def to_chest(co):
        yaw = math.atan2(co.x, co.z)
        y = 0.5 + co.y * 0.32
        p, n = on_torso(math.sin(yaw) * 0.19, y, lift=0.012)
        return p
    b.add(vm.deform(plate, to_chest), "paint2+ink", torso, at="torso")
    # Seams: down the sides and under the chest plate.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(9):
            y = vm.lerp(0.62, 0.08, k / 8.0)
            rx, rz, n = torso_section(y)
            p = Vector((sx * rx * 0.985, y, 0.0))
            pts.append(p + Vector((sx * 0.004, 0, 0)))
            nrm.append(Vector((sx, 0, 0)))
        b.add(vm.ribbon(pts, nrm, 0.022, 0.012), SEAM, waist, at="torso")
    pts, nrm = [], []
    for k in range(13):
        x = vm.lerp(-0.14, 0.14, k / 12.0)
        p, n = on_torso(x, 0.38 + 0.03 * math.cos(x / 0.14 * math.pi * 0.5), lift=0.006)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.024, 0.014), "accent", torso, at="torso")
    # Back: a spine plate with two vents.
    p, n = on_torso(0.0, 0.42, lift=0.01, front=-1.0)
    b.add(vm.rbox(0.13, 0.26, 0.04, 0.4), "trim+ink", torso, at="torso", local=tr(*p))
    for sy in (0.36, 0.48):
        b.add(vm.rbox(0.09, 0.025, 0.02, 0.4), "tint", torso, at="torso", local=tr(p.x, sy, p.z - 0.02), ao=False)

    # Team belt, crescent buckle.
    b.add(vm.band(0.235, 0.285, 0.155, 0.116, 2.7, 0.03), "team", waist, at="torso")
    p, n = on_torso(0.0, 0.26, lift=0.03)
    b.add(vm.cylinder(0.042, 0.042, 0.02, 20, 0.005), "accent", torso, at="torso", local=tr(*p) @ rot(x=90) @ tr(0, -0.01, 0))
    b.add(vm.cylinder(0.034, 0.034, 0.02, 20, 0.004), SEAM, torso, at="torso",
          local=tr(p.x + 0.014, p.y + 0.008, p.z + 0.006) @ rot(x=90) @ tr(0, -0.01, 0))

    # Tabard: hangs from the belt over the front of the hips and thighs.
    def tab_rule(co):
        y = co[1]
        low = smoothstep(0.2, -0.2, y)
        mid = smoothstep(0.3, 0.15, y)
        return {torso: 1.0 - mid, hips: mid * (1.0 - low * 0.5), b.bone("leg_l", "thigh"): mid * low * 0.25,
                b.bone("leg_r", "thigh"): mid * low * 0.25}
    pts, nrm, widths = [], [], []
    for k in range(13):
        t = k / 12.0
        y = vm.lerp(0.25, -0.33, t)
        if y > 0.06:
            p, n = on_torso(0.0, y, lift=0.035)
        else:
            p, n = on_torso(0.0, 0.06, lift=0.035)
            p = p + Vector((0, y - 0.06, 0.02 * (0.06 - y)))
            n = Vector((0, 0.12, 1)).normalized()
        pts.append(p)
        nrm.append(n)
        widths.append(vm.lerp(0.2, 0.23, t) if t < 0.85 else vm.lerp(0.23, 0.08, (t - 0.85) / 0.15))
    b.add(vm.ribbon(pts, nrm, 0.21, 0.016, widths), "tint+ink", tab_rule, at="torso")
    # Silver hem on the tabard and a crescent sigil.
    for sx in (-1.0, 1.0):
        edge = [p + Vector((sx * (w * 0.5 - 0.012), 0, 0.006)) for p, w in zip(pts[:11], widths[:11])]
        b.add(vm.tube(edge, 0.008, 6), "accent", tab_rule, at="torso")
    c = Vector(pts[5]) + Vector((0, 0, 0.012))
    moon = []
    for k in range(13):
        a = math.radians(vm.lerp(-130, 130, k / 12.0))
        moon.append((c.x + 0.05 * math.sin(a), c.y + 0.05 * math.cos(a), c.z))
    radii = [0.004 + 0.012 * math.sin(math.pi * k / 12.0) for k in range(13)]
    b.add(vm.tube(moon, 0.012, 8, radii), "accent", tab_rule, at="torso")

    # Cowl collar: a soft rolled collar round the neck.
    cowl = [(0.6, 0.15, 0.1, 2.4), (0.64, 0.165, 0.118, 2.4), (0.69, 0.145, 0.112, 2.3), (0.73, 0.11, 0.095, 2.1),
            (0.75, 0.09, 0.085, 2.0)]
    b.add(vm.loft(cowl, 28, cap0=None, cap1=None), "tint+ink", torso, at="torso")
    b.add(vm.loft([(0.69, 0.115, 0.1, 2.0), (0.78, 0.075, 0.075, 2.0)], 18, cap0=None, cap1=None), "trim", torso,
          at="torso")

    # --- arms: slim sleeves, pauldrons, silver bracers, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.27)
        elbow = vm.split(upper, fore, -0.27, 0.12)
        sleeve = [(0.05, 0.058, 0.058, 2.0), (0.0, 0.068, 0.065, 2.2), (-0.13, 0.058, 0.056, 2.2),
                  (-0.27, 0.05, 0.05, 2.2), (-0.42, 0.046, 0.046, 2.2), (-0.47, 0.046, 0.046, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        # Pauldron: a rounded shell over the shoulder with a silver edge.
        b.add(vm.sphere_patch(0.088, -180, 180, -5, 90, 18, 6, ry=0.07, center=(0, -0.02, 0)), "trim+ink", upper,
              at=name)
        b.add(vm.torus(0.087, 0.011, 22, 6), "accent", upper, at=name, local=tr(0, -0.022, 0))
        # Bracer (the old model's silver cuffs): a wide band with a ridge.
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        b.add(vm.loft([(hy + 0.015, 0.054, 0.054, 2.2), (hy + 0.035, 0.064, 0.064, 2.2), (hy + 0.12, 0.06, 0.06, 2.2),
                       (hy + 0.135, 0.05, 0.05, 2.2)], 18, cap0=0.0, cap1=0.0), "accent+ink", fore, at=name)
        b.add(vm.torus(0.063, 0.008, 20, 6), "tint", fore, at=name, local=tr(0, hy + 0.08, 0), ao=False)
        glove = [(hy + 0.02, 0.04, 0.044, 2.2), (hy - 0.02, 0.044, 0.052, 2.6),
                 (hy - 0.08, 0.04, 0.054, 2.8, 0.0, 0.008), (hy - 0.12, 0.03, 0.045, 2.8, 0.0, 0.01)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), GLOVE + "+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.016, 0.016, 2.0), (-0.05, 0.014, 0.014, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, GLOVE, fore, at=name, local=tr(-0.036 * side, hy - 0.01, 0.03) @ rot(z=-28 * side, x=-20))

    # --- head: smooth round helm, crescent visor, orbit ridge, ear discs.
    b.add(vm.ellipsoid(0.17, 0.172, 0.162, 30, 18), "trim+ink", head, at="head", local=tr(0, 0, -0.01))
    b.add(crescent(0.178, 54, -1, 15, -9, -4, (0, 0.0, -0.01)), "var:_visor_mat", head, at="head", ao=False)
    b.add(crescent(0.178, 22, -20, -14, -19, -15, (0, 0.0, -0.01), 14, 2), "var:_visor_mat", head, at="head",
          ao=False)
    # Silver brow over the visor.
    rim = []
    for k in range(25):
        u = (k / 24.0) * 2.0 - 1.0
        yaw = math.radians(56 * u)
        pt = math.radians(vm.lerp(18.5, -2.0, u * u))
        rim.append((0.179 * math.sin(yaw) * math.cos(pt), 0.179 * math.sin(pt), -0.01 + 0.179 * math.cos(yaw) * math.cos(pt)))
    b.add(vm.tube(rim, 0.011, 6, [0.004 + 0.008 * math.sin(math.pi * k / 24.0) for k in range(25)]), "accent", head,
          at="head")
    # Orbit ridge: a raised band over the crown, front to back.
    ridge = []
    for k in range(19):
        a = math.radians(vm.lerp(28, 165, k / 18.0))
        ridge.append((0.0, 0.176 * math.sin(a), -0.01 + 0.168 * math.cos(a)))
    b.add(vm.tube(ridge, 0.016, 8), "hull", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.044, 0.03, 18, 0.008), "hull+ink", head, at="head",
              local=tr(0.158 * sx, -0.01, -0.02) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.022, 0.022, 0.012, 14, 0.003), "accent", head, at="head",
              local=tr(0.188 * sx, -0.01, -0.02) @ rot(z=-90 * sx))

    # --- the debris ring: one faceted rock per chip (the chips follow their
    # own orbit, bob and fall on death).
    rng = random.Random(7)
    for i in range(9):
        path = "_chips[%d]" % i
        chip = b.bone(path)
        if i % 3 != 1:
            # Glowing moon-crystal: a cut stone with a sharper shard on it.
            b.add(rock(rng, 0.085, 0.06, 0.07), "var:_chip_mat", chip, at=path, ao=False)
            b.add(rock(rng, 0.032, 0.06, 0.03, 5, 3, 0.15), "var:_chip_mat", chip, at=path,
                  local=tr(0.03, 0.05, 0.01) @ rot(z=-25, x=15), ao=False)
        else:
            # Dark moon rock split by a glowing seam.
            b.add(rock(rng, 0.09, 0.062, 0.075), "rgb:6A7390", chip, at=path, ao=False)
            seam = [(-0.07, 0.03, 0.05), (-0.02, 0.0, 0.072), (0.03, 0.02, 0.068), (0.075, -0.015, 0.04)]
            b.add(vm.tube(seam, 0.012, 6), "var:_chip_mat", chip, at=path, ao=False)
