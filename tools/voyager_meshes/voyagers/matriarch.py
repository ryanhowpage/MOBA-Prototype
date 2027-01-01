"""Matriarch, Tank (Vael): the last of a herd of space elephants.

Made by Opus 5.6 (Dec 2026) after the approved concept model (batch 12): an
old gray cow elephant whose ears Vael's dust has turned into torn sheets of
night sky. Her hide is one skin, meshed from a blended field of ellipsoids
and capsules, so the shoulders, hips and brow move without a seam. On it sit
the glass tusks (the right one broken short, with new glass growing from the
stump), the crystals on her brow and spine, her riding blanket, the wooden
seat with its bedroll and two lamps, and the collar with the team medallion.

Everything is written in the concept sheet's axes (X her left, Y back, Z up,
meters) and brought to the game's by at(); the numbers match _build() in
entities/models/matriarch.gd.
"""

import math
import random

import bmesh
import bpy
import numpy as np
import vm
from mathutils import noise
from vm import Matrix, Vector, lerp, smoothstep
from voyagers import o6kit as k

S, MID = .78, .05
INKED, PLAIN = "rgb:FFFFFF+ink", "rgb:FFFFFF"
RIM, STAR, EYE = "var:_rim_mat", "var:_star_mat", "var:_eye_mat"
HIDE, DARK, GEM, GEM2, NAIL, CLOTH, GOLD, STRAP, WOOD, BRASS, ROLL, TUFT = (
    "8B8794", "5D5968", "C9A6FF", "8F6BE0", "CDB4F0", "A8432F", "E3BD72", "5A3A26", "8A5A34", "C9993F", "5F7A4C", "2A2338")
SKY = [np.array(k.srgb(c)) for c in ("8B8794", "5A3FAE", "1C1150", "F06BD8")]
TRUNK = [(0, -1.30, 2.05), (0, -1.50, 1.80), (.01, -1.58, 1.48), (.03, -1.60, 1.12), (.05, -1.62, .80), (.09, -1.72, .52), (.15, -1.90, .42), (.19, -2.02, .54)]


def at(p):
    """A concept point in the game's space."""
    return Vector((p[0], p[2], MID - p[1])) * S


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def spline(pts, n):
    """n + 1 points on a Catmull-Rom curve through `pts`."""
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(pts) - 1)
        j = min(int(t), len(pts) - 2)
        t -= j
        a, b, c, d = p[j:j + 4]
        out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ** 2 + (b * 3 - a - c * 3 + d) * t ** 3) * .5)
    return out


def tube(pts, radii, n=8, segs=8):
    """A round tube through concept points, radii (concept meters) spread along it."""
    line = [at(p) for p in spline(pts, n)]
    r = np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(radii)), radii) * S
    return vm.tube(line, .01, segs, [max(float(x), .0008) for x in r])


