"""Solstice, Mage (The Scions of Time): Halcyon's timekeeper, day and night.

Split down the middle, warm gold on her right and twilight blue on her
left, joined by a glowing seam: a fitted bodice in the two halves under a
high collar, a sash at the waist with a half-sun, half-moon clasp; the long
robe in deep night plum, flaring to the floor in soft folds, its open front
lined gold on the day side and blue on the night side, sun rays stitched
round the day hem and stars round the night hem, the team band at the hem.
Sleeves end in bell cuffs (gold right, blue left). A smooth face with a
warm eye and a cold eye under a circlet; a half crown of sun rays on the
day side and a glowing crescent on the night side. The sun floating at her
shoulder is a glowing core in a ring of long and short rays; the moon a
glowing crescent in its orbit ring.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr

DAY = "rgb:FFBE45"
NIGHT = "rgb:56608F"
ROBE = "rgb:3F3956"
SKIN = "rgb:D9B08A"


def half(bm, keep_neg_x):
    """Keeps one side of a mesh (x < 0 or x > 0), by face center."""
    kill = [f for f in bm.faces if (f.calc_center_median().x > 0.0) == keep_neg_x]
    vm.bmesh.ops.delete(bm, geom=kill, context='FACES')
    return bm


def torso_section(y):
    pts = [(0.74, 0.12, 0.09), (0.67, 0.2, 0.13), (0.56, 0.205, 0.135), (0.42, 0.185, 0.125),
           (0.3, 0.16, 0.112), (0.18, 0.15, 0.108), (0.04, 0.165, 0.118)]
    for a, b in zip(pts, pts[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return (pts[0][1], pts[0][2]) if y > pts[0][0] else (pts[-1][1], pts[-1][2])


def on_torso(x, y, n=3.0, lift=0.006, back=False):
    rx, rz = torso_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def robe_r(y):
    """Robe radii (rx, rz) at robe-local height y (0 at the waist, -0.82 hem)."""
    t = smoothstep(0.03, -0.82, y)
    return vm.lerp(0.175, 0.37, t ** 0.85), vm.lerp(0.13, 0.33, t ** 0.85)


def on_robe(a_deg, y, lift=0.004):
    """A point on the robe's surface at angle a (0 = front, + toward +X)."""
    rx, rz = robe_r(y)
    a = math.radians(a_deg)
    fold = 1.0 + 0.045 * smoothstep(-0.1, -0.8, y) * math.cos(7.0 * a)
    p = Vector((rx * fold * math.sin(a), y, rz * fold * math.cos(a)))
    n = Vector((math.sin(a) / rx, 0.0, math.cos(a) / rz)).normalized()
    return p + n * lift, n


