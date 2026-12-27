"""Destroyed tower: the station-ceramic keep of tower.py, blown open. Made by
Opus 5.6 (Dec 2026). Built in meters for TowerRuin's pad.

The hex pad is split along a crack that still glows. The shaft is snapped off
in a jagged ring, low at the front right and high at the back left, so the
match camera looks down into the coals inside. The tower's own parts lie
round it: two crown claws, the cracked orb, a piece of the ring, a corner of
the head, an armor slab with its arrow slit, a snapped buttress. No team
light anywhere: the strips and slots are dead glass.

Nodes: Body (static), its two tilted pad halves (0/0 and 0/1), Core (the
coals; pulse), Door (the leaf, hanging on its left hinge; swing it round Y),
Cable (torn cable, hangs from its top end), Plate (loose armor plate, hinged
at its foot; rock it round Z).
"""

import math
import random

import bmesh
import vm
from mathutils import noise
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

MAT = "rgb:FFFFFF"
EMBER = "part:Core"
CERAMIC, STEEL, TRIM, GUN = "A3A7B0", "747A86", "50555F", "343840"
GLASS, OCHRE, SOOT, BLACK = "3E4856", "8E7040", "1E1B1B", "15161A"


def hexagon(r, cut=None):
    return [(r * math.cos(math.radians(60 * i)), r * math.sin(math.radians(60 * i))) for i in range(6)]


def height(a):
    """How high the broken shaft stands in direction `a` (degrees from +X
    toward +Z): highest at the back left, lowest at the front right."""
    return 1.60 + 0.36 * math.cos(math.radians(a - 225))


def charred(base, amount=0.0, top=None, reach=0.5):
    """Paint `base`, blackened in patches: `amount` all over, and fully
    toward height `top` over `reach` meters. Works on model coordinates."""
    c, s = k.srgb(base), k.srgb(SOOT)

    def fn(co):
        n = noise.noise(Vector(co) * 2.4) * 0.5 + noise.noise(Vector(co) * 6.0) * 0.25
        f = amount + n * 0.7
        if top is not None:
            limit = top(co) if callable(top) else top
            f = max(f, smoothstep(limit - reach, limit, co.y + n * 0.35))
        f = min(max(f, 0.0), 0.93)
        return tuple(c * (1 - f) + s * f)
    return fn


def rod(r, h, segs=8):
    ring = [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs)) for i in range(segs)]
    return vm.moved(k.sweep([(0, 0, 0), (0, 0, h)], (1, 0, 0), ring), rot(-90, 0, 0))


def cut(bm, step):
    """Cuts a flat (XY) plate into cells, so soot can shade across it."""
    xs, ys = [v.co.x for v in bm.verts], [v.co.y for v in bm.verts]
    for axis, lo, hi in ((0, min(xs), max(xs)), (1, min(ys), max(ys))):
        n = max(1, round((hi - lo) / step))
        for i in range(1, n):
            p, no = [0, 0, 0], [0, 0, 0]
            p[axis], no[axis] = lerp(lo, hi, i / n), 1
            bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=p, plane_no=no)
    return bm


def chip(rng, x, y, z):
    """A broken lump of the wall."""
    pts = []
    for _ in range(11):
        v = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        pts.append((v.x * x, v.y * y, v.z * z))
    return k.shard(pts, 0)


def claw(upper_from=0.0):
    """One claw of the tower's crown, in the crown's space (it reaches up
    +Y and out along +Z)."""
    parts = []
    if upper_from <= 0.0:
        parts.append(k.sweep([(0, 0.06, 0.60), (0, 0.24, 0.84), (0, 0.52, 0.95)], (1, 0, 0), [[(-w, -d), (w, -d), (w, d), (-w, d)] for w, d in ((0.13, 0.09), (0.12, 0.08), (0.10, 0.07))]))
        parts.append(vm.moved(rod(0.085, 0.30, 10), tr(0.15, 0.49, 0.95) @ rot(0, 0, 90)))
    parts.append(k.bevel(k.sweep([(0, 0.46, 0.95), (0, 0.80, 0.95), (0, 1.12, 0.78), (0, 1.40, 0.44)], (1, 0, 0),
                                 [[(-w, -d), (w, -d), (w * 0.45, d), (-w * 0.45, d)] for w, d in ((0.13, 0.08), (0.15, 0.10), (0.11, 0.08), (0.02, 0.016))]), 0.012))
    return parts


