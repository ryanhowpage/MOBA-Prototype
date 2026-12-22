"""Major camp (the hollow warden): a rhinoceros beetle the size of a truck,
grown hollow with nebula crystal like a geode. Made by Opus 5.6 (Dec 2026).

Two ridged wing cases close over a glowing crystal bed. The right one has
burst open and crystal grows out of the hole; a plate of station hull has
healed into the left one, with a length of torn chain still hooked to it. A
collar shield guards the neck, the great horn forks round a lit crystal, and
a crystal heart hangs behind the ribs, bared when it rears up.

Everything painted shares one white role and gets its color per vertex.

Pivots: Body (bob), Head (sway), Eye, Core (pulse), mandible_*, leg_*, knee_*;
for the animators also case_l / case_r (wing cases, hinged behind the
collar), chain (on case_l), tail, jaw, antenna_l / antenna_r, foot_*.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF"
SHELL, SHELL_LIT, SHELL_DEEP = "745A84", "A287B4", "3A2A4C"
HIDE, HIDE_DEEP = "3A2E46", "241B2C"
BONE, BONE_DARK = "D3C4AC", "4B3C4A"
HULL, OCHRE, STEEL = "B3AC9F", "A9763C", "5A5B66"
GEM_LOW, GEM_HIGH = "4B2F86", "B79AE8"


# ---------------------------------------------------------------- small tools

def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def fade(a, b, t0, t1, axis=1):
    return k.fade(a, b, t0, t1, axis)


def aim(p, d):
    """Puts a piece built along +Y on point p, pointing along d."""
    return tr(*p) @ Vector((0, 1, 0)).rotation_difference(Vector(d)).to_matrix().to_4x4()


def spike(pts, r0, segs=7, r1=0.008, power=1.15):
    n = len(pts) - 1
    return vm.tube(pts, r0, segs, [r0 + (r1 - r0) * (i / n) ** power for i in range(n + 1)])


def bend(pts, n):
    """A smooth curve through `pts`, as n + 1 points."""
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(n + 1):
        t = (len(p) - 3) * i / n
        j = min(int(t), len(p) - 4)
        f = t - j
        a, b, c, d = p[j:j + 4]
        out.append((b * 2 + (c - a) * f + (a * 2 - b * 5 + c * 4 - d) * f * f + (b * 3 - a - c * 3 + d) * f ** 3) * 0.5)
    return out


def body(rings, segs, cap0=0.0, cap1=0.0):
    """vm.loft without the extra rings it puts on long spans."""
    return vm.moved(vm.loft([(r[0] / 20, *r[1:]) for r in rings], segs, None if cap0 is None else cap0 / 20, None if cap1 is None else cap1 / 20), scl(1, 20, 1))


def gem(h, r, sides=6, w=0.0):
    """A cut crystal along +Y."""
    return vm.moved(k.crystal(h, r, sides, 0.0, w), rot(-90, 0, 0))


def skin(grid, colors, thick, hole=None, center=(0, 0, 0), smooth=True):
    """A plate with thickness from a grid of points, painted per grid point.
    `hole` marks cells to leave out. Returns (bmesh, color function)."""
    g = np.array(grid, float)
    nu, nv = g.shape[:2]
    n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1))
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    if ((g - np.array(center)) * n).sum() < 0:
        n = -n
    back = g - n * thick
    bm = bmesh.new()
    a = [[bm.verts.new(p) for p in row] for row in g.tolist()]
    b = [[bm.verts.new(p) for p in row] for row in back.tolist()]
    cells = {(i, j) for i in range(nu - 1) for j in range(nv - 1) if not (hole and hole[i][j])}
    for i, j in cells:
        bm.faces.new((a[i][j], a[i + 1][j], a[i + 1][j + 1], a[i][j + 1]))
        bm.faces.new((b[i][j + 1], b[i + 1][j + 1], b[i + 1][j], b[i][j]))
        for (di, dj), (p, q) in {(-1, 0): ((i, j + 1), (i, j)), (1, 0): ((i + 1, j), (i + 1, j + 1)),
                                 (0, -1): ((i, j), (i + 1, j)), (0, 1): ((i + 1, j + 1), (i, j + 1))}.items():
            if (i + di, j + dj) not in cells:
                bm.faces.new((a[q[0]][q[1]], a[p[0]][p[1]], b[p[0]][p[1]], b[q[0]][q[1]]))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    c = np.array([[k.srgb(h) if isinstance(h, str) else h for h in row] for row in colors], float).reshape(-1, 3)
    pts = np.concatenate([g.reshape(-1, 3), back.reshape(-1, 3)])
    c = np.concatenate([c, c * 0.42])
    return bm, lambda co: tuple(c[np.argmin(((pts - np.array(co)) ** 2).sum(1))])


# ---------------------------------------------------------------- wing cases

FRONT, BACK = 0.70, -1.0        # t along a case: -1 the tail end, 1 the neck
GROOVES = (-26.0, 14.0, 56.0)
LAPS = (0.30, -0.40)            # where the shell laps over itself, like growth rings
HOLE_T, HOLE_A = -0.05, 24.0    # the burst in the right case


def case_at(s, t, a, lift=0.0):
    """A point on wing case `s` (-1 left, 1 right) in Body space: t along it,
    a the angle round it (degrees, 0 its crest, 90 its outer side)."""
    size = max(1.0 - abs(t) ** 2.7, 0.0) ** 0.46
    r = math.radians(a)
    cx = 0.20 + 0.245 * size
    x = cx + (0.445 * size + lift) * math.copysign(abs(math.sin(r)) ** 0.86, r)
    y = 0.08 + (0.745 * size + lift) * (math.cos(r) if a < 90 else 0.9 * math.cos(r))
    return Vector((s * max(x, 0.035), y - 0.05 * (t + 0.15) ** 2, -0.15 + 0.98 * t))


def case_normal(s, t, a):
    p = case_at(s, t, a)
    n = (case_at(s, t + 0.02, a) - p).cross(case_at(s, t, a + 2) - p).normalized()
    return n if n.dot(p - Vector((s * 0.42, 0.05, -0.15))) > 0 else -n


def burst(t, a):
    """How far (t, a) is from the hole's ragged edge: 1 on it."""
    x, y = (t - HOLE_T) * 0.98, math.radians(a - HOLE_A) * 0.60
    th = math.atan2(y, x)
    edge = 0.245 * (1.0 + 0.17 * math.sin(3 * th + 0.6) + 0.12 * math.sin(7 * th + 2.0)) * (1.12 if abs(math.cos(th)) > 0.7 else 0.95)
    return math.hypot(x, y) / edge, edge, th


