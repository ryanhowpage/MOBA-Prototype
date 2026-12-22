"""Prism Koi (river camp, visuals/prism_koi_model.gd): a chrome survey drone
built like a koi. Made by Opus 5.6 (Dec 2026).

Rows of real overlapping scales, pearl with amethyst patches the way a show
koi is marked, over a dark frame. A cut prism is set in its crown (the Wake
Beacon it leaves behind), a lateral line of sensors runs down each flank, and
every fin is a fan of folded plate: broad pectorals, a sail along the back and
a split veil of a tail that opens into a fork seen from above.

Pivots: Body (roll), Tail (swims). New with this model: head, jaw (on head),
barbel_l / barbel_r (on head), fin_l / fin_r (pectorals), dorsal (hinged at its
front edge, so it can fold down), tail_fin (on Tail). "_r" is +X.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF+metal"  # painted per vertex, ink outlined
GLOW = "part:0/4"
PEARL, LILAC, AMETHYST, PLUM, ORCHID = "F0E9EF", "DCC2E2", "9A48B0", "5C2673", "BC7AD0"
BELLY, FRAME, SOOT, ROSE = "CEC4D4", "4A3C5E", "231C2E", "D09A86"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def mixed(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(k.srgb(a) * (1 - t) + k.srgb(b) * t)


class Painted:
    """A mesh whose vertices each carry their own color."""

    def __init__(self):
        self.bm, self.colors = bmesh.new(), {}

    @staticmethod
    def key(co):
        return tuple(round(c * 5000) for c in co)

    def vert(self, co, color):
        v = self.bm.verts.new(co)
        self.colors[self.key(v.co)] = color
        return v

    def face(self, vs, out=None):
        """A face, turned to look along `out` when given."""
        f = self.bm.faces.new(vs)
        if out is not None:
            f.normal_update()
            if f.normal.dot(out) < 0.0:
                f.normal_flip()

    def __call__(self, co):
        return self.colors.get(self.key(co), (1.0, 1.0, 1.0))


class Hide:
    """A body along Z from rings (z, half width, half height, center y), and
    points on it by angle (0 the back, 90 its +X flank, 180 the belly)."""

    def __init__(self, rings, n=2.25):
        self.rings, self.n = sorted(rings), n

    def ring(self, z):
        r = self.rings
        if z <= r[0][0]:
            return r[0][1:]
        for a, b in zip(r, r[1:]):
            if z <= b[0]:
                t = (z - a[0]) / (b[0] - a[0])
                return tuple(lerp(p, q, t) for p, q in zip(a[1:], b[1:]))
        return r[-1][1:]

    def raw(self, deg, z):
        rx, ry, cy = self.ring(z)
        s, c = math.sin(math.radians(deg)), math.cos(math.radians(deg))
        r = (abs(s / rx) ** self.n + abs(c / ry) ** self.n) ** (-1.0 / self.n)
        return Vector((s * r, cy + c * r, z))

    def normal(self, deg, z):
        u = self.raw(deg + 2, z) - self.raw(deg - 2, z)
        v = self.raw(deg, z + 0.02) - self.raw(deg, z - 0.02)
        n = u.cross(v).normalized()
        out = Vector((math.sin(math.radians(deg)), math.cos(math.radians(deg)), 0))
        return n if n.dot(out) > 0 else -n

    def at(self, deg, z, lift=0.0):
        return self.raw(deg, z) + self.normal(deg, z) * lift

    def mesh(self, z0, z1, rows, segs, color, inset=0.0, caps=(True, True)):
        p = Painted()
        loops = []
        for i in range(rows + 1):
            z = lerp(z0, z1, i / rows)
            pts = [(360.0 * (j + 0.5) / segs, z) for j in range(segs)]
            loops.append([p.vert(self.at(a, q, -inset), color(a, q)) for a, q in pts])
        for i, (a, b) in enumerate(zip(loops, loops[1:])):
            for j in range(segs):
                m = (j + 1) % segs
                p.face((a[j], a[m], b[m], b[j]), self.normal(360.0 * (j + 1) / segs, lerp(z0, z1, (i + .5) / rows)))
        for loop, on, d in ((loops[0], caps[0], -1), (loops[-1], caps[1], 1)):
            if on:
                p.face(loop, Vector((0, 0, d)))
        return p

    def plate(self, p, outline, lift, color, edge, bevel=0.88, rings=(0.0,), drop=0.016, skirt=0.03, shift=Vector()):
        """Adds to `p` a plate lying on the body: `outline` is [(deg, z)],
        `lift` a height or fn(deg, z). Its rim steps down by `drop`, then a
        skirt closes it to the body."""
        up = lift if callable(lift) else lambda a, z: lift
        ca = sum(a for a, _ in outline) / len(outline)
        cz = sum(z for _, z in outline) / len(outline)
        hue = color if callable(color) else lambda a, z: color
        out = self.normal(ca, cz)

        def loop(f, less, c):
            r = []
            for a, z in outline:
                q, w = ca + (a - ca) * f, cz + (z - cz) * f
                r.append(p.vert(self.at(q, w, up(q, w) - less) - shift, c(q, w)))
            return r
        rim = lambda a, z: edge
        loops = [loop(0.985, skirt, rim), loop(1.0, drop, rim), loop(bevel, 0.0, hue)] + [loop(f, 0.0, hue) for f in rings if f > 0]
        n = len(outline)
        for a, b in zip(loops, loops[1:]):
            for i in range(n):
                j = (i + 1) % n
                mid = (a[i].co + a[j].co + b[i].co + b[j].co) / 4 + shift
                g = out if b is not loops[1] else mid - self.at(ca, cz, up(ca, cz))
                p.face((a[i], a[j], b[j], b[i]), g)
        c = p.vert(self.at(ca, cz, up(ca, cz)) - shift, hue(ca, cz))
        for i in range(n):
            p.face((loops[-1][i], loops[-1][(i + 1) % n], c), out)


def fan(rays, thick, color):
    """A folded fin: `rays` is a grid of points, one row per fold (even rows
    are ridges). `color(i, t)` paints fold i at t (0 root .. 1 edge)."""
    import numpy as np
    g = np.array([[tuple(q) for q in r] for r in rays], float)
    nu, nv = g.shape[:2]
    n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1))
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    p = Painted()
    taper = np.array([lerp(1.0, 0.45, j / (nv - 1)) for j in range(nv)])[None, :, None]
    sheets = []
    for s in (0.5, -0.5):
        a = g + n * thick * s * taper
        sheets.append([[p.vert(a[i][j], color(i, j / (nv - 1))) for j in range(nv)] for i in range(nu)])
    for s, sh in zip((1, -1), sheets):
        for i in range(nu - 1):
            for j in range(nv - 1):
                p.face((sh[i][j], sh[i + 1][j], sh[i + 1][j + 1], sh[i][j + 1]), Vector(n[i][j]) * s)
    loop = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
    mid = Vector(g.reshape(-1, 3).mean(0))
    for a, b in zip(loop, loop[1:] + loop[:1]):
        q = [sheets[0][a[0]][a[1]], sheets[0][b[0]][b[1]], sheets[1][b[0]][b[1]], sheets[1][a[0]][a[1]]]
        p.face(q, (q[0].co + q[1].co) / 2 - mid)
    return p


def solid(bm, thick):
    """Gives a one-sided patch some depth (toward its inside)."""
    bm.normal_update()
    low = bm.copy()
    for v in low.verts:
        v.co -= v.normal * thick
    bmesh.ops.reverse_faces(low, faces=low.faces)
    rim = bmesh.new()
    low.verts.ensure_lookup_table()
    for e in bm.edges:
        if len(e.link_faces) == 1:
            v = [l.vert for l in e.link_loops][0]
            w = e.other_vert(v)
            rim.faces.new([rim.verts.new(c) for c in (w.co, v.co, low.verts[v.index].co, low.verts[w.index].co)])
    return vm.merge(bm, rim), low


def fin_paint(root=PLUM, mid=AMETHYST, tip=PEARL, edge=0.55):
    def fn(i, t):
        c = mixed(root, mid, t / edge) if t < edge else mixed(mid, tip, (t - edge) / (1 - edge) * 1.25)
        return c if i % 2 == 0 else tuple(x * 0.72 for x in c)
    return fn


def add(b, p, node, local=None, role=INK, **kw):
    """Adds a Painted mesh, or a plain one with color=hex."""
    c = kw.pop("color", None)
    bm = p.bm if isinstance(p, Painted) else p
    b.add(bm, role, b.bone(node), at=node, local=local, color=p if isinstance(p, Painted) else flat(c or "FFFFFF"), **kw)


BODY = Hide([(-0.80, 0.135, 0.165, 0.03), (-0.62, 0.185, 0.21, 0.03), (-0.42, 0.255, 0.27, 0.025), (-0.18, 0.325, 0.325, 0.015),
             (0.08, 0.37, 0.355, 0.005), (0.30, 0.375, 0.355, 0.0), (0.46, 0.35, 0.335, 0.0)])
HEAD = Hide([(-0.04, 0.36, 0.335, 0.0), (0.08, 0.36, 0.33, -0.005), (0.20, 0.335, 0.295, -0.015), (0.32, 0.285, 0.245, -0.03),
             (0.42, 0.225, 0.19, -0.045), (0.50, 0.165, 0.135, -0.058), (0.55, 0.115, 0.085, -0.064)], 2.35)

# Amethyst patches: (angle, z, half angle, half length), as on a show koi.
PATCHES = [(-14, 0.13, 80, 0.17), (18, -0.40, 88, 0.16)]


def patch(a, z):
    return min(((a - p) / w) ** 2 + ((z - q) / h) ** 2 for p, q, w, h in PATCHES)


def build(b):
    body(b)
    head(b)
    jaw(b)
    for key, s in (("l", -1), ("r", 1)):
        barbel(b, "barbel_" + key, s)
        pectoral(b, "fin_" + key, s)
    dorsal(b)
    tail(b)
    tail_fin(b)


# ---------------------------------------------------------------- body

def body(b):
    add(b, BODY.mesh(-0.79, 0.45, 9, 20, lambda a, z: mixed(FRAME, SOOT, 0.2), inset=0.012), "Body")
    # Scales, tail to head, each row lying over the one behind it.
    p, cols, pitch = Painted(), 14, 0.118
    shape = [(-0.70, 0), (-1.0, 0.40), (-0.93, 0.66), (-0.56, 0.91), (0, 1.0), (0.56, 0.91), (0.93, 0.66), (1.0, 0.40), (0.70, 0)]
    for i in range(10):
        z0 = -0.60 + i * pitch
        for j in range(cols):
            a = (j + 0.5 * (i % 2)) * 360.0 / cols
            a = a - 360 if a > 180 else a
            if abs(a) > 128:
                continue
            w, d = 180.0 / cols * 1.10, 0.185
            q = patch(a, z0 - d * 0.45)
            c, tip = (AMETHYST, ORCHID) if q < 1 else ((LILAC, PEARL) if q < 1.5 or abs(a) > 100 else (PEARL, "FFFBFF"))
            line = [(a + u * w, z0 - v * d) for u, v in shape]
            BODY.plate(p, line, lambda g, z, z0=z0, d=d: lerp(0.012, 0.046, (z0 - z) / d),
                       lambda g, z, c=c, tip=tip, z0=z0, d=d: mixed(c, tip, (z0 - z) / d), mixed(PLUM, FRAME, 0.4), bevel=0.86, drop=0.014, skirt=0.045)
    # Belly: broad lapped plates.
    for i in range(6):
        z0 = -0.50 + i * 0.185
        w = 58
        line = [(180 + u * w, z0 - v * 0.25) for u, v in ((-0.85, 0), (-1, 0.45), (-0.8, 0.86), (-0.4, 1), (0.4, 1), (0.8, 0.86), (1, 0.45), (0.85, 0))]
        BODY.plate(p, line, lambda g, z, z0=z0: lerp(0.006, 0.034, (z0 - z) / 0.25), mixed(BELLY, PEARL, 0.25), mixed(FRAME, SOOT, 0.3), bevel=0.9, rings=(0.5,), skirt=0.04)
    add(b, p, "Body")
    # Lateral line: a row of current sensors down each flank.
    for s in (-1, 1):
        for i in range(8):
            z = 0.19 - i * pitch
            q = BODY.at(s * 97, z, 0.045)
            t = (BODY.at(s * 97, z - 0.03) - BODY.at(s * 97, z + 0.03)).normalized()
            m = k.place(q, BODY.normal(s * 97, z))
            h = lerp(0.062, 0.034, i / 8)
            gem = k.shard([(-h, 0, 0), (h, 0, 0), (0, 0.021, 0), (0, -0.021, 0), (0, 0, 0.024), (0, 0, -0.02)], 0)
            b.add(gem, GLOW, b.bone("Body"), at="Body", local=m, ao=False, flat=True)
    # Neck bellows the head turns on.
    for i, r in enumerate((0.325, 0.30, 0.285)):
        add(b, vm.torus(r, 0.026, 20, 5), "Body", tr(0, 0, 0.455 + i * 0.04) @ rot(90, 0, 0) @ scl(1, 1, 0.94), color=(SOOT, FRAME, SOOT)[i])
    # Sockets the pectorals turn in, and the small fins underneath.
    for s in (-1, 1):
        m = tr(s * 0.335, -0.14, 0.24) @ rot(0, 0, s * -98)
        add(b, vm.cylinder(0.095, 0.08, 0.045, 12, 0.012), "Body", m, color=ROSE)
        rays = []
        for i in range(7):
            t = i / 6
            a, n = math.radians(lerp(20, 78, t)), (0.23 - 0.09 * t) * (1 if i % 2 == 0 else 0.96)
            row = []
            for j in range(4):
                r = n * j / 3
                row.append(Vector((s * (0.15 + 0.045 * (1 - t) + math.cos(a) * r * 0.75), -0.30 + 0.02 * t - r * 0.55, -0.12 - 0.08 * t - math.sin(a) * r - (0 if i % 2 else 0.006))))
            rays.append(row)
        add(b, fan(rays, 0.024, fin_paint()), "Body")
    # Keel fin by the tail.
    rays = []
    for i in range(7):
        t = i / 6
        n = lerp(0.20, 0.09, t) * (1 if i % 2 == 0 else 0.95)
        rays.append([Vector((0.008 * (1 if i % 2 == 0 else -1) * j / 3, BODY.raw(180, -0.48 - 0.20 * t).y + 0.01 - n * j / 3, -0.48 - 0.20 * t - n * 0.8 * j / 3)) for j in range(4)])
    add(b, fan(rays, 0.026, fin_paint()), "Body")


# ---------------------------------------------------------------- head

def head(b):
    def skin(a, z):
        a = abs((a + 180) % 360 - 180)
        c = mixed(PEARL, BELLY, vm.smoothstep(80, 150, a))
        return tuple(x * lerp(1.0, 0.9, vm.smoothstep(0.42, 0.55, z)) for x in c)
    add(b, HEAD.mesh(-0.05, 0.55, 10, 26, skin), "head")
    p = Painted()
    # Crown: the amethyst cap the prism is set in.
    o = [(0, 0.44), (16, 0.40), (27, 0.31), (36, 0.20), (40, 0.08), (33, -0.02), (16, -0.045)]
    o = o + [(-a, z) for a, z in o[:0:-1]]
    HEAD.plate(p, o, 0.026, lambda a, z: mixed(ORCHID, AMETHYST, abs(a) / 36), mixed(PLUM, SOOT, 0.3), bevel=0.93, rings=(0.62, 0.3), skirt=0.04)
    for s in (-1, 1):
        # Gill covers: two lapped plates with a rounded back edge.
        for lift, grow, c, e in ((0.030, 1.0, LILAC, AMETHYST), (0.056, 0.80, PEARL, LILAC)):
            o = [(56, 0.17), (50, 0.06), (52, -0.05), (66, -0.115), (88, -0.135), (110, -0.105), (126, -0.03), (128, 0.07), (116, 0.17), (86, 0.20)]
            o = [(s * (90 + (a - 90) * grow), 0.04 + (z - 0.04) * grow) for a, z in o]
            HEAD.plate(p, o, lift, mixed(c, PEARL, 0.4), mixed(PLUM, FRAME, 0.4), bevel=0.93, rings=(0.6,), skirt=0.05)
        # Cheek plate under the eye, a nostril, and a heavy lid over the eye.
        o = [(s * a, z) for a, z in ((92, 0.22), (124, 0.20), (128, 0.32), (112, 0.42), (90, 0.41), (84, 0.31))]
        HEAD.plate(p, o, 0.020, mixed(LILAC, PEARL, 0.4), mixed(PLUM, FRAME, 0.4), bevel=0.9, rings=(0.5,), skirt=0.035)
        add(b, vm.ellipsoid(0.020, 0.011, 0.012, 7, 5), "head", k.place(HEAD.at(s * 42, 0.475), HEAD.normal(s * 42, 0.475)) @ rot(0, 0, s * -30), color=SOOT)
    add(b, p, "head")
    # Gill slits: light under the back edge of each cover.
    for s in (-1, 1):
        pts = [HEAD.at(s * a, z, 0.022) for a, z in ((62, -0.075), (76, -0.115), (92, -0.125), (108, -0.10))]
        b.add(vm.tube(pts, 0.018, 5), GLOW, b.bone("head"), at="head", ao=False)
    # Eyes: a dark bezel, a lit iris, a wide dark pupil and a heavy lid.
    for s in (-1, 1):
        m = k.place(HEAD.at(s * 67, 0.315, 0.0), (HEAD.normal(s * 67, 0.315) + Vector((0, 0.05, 0.10))).normalized())
        add(b, vm.lathe([(0.090, 0), (0.096, 0.026), (0.086, 0.042), (0.068, 0.036)], 16), "head", m @ rot(90, 0, 0), color=FRAME)
        b.add(vm.ellipsoid(0.070, 0.070, 0.030, 14, 6), GLOW, b.bone("head"), at="head", local=m @ tr(0, 0, 0.032), ao=False)
        add(b, vm.ellipsoid(0.046, 0.046, 0.030, 12, 6), "head", m @ tr(0, -0.004, 0.044), color="120C18")
        lid = vm.sphere_patch(0.100, -88, 88, 24, 84, 12, 5, rz=0.092)
        lid, _ = solid(lid, 0.014)
        add(b, lid, "head", m @ rot(0, 0, s * -20) @ tr(0, 0.004, 0.0), color=LILAC)
    # The prism: a cut stone in a dark setting. Its table is lit and its sides
    # split the light into pale colors.
    top = HEAD.at(0, 0.17, 0.026)
    m = tr(*top) @ rot(13, 0, 0)
    o = [(0.0, 0.22), (0.066, 0.13), (0.088, 0.0), (0.062, -0.13), (0.0, -0.19), (-0.062, -0.13), (-0.088, 0.0), (-0.066, 0.13)]
    add(b, k.shard([(x * f, y, z * f) for x, z in o for y, f in ((-0.05, 1.26), (0.014, 1.18))], 0.008), "head", m, color=SOOT, flat=True)
    p, tints = Painted(), ("F7C9E4", "D9A8F0", "B9B4F6", "C3E6F4", "F9DDEB", "E3B6EE", "C9BDF7", "F6E3F6")
    for i in range(8):
        (x0, z0), (x1, z1) = o[i], o[(i + 1) % 8]
        lo, hi = mixed(tints[i], AMETHYST, 0.45), mixed(tints[i], "FFFFFF", 0.35)
        d = Vector((x0 + x1, 0.05, z0 + z1))
        p.face([p.vert((x0, 0.0, z0), lo), p.vert((x1, 0.0, z1), lo), p.vert((x1 * 0.98, 0.034, z1 * 0.98), hi), p.vert((x0 * 0.98, 0.034, z0 * 0.98), hi)], d)
        p.face([p.vert((x0 * 0.98, 0.0342, z0 * 0.98), lo), p.vert((x1 * 0.98, 0.0342, z1 * 0.98), lo), p.vert((x1 * 0.64, 0.086, z1 * 0.72), hi), p.vert((x0 * 0.64, 0.086, z0 * 0.72), hi)], d + Vector((0, 0.3, 0)))
    add(b, p, "head", m, ao=False)
    b.add(k.shard([(x * f, y, z * g) for x, z in o for y, f, g in ((0.045, 0.66, 0.74), (0.094, 0.60, 0.68))], 0), GLOW, b.bone("head"), at="head", local=m, ao=False, flat=True)
    # Mouth: a dark throat and the upper lip.
    add(b, vm.ellipsoid(0.088, 0.040, 0.03, 12, 6), "head", tr(0, -0.088, 0.540), color=SOOT)
    pts = [(0.098 * math.cos(math.radians(a)), -0.094 + 0.048 * math.sin(math.radians(a)), 0.538 + 0.034 * math.sin(math.radians(a))) for a in range(-8, 189, 28)]
    add(b, vm.tube(pts, 0.03, 7, [0.014, 0.021, 0.025, 0.027, 0.027, 0.025, 0.021, 0.014]), "head", color=BELLY)


def jaw(b):
    j = Vector((0, -0.15, 0.30))
    p = Painted()
    o = [(134, 0.28), (132, 0.40), (140, 0.50), (160, 0.545), (180, 0.555), (200, 0.545), (220, 0.50), (228, 0.40), (226, 0.28), (204, 0.22), (180, 0.20), (156, 0.22)]
    HEAD.plate(p, o, 0.020, mixed(BELLY, PEARL, 0.5), mixed(PLUM, FRAME, 0.4), bevel=0.93, rings=(0.6,), skirt=0.05, shift=j)
    add(b, p, "jaw")
    pts = [Vector((0.092 * math.cos(math.radians(a)), -0.104 + 0.034 * math.sin(math.radians(a)), 0.536 - 0.020 * math.sin(math.radians(a)))) - j for a in range(-180, 1, 30)]
    add(b, vm.tube(pts, 0.028, 7, [0.012, 0.018, 0.022, 0.024, 0.022, 0.018, 0.012]), "jaw", color=BELLY)


def barbel(b, node, s):
    add(b, vm.ellipsoid(0.028, 0.028, 0.028, 8, 6), node, color=FRAME)
    pts = [(0, 0, 0), (s * 0.045, -0.015, 0.035), (s * 0.10, -0.05, 0.045), (s * 0.15, -0.105, 0.025), (s * 0.175, -0.16, -0.02), (s * 0.175, -0.20, -0.07)]
    add(b, vm.tube(pts, 0.02, 6, [0.020, 0.016, 0.014, 0.012, 0.010, 0.008]), node, color=LILAC)
    add(b, vm.ellipsoid(0.017, 0.022, 0.017, 7, 5), node, tr(*pts[-1]), color=ROSE)


# ---------------------------------------------------------------- fins

def pectoral(b, node, s):
    rays, folds = [], 15
    for i in range(folds):
        t = i / (folds - 1)
        ridge = i % 2 == 0
        n = 0.405 * (1 - 0.46 * t ** 1.5) * (1.0 if ridge else 0.965)
        a0 = lerp(6, -74, t)
        row = []
        for j in range(7):
            f = j / 6
            r = 0.04 + n * f
            a = math.radians(a0 - 20 * f * f)     # rays sweep back toward the edge
            y = 0.03 * math.sin(math.pi * f) - 0.13 * f * f + (0.013 if ridge else -0.013) * min(1, f * 3) + 0.05 * f * f * math.sin(t * math.pi * 1.5)
            row.append(Vector((s * math.cos(a) * r, y, math.sin(a) * r)))
        rays.append(row)
    p = fan(rays, 0.026, fin_paint())
    add(b, p, node)
    # The hub, and the spar along the leading edge.
    add(b, vm.ellipsoid(0.065, 0.062, 0.062, 10, 7), node, color=FRAME)
    lead = [rays[0][j] + Vector((0, 0.002, 0.004)) for j in range(7)]
    add(b, vm.tube(lead, 0.02, 6, [0.034, 0.030, 0.027, 0.024, 0.020, 0.016, 0.010]), node, color=PEARL)


def dorsal(b):
    o = Vector((0, 0.36, 0.20))
    rays, folds = [], 17
    for i in range(folds):
        t = i / (folds - 1)
        ridge = i % 2 == 0
        z = lerp(0.20, -0.44, t)
        h = (0.245 * vm.smoothstep(-0.25, 0.14, t) * (1 - 0.66 * t ** 0.9) + 0.02) * (1.0 if ridge else 0.94)
        foot = BODY.at(0, z, 0.02)
        row = []
        for j in range(5):
            f = j / 4
            x = (0.011 if ridge else -0.011) * min(1, f * 2) + 0.045 * f * math.sin(t * 5.2 + 0.4)
            row.append(foot + Vector((x, h * f, -h * (0.75 * f + 0.35 * f * f))) - o)
        rays.append(row)
    add(b, fan(rays, 0.028, fin_paint()), "dorsal")
    add(b, vm.tube([rays[0][j] for j in range(5)], 0.02, 6, [0.030, 0.026, 0.022, 0.017, 0.010]), "dorsal", color=PEARL)
    add(b, vm.tube([BODY.at(0, lerp(0.22, -0.46, i / 6), 0.034) - o for i in range(7)], 0.024, 6, [0.020, 0.030, 0.030, 0.028, 0.026, 0.022, 0.014]), "dorsal", color=PLUM)


# ---------------------------------------------------------------- tail

def tail(b):
    add(b, vm.ellipsoid(0.125, 0.150, 0.13, 14, 8), "Tail", color=SOOT)
    add(b, vm.loft([(0.0, 0.10, 0.125, 2.2), (0.30, 0.062, 0.085, 2.2)], 12, cap0=0, cap1=0.2), "Tail", rot(-90, 0, 0), color=FRAME)
    # Three lapped cuffs, flared toward the fin, with light in the first gap.
    for i, (z, r, c) in enumerate(((-0.045, 1.0, AMETHYST), (-0.135, 0.84, PEARL), (-0.215, 0.70, AMETHYST))):
        cup = vm.loft([(0, 0.112 * r, 0.138 * r, 2.2), (0.022, 0.128 * r, 0.156 * r, 2.2), (0.078, 0.140 * r, 0.172 * r, 2.2), (0.090, 0.130 * r, 0.160 * r, 2.2)], 16, cap0=0, cap1=0)
        add(b, cup, "Tail", tr(0, 0, z) @ rot(-90, 0, 0), color=c)
    for z, r in ((-0.012, 1.02), (-0.128, 0.93)):
        b.add(vm.torus(0.118 * r, 0.018, 16, 5), GLOW, b.bone("Tail"), at="Tail", local=tr(0, 0, z) @ rot(90, 0, 0) @ scl(1, 1, 1.2), ao=False)


def tail_fin(b):
    n = "tail_fin"
    # The hinge the four lobes spread from.
    add(b, vm.cylinder(0.044, 0.044, 0.20, 10, 0.012), n, tr(0, -0.10, 0), color=ROSE)
    add(b, vm.ellipsoid(0.050, 0.075, 0.09, 10, 7), n, tr(0, 0, -0.03), color=FRAME)
    for side in (-1, 1):
        for up, splay, size in ((1, 27, 1.0), (-1, 30, 0.78)):
            rays, folds = [], 13
            for i in range(folds):
                t = i / (folds - 1)
                ridge = i % 2 == 0
                a0 = lerp(6, 64, t)
                r1 = size * (0.36 + 0.27 * t ** 1.6) * (1.0 if ridge else 0.965)
                row = []
                for j in range(8):
                    f = j / 7
                    r = 0.03 + r1 * f
                    a = math.radians(a0 - 20 * f * f * t)
                    y, z = math.sin(a) * r, -math.cos(a) * r
                    out = y * math.sin(math.radians(splay)) + 0.05 * size * math.sin(f * math.pi * 0.9) * (1 - t) + (0.012 if ridge else -0.012) * min(1, f * 3) + 0.035 * f * f * math.sin(t * 6.0)
                    row.append(Vector((side * (out + 0.006), up * y * math.cos(math.radians(splay)), z)))
                rays.append(row)
            add(b, fan(rays, 0.026, fin_paint(edge=0.6)), n)
            add(b, vm.tube(rays[-1], 0.02, 6, [0.030, 0.027, 0.025, 0.022, 0.020, 0.017, 0.013, 0.008]), n, color=PEARL)
