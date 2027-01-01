"""Shared helpers for the Opus 5.6 Voyager models (Dec 2026).

Adds to vm.py: heads sculpted from soft distance fields (a real face, hair and
beard, painted per vertex), cloth shells with folds and a lining, and
hard-edged sweeps and plates with small bevels. Everything returns bmeshes in
Godot's axes, like vm's own shapes.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp


# ---------------------------------------------------------------- distance fields
# Points are (n, 3) arrays; every field returns the distance to its surface.

def ell(p, c, r):
    """Ellipsoid (a close estimate of the distance)."""
    q = p - np.array(c)
    r = np.array(r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1) + 1e-9
    return k0 * (k0 - 1.0) / k1


def cap(p, a, b, ra, rb=None):
    """A rod with round ends from a to b."""
    rb = ra if rb is None else rb
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip((p - a) @ ab / max(ab @ ab, 1e-9), 0.0, 1.0)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)


def su(a, b, k):
    """Smooth union over k meters."""
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def ss(a, b, k):
    """a with b carved out, smoothly."""
    return -su(-a, b, k)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mirror(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


def srgb(h):
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def mix(c, d, w):
    return c * (1.0 - w[:, None]) + d * w[:, None]


def sculpt(field, center, yaws, pitches, reach=0.3):
    """A skin over a distance field seen from `center`: rays at the given yaws
    (degrees round Y from +Z, closed) and pitches (up from level, low to high)
    come in from outside and stop on the surface."""
    c = np.array(center, float)
    yy, pp = np.meshgrid(np.radians(yaws), np.radians(pitches), indexing='ij')
    d = np.stack([np.sin(yy) * np.cos(pp), np.sin(pp), np.cos(yy) * np.cos(pp)], -1).reshape(-1, 3)
    t = np.full(len(d), reach)
    for _ in range(90):
        t -= np.clip(field(c + d * t[:, None]), -0.01, 0.03) * 0.7
    pts = c + d * t[:, None]
    nu, nv = len(yaws), len(pitches)
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in pts.tolist()]
    for i in range(nu):
        i2 = (i + 1) % nu
        for j in range(nv - 1):
            bm.faces.new((vs[i * nv + j], vs[i2 * nv + j], vs[i2 * nv + j + 1], vs[i * nv + j + 1]))
    bm.faces.new([vs[i * nv + nv - 1] for i in range(nu)])
    bm.faces.new([vs[i * nv] for i in reversed(range(nu))])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def dense_front(front, back):
    """Yaws with `front` columns over the face (+-75 degrees) and `back` behind."""
    a = [-75.0 + 150.0 * i / front for i in range(front)]
    return a + [75.0 + 210.0 * i / back for i in range(back)]


def paint(fn):
    """Turns a color function over (n, 3) points into vm's per-vertex one."""
    return lambda co: tuple(np.clip(fn(np.array([co]))[0], 0.0, 1.0))


# ---------------------------------------------------------------- cloth