def wing_case(b, s, key, gem_role):
    bone, inv = b.bone(key), b.mat(key).inverted() @ b.mat("Body")
    # Columns sit tight round each groove, so the ridges stay crisp.
    angles = [-66, -50]
    for g in GROOVES:
        angles += [g - 4, g, g + 4, g + 20]
    angles = sorted(set(angles + [98, 105, 111]))
    ts = [BACK + 0.004, -0.95, -0.84, -0.70, -0.56, -0.415, -0.40, -0.28, -0.16, -0.04, 0.08, 0.19, 0.285, 0.30, 0.48, FRONT]
    broken = s > 0
    grid, colors = [], []
    for i, t in enumerate(ts):
        row, tint = [], []
        for a in angles:
            deep = 1.0 if a in GROOVES else 0.0
            rim = smoothstep(98, 106, a)
            lift = -0.026 * deep * smoothstep(-1.0, -0.8, t) + 0.030 * rim
            tt, aa = t, a
            lift += 0.034 * max(smoothstep(l + 0.24, l, t) for l in LAPS if t >= l - 0.001) if t >= LAPS[1] - 0.001 else 0.0
            d, edge, th = burst(t, a) if broken else (9.0, 1, 0)
            if d < 1.28:        # pull the ring of points onto the ragged edge
                f = lerp(1.0, d, smoothstep(1.0, 1.28, d))
                tt = HOLE_T + math.cos(th) * edge * f / 0.98
                aa = HOLE_A + math.degrees(math.sin(th) * edge * f / 0.60)
                lift = lift * (0.0 if d < 1.1 else 1.0) + 0.085 * (1.0 - smoothstep(1.0, 1.28, d))
            row.append(inv @ case_at(s, tt, aa, lift))
            # Lighter along the crest, deep in the grooves, worn at the rim.
            crest = math.exp(-((a - 10) / 42.0) ** 2)
            c = k.srgb(SHELL) * (1 - 0.42 * crest) + k.srgb(SHELL_LIT) * 0.42 * crest
            c = lerp(c, k.srgb(SHELL_DEEP), 0.9 * deep)
            c = lerp(c, k.srgb(SHELL_DEEP), 0.55 * smoothstep(60, 98, a) * (1 - rim))
            if any(abs(t - l) < 0.001 for l in LAPS):
                c = lerp(c, k.srgb(SHELL_LIT), 0.8)
            elif any(l - 0.02 < t < l for l in LAPS):
                c = k.srgb(HIDE_DEEP)
            c = lerp(c, k.srgb(BONE), 0.55 * rim)
            c = lerp(c, k.srgb(BONE), 1.0 - smoothstep(1.02, 1.32, d))
            tint.append(c)
        grid.append(row)
        colors.append(tint)
    hole = [[broken and burst((ts[i] + ts[i + 1]) / 2, (angles[j] + angles[j + 1]) / 2)[0] < 1.0 for j in range(len(angles) - 1)] for i in range(len(ts) - 1)]
    mid = inv @ Vector((s * 0.42, 0.05, -0.15))
    bm, color = skin(grid, colors, 0.05, hole, mid)
    b.add(bm, PAINT, bone, at=key, color=color)

    def on(t, a, lift=0.0):
        return inv @ case_at(s, t, a, lift)

    def out(t, a):
        return (inv.to_3x3() @ case_normal(s, t, a)).normalized()

    # Thorns down the outer rim, longest at the shoulder.
    for i, t in enumerate((0.44, 0.10, -0.24, -0.56)):
        p, h = on(t, 97, -0.01), 0.19 - 0.025 * i
        tip = p + Vector((s * h * 0.75, 0.02, -h * 0.85))
        b.add(spike([p, p + Vector((s * h * 0.55, -0.03, -h * 0.25)), tip], 0.065, 5), PAINT, bone, at=key,
              color=lambda co, p=p, h=h: tuple(lerp(k.srgb(SHELL_DEEP), k.srgb(BONE), smoothstep(0.02, h, (co - p).length))))

    def growth(t, a, h, r, lean=0.35, seed=0, shards=3):
        """A lit crystal in a cradle of matte ones."""
        p, n = on(t, a, -0.05), out(t, a)
        d = (n * (1 - lean) + Vector((0, 1, -0.25)) * lean).normalized()
        b.add(gem(h, r, 6, 0.12), gem_role, bone, at=key, local=aim(p, d), flat=True, ao=False)
        side = d.orthogonal().normalized()
        for j in range(shards):
            q = vm.Matrix.Rotation(2 * math.pi * (j + 0.3 * seed) / shards, 3, d) @ side
            hh = h * (0.62, 0.45, 0.72, 0.38, 0.55)[(j + seed) % 5]
            b.add(gem(hh, r * 0.72, 5, 0.12), PAINT, bone, at=key, local=aim(p + q * r * 1.0, d + q * 0.42), flat=True,
                  color=fade(GEM_LOW, GEM_HIGH, hh * 0.15, hh * 0.95))

    if broken:
        # The burst: crystal crowds out of the hole.
        c = on(HOLE_T, HOLE_A, -0.22)
        up = out(HOLE_T, HOLE_A)
        for x, z, h, r, lit in ((0.0, 0.0, 0.84, 0.110, 1), (0.09, 0.11, 0.62, 0.085, 1), (-0.07, 0.08, 0.50, 0.080, 0),
                                (0.10, -0.09, 0.56, 0.085, 0), (-0.07, -0.11, 0.62, 0.085, 0)):
            d = (up + Vector((s * x * 2.4, 0.12, z * 2.4 - 0.10))).normalized()
            b.add(gem(h, r, 6, 0.12), gem_role if lit else PAINT, bone, at=key, local=aim(c + Vector((s * x, 0, z)), d), flat=True, ao=not lit,
                  color=None if lit else fade(GEM_LOW, GEM_HIGH, h * 0.35, h))
        # Lit cracks run out from it across the shell.
        for path in (((0.10, 24), (0.20, 14), (0.27, 24), (0.38, 17)), ((-0.33, 34), (-0.43, 26), (-0.50, 38), (-0.62, 33)), ((-0.06, 46), (0.0, 56), (-0.08, 64), (-0.04, 74))):
            pts = [on(t, a, 0.004) for t, a in path]
            w = [0.026, 0.020, 0.015, 0.004]
            b.add(k.sweep(pts, out(*path[1]).cross(pts[-1] - pts[0]), [[(-q, -0.02), (q, -0.02), (q * 0.6, 0.012), (-q * 0.6, 0.012)] for q in w]), gem_role, bone, at=key, flat=True, ao=False)
        growth(-0.68, 0, 0.42, 0.080, seed=1)
        growth(0.44, 38, 0.32, 0.070, seed=2, shards=2)
    else:
        growth(-0.54, 4, 0.62, 0.105, seed=0, shards=4)
        growth(-0.70, 48, 0.36, 0.070, seed=3, shards=2)
        # Station hull healed into the shell: a pale plate, its stripe and bolts.
        tt = [-0.24, -0.21, -0.02, -0.01, 0.12, 0.13, 0.24, 0.27]
        aa = [-4, 0, 22, 44, 64, 68]
        grid, colors = [], []
        for t in tt:
            row, tint = [], []
            for a in aa:
                u = (t in (tt[0], tt[-1])) + (a in (aa[0], aa[-1]))
                cut_t = 0.05 * (1 if t < 0.1 else -1) if u == 2 else 0.0
                cut_a = 6 * (1 if a < 30 else -1) if u == 2 else 0.0
                row.append(on(t + cut_t, a + cut_a, 0.050 if u else 0.075))
                tint.append(OCHRE if -0.015 < t < 0.125 else ("857F78" if u else HULL))
            grid.append(row)
            colors.append(tint)
        bm, color = skin(grid, colors, 0.07, None, mid)
        b.add(bm, PAINT, bone, at=key, color=color)
        for t, a in ((-0.15, 7), (-0.15, 57), (0.19, 7), (0.19, 57)):
            b.add(vm.moved(vm.cylinder(0.030, 0.024, 0.035, 6), tr(0, -0.005, 0)), PAINT, bone, at=key, local=aim(on(t, a, 0.075), out(t, a)), color=flat(STEEL), flat=True)
        # The clamp the chain hangs from, biting the rim.
        c = b.bone("chain")
        b.add(k.block(0.10, 0.16, 0.15, 0.02), PAINT, bone, at=key, local=tr(*(inv @ Vector((-0.875, 0.05, -0.12)))) @ rot(0, 0, -8), color=flat(STEEL), flat=True)
        y = 0.0
        for j in range(4):
            b.add(vm.moved(vm.torus(0.047, 0.019, 7, 4), scl(0.8, 1, 1.35)), PAINT, c, at="chain", local=tr(0, y - 0.05, 0) @ rot(0, 90 * (j % 2) + 12 * j, 0) @ rot(90, 0, 0), color=flat("77767E"))
            y -= 0.085
        b.add(k.plate([(-0.07, 0.03), (-0.035, 0.07), (0.035, 0.07), (0.07, 0.03), (0.075, -0.12), (0.03, -0.17), (-0.02, -0.13), (-0.07, -0.16)][::-1], 0.03, 0.007),
              PAINT, c, at="chain", local=tr(0, y - 0.09, 0) @ rot(0, 78, 0), flat=True, color=flat(OCHRE))


