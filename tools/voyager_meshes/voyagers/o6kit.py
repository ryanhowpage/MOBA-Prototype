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
from vm import Vector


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


def plate(outline, depth, w=0.006):
    """vm.slab with one bevel, for flat shading."""
    return vm.slab(outline, depth, w, 1)


# ---------------------------------------------------------------- hands

def fist(side, r=0.03):
    """A gloved hand closed round a rod of radius r lying along Z, the wrist up
    (+Y), at the origin. side 1 for the left hand, -1 for the right."""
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
    """A transform that puts a piece built facing +Z on a surface point."""
    return vm.tr(*p) @ Vector(n).to_track_quat('Z', 'Y').to_matrix().to_4x4()


def ring_pts(rx, ry, n, squash=1.0):
    return [(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n) * squash) for i in range(n)]