def shell(outer, thick, inner=False):
    """A sheet from a grid of points (rows of equal length), `thick` deep.
    Returns (outside, lining): the outside carries the edges."""
    g = np.array(outer, float)
    nu, nv = g.shape[:2]
    du, dv = np.gradient(g, axis=0), np.gradient(g, axis=1)
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    mid = g.reshape(-1, 3).mean(0)
    if ((g - mid) * n)[:, :, (0, 2)].sum() < 0.0:
        n = -n
    back = g - n * thick

    def sheet(a, flip):
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in row] for row in a.tolist()]
        for i in range(nu - 1):
            for j in range(nv - 1):
                bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
        bm.normal_update()
        f = list(bm.faces)[len(bm.faces) // 2]
        i, j = divmod(len(bm.faces) // 2, nv - 1)
        if (f.normal.dot(Vector(n[i][j])) < 0.0) != flip:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        return bm
    # The rim between the two sheets, as part of the outside.
    rim = bmesh.new()
    loop = ([(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] +
            [(0, j) for j in range(nv - 2, 0, -1)])
    a = [rim.verts.new(g[i][j]) for i, j in loop]
    b = [rim.verts.new(back[i][j]) for i, j in loop]
    for k in range(len(loop)):
        m = (k + 1) % len(loop)
        rim.faces.new((a[k], a[m], b[m], b[k]))
    rim.normal_update()
    f = list(rim.faces)[0]
    if f.normal.dot(f.calc_center_median() - Vector(mid)) < 0.0:
        bmesh.ops.reverse_faces(rim, faces=rim.faces)
    return vm.merge(sheet(g, False), rim), sheet(back, True)


# ---------------------------------------------------------------- hard shapes

def chamfered(w, h, c):
    """A rectangle (full sizes) with its corners cut by c, counter-clockwise."""
    w, h = w * 0.5, h * 0.5
    return [(w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h), (w - c, -h)]


def sweep(points, side, sections, close=False):
    """Carries a section (list of (a, b): a along the side vector, b across
    it) along `points`. `sections` is one section or one per point."""
    pts = np.array(points, float)
    if not isinstance(sections[0], (list, np.ndarray)):
        sections = [sections] * len(pts)
    tan = np.roll(pts, -1, 0) - np.roll(pts, 1, 0) if close else np.gradient(pts, axis=0)
    tan /= np.linalg.norm(tan, axis=1)[:, None]
    bm = bmesh.new()
    loops = []
    for p, t, sec in zip(pts, tan, sections):
        s = np.array(side, float)
        s -= t * (s @ t)
        s /= np.linalg.norm(s)
        u = np.cross(t, s)
        loops.append([bm.verts.new(p + s * a + u * b) for a, b in sec])
    m = len(loops[0])
    pairs = list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if close else [])
    for a, b in pairs:
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if not close:
        bm.faces.new(loops[0])
        bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def bevel(bm, w, segs=1):
    """Cuts the hard edges of a closed shape (use add(flat=True) with it)."""
    edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0.0) > 0.45]
    bmesh.ops.bevel(bm, geom=edges, offset=w, segments=segs, profile=0.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def block(x, y, z, w=0.006, top=(1.0, 1.0)):
    """A bevelled box (full sizes), its top (+Y) scaled by `top` in x and z."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        up = v.co.y > 0.0
        v.co = Vector((v.co.x * x * (top[0] if up else 1.0), v.co.y * y, v.co.z * z * (top[1] if up else 1.0)))
    return bevel(bm, w)


def bar(x, y, z):
    """A plain box (full sizes) for small marks: 12 triangles."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * x, v.co.y * y, v.co.z * z))
    return bm


def plate(outline, depth, w=0.006):
    """vm.slab with one bevel, for flat shading."""
    return vm.slab(outline, depth, w, 1)


# ---------------------------------------------------------------- hands

def fist(side, r=0.03):
    """A gloved hand closed round a rod of radius r lying along Z, the wrist up
    (+Y), at the origin. side is where the fingertips end up, seen from +Z: pass
    -1 for the left hand and 1 for the right, so the back of the hand faces out."""
    parts = [vm.moved(vm.rbox(0.052, 0.085, 0.092, 0.42, 1), vm.tr(-0.028 * side, 0.012, 0))]
    for i, z in enumerate((0.036, 0.012, -0.012, -0.036)):
        f = (0.0145, 0.0155, 0.015, 0.0135)[i]
        k = r + f * 0.8
        parts.append(vm.tube([(-0.036 * side, -0.012, z), (-0.026 * side, -k * 0.95, z), (0.004 * side, -k * 1.12, z),
                              (k * 0.95 * side, -k * 0.5, z), (k * 0.98 * side, 0.004, z)], f, 6, [f * 0.9, f, f, f, f * 0.75]))
    parts.append(vm.tube([(-0.02 * side, 0.03, 0.042), (0.01 * side, 0.026, 0.056), (r * 1.25 * side, 0.004, 0.044)],
                         0.016, 6, [0.017, 0.017, 0.012]))
    return vm.merge(*parts)


def place(p, n):
    """A transform that puts a piece built facing +Z on a surface point, its
    +Y as near up as it can be."""
    z = Vector(n).normalized()
    x = Vector((0, 1, 0)).cross(z)
    x = x.normalized() if x.length > .01 else Vector((1, 0, 0))
    y = z.cross(x)
    return vm.tr(*p) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def ring_pts(rx, ry, n, squash=1.0):
    return [(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n) * squash) for i in range(n)]