# ---------------------------------------------------------------- the rest

def torso(b, seam):
    bone = b.bone("Body")
    # A segmented barrel: each ring steps in behind the next.
    rings, z = [], -0.86
    sizes = [(0.40, 0.22), (0.60, 0.31), (0.70, 0.36), (0.74, 0.385), (0.72, 0.38), (0.64, 0.36), (0.50, 0.32)]
    for i, (rx, rz) in enumerate(sizes):
        rings += [(z, rx * 0.92, rz * 0.88, 2.3, 0, 0.03), (z + 0.06, rx, rz, 2.3, 0, 0.03)]
        z += 0.205

    def tint(co):
        f = ((co.y + 0.86) % 0.205) / 0.205
        return tuple(lerp(k.srgb(HIDE_DEEP), k.srgb("51476B"), smoothstep(0.05, 0.25, f) * smoothstep(1.0, 0.7, f)))
    b.add(body(rings, 16, 0.2, 0.1), PAINT, bone, at="Body", local=rot(90, 0, 0), color=tint)
    # The crystal bed under the wing cases; it shows as the lit seam.
    rng = np.random.default_rng(5)
    for i in range(10):
        z = 0.26 - i * 0.135
        top = 0.33 + 0.32 * max(1 - ((z + 0.15) / 0.98) ** 2, 0) ** 0.5
        sx = (-1, 1)[i % 2]
        y0 = 0.10
        b.add(gem(top - y0 + 0.07 * (i % 3), 0.085, 5), seam, bone, at="Body", local=aim((sx * 0.022, y0, z), (sx * 0.05, 1, float(rng.uniform(-0.28, 0.12)))), flat=True, ao=False)
    for i in range(6):      # seen only when the cases open
        sx = (-1, 1)[i % 2]
        b.add(gem(0.20 + 0.05 * (i % 3), 0.075, 5), PAINT, bone, at="Body", local=aim((sx * (0.22 + 0.10 * (i % 3)), 0.24, 0.22 - 0.16 * i), (sx * 0.4, 1, -0.2)), flat=True, color=fade(GEM_LOW, GEM_HIGH, 0.05, 0.25))

    # Collar shield: an arched plate over the neck with a scalloped front lip.
    angles = [-112, -90, -68, -48, -30, -13, 0, 13, 30, 48, 68, 90, 112]
    rows = [(0.40, 0.66, 0.60), (0.46, 0.715, 0.665), (0.60, 0.70, 0.655), (0.73, 0.635, 0.57), (0.81, 0.580, 0.505), (0.855, 0.585, 0.500), (0.94, 0.520, 0.420)]
    grid, colors = [], []
    for i, (z, rx, ry) in enumerate(rows):
        row, tint = [], []
        for a in angles:
            r = math.radians(a)
            u = i / (len(rows) - 1)
            fwd = (0.10 * math.cos(r * 3.2) - 0.05) * u
            boss = 0.045 * math.exp(-((a / 13.0) ** 2)) * math.sin(math.pi * min(u * 1.1, 1))
            row.append((rx * (1 + boss) * math.sin(r), 0.12 + (ry + boss) * (math.cos(r) if abs(a) < 90 else 0.7 * math.cos(r)), z + fwd - 0.05 * abs(math.sin(r))))
            c = lerp(k.srgb(SHELL), k.srgb(SHELL_LIT), 0.65 * max(math.cos(r), 0) ** 2)
            if i == 4:
                c = k.srgb(SHELL_DEEP)
            tint.append(lerp(c, k.srgb(BONE), 0.75) if i >= 5 else (k.srgb(SHELL_DEEP) if i == 0 else c))
        grid.append(row)
        colors.append(tint)
    bm, color = skin(grid, colors, 0.035, None, (0, 0.0, 0.65))
    b.add(bm, PAINT, bone, at="Body", color=color)
    for s in (-1, 1):
        # Shoulder horns and a row of studs on the collar.
        pts = bend([(s * 0.56, 0.38, 0.62), (s * 0.74, 0.50, 0.70), (s * 0.80, 0.58, 0.88), (s * 0.74, 0.62, 1.02)], 5)
        b.add(spike(pts, 0.105, 7), PAINT, bone, at="Body", color=lambda co: tuple(lerp(k.srgb(BONE_DARK), k.srgb(BONE), smoothstep(0.72, 0.98, co.z))))
        for a, y in ((24, 0.62), (47, 0.62)):
            r = math.radians(a)
            p, d = Vector((s * 0.69 * math.sin(r), 0.12 + 0.645 * math.cos(r), 0.60)), Vector((s * math.sin(r), math.cos(r), 0.1))
            b.add(vm.cylinder(0.062, 0.020, 0.075, 6), PAINT, bone, at="Body", local=aim(p, d), color=flat(SHELL_LIT), flat=True)
        # Ribs that hook round the heart from both sides.
        for i in range(2):
            y = -0.02 - 0.23 * i
            pts = bend([(s * 0.48, y + 0.02, 0.42), (s * 0.44, y - 0.03, 0.68), (s * 0.30, y - 0.05, 0.86), (s * (0.12 + 0.02 * i), y - 0.05, 0.90)], 5)
            b.add(vm.tube(pts, 0.05, 6, [0.062, 0.066, 0.062, 0.052, 0.036, 0.012]), PAINT, bone, at="Body",
                  color=lambda co: tuple(lerp(k.srgb(BONE), k.srgb(BONE_DARK), smoothstep(0.14, 0.42, abs(co.x)))))
    core = b.bone("Core")
    heart = vm.ellipsoid(0.23, 0.30, 0.20, 7, 5)
    b.add(heart, "part:Core", core, at="Core", local=tr(0, -0.17, 0.03), flat=True, ao=False)

    # Tail: lapped rings under the cases, a lit gap between each pair.
    tail = b.bone("tail")
    z = 0.10
    for i, (rx, ry) in enumerate(((0.40, 0.23), (0.31, 0.185), (0.21, 0.135))):
        rings = [(z, rx * 0.92, ry * 0.9, 2.3), (z - 0.03, rx, ry, 2.3), (z - 0.13, rx * 0.97, ry * 0.96, 2.3), (z - 0.17, rx * 0.86, ry * 0.84, 2.3)]
        m = tr(0, -0.05 - 0.022 * i, 0) @ rot(90 + 5 * i, 0, 0)
        b.add(body(rings, 12, 0.0, 0.9 if i == 2 else 0.1), PAINT, tail, at="tail", local=m, color=fade(BONE if i < 2 else SHELL_DEEP, SHELL, z - 0.17, z - 0.09))
        if i < 2:
            b.add(body([(z - 0.15, rx * 0.80, ry * 0.8, 2.3), (z - 0.21, rx * 0.80, ry * 0.8, 2.3)], 12), seam, tail, at="tail", local=m, ao=False)
        z -= 0.165
    for s in (-1, 1):
        b.add(spike([(s * 0.13, -0.09, -0.30), (s * 0.20, -0.06, -0.36), (s * 0.14, 0.03, -0.44)], 0.060, 6), PAINT, tail, at="tail", color=fade(BONE_DARK, BONE, -0.36, -0.48, 2))