def head_corner():
    """A quarter of the flared head: lower lip, dead collar, upper lip."""
    prof = [(0.60, 0.0), (0.76, 0.12), (0.82, 0.30), (0.80, 0.34), (0.71, 0.35), (0.71, 0.51), (0.82, 0.52), (0.84, 0.57), (0.74, 0.66)]
    g = []
    n = 13
    for i in range(n):
        a = math.radians(lerp(2, 88, i / (n - 1)))
        c, s = math.cos(a), math.sin(a)
        row = []
        for j, (r, y) in enumerate(prof):
            q = (abs(c) ** 6 + abs(s) ** 6) ** (-1 / 6)
            row.append((r * q * c, y, r * q * s))
        g.append(row)
    return vm.merge(*k.shell(g, 0.07))


def build(b):
    rng = random.Random(11)
    body = b.bone("Body")

    def put(bm, m=None, color=CERAMIC, dirt=0.18, top=None, reach=0.5, role=MAT, bone=None, at="", flat=True, glow=False):
        """Places a piece, painted in the finished place's coordinates."""
        vm.moved(bm, m if m is not None else tr())
        b.add(bm, role, body if bone is None else bone, at=at, color=None if glow else color if callable(color) else charred(color, dirt, top, reach), flat=flat, ao=not glow)

    def fallen(bm, m, sink=0.03, floor=0.0, **kw):
        """Drops a piece until its lowest point is `sink` into the floor."""
        vm.moved(bm, m)
        low = min(v.co.y for v in bm.verts)
        put(bm, tr(0, floor - sink - low, 0), **kw)

    # ---- the pad: two halves along one crack, each layer as on the tower.
    crack = [(-1.45, -0.05), (-1.12, 0.07), (-0.84, -0.03), (-0.5, 0.06), (0.0, 0.0), (0.5, -0.07), (0.86, 0.05), (1.10, -0.06), (1.45, 0.04)]
    lie = rot(-90, 0, 0)

    def line(z):
        for (z0, x0), (z1, x1) in zip(crack, crack[1:]):
            if z <= z1:
                return lerp(x0, x1, max(0.0, (z - z0) / (z1 - z0)))
        return crack[-1][1]
    for i, s in enumerate((-1, 1)):
        half = b.path("Body") + "/%d" % i
        bone = b.bone(half)
        for r, y, h, w, paint, gap in ((1.50, 0.15, 0.16, 0.03, TRIM, 0.035), (1.36, 0.28, 0.13, 0.03, CERAMIC, 0.06), (1.06, 0.38, 0.10, 0.025, TRIM, 0.05)):
            e = 0.866 * r
            ys = [y0 for y0 in (-e, -1.10, -0.84, -0.5, 0.0, 0.5, 0.86, 1.12, e) if abs(y0) <= e + 1e-6]
            edge = [(line(-y0) + s * gap - s * 0.08, y0) for y0 in ys]
            outer = [(r * math.cos(math.radians(a)) - s * 0.08, r * math.sin(math.radians(a))) for a in ((-60, 0, 60) if s > 0 else (120, 180, 240))]
            plate = cut(vm.slab(outer + (edge[::-1] if s > 0 else edge), h, w, 1), 0.55)
            put(plate, tr(0, y, 0) @ lie, color=paint, dirt=0.22, bone=bone, at=half)
        # Dead light strips and bolts round the rim; two strips are gone.
        for j in range(6):
            a = 60 * j
            x = math.sin(math.radians(a)) * 1.295
            if (x > 0.1) != (s > 0) or abs(x) < 0.1:
                continue
            m = tr(-s * 0.08, 0, 0) @ rot(0, a, 0)
            put(k.block(0.62, 0.055, 0.05, 0.012), m @ tr(0, 0.155, 1.295), color=GLASS if j != 1 else BLACK, dirt=0.0, bone=bone, at=half)
            for t in (-1, 1):
                put(rod(0.05, 0.05, 6), m @ tr(t * 0.50, 0.335, 1.07), color=GUN, bone=bone, at=half)
    # The crack itself, still hot, under the pad.
    glow = [(x, 0.20, z) for z, x in crack if abs(z) < 1.3]
    put(k.sweep(glow, (1, 0, 0), [(-0.055, -0.02), (0.055, -0.02), (0.055, 0.02), (-0.055, 0.02)]), glow=True, role=EMBER)
    for p in ([(0.03, 0.352, 1.12), (0.20, 0.355, 1.02), (0.34, 0.35, 1.08), (0.52, 0.345, 0.98)], [(-0.02, 0.352, -1.08), (-0.22, 0.352, -1.00), (-0.36, 0.35, -1.10)]):
        put(k.sweep(p, (0, 0, 1), [[(-w, -0.012), (w, -0.012), (w, 0.012), (-w, 0.012)] for w in [0.028 * (1 - 0.8 * i / (len(p) - 1)) for i in range(len(p))]]), glow=True, role=EMBER)

    # ---- the plinth and the snapped shaft.
    put(vm.loft([(0.36, 0.86, 0.86, 6.0), (0.62, 0.86, 0.86, 6.0), (0.90, 0.74, 0.74, 6.0), (1.02, 0.66, 0.66, 6.0)], 28, cap0=0.0, cap1=0.0), color=CERAMIC, dirt=0.16, top=1.35, reach=0.8, flat=False)
    put(vm.band(0.98, 1.09, 0.70, 0.70, 6.0, 0.10, 24), color=GUN)
    n = 36
    tops = [height(360 * i / n) + (0.10 if i % 3 == 0 else -0.07 if i % 3 == 1 else 0.01) + rng.uniform(-0.05, 0.05) for i in range(n)]
    tube = bmesh.new()
    loops = []
    for r, f in ((0.585, 0.0), (0.585, 0.45), (0.585, 0.8), (0.58, 1.0), (0.47, 0.97), (0.46, 0.5), (0.44, 0.0)):
        low = 0.95 if r > 0.5 else 1.24
        ring = vm.superellipse(r, r, 5.0, n)
        loops.append([tube.verts.new((x, lerp(low, tops[i], f), z)) for i, (x, z) in enumerate(ring)])
    for u, v in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            tube.faces.new((u[i], u[j], v[j], v[i]))
    tube.faces.new(loops[0])
    tube.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(tube, faces=tube.faces)
    wall, hot, soot = k.srgb(TRIM), k.srgb("C2552A"), k.srgb(SOOT)

    def shaft(co):
        if max(abs(co.x), abs(co.z)) < 0.50:     # inside: lit from below by the coals
            f = smoothstep(1.75, 1.22, co.y)
            return tuple(soot * (1 - f) + hot * f)
        f = smoothstep(1.1, 1.7, co.y) * 0.7
        return tuple(wall * (1 - f) + soot * f)
    put(tube, color=shaft)
    # Coals: a glowing bed with dark lumps on it.
    core = b.bone("Core")
    b.add(vm.ellipsoid(0.36, 0.045, 0.36, 14, 6), EMBER, core, at="Core", local=tr(0, -0.03, 0), ao=False)
    for i in range(6):
        a = math.radians(60 * i + 20)
        bm = chip(rng, 0.10, 0.06, 0.10)
        put(bm, tr(0.27 * math.cos(a), 1.33, 0.27 * math.sin(a)), color=SOOT, dirt=0.0)
    for i in range(3):
        a = math.radians(120 * i + 70)
        b.add(chip(rng, 0.07, 0.06, 0.07), EMBER, core, at="Core", local=tr(0.13 * math.cos(a), 0.03, 0.13 * math.sin(a)), ao=False, flat=True)

    # Armor slabs, broken off where the shaft is; the right one is the loose Plate.
    burnt = {"top": lambda co: height(math.degrees(math.atan2(co.z, co.x))) + 0.10, "reach": 0.55}
    for i in (0, 2, 3):
        face = rot(0, 90 * i, 0)
        xs = (0.50, 0.34, 0.22, 0.06, -0.10, -0.24, -0.38, -0.50)
        tip = []
        for j, x in enumerate(xs):
            p = face @ Vector((x, 0, 0.655))
            tip.append((x * 0.97, height(math.degrees(math.atan2(p.z, p.x))) - 1.14 + (0.09 if j % 2 else -0.08) + rng.uniform(-0.04, 0.04)))
        put(cut(k.plate([(-0.50, 0.0), (0.50, 0.0)] + tip, 0.15, 0.02), 0.34), face @ tr(0, 1.14, 0.655), color=CERAMIC, dirt=0.10, **burnt)
        for x in (-0.40, 0.40):
            put(vm.ellipsoid(0.036, 0.036, 0.024, 6, 4), face @ tr(x, 1.24, 0.735), color=GUN)
    for i in range(4):
        # Dead light slots at the corners, cut short with the wall.
        a = 45 + 90 * i
        p = rot(0, a, 0) @ Vector((0, 0, 1))
        top = height(math.degrees(math.atan2(p.z, p.x))) - 0.10
        if top > 1.30:
            put(k.block(0.13, top - 1.14, 0.06, 0.012), rot(0, a, 0) @ tr(0, (top + 1.14) / 2, 0.735), color=GLASS, dirt=0.0)
            put(k.block(0.24, 0.10, 0.12, 0.02), rot(0, a, 0) @ tr(0, 1.32, 0.755), color=TRIM)
    plate = b.bone("plate")
    b.add(cut(k.plate([(-0.31, 0.0), (0.31, 0.0), (0.30, 0.36), (0.20, 0.50), (0.08, 0.44), (-0.04, 0.62), (-0.18, 0.55), (-0.30, 0.66)], 0.13, 0.02), 0.3), MAT, plate, at="plate", local=rot(0, 0, -27) @ rot(0, 90, 0) @ tr(0, 0, 0.03),
          color=charred(CERAMIC, 0.2, 0.75, 0.6), flat=True)
    for x in (-0.22, 0.22):
        b.add(vm.ellipsoid(0.034, 0.034, 0.024, 6, 4), MAT, plate, at="plate", local=rot(0, 0, -27) @ rot(0, 90, 0) @ tr(x, 0.10, 0.10), color=charred(GUN))
    # Bent bars and pipes torn out of the wall.
    for a, l, bend, r in ((205, 0.24, 0.07, 0.017), (236, 0.16, -0.06, 0.022), (262, 0.22, 0.10, 0.017), (165, 0.18, 0.05, 0.017), (322, 0.24, 0.14, 0.022), (20, 0.18, 0.12, 0.017)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        y = height(a)
        q = 0.52 * (abs(c) ** 5 + abs(s) ** 5) ** -0.2
        put(vm.tube([(c * q, y - 0.15, s * q), (c * (q + 0.02), y + l * 0.55, s * (q + 0.02)), (c * (q + bend), y + l, s * (q + bend))], r, 4), color=GUN, flat=False)

    # ---- buttresses: three stand, the front right one is snapped.
    rings = ((0.17, 0.12), (0.16, 0.12), (0.13, 0.10), (0.09, 0.07))
    path = [(0, 0.44, 1.14), (0, 0.86, 1.10), (0, 1.34, 0.96), (0, 1.74, 0.82)]
    secs = [[(-w, -d), (w, -d), (w * 0.7, d), (-w * 0.7, d)] for w, d in rings]
    for i in range(4):
        m = rot(0, 45 + 90 * i, 0)
        if i == 1:
            m = m @ tr(0, 0.38, 1.15) @ rot(9, 0, -4) @ tr(0, -0.38, -1.15)
        put(k.block(0.46, 0.18, 0.42, 0.04, (0.72, 0.72)), m @ tr(0, 0.41, 1.15), color=TRIM)
        if i == 0:
            stub = k.shard([(-0.17, 0.44, 1.26), (0.17, 0.44, 1.26), (-0.17, 0.44, 1.02), (0.17, 0.44, 1.02), (-0.15, 0.72, 1.22), (0.12, 0.98, 1.17), (0.15, 0.84, 1.02), (-0.13, 0.78, 1.00)], 0.012)
            put(stub, m, color=CERAMIC, top=1.0, reach=0.4)
            put(vm.tube([(0.02, 0.60, 1.08), (0.03, 0.98, 1.06), (0.10, 1.12, 1.10)], 0.026, 5), m, color=GUN, flat=False)
            continue
        put(k.bevel(k.sweep(path, (1, 0, 0), secs), 0.015), m, color=CERAMIC, dirt=0.18, top=1.95, reach=0.7)
        put(rod(0.055, 0.78, 6), m @ tr(0, 0.50, 0.93) @ rot(-9, 0, 0), color=GUN, flat=False)
        put(rod(0.085, 0.36, 8), m @ tr(0, 0.62, 0.905) @ rot(-9, 0, 0), color=OCHRE, flat=False)

    # ---- door: the frame holds, the leaf hangs open, coals glow behind it.
    put(k.plate(k.chamfered(0.62, 0.86, 0.12), 0.16, 0.02), tr(0, 0.86, 0.80) @ rot(0, 0, 2), color=TRIM)
    put(k.plate(k.chamfered(0.44, 0.70, 0.08), 0.05, 0.012), tr(0, 0.83, 0.872), color=BLACK, dirt=0.0)
    put(k.plate([(-0.18, -0.03), (0.18, -0.03), (0.16, 0.02), (0.07, 0.05), (0.02, 0.02), (-0.08, 0.08), (-0.17, 0.03)], 0.03, 0.005), tr(0, 0.55, 0.892), glow=True, role=EMBER)
    put(k.block(0.40, 0.045, 0.20, 0.012), tr(0.03, 1.37, 0.82) @ rot(0, 0, -7), color=TRIM)
    put(k.block(0.60, 0.10, 0.24, 0.02), tr(0, 0.45, 0.99) @ rot(0, 5, 0), color=CERAMIC)
    door = b.bone("door")
    hang = rot(0, -68, 0) @ rot(0, 0, -6)
    b.add(k.plate(k.chamfered(0.42, 0.68, 0.08), 0.05, 0.012), MAT, door, at="door", local=hang @ tr(0.215, 0.36, 0), color=charred(STEEL, 0.2), flat=True)
    for a in (-28, 28):
        for z in (-0.035, 0.035):
            b.add(k.bar(0.045, 0.54, 0.02), MAT, door, at="door", local=hang @ tr(0.215, 0.36, z) @ rot(0, 0, a), color=charred(TRIM), flat=True)
    b.add(rod(0.03, 0.14, 6), MAT, door, at="door", local=tr(0, 0.52, 0), color=charred(GUN))

    # Ladder, peeled off the back wall; the riser pipe, snapped.
    for s in (-1, 1):
        put(vm.tube([(s * 0.15, 0.50, -0.93), (s * 0.15, 1.05, -0.84), (s * 0.15, 1.42, -0.86), (s * 0.155, 1.78, -1.04), (s * 0.17, 1.98 + 0.06 * s, -1.30)], 0.024, 5), color=GUN, flat=False)
    for y, z in ((0.62, -0.91), (0.85, -0.87), (1.08, -0.84), (1.31, -0.85), (1.72, -1.00)):
        put(k.bar(0.30, 0.03, 0.03), tr(0, y, z) @ rot(0, 0, 0 if y < 1.5 else 12), color=GUN)
    put(vm.tube([(0.79, 0.42, -0.42), (0.80, 0.92, -0.42), (0.765, 1.10, -0.42), (0.80, 1.36, -0.44), (0.96, 1.52, -0.48)], 0.045, 7), color=OCHRE, dirt=0.25, flat=False)
    # Torn cable on the left wall, its copper end bare.
    cable = b.bone("cable")
    b.add(vm.tube([(0.10, 0.02, 0), (-0.06, 0.03, 0.0), (-0.17, -0.08, 0.02), (-0.20, -0.36, 0.03), (-0.16, -0.62, 0.02), (-0.24, -0.84, 0.05)], 0.032, 6), MAT, cable, at="cable", color=lambda co: tuple(k.srgb("E07A3A" if co.y < -0.8 else GUN)), flat=False)
    put(k.block(0.09, 0.16, 0.18, 0.015), tr(-0.735, 1.62, 0.30), color=TRIM)

    # ---- what fell off, round the pad.
    # The orb: a cracked glass egg with a last coal in it.
    orb = []
    for i in range(17):
        yaw = math.radians(360 * i / 16)
        rim = 34 + 26 * math.sin(yaw * 2 + 0.6) + (12 if i % 2 else -10)
        if i == 16:
            rim = 34 + 26 * math.sin(0.6) - 10
        orb.append([(0.46 * math.cos(p) * math.sin(yaw), 0.46 * math.sin(p), 0.46 * math.cos(p) * math.cos(yaw)) for p in [math.radians(lerp(-80, rim, j / 6)) for j in range(7)]])
    where = tr(1.78, 0.40, 1.02) @ rot(20, 0, -26)
    inside = k.srgb("8A4528")

    def egg(co):
        c = Vector((1.78, 0.40, 1.02))
        return tuple(inside) if (Vector(co) - c).length < 0.435 else charred(GLASS, 0.05)(co)
    put(vm.merge(*k.shell(orb, 0.05)), where, color=egg, flat=False)
    put(vm.ellipsoid(0.27, 0.10, 0.27, 10, 6), tr(1.78, 0.17, 1.02), glow=True, role=EMBER)
    fallen(chip(rng, 0.20, 0.05, 0.16), tr(1.30, 0, 1.62) @ rot(12, 0, 0), color=GLASS, dirt=0.0)
    # Two crown claws, one whole and one snapped at the joint.
    for bm in claw():
        put(bm, tr(-1.70, 0.155, 0.92) @ rot(0, 38, 0) @ rot(0, 0, 84) @ tr(0, -0.72, -0.78), color=CERAMIC, dirt=0.2)
    for bm in claw(1.0):
        put(bm, tr(0.42, 0.155, 1.90) @ rot(0, -64, 0) @ rot(0, 0, 97) @ tr(0, -0.94, -0.80), color=CERAMIC, dirt=0.25)
    # An arc of the broken ring with one of its plates.
    arc = [(0.70 * math.sin(a), 0.0, 0.70 * math.cos(a)) for a in [math.radians(lerp(-46, 46, j / 8)) for j in range(9)]]
    lay = tr(-0.62, 0.10, 1.36) @ rot(7, -18, 5)
    put(k.sweep(arc, (0, 1, 0), [[(-w, -0.028), (w, -0.028), (w, 0.028), (-w, 0.028)] for w in [0.03 + 0.05 * math.sin(math.pi * j / 8) for j in range(9)]]), lay, color=GUN)
    put(k.block(0.17, 0.19, 0.09, 0.02), lay @ tr(0, 0, 0.715), color=CERAMIC)
    # A corner of the head, and an armor slab with its dark arrow slit.
    fallen(head_corner(), tr(0.98, 0, -1.80) @ rot(0, 20, 0) @ rot(34, 0, 22), sink=0.05, color=CERAMIC, dirt=0.22, flat=False)
    slab = [(-0.28, 0.0), (0.28, 0.0), (0.46, 0.13), (0.50, 0.80), (0.30, 0.94), (0.14, 0.84), (-0.06, 1.06), (-0.26, 0.98), (-0.48, 1.12), (-0.46, 0.13)]
    m = tr(-1.70, 0.11, -1.05) @ rot(0, 55, 0) @ rot(-82, 0, 6)
    put(cut(k.plate(slab, 0.15, 0.025), 0.34), m @ tr(0, -0.5, 0), color=CERAMIC, dirt=0.22)
    put(k.block(0.30, 0.56, 0.05, 0.015), m @ tr(0, 0.02, 0.075), color=BLACK, dirt=0.0)
    put(k.plate([(-0.06, -0.18), (0.06, -0.18), (0.06, 0.12), (0.0, 0.20), (-0.06, 0.12)], 0.03, 0.006), m @ tr(0, 0.02, 0.105), color=GLASS, dirt=0.0)
    # The snapped buttress' upper half, and a bent collar bracket.
    put(k.bevel(k.sweep([(0, 0, 0), (0, 0.42, -0.10), (0, 0.80, -0.24)], (1, 0, 0), secs[1:]), 0.012), tr(2.12, 0.13, -0.20) @ rot(0, 28, 0) @ rot(-93, 0, 0) @ tr(0, -0.4, 0.1), color=CERAMIC, dirt=0.25)
    # Rubble on the ground and on the pad.
    for i in range(15):
        a, r = rng.uniform(0, 6.283), rng.uniform(1.62, 2.2)
        s = rng.uniform(0.07, 0.17)
        fallen(chip(rng, s, s * 0.7, s * 0.85), tr(r * math.cos(a), 0, r * math.sin(a)) @ rot(0, rng.uniform(0, 360), 0), color=(CERAMIC, TRIM, CERAMIC, STEEL)[i % 4], dirt=0.2)
    for a, r, s in ((20, 0.98, 0.15), (52, 1.02, 0.12), (76, 1.10, 0.08), (118, 1.08, 0.10), (165, 1.0, 0.09), (300, 1.08, 0.12), (338, 1.0, 0.10)):
        a = math.radians(a)
        fallen(chip(rng, s, s * 0.7, s * 0.85), tr(r * math.cos(a), 0, r * math.sin(a)), floor=0.38, color=CERAMIC, dirt=0.3)
    for x, z in ((-1.36, 1.52), (1.34, 0.42), (0.95, 1.55), (-0.70, -1.62)):
        fallen(chip(rng, 0.06, 0.04, 0.06), tr(x, 0, z), sink=0.0, glow=True, role=EMBER)