# ---------------------------------------------------------------- bodies

class Skin:
    """A body made of (y, rx, rz) rings (any order), and points on it."""

    def __init__(self, rings, n=2.5):
        self.rings = sorted(rings, key=lambda r: -r[0])
        self.n = n

    def mesh(self, segs=28, cap0=0.2, cap1=None):
        return vm.loft([(r[0], r[1], r[2], self.n) for r in self.rings], segs, cap0=cap0, cap1=cap1)

    def section(self, y):
        ys = [-r[0] for r in self.rings]
        return tuple(float(np.interp(-y, ys, [r[i] for r in self.rings])) for i in (1, 2))

    def on(self, x, y, lift=0.0, back=False):
        """The point at x on the front (or back) at height y, and its normal."""
        rx, rz = self.section(y)
        x = max(-rx * .999, min(rx * .999, x))
        z = rz * max(0.0, 1.0 - abs(x / rx) ** self.n) ** (1.0 / self.n) * (-1 if back else 1)
        return self._lift(x, y, z, rx, rz, lift)

    def around(self, deg, y, lift=0.0):
        """The point at an angle round the body (0 front, 90 his left)."""
        rx, rz = self.section(y)
        s, c = math.sin(math.radians(deg)), math.cos(math.radians(deg))
        r = (abs(s / rx) ** self.n + abs(c / rz) ** self.n) ** (-1.0 / self.n)
        return self._lift(s * r, y, c * r, rx, rz, lift)

    def _lift(self, x, y, z, rx, rz, lift):
        n = self.n
        nr = Vector((math.copysign(abs(x / rx) ** (n - 1), x) / rx, 0, math.copysign(abs(z / rz) ** (n - 1), z) / rz)).normalized()
        return Vector((x, y, z)) + nr * lift, nr

    def sheet(self, deg0, deg1, ys, lift, thick, cols=9, back=False):
        """A plate or cloth panel lying on the body between two angles (one
        pair, or one angle pair per y). Returns (outside, inside)."""
        g = []
        for i in range(cols):
            col = []
            for j, y in enumerate(ys):
                a = deg0[j] if isinstance(deg0, (list, tuple)) else deg0
                e = deg1[j] if isinstance(deg1, (list, tuple)) else deg1
                col.append(self.around(vm.lerp(a, e, i / (cols - 1)), y, lift)[0])
            g.append(col)
        return shell(g, thick)


# ---------------------------------------------------------------- faces