def head(b, gem_role):
    h = b.bone("Head")

    def field(p):
        q = k.mirror(p)
        d = k.ell(q, (0, 0.0, 0.03), (0.35, 0.26, 0.39))
        d = k.su(d, k.ell(q, (0, -0.07, 0.33), (0.21, 0.13, 0.20)), 0.10)          # muzzle
        d = k.su(d, k.ell(q, (0.27, -0.09, 0.10), (0.13, 0.15, 0.20)), 0.08)         # cheeks
        d = k.su(d, k.cap(q, (0.03, 0.15, 0.40), (0.34, 0.20, 0.17), 0.050, 0.060), 0.05)   # brow
        d = k.su(d, k.cap(q, (0, 0.20, -0.05), (0, 0.24, 0.26), 0.12, 0.13), 0.10)     # horn root
        d = k.ss(d, k.ell(q, (0.185, 0.045, 0.45), (0.105, 0.062, 0.10)), 0.04)       # eye sockets
        d = k.ss(d, k.cap(q, (0.10, -0.02, 0.60), (0.32, -0.16, 0.30), 0.022), 0.03)    # muzzle crease
        return d

    def tint(p):
        q = k.mirror(p)
        x, y, z = q.T
        c = np.tile(k.srgb(SHELL), (len(p), 1))
        c = k.mix(c, np.tile(k.srgb(SHELL_LIT), (len(p), 1)), 0.7 * k.step(0.10, 0.24, y))
        c = k.mix(c, np.tile(k.srgb(HIDE), (len(p), 1)), 0.9 * k.step(-0.08, -0.17, y))
        sock = np.linalg.norm((q - np.array((0.185, 0.045, 0.40))) / np.array((0.13, 0.08, 0.16)), axis=1)
        c = k.mix(c, np.tile(k.srgb("17121F"), (len(p), 1)), 1 - k.step(0.8, 1.15, sock))
        return k.mix(c, np.tile(k.srgb(BONE), (len(p), 1)), 0.5 * k.step(0.42, 0.52, z) * k.step(-0.10, -0.02, y))
    b.add(k.sculpt(field, (0, 0, 0.05), k.dense_front(26, 8), [-78, -52, -32, -18, -8, 0, 5, 10, 15, 21, 29, 42, 62, 80], 0.8), PAINT, h, at="Head", color=k.paint(tint))

    # The neck runs back under the collar.
    b.add(body([(-0.52, 0.42, 0.28, 2.3, 0, -0.14), (-0.36, 0.44, 0.29, 2.3, 0, -0.12), (-0.32, 0.38, 0.26, 2.3, 0, -0.09), (-0.20, 0.40, 0.29, 2.3, 0, -0.07), (-0.16, 0.34, 0.25, 2.3, 0, -0.04), (0.0, 0.33, 0.25, 2.3)], 14),
          PAINT, h, at="Head", local=rot(90, 0, 0), color=flat(HIDE))

    # The great horn: ringed, thorned along its back, forked round a crystal.
    def horn(co):
        t = smoothstep(0.24, 0.80, co.y)
        return tuple(lerp(k.srgb(BONE_DARK), k.srgb(BONE), t))
    stem = bend([(0, 0.18, 0.12), (0, 0.36, 0.28), (0, 0.50, 0.48), (0, 0.58, 0.66)], 9)
    b.add(vm.tube(stem, 0.14, 9, [lerp(0.155, 0.085, i / 9) * (1.0 + 0.09 * (i % 2)) for i in range(10)]), PAINT, h, at="Head", color=horn)
    for s in (-1, 1):
        b.add(spike(bend([(s * 0.02, 0.56, 0.60), (s * 0.13, 0.66, 0.70), (s * 0.165, 0.80, 0.80), (s * 0.09, 0.90, 0.90)], 6), 0.085, 6), PAINT, h, at="Head", color=horn)
        # Swept side horns.
        b.add(spike(bend([(s * 0.22, 0.12, 0.05), (s * 0.44, 0.24, 0.14), (s * 0.58, 0.44, 0.22), (s * 0.56, 0.64, 0.18)], 6), 0.105, 7), PAINT, h, at="Head",
              color=lambda co: tuple(lerp(k.srgb(BONE_DARK), k.srgb(BONE), smoothstep(0.20, 0.58, co.y))))
        # Cheek thorns.
        b.add(spike([(s * 0.36, -0.10, 0.12), (s * 0.46, -0.14, 0.06), (s * 0.52, -0.13, -0.06)], 0.055, 6), PAINT, h, at="Head", color=flat(BONE))
    for i, j in enumerate((3, 5, 7)):
        p = stem[j]
        b.add(spike([p + Vector((0, 0.04, -0.05)), p + Vector((0, 0.16 - 0.02 * i, -0.13))], 0.05, 5), PAINT, h, at="Head", color=flat(BONE))
    b.add(gem(0.34, 0.075, 6, 0.12), gem_role, h, at="Head", local=aim((0, 0.57, 0.67), (0, 0.72, 0.70)), flat=True, ao=False)

    # Eyes: a slanted pair and two beads below, all one light.
    eye = b.bone("Eye")
    for s in (-1, 1):
        b.add(vm.ellipsoid(0.088, 0.036, 0.05, 8, 5), "part:Eye", eye, at="Eye", local=tr(s * 0.18, -0.005, -0.012) @ rot(0, s * 24, s * 16), ao=False)
        b.add(vm.ellipsoid(0.024, 0.024, 0.024, 6, 4), "part:Eye", eye, at="Eye", local=tr(s * 0.285, -0.055, -0.045), ao=False)

    # Lower jaw: a scoop with a row of teeth.
    jaw = b.bone("jaw")
    rings = [(0.0, 0.20, 0.075, 2.6), (0.14, 0.215, 0.085, 2.8, 0, 0.01), (0.28, 0.17, 0.07, 2.8, 0, 0.0), (0.38, 0.09, 0.045, 2.6, 0, -0.02)]
    b.add(body(rings, 10, 0.2, 0.3), PAINT, jaw, at="jaw", local=tr(0, -0.06, 0) @ rot(90, 0, 0), color=flat(HIDE))
    for s in (-1, 1):
        for i in range(3):
            b.add(spike([(s * (0.155 - 0.045 * i), -0.03, 0.20 + 0.075 * i), (s * (0.165 - 0.045 * i), 0.055, 0.235 + 0.075 * i)], 0.028, 5), PAINT, jaw, at="jaw", color=flat(BONE))

    for side, s in (("l", -1), ("r", 1)):
        # Mandibles: broad saw-edged sickles on a ball joint.
        key = "mandible_" + side
        mb = b.bone(key)
        b.add(vm.ellipsoid(0.095, 0.085, 0.095, 8, 5), PAINT, mb, at=key, color=flat(HIDE))
        mid = bend([(s * 0.0, 0, 0.0), (s * 0.13, -0.03, 0.14), (s * 0.12, -0.05, 0.31), (-s * 0.01, -0.05, 0.44), (-s * 0.15, -0.04, 0.48)], 8)
        secs = []
        for i in range(9):
            w = lerp(0.085, 0.012, (i / 8) ** 1.5)
            t = w * 0.62
            secs.append([(-w, 0), (-w * 0.3, -t), (w * 0.7, -t * 0.7), (w, 0), (w * 0.7, t * 0.7), (-w * 0.3, t)])
        b.add(k.sweep(mid, (1, 0, 0.001), secs), PAINT, mb, at=key, color=fade(BONE_DARK, BONE, 0.10, 0.44, 2))
        for i, r in ((3, 0.042), (5, 0.036), (6, 0.028)):
            p = mid[i]
            inward = Vector((-s * 0.10, 0, -0.01 - 0.012 * i)) * (r / 0.04)
            b.add(spike([p + inward * 0.2, p + inward * 1.25], r, 5), PAINT, mb, at=key, color=flat(BONE))
        # Feelers: long whips that sweep out and back, thick at the elbow.
        key = "antenna_" + side
        an = b.bone(key)
        pts = bend([(0, 0, 0), (s * 0.13, 0.07, 0.12), (s * 0.30, 0.16, 0.16), (s * 0.46, 0.20, 0.02), (s * 0.56, 0.16, -0.16)], 8)
        b.add(vm.tube(pts, 0.03, 5, [0.050, 0.036, 0.044, 0.034, 0.030, 0.026, 0.022, 0.028, 0.008]), PAINT, an, at=key, color=lambda co: tuple(lerp(k.srgb(HIDE), k.srgb(BONE), smoothstep(0.25, 0.55, abs(co.x)))))


