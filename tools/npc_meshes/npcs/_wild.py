"""Shared shapes for the jungle creatures (shardback mites, drift jellies,
scrap hounds, the hollow warden): crystal shards, claws, segmented limbs and
surface-following seams. Every helper returns a bmesh in its own local space.
"""

import math

import bmesh

from vm import cylinder, deform, ellipsoid, merge, moved, rot, tr, tube


def crystal(h, r, sides=6, tip=0.38, lean=0.0):
    """A faceted crystal along +Y: a tapered prism from 0 to h with a
    pointed facet cap over its top `tip` share."""
    body_h = h * (1.0 - tip)
    out = bmesh.new()
    rings = []
    for y, rr in ((0.0, r), (body_h, r * 0.78)):
        rings.append([out.verts.new((rr * math.cos(2 * math.pi * k / sides), y,
                                     rr * math.sin(2 * math.pi * k / sides))) for k in range(sides)])
    top = out.verts.new((0.0, h, 0.0))
    bottom = out.verts.new((0.0, 0.0, 0.0))
    for k in range(sides):
        j = (k + 1) % sides
        out.faces.new((rings[0][k], rings[0][j], rings[1][j], rings[1][k]))
        out.faces.new((rings[1][k], rings[1][j], top))
        out.faces.new((rings[0][j], rings[0][k], bottom))
    bmesh.ops.recalc_face_normals(out, faces=out.faces)
    if lean:
        deform(out, lambda co: _lean(co, lean, h))
    return out


def _lean(co, lean, h):
    t = max(co.y, 0.0) / h
    co.x += lean * t * t
    return co


def cluster(h, r, seed=0, count=2):
    """A main crystal and `count` smaller ones leaning off its foot."""
    parts = [crystal(h, r)]
    for k in range(count):
        a = 2.0 * math.pi * (k + 0.37 * seed) / max(count, 1) + seed
        sh = h * (0.45 + 0.12 * ((k + seed) % 3))
        c = crystal(sh, r * 0.6, sides=5)
        moved(c, tr(math.cos(a) * r * 0.9, 0, math.sin(a) * r * 0.9) @ rot(math.cos(a) * -24, 0, math.sin(a) * 24))
        parts.append(c)
    return merge(*parts)


def hook(points, r0, r1=0.006, segs=8):
    """A tapered curved spike (claws, teeth, mandibles, horns) through
    `points`, `r0` at the root narrowing to `r1`."""
    n = len(points)
    radii = [r0 + (r1 - r0) * (i / (n - 1)) ** 1.2 for i in range(n)]
    return tube(points, r0, segs=segs, radii=radii)


def arc(fn, a0, a1, steps, radius, segs=6):
    """A seam or rib tube through fn(t) for t from a0 to a1."""
    pts = [fn(a0 + (a1 - a0) * i / steps) for i in range(steps + 1)]
    return tube(pts, radius, segs=segs)


def dome_y(x, z, rx, ry, rz, lift=0.0):
    """Height of an ellipsoid's top surface over (x, z) (0 off the edge)."""
    q = 1.0 - (x / rx) ** 2 - (z / rz) ** 2
    return ry * math.sqrt(max(q, 0.0)) + lift


def shell(rx, ry, rz, belly=0.4, segs=24, rings=14):
    """An ellipsoid with its underside flattened to `belly` of its height."""
    bm = ellipsoid(rx, ry, rz, segs=segs, rings=rings)

    def fn(co):
        if co.y < 0.0:
            co.y *= belly
        return co
    return deform(bm, fn)


def joint(r, w, segs=10):
    """A joint collar: a short drum across local X."""
    return moved(cylinder(r, r, w, segs=segs), rot(0, 0, 90) @ tr(0, -w * 0.5, 0))


def collar(r0, r1, h, segs=10):
    """A plain short socket ring along +Y (no bevel rings)."""
    return cylinder(r0, r1, h, segs=segs)