class Face:
    """A sculpted human head, painted per vertex. Sculpt axes: x to the side,
    y back (the face looks along -y), z up, meters at size 1 (chin -0.12, crown
    0.13). `beard(q)` and `hair(q)` give 0..1 per mirrored point; `extra(d, q)`
    may add to the shape and `tint(c, q, p)` to the paint."""

    def __init__(self, size=1.3, skin="8C6049", warm="A86A52", lip="8F4A42", dark="5E3A2C", hair_dark="B4B3AE", hair_light="EEECE6",
                 iris="B8772E", white="E6DFD2", jaw=1.0, nose=1.0, brow=1.0, beard=None, hair=None, extra=None, tint=None, beard_deep=.0115, hair_deep=.0085,
                 brows=True, lids=True):
        self.__dict__.update(locals())
        self.center = (0, 0, -.004)

    def skull(self, p):
        q = mirror(p)
        j = self.jaw
        d = ell(q, (0, .016, .038), (.077, .098, .096))
        d = su(d, ell(q, (0, -.022, -.052), (.058 * j, .064, .07)), .05)
        d = su(d, cap(q, (.052 * j, .012, -.052), (.03 * j, -.062, -.098), .016, .014), .045)
        d = su(d, ell(q, (0, -.076, -.103), (.026 * j, .019, .02)), .03)
        d = su(d, ell(q, (.047, -.052, -.022), (.022, .024, .017)), .035)
        d = su(d, ell(q, (.024, -.068, -.058), (.026, .024, .03)), .03)
        d = ss(d, ell(q, (.033, -.103, .003), (.022, .018, .0135)), .018)
        return su(d, cap(q, (.012, -.0895, .0215), (.05, -.073, .024), .0095 * self.brow, .0085 * self.brow), .014)

    def shape(self, p):
        q = mirror(p)
        n = self.nose
        d = self.skull(p)
        d = su(d, cap(q, (0, -.0895, .017), (0, -.119, -.032), .009 * n, .0125 * n), .013)
        d = su(d, ell(q, (.0125 * n, -.104, -.0395), (.0095 * n, .012, .0095)), .008)
        d = su(d, ell(q, (.0325, -.0715, .001), (.0165, .0165, .0115)), .004)
        d = su(d, cap(q, (0, -.099, -.0692), (.018, -.0895, -.0725), .0058, .003), .006)
        d = su(d, cap(q, (0, -.098, -.0795), (.015, -.0895, -.0775), .0066, .003), .006)
        if self.beard:
            b = self.beard(q)
            chin = step(-.085, -.12, q[:, 2]) * step(-.03, -.07, q[:, 1])
            d = d - b * (self.beard_deep * (1 + 1.2 * chin) + np.sin(q[:, 0] * 420 + np.sin(q[:, 2] * 60) * 1.5) * .0012)
        if self.hair:
            d = d - self.hair(q) * self.hair_deep
        return self.extra(d, q) if self.extra else d

    def paint(self, p):
        q = mirror(p)
        x, y, z = q.T
        c = np.tile(srgb(self.skin), (len(p), 1))
        warm, front = srgb(self.warm), y < -.03
        c = mix(c, warm, .6 * np.exp(-((x - .045) ** 2 + (z + .025) ** 2) / .0005) * front)
        c = mix(c, warm, .6 * np.exp(-(x ** 2 + (z + .036) ** 2) / .0003) * (y < -.09))
        c = mix(c, srgb(self.lip), 1.0 * (np.sqrt((x / .021) ** 2 + ((z + .0745) / .0085) ** 2) < 1) * (y < -.075))
        c = mix(c, srgb(self.dark), .7 * np.exp(-((x - .0325) ** 2 / .0006 + (z - .003) ** 2 / .0002)) * (y < -.05))
        m = np.zeros(len(p))
        for f in (self.beard, self.hair):
            if f:
                m = np.maximum(m, f(q))
        shade = .5 + .5 * np.sin(x * 420 + np.sin(z * 60) * 1.5)
        c = mix(c, np.outer(1 - shade, srgb(self.hair_dark)) + np.outer(shade, srgb(self.hair_light)), np.clip(m * 1.6 - .3, 0, 1))
        return self.tint(c, q, p) if self.tint else c

    def to_sculpt(self, p):
        return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1) / self.size

    def field(self, p):
        return self.shape(self.to_sculpt(p)) * self.size

    def at(self, x, y, z):
        """Sculpt coordinates to head space."""
        return Vector((x, z, -y)) * self.size

    def on(self, yaw, pitch, lift=0.0):
        """A point on the head and its outward direction (head space)."""
        a, b = math.radians(yaw), math.radians(pitch)
        d = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
        t = .3
        for _ in range(90):
            t -= np.clip(self.field(np.array([np.array(self.center) + d * t]))[0], -.01, .03) * .7
        return Vector(np.array(self.center) + d * (t + lift)), Vector(d)

    def add(self, b, h, front=34, back=14, pitches=None, ears=True, at="head", local=None):
        """Adds the head, eyes, lids, brows and ears to Build `b`."""
        local = local if local is not None else vm.tr()
        s0 = self.size
        role = "rgb:FFFFFF+ink"
        pitches = pitches or [-72, -58, -49, -44, -40, -36.5, -33, -30, -27, -24, -21, -18, -15, -12, -9, -6, -3, 0, 3, 6, 9, 13, 20]
        b.add(sculpt(self.field, self.center, dense_front(front, back), pitches), role, h, at=at, local=local,
              color=paint(lambda p: self.paint(self.to_sculpt(p))), ao=False)
        white, ir = srgb(self.white), srgb(self.iris)

        def iris(p):
            a = np.degrees(np.arccos(np.clip(p[:, 2] / np.linalg.norm(p, axis=1), -1, 1)))
            return np.where((a < 15)[:, None], srgb("0C0806"), np.where((a < 36)[:, None], ir, white))

        def flat(hexa):
            c = tuple(srgb(hexa))
            return lambda co: c
        for s in (-1.0, 1.0):
            b.add(vm.moved(vm.ellipsoid(.0145 * s0, .0145 * s0, .0145 * s0, 10, 8), vm.rot(x=90)), role, h, at=at,
                  local=local @ vm.tr(*self.at(.0325 * s, -.0755, .0005)) @ vm.rot(y=4 * s) @ vm.scl(1, .55, 1), color=paint(iris), ao=False)
            if self.lids:
                lid = [self.at(x * s, -y, z) for x, z, y in ((.0185, .0035, .0865), (.026, .0088, .0912), (.036, .0092, .0895), (.047, .0035, .0800))]
                b.add(vm.tube(lid, .0035, 5, [.002, .0038, .0038, .002]), role, h, at=at, local=local, color=flat(self.dark))
            if self.brows:
                w = self.brow
                brow = [self.at(x * s, -y, z) for x, z, y in ((.011, .0195, .1005), (.024, .0275, .099), (.038, .0290, .0935), (.054, .0190, .077))]
                b.add(vm.tube(brow, .007, 6, [.005 * w, .0078 * w, .0072 * w, .003 * w]), role, h, at=at, local=local, color=flat(self.hair_dark))
            if ears:
                b.add(vm.ellipsoid(.012, .042, .026, 8, 6), role, h, at=at, local=local @ vm.tr(.0815 * s0 * s, -.004, -.018) @ vm.rot(y=-18 * s),
                      color=flat(self.skin))