def leg(b, key):
    s, front = (1 if key[1] == "r" else -1), key[0] == "f"
    hip, knee, foot = "leg_" + key, "knee_" + key, "foot_" + key
    hb, kb, fb = b.bone(hip), b.bone(knee), b.bone(foot)
    K = Vector((s * 0.25, -0.3, 0))
    # Thigh: hip ball, a thick limb and a lapped shoulder plate with a spur.
    b.add(vm.ellipsoid(0.20, 0.19, 0.20, 9, 5), PAINT, hb, at=hip, color=flat(HIDE_DEEP))
    b.add(body([(0.0, 0.17, 0.19, 2.4), (0.16, 0.185, 0.21, 2.6), (0.40, 0.13, 0.145, 2.4)], 10), PAINT, hb, at=hip, local=aim((0, 0, 0), K), color=flat(HIDE))
    c = Vector((s * 0.06, -0.10, 0))
    grid, colors = [], []
    ups = (96, 66, 34, 2, -9)
    for i, e in enumerate(ups):
        row, tint = [], []
        for y in (-72, -50, -25, 0, 25, 50, 72):
            a, p = math.radians(y), math.radians(e - 14 * abs(y / 72) ** 2 * (1 if e > 40 else -1))
            r = 0.27 * (1.09 if i == 3 else 1.0) + (0.035 if y == 0 else 0)
            row.append(c + Vector((s * r * 1.05 * math.cos(a) * math.cos(p), r * 1.05 * math.sin(p) - (0.05 * math.cos(a) if i > 2 else 0), r * 1.0 * math.sin(a) * max(math.cos(p), 0.45))))
            tint.append(BONE if i >= 3 else (SHELL_LIT if y == 0 else (SHELL_DEEP if abs(y) == 72 or i == 0 else SHELL)))
        grid.append(row)
        colors.append(tint)
    bm, color = skin(grid, colors, 0.045, None, c)
    b.add(bm, PAINT, hb, at=hip, color=color)
    p = c + Vector((s * 0.27, 0.10, 0))
    b.add(spike([p, p + Vector((s * 0.10, 0.06, -0.03)), p + Vector((s * 0.15, 0.17, -0.08))], 0.06, 6), PAINT, hb, at=hip, color=lambda co, p=p: tuple(lerp(k.srgb(SHELL_DEEP), k.srgb(BONE), smoothstep(0.03, 0.15, (co - p).length))))
    # Shin: knee drum, a flaring column in two armored bands.
    b.add(vm.moved(body([(0, 0.13, 0.13, 2), (0.03, 0.155, 0.155, 2), (0.31, 0.155, 0.155, 2), (0.34, 0.13, 0.13, 2)], 10), tr(0, -0.02, -0.17) @ rot(90, 0, 0)), PAINT, kb, at=knee, color=flat(HIDE_DEEP))
    b.add(body([(-0.02, 0.135, 0.145, 2.4), (-0.42, 0.165, 0.175, 2.4)], 10), PAINT, kb, at=knee, color=flat(HIDE))
    for i, (y0, y1, r0, r1) in enumerate(((0.05, -0.20, 0.165, 0.215), (-0.17, -0.40, 0.180, 0.240))):
        grid, colors = [], []
        for y, r, col in ((y0, r0, SHELL_DEEP), (lerp(y0, y1, 0.8), r1 - 0.008, SHELL), (lerp(y0, y1, 0.86), r1 + 0.012, BONE), (y1, r1, BONE)):
            row = []
            for a in (-125, -88, -52, -22, 0, 22, 52, 88, 125):
                q = math.radians(a)
                ridge = 0.030 if a == 0 else 0.0
                dip = -0.055 * math.cos(q) ** 3 * (1 if y < y0 - 0.02 else -0.6) if abs(a) < 90 else 0.0
                turn = math.radians(s * 38 if front else s * 62)
                row.append(((r + ridge) * math.sin(q + turn), y + dip, (r + ridge) * math.cos(q + turn)))
            grid.append(row)
            colors.append([SHELL_LIT if a == 4 and col == SHELL else col for a in range(9)])
        bm, color = skin(grid, colors, 0.035, None, (0, (y0 + y1) / 2, 0))
        b.add(bm, PAINT, kb, at=knee, color=color)
    for y, l in ((-0.10, 0.13), (-0.27, 0.11)):
        b.add(spike([(-s * 0.02, y, -0.14), (-s * 0.01, y + 0.02, -0.15 - l * 0.6), (0, y + 0.07, -0.15 - l)], 0.05, 6), PAINT, kb, at=knee, color=fade(BONE, HIDE, -0.24, -0.16, 2))
    # Foot: a pad with three splayed digging claws and a spur behind.
    b.add(body([(0.04, 0.15, 0.16, 2.3), (-0.03, 0.195, 0.205, 2.4), (-0.09, 0.215, 0.225, 2.4)], 10), PAINT, fb, at=foot, color=flat(HIDE_DEEP))
    for a, l in ((-42, 0.19), (0, 0.23), (42, 0.19), (180, 0.13)):
        w = 0.062 if a != 180 else 0.045
        claw = k.sweep([(0, 0.0, 0.12), (0, 0.015, 0.20), (0, -0.02, 0.16 + l * 0.65), (0, -0.085, 0.15 + l)], (1, 0, 0),
                       [[(-w * f, -0.035 * f), (w * f, -0.035 * f), (w * f * 0.55, 0.045 * f), (-w * f * 0.55, 0.045 * f)] for f in (0.9, 1.15, 0.85, 0.12)])
        b.add(claw, PAINT, fb, at=foot, local=rot(0, a + s * 5, 0), flat=True, color=fade(BONE_DARK, BONE, 0.17, 0.30, 2))


def build(b):
    seam = "part:" + b.path("Body") + "/2"
    gem_role = "part:" + b.path("Head") + "/2"
    torso(b, seam)
    for s, key in ((-1, "case_l"), (1, "case_r")):
        wing_case(b, s, key, gem_role)
    head(b, gem_role)
    for key in ("fl", "fr", "bl", "br"):
        leg(b, key)