def grid(rows, closed=False):
    """A mesh through rows of points already in the game's space."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in rows]
    n = len(rows[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    return bm


def sheet(fn, nu, nv, th):
    """Cloth with thickness: fn(u, v) gives a concept point."""
    p = [[Vector(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    bm = bmesh.new()
    sides = []
    for s in (.5, -.5):
        rows = []
        for j in range(nv + 1):
            row = []
            for i in range(nu + 1):
                du = p[j][min(i + 1, nu)] - p[j][max(i - 1, 0)]
                dv = p[min(j + 1, nv)][i] - p[max(j - 1, 0)][i]
                row.append(bm.verts.new(at(p[j][i] + du.cross(dv).normalized() * th * s)))
            rows.append(row)
        sides.append(rows)
    a, b = sides
    for j in range(nv):
        for i in range(nu):
            bm.faces.new((a[j][i], a[j][i + 1], a[j + 1][i + 1], a[j + 1][i]))
            bm.faces.new((b[j + 1][i], b[j + 1][i + 1], b[j][i + 1], b[j][i]))
    edge = [(0, i) for i in range(nu)] + [(j, nu) for j in range(nv)] + [(nv, i) for i in range(nu, 0, -1)] + [(j, 0) for j in range(nv, 0, -1)]
    for (j, i), (m, n) in zip(edge, edge[1:] + edge[:1]):
        bm.faces.new((a[m][n], a[j][i], b[j][i], b[m][n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def aim(p, d):
    """Places a piece built up +Y at concept point p, pointing along concept direction d."""
    y = (at(Vector(p) + Vector(d)) - at(p)).normalized()
    x = y.orthogonal().normalized()
    z = x.cross(y)
    return vm.tr(*at(p)) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def block(size, p, bevel=.12):
    """A softly edged box: concept size and middle."""
    bm = vm.rbox(size[0] * S, size[2] * S, size[1] * S, bevel, 1)
    return vm.moved(bm, vm.tr(*at(p)))


# ---------------------------------------------------------------- the hide
# One field for the whole animal. Each shape belongs to a bone, and a vertex
# is shared between the bones whose shapes it lies on.

class Field:
    def __init__(self):
        self.shapes = []

    def egg(self, bone, c, r, blend=.2):
        for s in ((1, -1) if abs(c[0]) > 1e-6 else (1,)):
            self.shapes.append((bone if s > 0 or not isinstance(bone, tuple) else bone[::-1], "e", np.array((c[0] * s, c[1], c[2])), np.array(r, float), None, blend))
        return self

    def cap(self, bone, a, b, ra, rb, blend=.1):
        for s in ((1, -1) if max(abs(a[0]), abs(b[0])) > 1e-6 else (1,)):
            f = np.array((s, 1, 1.0))
            self.shapes.append((bone if s > 0 or not isinstance(bone, tuple) else bone[::-1], "c", np.array(a) * f, np.array(b) * f, (ra, rb), blend))
        return self

    @staticmethod
    def one(shape, p):
        _, kind, a, b, r, _ = shape
        if kind == "e":
            q = p - a
            m = np.sqrt(((q / b) ** 2).sum(-1))
            return m * (m - 1) / (np.sqrt(((q / b ** 2) ** 2).sum(-1)) + 1e-9)
        ab = b - a
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        return np.sqrt(((p - a - t[..., None] * ab) ** 2).sum(-1)) - (r[0] + (r[1] - r[0]) * t)

    def __call__(self, p):
        d = None
        for s in self.shapes:
            e = self.one(s, p)
            if d is None:
                d = e
                continue
            h = np.maximum(s[5] - np.abs(d - e), 0) / s[5]
            d = np.minimum(d, e) - h * h * s[5] * .25
        return d

    def shares(self, p, names):
        """How much of each vertex belongs to each bone."""
        near = {n: np.full(len(p), 9.0) for n in names}
        for s in self.shapes:
            n = s[0][0] if isinstance(s[0], tuple) else s[0]
            near[n] = np.minimum(near[n], self.one(s, p))
        w = np.stack([np.exp(-near[n] / .045) for n in names], 1)
        w /= w.sum(1, keepdims=True)
        w[w < .03] = 0
        return w / w.sum(1, keepdims=True)


def surface(field, lo, hi, res, tris):
    """Surface nets over the field, then thinned to `tris` triangles. Concept space."""
    ax = [np.arange(lo[i], hi[i] + res, res) for i in range(3)]
    d = field(np.stack(np.meshgrid(*ax, indexing="ij"), -1))
    inside = d < 0
    n = np.array(d.shape)
    hits, total = np.zeros(tuple(n - 1)), np.zeros(tuple(n - 1) + (3,))
    corner = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    cut = lambda o: tuple(slice(o[i], n[i] - 1 + o[i]) for i in range(3))
    for a in corner:
        for i in range(3):
            if a[i]:
                continue
            b = tuple(1 if j == i else a[j] for j in range(3))
            u, v = d[cut(a)], d[cut(b)]
            x = (u < 0) != (v < 0)
            t = np.where(x, u / np.where(x, u - v, 1), 0)
            hits += x
            for j in range(3):
                total[..., j] += np.where(x, a[j] + (t if j == i else 0), 0)
    live = hits > 0
    number = np.full(live.shape, -1)
    number[live] = np.arange(live.sum())
    cell = np.argwhere(live)
    verts = np.array(lo) + (cell + total[live] / hits[live][:, None]) * res
    faces = []
    for i in range(3):
        j, m = (i + 1) % 3, (i + 2) % 3
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[i], b[i] = slice(0, -1), slice(1, None)
        x = inside[tuple(a)] != inside[tuple(b)]
        for c in np.argwhere(x):
            if c[j] == 0 or c[m] == 0 or c[j] >= n[j] - 1 or c[m] >= n[m] - 1:
                continue
            q = []
            for e, f in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                o = c.copy()
                o[j] += e
                o[m] += f
                q.append(int(number[tuple(o)]))
            faces.append(q if inside[tuple(c)] else q[::-1])
    me = bpy.data.meshes.new("hide")
    me.from_pydata([tuple(v) for v in verts], [], faces)
    ob = bpy.data.objects.new("hide", me)
    bpy.context.scene.collection.objects.link(ob)
    less = ob.modifiers.new("less", 'DECIMATE')
    less.ratio = tris / (2 * len(faces))
    less.use_symmetry, less.symmetry_axis = True, 'X'
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return bm


HIDE_AT = []
LEGS = [("_legs[%d]", "_shins[%d]", "_feet[%d]")]


def hide(b, bones):
    f = Field()
    leg = lambda kind, i: (kind + str(i), kind + str(i + 1))
    # Barrel, rump, belly, shoulders, haunches.
    f.cap("body", (0, .68, 1.52), (0, -.30, 1.58), .58, .60).egg("body", (0, .82, 1.55), (.55, .42, .60)).egg("body", (0, .15, 1.26), (.60, .78, .52))
    f.egg("body", (0, -.42, 1.70), (.50, .42, .58)).egg("body", (.26, .72, 1.25), (.30, .36, .45)).egg("body", (.27, -.42, 1.22), (.27, .30, .42))
    f.cap("neck", (0, -.40, 1.80), (0, -.98, 2.02), .44, .34, .12)
    # The head: two domes over the brow, cheeks, tusk sockets, the lower jaw.
    f.egg("head", (0, -1.02, 2.12), (.36, .38, .38), .10).egg("head", (.15, -1.0, 2.36), (.22, .26, .21), .10).egg("head", (.20, -1.16, 1.98), (.17, .20, .22), .10)
    f.egg("head", (0, -1.30, 2.02), (.21, .20, .27), .10).cap("head", (.12, -1.22, 1.92), (.21, -1.44, 1.74), .115, .085, .10)
    f.egg("head", (0, -1.10, 1.74), (.16, .24, .10), .10).cap("head", (0, -1.12, 1.72), (0, -1.34, 1.62), .085, .045, .10)
    for i, hip, knee, ankle, r in ((0, (.30, -.42, 1.20), (.32, -.46, .68), (.32, -.44, .22), (.235, .185, .158)), (2, (.30, .78, 1.25), (.32, .70, .70), (.32, .80, .22), (.27, .19, .158))):
        f.cap(leg("leg", i), hip, knee, r[0], r[1], .08).cap(leg("shin", i), knee, ankle, r[1] * .97, r[2], .06)
        f.cap(leg("foot", i), (ankle[0], ankle[1], .19), (ankle[0], ankle[1] - .015, .11), r[2] * 1.05, r[2] * 1.2, .06)
        f.egg(leg("shin", i), (knee[0], knee[1] - .03, knee[2]), (r[1] * 1.02, r[1] * 1.05, r[1] * .9), .06)

    def skin(p):
        """The field with an old hide's folds: rings down the legs, loose waves on the flanks."""
        d = f(p)
        low = np.clip((1.15 - p[..., 2]) / .3, 0, 1)
        d = d + low * .009 * np.sin(p[..., 2] * 44 + 1.5 * np.sin(p[..., 0] * 9 + p[..., 1] * 5))
        d = d + (1 - low) * .006 * np.sin(p[..., 2] * 26 + 3 * np.sin(p[..., 1] * 4) + 2 * np.sin(p[..., 0] * 5))
        # Flat soles.
        return np.maximum(d, .012 - p[..., 2])
    HIDE_AT.append(skin)
    bm = surface(skin, (-.75, -1.62, -.06), (.75, 1.34, 2.68), .034, 6900)
    bm.verts.ensure_lookup_table()
    names = list(bones)
    pts = np.array([v.co[:] for v in bm.verts])
    share = f.shares(pts, names)
    table = {}
    base = np.array(k.srgb(HIDE))
    for v, p, w in zip(bm.verts, pts, share):
        # Folds hold the dark, the back catches dust, the crown is paler.
        fold = .5 + .5 * math.sin(p[2] * 44 + 1.5 * math.sin(p[0] * 9 + p[1] * 5)) if p[2] < 1.1 else .35
        tone = 1.0 - .13 * fold + .10 * noise.noise(Vector(p) * 2.3) + .05 * noise.noise(Vector(p) * 7) + .05 * smoothstep(1.7, 2.4, p[2])
        v.co = at(p)
        table[tuple(round(x, 5) for x in v.co)] = ({bones[n]: float(s) for n, s in zip(names, w) if s > 0}, tuple(np.clip(base * tone, 0, 1)))
    key = lambda co: table[tuple(round(x, 5) for x in co)]
    b.add(bm, INKED, lambda co: key(co)[0], color=lambda co: key(co)[1])
    # Toenails.
    for i, (x, y, r) in enumerate(((.32, -.44, .158), (-.32, -.44, .158), (.32, .80, .158), (-.32, .80, .158))):
        g = []
        for t in (-58, -20, 20, 58):
            a = math.radians(t)
            n = vm.ellipsoid(.045 * S, .050 * S, .030 * S, 7, 4)
            g.append(vm.moved(n, vm.tr(*at((x + r * 1.17 * math.sin(a), y - .012 - r * 1.20 * math.cos(a), .062))) @ vm.rot(y=t)))
        b.add(vm.merge(*g), INKED, bones["foot%d" % i], color=flat(NAIL))