def boot(b, name, bone, foot_y, role, sole="rgb:17191A+ink", toe=None, w=1.0, length=1.0, top=.33, shaft=1.0, segs=16):
    """A tall boot on a leg node: `foot_y` is the floor in the leg's space,
    `top` how high the shaft goes."""
    f = foot_y
    # Low shafts end inside the shin trim. Keep the ankle width and close
    # the opening around narrower legs without flaring through the trim.
    low = top <= .22
    ankle = (.125 + top) / 2 if low else .22
    rx, rz = (.066, .072) if low else (.080, .084)
    rings = [(f + .018, .066 * w, .128 * length, 2.8, 0, .040), (f + .035, .074 * w, .137 * length, 2.8, 0, .040), (f + .075, .073 * w, .122 * length, 2.5, 0, .030),
             (f + .125, .064 * w * shaft, .084 * shaft, 2.3, 0, .008), (f + ankle, .066 * w * shaft, .072 * w * shaft, 2.2, 0, -.004), (f + top, rx * w * shaft, rz * w * shaft, 2.2)]
    # Some open calves stop up to .020 above the cuff (Roche). Tuck a
    # short neck under the calf so the strap never bridges empty space.
    if low:
        rings.append((f + top + .025, min(.053, .066 * w * shaft), min(.059, .072 * w * shaft), 2.2))
    b.add(vm.loft(rings, segs, cap0=0, cap1=0 if low else None), role, bone, at=name)
    b.add(vm.loft([(f, .074 * w, .140 * length, 3.0, 0, .040), (f + .024, .080 * w, .146 * length, 3.0, 0, .040)], segs, cap0=0, cap1=0), sole, bone, at=name)
    if toe:
        b.add(vm.sphere_patch(.076 * w, -88, 88, 3, 80, 10, 5, ry=.055, rz=.090 * length, center=(0, f + .022, .040 + .058 * length)), toe, bone, at=name)


# ---------------------------------------------------------------- clockwork, hands