def face(n):
    return vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def crescent(r, inner_r, offset, segs=24):
    """A flat crescent outline (counter-clockwise): the circle of radius r
    minus a circle of radius inner_r centered `offset` along X (negative:
    horns point to -X). The horns are where the two circles cross."""
    hx = (r * r - inner_r * inner_r + offset * offset) / (2.0 * offset)
    hy = math.sqrt(max(r * r - hx * hx, 1e-6))
    a0 = math.atan2(hy, hx)
    b0 = math.atan2(hy, hx - offset)
    pts = []
    for k in range(segs + 1):
        a = vm.lerp(-a0, a0, k / segs)
        pts.append((r * math.cos(a), r * math.sin(a)))
    for k in range(1, segs):
        a = vm.lerp(b0, -b0, k / segs)
        pts.append((offset + inner_r * math.cos(a), inner_r * math.sin(a)))
    return pts


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    robe = b.bone("robe")
    sun = b.bone("_sun")
    moon = b.bone("_moon")
    waist = vm.split(torso, hips, 0.12, 0.14)

    # --- legs under the robe: slim night hose and pointed slippers.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.48, -0.88)
        knee = vm.split(thigh, shin, -0.48, 0.14)
        hose = [(-0.3, 0.06, 0.064, 2.2), (-0.48, 0.054, 0.058, 2.2), (-0.7, 0.048, 0.05, 2.2), (-0.88, 0.044, 0.046, 2.2)]
        b.add(vm.loft(hose, 14, cap0=0.4, cap1=None), NIGHT, knee, at=name)
        shoe = [(-0.98, 0.058, 0.12, 2.8, 0.0, 0.045), (-0.955, 0.062, 0.126, 2.8, 0.0, 0.045),
                (-0.91, 0.056, 0.08, 2.4, 0.0, 0.018), (-0.86, 0.05, 0.054, 2.2)]
        b.add(vm.loft(shoe, 16, cap0=0.0, cap1=None), (DAY if side < 0 else NIGHT) + "+ink", shin, at=name)
        b.add(vm.loft([(-0.982, 0.06, 0.124, 4.0, 0.0, 0.045), (-0.965, 0.065, 0.13, 4.0, 0.0, 0.045)], 16,
                      cap0=0.0, cap1=0.0), "rgb:2A2638", shin, at=name)

    # --- the robe (robe pivot space: 0 at the waist), flaring with folds.
    def robe_rule(co):
        top = smoothstep(-0.12, 0.0, co[1])
        return {robe: 1.0 - top, hips: top}
    rings = []
    for k in range(13):
        y = vm.lerp(0.06, -0.82, k / 12.0)
        rx, rz = robe_r(y)
        rings.append((y, rx, rz, 2.2))
    body = vm.loft(rings, 42, cap0=None, cap1=None)

    def folds(co):
        a = math.atan2(co.x, co.z)
        f = 1.0 + 0.045 * smoothstep(-0.1, -0.8, co.y) * math.cos(7.0 * a)
        return Vector((co.x * f, co.y, co.z * f))
    vm.deform(body, folds)
    b.add(body, ROBE + "+ink", robe_rule, at="robe")
    # Inner hem facing (a band just inside the hem, so the open bottom reads).
    b.add(vm.band(-0.83, -0.74, 0.355, 0.315, 2.2, 0.02, segs=42), "rgb:2A2638", robe_rule, at="robe")
    # Team band at the hem.
    b.add(vm.band(-0.84, -0.79, 0.392, 0.352, 2.2, 0.03, segs=48), "team", robe_rule, at="robe")
    # Front opening: gold lining on the day side, blue on the night side.
    for sx, role in ((-1.0, DAY), (1.0, NIGHT)):
        pts, nrm, widths = [], [], []
        for k in range(12):
            y = vm.lerp(0.0, -0.78, k / 11.0)
            ang = sx * vm.lerp(7, 15, k / 11.0)
            p, n = on_robe(ang, y, lift=0.012)
            pts.append(p)
            nrm.append(n)
            widths.append(vm.lerp(0.05, 0.11, k / 11.0))
        b.add(vm.ribbon(pts, nrm, 0.08, 0.016, widths), role + "+ink", robe_rule, at="robe")
    # Seam glow down the middle of the robe front.
    pts = [on_robe(0, y, lift=0.012)[0] for y in (0.0, -0.2, -0.4, -0.6, -0.78)]
    b.add(vm.ribbon(pts, [on_robe(0, q.y)[1] for q in pts], 0.022, 0.016), "core", robe_rule, at="robe", ao=False)
    # Stitched sun rays round the day hem, stars round the night hem.
    for k in range(5):
        ang = -40 - 30 * k
        p, n = on_robe(ang, -0.7, lift=0.008)
        ray = vm.slab([(-0.03, 0.0), (0.03, 0.0), (0.0, 0.12)], 0.012, 0.004)
        b.add(ray, DAY, robe_rule, at="robe", local=tr(*p) @ face(n))
        q, m = on_robe(-ang, -0.68 + 0.04 * (k % 2), lift=0.008)
        star = []
        for j in range(10):
            a = math.radians(36 * j)
            r = 0.04 if j % 2 == 0 else 0.016
            star.append((r * math.sin(a), r * math.cos(a)))
        b.add(vm.slab(star, 0.012, 0.003), "rgb:D8E2FF", robe_rule, at="robe", local=tr(*q) @ face(m))

    # --- bodice: day half (-X) and night half (+X), glowing seam, collar.
    rings = [(0.04, 0.165, 0.118, 3.0), (0.18, 0.15, 0.108, 3.0), (0.3, 0.16, 0.112, 3.0), (0.42, 0.185, 0.125, 3.2),
             (0.56, 0.205, 0.135, 3.2), (0.67, 0.2, 0.13, 3.0), (0.74, 0.12, 0.09, 2.4)]
    b.add(half(vm.loft(rings, 32, cap0=None, cap1=0.3), True), DAY + "+ink", waist, at="torso")
    b.add(half(vm.loft(rings, 32, cap0=None, cap1=0.3), False), NIGHT + "+ink", waist, at="torso")
    for back in (False, True):
        pts, nrm = [], []
        for k in range(8):
            y = vm.lerp(0.75, 0.04, k / 7.0)
            p, n = on_torso(0.0, y, lift=0.004, back=back)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.03, 0.012), "core", waist, at="torso", ao=False)
    # Gold trim curving under the bust line on both halves.
    for sx in (-1.0, 1.0):
        pts, nrm = [], []
        for k in range(7):
            x = sx * vm.lerp(0.02, 0.17, k / 6.0)
            y = 0.44 - 0.04 * (k / 6.0)
            p, n = on_torso(x, y, lift=0.006)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.02, 0.008), "accent", torso, at="torso")
    # Sash with a half-sun, half-moon clasp.
    b.add(vm.band(0.04, 0.12, 0.172, 0.126, 3.0, 0.03), "accent", waist, at="torso")
    p, n = on_torso(0.0, 0.08, lift=0.03)
    b.add(vm.cylinder(0.055, 0.055, 0.025, 24, 0.006), "accent", torso, at="torso", local=tr(*p) @ rot(x=90) @ tr(0, -0.012, 0))
    disc = vm.cylinder(0.045, 0.045, 0.01, 24, 0.0)
    b.add(half(vm.cylinder(0.045, 0.045, 0.012, 24, 0.0), True), "var:_ray_mat", torso, at="torso",
          local=tr(p.x, p.y, p.z + 0.014) @ rot(x=90), ao=False)
    b.add(half(vm.cylinder(0.045, 0.045, 0.012, 24, 0.0), False), "var:_crescent_mat", torso, at="torso",
          local=tr(p.x, p.y, p.z + 0.014) @ rot(x=90), ao=False)
    del disc
    # High collar, split too.
    b.add(half(vm.band(0.72, 0.82, 0.12, 0.1, 2.4, 0.025), True), DAY + "+ink", torso, at="torso")
    b.add(half(vm.band(0.72, 0.82, 0.12, 0.1, 2.4, 0.025), False), NIGHT + "+ink", torso, at="torso")

    # --- arms: fitted sleeves, bell cuffs (gold right, blue left), gloves.
    for side, name, hand, cuff in ((1.0, "arm_l", "hand_l", NIGHT), (-1.0, "arm_r", "hand_r", DAY)):
        upper, fore = b.arm(name, -0.31)
        elbow = vm.split(upper, fore, -0.31, 0.12)
        sleeve = [(0.04, 0.062, 0.062, 2.0), (-0.08, 0.064, 0.062, 2.2), (-0.31, 0.052, 0.052, 2.2),
                  (-0.42, 0.05, 0.05, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), cuff + "+ink", elbow, at=name)
        # Puffed shoulder.
        b.add(vm.ellipsoid(0.085, 0.07, 0.085, 18, 10), cuff + "+ink", upper, at=name, local=tr(0, -0.02, 0))
        bell = [(-0.36, 0.054, 0.054, 2.0), (-0.44, 0.07, 0.07, 2.0), (-0.52, 0.095, 0.095, 2.0),
                (-0.55, 0.102, 0.102, 2.0)]
        b.add(vm.loft(bell, 20, cap0=None, cap1=None), cuff + "+ink", fore, at=name)
        b.add(vm.band(-0.56, -0.53, 0.106, 0.106, 2.0, 0.02), "accent", fore, at=name)
        b.add(vm.band(-0.55, -0.45, 0.09, 0.09, 2.0, 0.035), "rgb:2A2638", fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        b.add(vm.loft([(-0.5, 0.036, 0.036, 2.0), (hy + 0.04, 0.038, 0.04, 2.2)], 12, cap0=None, cap1=None), SKIN,
              fore, at=name)
        glove = [(hy + 0.05, 0.044, 0.048, 2.2), (hy + 0.01, 0.048, 0.056, 2.6),
                 (hy - 0.05, 0.044, 0.058, 2.8, 0.0, 0.01), (hy - 0.095, 0.034, 0.048, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), SKIN + "+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.017, 0.017, 2.0), (-0.048, 0.015, 0.015, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, SKIN, fore, at=name, local=tr(-0.038 * side, hy, 0.03) @ rot(z=-28 * side, x=-20))

    # --- head: a smooth face with a warm and a cold eye, circlet, half crown.
    b.add(vm.ellipsoid(0.13, 0.15, 0.135, 26, 16), SKIN + "+ink", head, at="head", local=tr(0, -0.01, 0))
    # Hair: a smooth cap swept back, night on the left, gold on the right.
    for keep_neg, role in ((True, DAY), (False, NIGHT)):
        cap = vm.sphere_patch(0.142, -180, 180, -10, 88, 32, 8, ry=0.16, rz=0.148, center=(0, -0.005, -0.008))
        vm.deform(cap, lambda co: Vector((co.x, co.y, co.z - 0.03 * smoothstep(0.0, 0.1, co.z))))
        kill = [f for f in cap.faces if f.calc_center_median().z > 0.06 and f.calc_center_median().y < 0.075]
        vm.bmesh.ops.delete(cap, geom=kill, context='FACES')
        b.add(half(cap, keep_neg), role + "+ink", head, at="head")
    # Long hair down the back.
    hair = [(0.04, 0.1, 0.07, 2.2, 0.0, -0.085), (-0.08, 0.09, 0.06, 2.2, 0.0, -0.12), (-0.2, 0.07, 0.05, 2.2, 0.0, -0.15),
            (-0.3, 0.045, 0.035, 2.2, 0.0, -0.165)]
    for keep_neg, role in ((True, DAY), (False, NIGHT)):
        b.add(half(vm.loft(hair, 20, cap0=None, cap1=0.3), keep_neg), role,
              lambda co: {head: 1.0 - smoothstep(-0.05, -0.22, co[1]), torso: smoothstep(-0.05, -0.22, co[1])},
              at="head")
    # Eyes: warm (day, her right) and cold (night, her left).
    for sx, role in ((-1.0, "var:_ray_mat"), (1.0, "var:_crescent_mat")):
        b.add(vm.ellipsoid(0.035, 0.016, 0.012, 12, 6), role, head, at="head",
              local=tr(0.05 * sx, 0.01, 0.124) @ rot(y=18 * sx), ao=False)
    # Circlet across the brow.
    b.add(vm.band(0.055, 0.075, 0.142, 0.146, 2.0, 0.012, cz=0.0), "accent", head, at="head",
          local=rot(x=-8))
    # Half crown of sun rays on the day side (alternating long and short).
    for i in range(5):
        a = math.radians(-95 + i * 20)
        L = 0.15 if i % 2 == 0 else 0.1
        ray = vm.slab([(-0.03, 0.0), (0.03, 0.0), (0.0, L)], 0.022, 0.006)
        b.add(ray, "var:_ray_mat", head, at="head",
              local=tr(math.sin(a) * 0.16, 0.06 + math.cos(a) * 0.16, -0.02) @ rot(z=-math.degrees(a)), ao=False)
    # Crescent on the night side.
    cres = vm.slab(crescent(0.11, 0.09, -0.05), 0.026, 0.006)
    b.add(cres, "var:_crescent_mat", head, at="head", local=tr(0.12, 0.17, -0.02) @ rot(z=50), ao=False)

    # --- the sun: a core in a ring of long and short rays (sun pivot space).
    b.add(vm.ellipsoid(0.13, 0.13, 0.13, 22, 14), "var:_sun_mat", sun, at="_sun", ao=False)
    for k in range(12):
        a = math.radians(30 * k)
        L = 0.15 if k % 2 == 0 else 0.09
        ray = vm.slab([(-0.04, 0.0), (0.04, 0.0), (0.0, L)], 0.03, 0.008)
        b.add(ray, "var:_ray_mat", sun, at="_sun",
              local=tr(math.sin(a) * 0.14, math.cos(a) * 0.14, 0) @ rot(z=-30 * k), ao=False)
    b.add(vm.torus(0.155, 0.012, 32, 6), "var:_ray_mat", sun, at="_sun", local=rot(x=90), ao=False)

    # --- the moon: a glowing crescent in its orbit ring (moon pivot space).
    moon_shape = vm.slab(crescent(0.16, 0.125, 0.085), 0.08, 0.02)
    b.add(moon_shape, "var:_moon_mat", moon, at="_moon", local=rot(z=180), ao=False)
    # Its shadowed side, dark, filling out the disc.
    b.add(vm.ellipsoid(0.12, 0.12, 0.03, 20, 8), "rgb:3A3656", moon, at="_moon", local=tr(-0.085, 0, -0.005))
    b.add(vm.torus(0.21, 0.014, 36, 6), "tint", moon, at="_moon", local=rot(x=90), ao=False)
    for k in range(3):
        a = math.radians(40 + 120 * k)
        b.add(vm.ellipsoid(0.02, 0.02, 0.02, 10, 6), "tint", moon, at="_moon",
              local=tr(0.21 * math.cos(a), 0.21 * math.sin(a), 0), ao=False)