# ---------------------------------------------------------------- the head's parts

def trunk(b, bones, head):
    line = spline(TRUNK, 64)
    r = np.interp(np.linspace(0, 1, 65), np.linspace(0, 1, 8), (.178, .160, .140, .120, .102, .088, .076, .068))
    pts, rad, dark = [], [], []
    for i, p in enumerate(line):
        fold = i % 4 == 3 and 4 < i < 62
        pts.append(at(p))
        rad.append(r[i] * S * (.925 if fold else 1.0 + .012 * math.sin(i * 2.3)))
        dark.append(fold)
    bm = vm.tube(pts, .01, 14, rad)
    joints = [at(p) for p in TRUNK]

    def along(co):
        """Which joint's stretch this point is on, as a running number."""
        best = (9.0, 0.0)
        for i in range(7):
            d = joints[i + 1] - joints[i]
            t = min(max((co - joints[i]).dot(d) / d.dot(d), 0.0), 1.0)
            best = min(best, ((co - joints[i] - d * t).length, i + t))
        return best[1]

    def weigh(co):
        t = along(co)
        if t < .25:
            s = smoothstep(-.1, .25, t)
            return {head: 1 - s, bones[0]: s}
        i = min(int(round(t)), 6)
        if i == 0:
            return {bones[0]: 1.0}
        s = smoothstep(i - .38, i + .38, t)
        return {bones[i - 1]: 1 - s, bones[i]: s}
    tone = np.array(k.srgb(HIDE))

    def paint(co):
        i = min(range(65), key=lambda j: (pts[j] - co).length)
        m = (.66 if dark[i] else 1.0) * (1 - .05 * (i / 64))
        return tuple(np.clip(tone * m, 0, 1))
    b.add(bm, INKED, weigh, color=paint)
    # The tip: a dark rim, two nostrils and the finger she picks things up with.
    end, d = pts[-1], (pts[-1] - pts[-3]).normalized()
    x = d.orthogonal().normalized()
    y = d.cross(x)
    m = Matrix(((x.x, d.x, y.x, end.x), (x.y, d.y, y.y, end.y), (x.z, d.z, y.z, end.z), (0, 0, 0, 1)))
    b.add(vm.moved(vm.torus(.052 * S, .021 * S, 14, 6), m), PLAIN, bones[6], color=flat(DARK))
    b.add(vm.moved(vm.merge(*[vm.moved(vm.ellipsoid(.017 * S, .01 * S, .021 * S, 8, 5), vm.tr(s * .024 * S, .003, 0)) for s in (1, -1)]), m), PLAIN, bones[6], color=flat("2B2833"))
    b.add(vm.moved(vm.tube([(0, 0, -.045 * S), (0, .05 * S, -.05 * S), (0, .09 * S, -.032 * S)], .02, 7, [.026 * S, .02 * S, .006 * S]), m), INKED, bones[6], color=flat(HIDE))