def gear(outer, inner, teeth, thick, deep=.012, duty=.5):
    """A toothed ring in the XY plane, facing +Z (z -thick/2..thick/2)."""
    o, n = [], teeth * 4
    for i in range(teeth):
        for f, r in ((0, outer - deep), (duty * .25, outer), (duty * .75, outer), (duty, outer - deep)):
            a = 2 * math.pi * (i + f) / teeth
            o.append((math.sin(a), math.cos(a), r))
    bm = bmesh.new()
    loops = [[bm.verts.new((x * r, y * r, z)) for x, y, r in [(x, y, q) for x, y, q in o]] for z, r in ((thick / 2, 0), (-thick / 2, 0))]
    loops += [[bm.verts.new((x * inner, y * inner, z)) for x, y, _ in o] for z in (-thick / 2, thick / 2)]
    for k in range(4):
        a, b = loops[k], loops[(k + 1) % 4]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def open_hand(side, curl=1.0, s=1.0):
    """A relaxed gloved hand hanging down (-Y) from the wrist at the origin,
    palm toward the body, thumb to the front. side 1 left, -1 right."""
    parts = [vm.loft([(.015, .021, .026, 2.2), (-.02, .023, .035, 2.4, 0, .002), (-.055, .021, .042, 2.6, 0, .002), (-.078, .016, .040, 2.6, 0, .002)], 10, cap0=.3, cap1=.4)]
    for i, (z, n) in enumerate(((.032, .068), (.011, .078), (-.010, .073), (-.030, .058))):
        c = curl * (.8 + .12 * i)
        p, a = [(0.0, -.072, z)], 0.0
        for seg in (.40, .33, .27):
            a += .34 * c
            q = p[-1]
            p.append((q[0] - side * math.sin(a) * n * seg, q[1] - math.cos(a) * n * seg, q[2] * .98))
        parts.append(vm.tube(p, .0105, 6, [.0115, .011, .0098, .007]))
    parts.append(vm.tube([(-.004 * side, -.018, .026), (-.010 * side, -.044, .050), (-.018 * side, -.075, .054)], .0115, 6, [.013, .012, .008]))
    return vm.moved(vm.merge(*parts), vm.scl(s, s, s))


# ---------------------------------------------------------------- rock and ice

def cut_stone(seed, planes, r, rough=.12, k=.012):
    """The field of a stone cut by `planes` flat faces, radii r = (x, y, z),
    its edges rounded over about k meters."""
    rng = np.random.default_rng(seed)
    i = np.arange(planes) + .5
    phi, th = np.arccos(1 - 2 * i / planes), math.pi * (1 + 5 ** .5) * i
    d = np.stack([np.cos(th) * np.sin(phi), np.cos(phi), np.sin(th) * np.sin(phi)], -1) + rng.normal(0, .16, (planes, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    r = np.array(r, float)
    reach = np.linalg.norm(d * r, axis=1) * (1 - rng.uniform(0, rough, planes))

    def field(p):
        e = (p @ d.T - reach) / k
        m = e.max(1)
        return k * (m + np.log(np.exp(e - m[:, None]).sum(1)))
    return field


def turn(cols, rows, top=80):
    """Even yaws and pitches for sculpt()."""
    return [360.0 * i / cols for i in range(cols)], [vm.lerp(-top, top, j / (rows - 1)) for j in range(rows)]


def on_field(field, center, yaw, pitch, lift=0.0, reach=.6):
    """Where a ray from `center` meets a field from outside, and its direction."""
    a, b = math.radians(yaw), math.radians(pitch)
    d = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
    t = reach
    for _ in range(120):
        t -= np.clip(field(np.array([np.array(center) + d * t]))[0], -.01, .03) * .7
    return Vector(np.array(center) + d * (t + lift)), Vector(d)


def crystal(length, r, sides=6, lean=.0, w=.10):
    """A cut crystal along +Z from the origin, its edges bevelled (use flat)."""
    bm = bmesh.new()
    loops = []
    for z, s in ((0.0, .72), (length * .16, 1.0), (length * .66, .86)):
        loops.append([bm.verts.new((r * s * math.cos(2 * math.pi * (i + .5) / sides) + lean * z, r * s * math.sin(2 * math.pi * (i + .5) / sides), z)) for i in range(sides)])
    tip = [bm.verts.new((r * .10 * math.cos(2 * math.pi * (i + .5) / sides) + lean * length, r * .10 * math.sin(2 * math.pi * (i + .5) / sides), length)) for i in range(sides)]
    loops.append(tip)
    for a, b in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bevel(bm, r * w) if w else bm


def fade(low, high, z0, z1, axis=2):
    """A per-vertex color going from hex `low` at z0 to `high` at z1."""
    a, b = srgb(low), srgb(high)
    return lambda co: tuple(a + (b - a) * vm.smoothstep(z0, z1, co[axis]))


def shard(points, w=.006):
    """A cut plate: the convex shape round `points`, its edges bevelled."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    r = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({v for v in r['geom_interior'] + r['geom_unused'] if isinstance(v, bmesh.types.BMVert)}), context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=.03, verts=bm.verts, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bevel(bm, w) if w else bm


def slate(outline, front, back, peak=None, shrink=.72):
    """A faceted armor plate as points for shard(): an outline [(x, y)] at
    z = back, a smaller copy at z = front, and an optional ridge peak."""
    cx = sum(x for x, _ in outline) / len(outline)
    cy = sum(y for _, y in outline) / len(outline)
    pts = [(x, y, back) for x, y in outline] + [(cx + (x - cx) * shrink, cy + (y - cy) * shrink, front) for x, y in outline]
    return pts + ([peak] if peak else [])


# ---------------------------------------------------------------- outlines, marks and rings

def clip(poly, nx, ny, d):
    """The part of a convex outline where nx*x + ny*y <= d."""
    out = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        a, c = nx * p[0] + ny * p[1] - d, nx * q[0] + ny * q[1] - d
        if a <= 0:
            out.append(p)
        if (a < 0 < c) or (c < 0 < a):
            t = a / (a - c)
            out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
    return out


def clip_rect(poly, x0, x1, y0, y1):
    """A convex outline cut to a rectangle."""
    for axis, lim, sign in ((0, x0, 1), (0, x1, -1), (1, y0, 1), (1, y1, -1)):
        out = []
        for i, p in enumerate(poly):
            q = poly[(i + 1) % len(poly)]
            a, c = (p[axis] - lim) * sign, (q[axis] - lim) * sign
            if a >= 0:
                out.append(p)
            if a * c < 0:
                t = a / (a - c)
                out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
        poly = out
        if len(poly) < 3:
            return []
    return poly


def prism(poly, t):
    """A thin painted mark: the outline at z = t with its sides down to 0."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, t)) for x, y in poly]
    c = [bm.verts.new((x, y, 0)) for x, y in poly]
    bm.faces.new(a)
    bm.faces.new(list(reversed(c)))
    for i in range(len(poly)):
        j = (i + 1) % len(poly)
        bm.faces.new((a[i], c[i], c[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def hazard(poly, pitch=.07, lean=.8, t=.004, start=0.0):
    """Slanted warning stripes cut to a convex outline, facing +Z."""
    us = [x - lean * y for x, y in poly]
    bits, u = [], min(us) + start
    while u < max(us):
        part = clip(clip(poly, 1, -lean, u + pitch * .5), -1, lean, -u)
        if len(part) > 2:
            bits.append(prism(part, t))
        u += pitch
    return vm.merge(*bits)


def quilt(rings, step, puff, n):
    """Loft rings for a down-filled sleeve or body: even baffles between
    stitched seams. `rings`: (y, rx, rz), high to low."""
    ys = [-r[0] for r in rings]
    top, low = rings[0][0], rings[-1][0]
    count = max(1, round((top - low) / step))
    out = []
    for i in range(count * 3 + 1):
        y = lerp(top, low, i / (count * 3))
        d = -puff if i % 3 == 0 else 0.0
        out.append((y, float(np.interp(-y, ys, [r[1] for r in rings])) + d, float(np.interp(-y, ys, [r[2] for r in rings])) + d, n))
    return out


def ribs(y0, y1, count, r0, r1, deep=.012, n=2.2, depth=1.0):
    """Bellows between two heights, as loft rings."""
    out = []
    for i in range(count):
        for t, d in ((.0, 0.0), (.5, deep)):
            u = (i + t) / count
            r = lerp(r0, r1, u) + d
            out.append((lerp(y0, y1, u), r, r * depth, n))
    out.append((y1, r1, r1 * depth, n))
    return out


def curve(pts, n=3):
    """A curve through every point (Catmull-Rom), n steps between two."""
    p = [pts[0], *pts, pts[-1]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [pts[-1]]