def crystal(p, d, ln, r):
    """A five-sided glass point growing from concept point p along d."""
    d = Vector(d).normalized()
    rows = [(y * ln * S, r * f * S, r * f * S, 2.0) for f, y in ((.85, -.05), (1.05, .35), (.8, .72))]
    bm = bmesh.new()
    loops = [[bm.verts.new((x, y, z)) for x, z in vm.superellipse(rx, rz, 2.0, 5)] for y, rx, rz, _ in rows]
    tip = bm.verts.new((r * .2 * S, ln * S, 0))
    for a, c in zip(loops, loops[1:]):
        for i in range(5):
            j = (i + 1) % 5
            bm.faces.new((a[i], a[j], c[j], c[i]))
    for i in range(5):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % 5], tip))
    bm.faces.new(loops[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return vm.moved(bm, aim(p, d))


def cluster(b, bone, c, n, d, ln, r, seed, spread):
    q = random.Random(seed)
    for i in range(n):
        way = Vector(d) + Vector((q.uniform(-.7, .7), q.uniform(-.7, .7), q.uniform(-.1, .3)))
        p = Vector(c) + Vector((q.uniform(-spread, spread), q.uniform(-spread, spread), -.03))
        glass(b, bone, crystal(p, way, ln * q.uniform(.55, 1.15), r * q.uniform(.75, 1.15)), GEM if i % 3 else GEM2)


def glass(b, bone, bm, hexa):
    """Cut glass: every face its own shade of one color."""
    b.add(bm, INKED, bone, color=flat(hexa), flat=True)


def face(b, head):
    for s in (1, -1):
        eye = vm.ellipsoid(.040 * S, .037 * S, .052 * S, 10, 7)
        b.add(vm.moved(eye, vm.tr(*at((.322 * s, -1.25, 2.10))) @ vm.rot(y=-32 * s)), EYE, head, ao=False)
        for lift, r in ((0.0, .028), (-.075, .018)):
            b.add(tube([(.262 * s, -1.33, 2.125 + lift * 1.1), (.330 * s, -1.278, 2.158 + lift * 1.4), (.350 * s, -1.17, 2.13 + lift)], (.010, r, .010), 6, 6), PLAIN, head, color=flat(DARK))
    # Tusks: whole on her left, snapped on her right with new glass in the stump.
    whole = [(.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.82, 1.60), (.33, -2.12, 1.68), (.27, -2.36, 1.90), (.20, -2.44, 2.08)]
    glass(b, head, tube(whole, (.070, .080, .072, .058, .038, .004), 14, 7), GEM)
    glass(b, head, tube([(-x, y, z) for x, y, z in ((.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.80, 1.60), (.325, -1.96, 1.62))], (.070, .080, .072, .064), 8, 7), GEM)
    for i, z, ln in ((1, 0, .15), (-1, .4, .11), (0, -1, .12), (.2, 1, .18)):
        glass(b, head, crystal((-.325 + i * .03, -1.94, 1.62 + z * .03), (i * .3, -1, .15 + z * .3), ln, .036), GEM2)
    for s in (1, -1):
        ring = vm.moved(vm.torus(.086 * S, .020 * S, 16, 6), aim((.215 * s, -1.45, 1.735), (.035 * s, -.11, -.07)))
        b.add(ring, INKED, head, color=flat(BRASS))


# ---------------------------------------------------------------- the ears

EDGE = [(p.x, p.y) for p in spline([(0, .34, 0), (.22, .56, 0), (.58, .66, 0), (.96, .50, 0), (1.10, .16, 0), (1.03, -.20, 0), (.80, -.50, 0), (.62, -.86, 0), (.40, -.80, 0), (.16, -.52, 0), (0, -.36, 0)], 50)]


def ear_point(side, u, v):
    """The ear's sheet: u from her head to the torn edge, v round it from the top."""
    j = v * 50
    i = min(int(j), 49)
    ox, oy = (lerp(EDGE[i][n], EDGE[i + 1][n], j - i) for n in (0, 1))
    n = round(j)
    tear = 1.0 if n < 3 or n > 47 else 1.0 - (.095 if n % 3 == 0 else 0.0) - (.13 if n in (15, 30, 39) else 0.0) + (.02 if n % 7 == 2 else 0)
    qx, qy = lerp(0, ox * tear, u), lerp(.32 - .64 * v, oy * tear, u)
    w = .055 * math.sin(v * 17 + u * 2) * u ** 2 + .10 * math.sin(u * 2.6) - .05 * math.cos((v - .5) * 5) * u
    return Vector((side * (.30 + qx * .93), -.92 + qx * .34 - w, 2.16 + qy * .98))


def sky(u, p):
    """Gray hide by the head, then violet, deep indigo and drifts of rose."""
    q = noise.noise(p * 3.1) * .5 + noise.noise(p * 7) * .22
    c = SKY[0]
    t = min(1, max(0, (u - .16 + q * .25) / .42))
    c = c * (1 - t) + SKY[1] * t
    t2 = min(1, max(0, (u - .42 + q * .7) / .3))
    c = c * (1 - t2) + SKY[2] * t2
    t3 = min(1, max(0, (q - .06) * 4.0)) * t * .85
    return np.clip(c * (1 - t3) + SKY[3] * t3, 0, 1)


def ear(b, side, inner, tip, head):
    rng = random.Random(7 if side > 0 else 11)
    nu, nv = 8, 50
    ups = {}
    for j in range(nv + 1):
        for i in range(nu + 1):
            p = ear_point(side, i / nu, j / nv)
            ups[i, j] = (at(p), i / nu, tuple(sky(i / nu, p)))
    flat_list = list(ups.values())
    spots = np.array([e[0][:] for e in flat_list])

    def near(co):
        return flat_list[int(((spots - np.array(co[:])) ** 2).sum(1).argmin())]

    def weigh_u(u):
        a, c = smoothstep(.0, .16, u), smoothstep(.35, .75, u)
        return {head: 1 - a, inner: a * (1 - c), tip: a * c}
    b.add(sheet(lambda u, v: ear_point(side, u, v), nu, nv, .030), PLAIN, lambda co: weigh_u(near(co)[1]), color=lambda co: near(co)[2])
    b.add(vm.tube([at(ear_point(side, 1, j / nv)) for j in range(2, nv - 1)], .014 * S, 4), RIM, lambda co: weigh_u(1.0), ao=False)
    # Veins of glass run out from the root on the front.
    for i in range(5):
        a, m, c = (ear_point(side, u, v) + Vector((0, -.016, 0)) for u, v in ((.10 + .02 * i, .2 + .12 * i), (.45, .16 + .14 * i), (.84, .12 + .155 * i)))
        b.add(vm.tube([at(p) for p in spline((a, m, c), 7)], .01, 5, [S * lerp(.017, .002, n / 7) for n in range(8)]), PLAIN, lambda co: weigh_u(near(co)[1]), color=flat(GEM2))
    stars = []
    for i in range(44):
        u, v = rng.uniform(.34, .95), rng.uniform(.06, .94)
        r = rng.choice((.007, .010, .013, .021)) * S
        bm = vm.ellipsoid(r, r, r, *((6, 4) if r > .02 * S else (4, 2)))
        stars.append(vm.moved(bm, vm.tr(*at(ear_point(side, u, v) + Vector((0, (-1 if rng.random() < .62 else 1) * (.014 + r / S), 0))))))
    b.add(vm.merge(*stars), STAR, lambda co: weigh_u(near(co)[1]), ao=False)


# ---------------------------------------------------------------- what she wears

def width(y):
    return float(np.interp(y, (-.4, -.1, .3, .7, 1.0), (.57, .62, .63, .62, .58)))


def blanket(b, body):
    def drape(lift):
        def fn(u, v):
            a, y = math.radians(200 - 220 * u), -.12 + .92 * v
            return (width(y) * (1.045 + lift) * math.cos(a), y, 1.50 + .02 * (1 - abs(2 * v - 1)) + (.665 + lift) * math.sin(a) - .03 * (y - .2) ** 2)
        return fn
    b.add(sheet(drape(0), 26, 7, .026), INKED, body, color=flat(CLOTH))
    fn = drape(.018)
    for a, c in ((0, .055), (.12, .17), (.83, .88), (.945, 1)):
        b.add(sheet(lambda u, v: fn(u, a + (c - a) * v), 26, 1, .012), PLAIN, body, color=flat(GOLD))
    fn = drape(.030)
    for x in (0, 1):
        for j in range(5):
            for i in range(2):
                u, v = .07 + .075 * i, .25 + .125 * j
                r = [Vector(fn(u + du if x == 0 else 1 - u - du, v + dv)) for du, dv in ((-.020, 0), (0, .046), (.020, 0), (0, -.046))]
                bm = grid([[at(r[0]), at(r[1])], [at(r[3]), at(r[2])]])
                f = list(bm.faces)[0]
                f.normal_update()
                if f.normal.x * r[0].x < 0:
                    f.normal_flip()
                b.add(bm, PLAIN, body, color=flat(GOLD))
    tassels = []
    fn = drape(.004)
    for x in (0, 1):
        for j in range(13):
            p = Vector(fn(x, .03 + .94 * j / 12))
            q = at(p)
            tassels.append(vm.tube([q, q - Vector((0, .040 * S, 0)), q - Vector((0, .13 * S, 0))], .02, 5, [.020 * S, .014 * S, .031 * S]))
    b.add(vm.merge(*tassels), PLAIN, body, color=flat(GOLD))
    # Two girths and their buckles.
    for y in (-.02, .70):
        rows = []
        for f, dy in ((1.0, -.036), (1.035, -.036), (1.035, .036), (1.0, .036), (1.0, -.036)):
            rows.append([at((x * f, y + dy, 1.50 + z * f - (.09 if z < 0 else 0))) for x, z in vm.superellipse(width(y) * 1.065, .69, 2.1, 24)])
        bm = grid(rows, True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        b.add(bm, INKED, body, color=flat(STRAP))
        for s in (1, -1):
            b.add(block((.05, .11, .10), (.685 * s, y, 1.41)), INKED, body, color=flat(BRASS))


def seat(b, on, lamps):
    z = 2.20
    b.add(block((.76, .82, .06), (0, .34, z + .02)), INKED, on, color=flat(WOOD))
    for s in (1, -1):
        b.add(block((.07, .78, .12), (.33 * s, .34, z - .06)), PLAIN, on, color=flat(WOOD))
        for y in (-.02, .34, .70):
            post = vm.cylinder(.024 * S, .020 * S, .26 * S, 7)
            b.add(vm.moved(post, vm.tr(*at((.33 * s, y, z + .03)))), PLAIN, on, color=flat(WOOD))
        b.add(tube([(.33 * s, -.06, z + .285), (.33 * s, .34, z + .275), (.33 * s, .73, z + .30)], (.030, .028, .030), 6, 7), INKED, on, color=flat(STRAP))
    b.add(tube([(-.34, .71, z + .30), (0, .735, z + .32), (.34, .71, z + .30)], (.030, .028, .030), 6, 7), INKED, on, color=flat(STRAP))
    b.add(block((.57, .60, .08), (0, .30, z + .085), .3), PLAIN, on, color=flat(GOLD))
    roll = vm.cylinder(.090 * S, .090 * S, .60 * S, 14, .02)
    b.add(vm.moved(roll, vm.tr(*at((.30, .60, z + .17))) @ vm.rot(z=90)), INKED, on, color=flat(ROLL))
    for s in (1, -1):
        b.add(vm.moved(vm.torus(.092 * S, .015 * S, 14, 5), vm.tr(*at((.18 * s, .60, z + .17))) @ vm.rot(z=90)), PLAIN, on, color=flat(STRAP))
        lamp = lamps[0 if s > 0 else 1]
        b.add(tube([(.33 * s, -.02, z + .21), (.40 * s, -.02, z + .225), (.46 * s, -.02, z + .20)], (.013, .013, .013), 4, 6), PLAIN, on, color=flat(BRASS))
        for h, r0, r1 in ((.135, .058, .030), (.0, .042, .058)):
            b.add(vm.moved(vm.cylinder(r0 * S, r1 * S, .035 * S, 10), vm.tr(*at((.46 * s, -.02, z + h)))), INKED, lamp, color=flat(BRASS))
        b.add(vm.moved(vm.cylinder(.040 * S, .040 * S, .11 * S, 10), vm.tr(*at((.46 * s, -.02, z + .030)))), "team", lamp, ao=False)


def snug(p, way, lift):
    """The hide's surface met by going from p along `way`, plus `lift`."""
    p, way = Vector(p), Vector(way).normalized()
    f = HIDE_AT[-1]
    t = 0.0
    while t < 1.5 and float(f(np.array([(p + way * t)[:]]))[0]) < 0:
        t += .01
    return p + way * (t + lift)


def collar(b, body, neck):
    line = [snug((0, -.30, 1.62), (x, y, z), .022) for x, y, z in ((1, -.02, .45), (1, -.35, .15), (1, -.9, -.18), (.45, -1, -.42), (0, -1, -.50), (-.45, -1, -.42), (-1, -.9, -.18), (-1, -.35, .15), (-1, -.02, .45))]
    b.add(tube(line, (.036, .036), 26, 8), INKED, body, color=flat(STRAP))
    way = Vector((0, -1, -.30)).normalized()
    front = line[4]
    b.add(vm.moved(vm.cylinder(.115 * S, .105 * S, .06 * S, 18), aim(front, way)), INKED, body, color=flat(BRASS))
    b.add(vm.moved(vm.cylinder(.080 * S, .070 * S, .03 * S, 16), aim(front + way * .055, way)), "team", body, ao=False)
    # A team plate over her tail, for anyone behind her.
    p = snug((0, .8, 1.5), (0, 1, .92), .004)
    b.add(vm.moved(vm.rbox(.28 * S, .09 * S, .05 * S, .3, 2), vm.tr(*at(p)) @ vm.rot(x=43)), "team", body, ao=False)


def tail(b, root, tip):
    line = [(0, 1.10, 1.78), (0, 1.24, 1.56), (.03, 1.28, 1.25), (.06, 1.30, 1.02)]
    y = at((0, 0, 1.25)).y

    def weigh(co):
        t = smoothstep(y + .06, y - .06, co.y)
        return {root: 1 - t, tip: t}
    b.add(tube(line, (.058, .042, .030, .022), 10, 8), INKED, weigh, color=flat(HIDE))
    q = random.Random(3)
    hairs = [tube([(.06, 1.30, 1.07), (.06 + q.uniform(-.05, .05), 1.31 + q.uniform(-.03, .05), .92), (.06 + q.uniform(-.08, .08), 1.32 + q.uniform(-.04, .07), q.uniform(.72, .82))], (.018, .024, .002), 3, 4) for _ in range(9)]
    b.add(vm.merge(*hairs), INKED, tip, color=flat(TUFT))


def build(b: vm.Build):
    body, neck, head = b.bone("_body"), b.bone("_neck"), b.bone("head")
    bones = {"body": body, "neck": neck, "head": head}
    for i in range(4):
        bones["leg%d" % i], bones["shin%d" % i], bones["foot%d" % i] = (b.bone(n % i) for n in LEGS[0])
    hide(b, bones)
    face(b, head)
    trunk(b, [b.bone("_trunk[%d]" % i) for i in range(7)], head)
    for side, a, c in ((1, "_ear_l", "_ear_tip_l"), (-1, "_ear_r", "_ear_tip_r")):
        ear(b, side, b.bone(a), b.bone(c), head)
    cluster(b, head, (0, -1.08, 2.50), 7, (0, -.25, 1), .26, .047, 3, .09)
    cluster(b, body, (0, -.52, 2.20), 8, (0, -.2, 1), .36, .064, 4, .17)
    cluster(b, body, (.40, -.45, 2.02), 5, (.8, -.1, .8), .30, .052, 6, .10)
    cluster(b, body, (-.40, -.45, 2.02), 5, (-.8, -.1, .8), .26, .052, 8, .10)
    cluster(b, body, (0, 1.05, 2.02), 5, (0, .5, 1), .24, .047, 9, .12)
    cluster(b, body, (.52, .95, 1.5), 4, (1, .4, .3), .18, .042, 12, .07)
    blanket(b, body)
    seat(b, b.bone("_seat"), (b.bone("_lamp_l"), b.bone("_lamp_r")))
    collar(b, body, neck)
    tail(b, b.bone("_tail[0]"), b.bone("_tail[1]"))
