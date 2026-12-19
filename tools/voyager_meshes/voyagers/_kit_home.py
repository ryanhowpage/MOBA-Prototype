"""Shared helpers for the Home batch models (Bivouac, Capcom, Epoch, Rover,
Summit): smooth ring profiles, surface radius lookups and quilting."""

import math

import vm
from vm import Vector


def _cr(p0, p1, p2, p3, t):
    """Catmull-Rom between p1 and p2."""
    t2 = t * t
    t3 = t2 * t
    return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


def smooth(keys, step=0.025):
    """Rings for vm.loft through key rings (y, rx, rz, n[, cx, cz]) on a
    smooth curve (Catmull-Rom on every field) instead of straight spans."""
    keys = [list(k) + [0.0] * (6 - len(k)) for k in keys]
    out = []
    for i in range(len(keys) - 1):
        p0 = keys[max(i - 1, 0)]
        p1 = keys[i]
        p2 = keys[i + 1]
        p3 = keys[min(i + 2, len(keys) - 1)]
        steps = max(1, int(abs(p2[0] - p1[0]) / step))
        for k in range(steps):
            t = k / steps
            out.append(tuple(_cr(p0[j], p1[j], p2[j], p3[j], t) for j in range(6)))
    out.append(tuple(keys[-1]))
    return out


def radius_at(rings, y):
    """(rx, rz, n, cx, cz) of a ring profile at height y (linear between rings)."""
    rs = sorted(rings, key=lambda r: r[0])
    if y <= rs[0][0]:
        r = rs[0]
        return r[1], r[2], r[3], r[4] if len(r) > 4 else 0.0, r[5] if len(r) > 5 else 0.0
    for a, b in zip(rs, rs[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / max(b[0] - a[0], 1e-6)
            a = list(a) + [0.0] * (6 - len(a))
            b = list(b) + [0.0] * (6 - len(b))
            return tuple(vm.lerp(a[i], b[i], t) for i in range(1, 6))
    r = rs[-1]
    return r[1], r[2], r[3], r[4] if len(r) > 4 else 0.0, r[5] if len(r) > 5 else 0.0


def on_surface(rings, y, ang, out=0.0):
    """Point and outward normal on a lofted superellipse body at height y and
    angle `ang` (radians round Y from +Z), pushed `out` meters off it."""
    rx, rz, n, cx, cz = radius_at(rings, y)
    s, c = math.sin(ang), math.cos(ang)
    # Superellipse radius along the direction (s, c).
    k = (abs(s / rx) ** n + abs(c / rz) ** n) ** (-1.0 / n)
    x, z = cx + s * k, cz + c * k
    nrm = Vector(((abs(s * k / rx) ** (n - 1)) * math.copysign(1, s) / rx, 0.0,
                  (abs(c * k / rz) ** (n - 1)) * math.copysign(1, c) / rz)).normalized()
    p = Vector((x, y, z)) + nrm * out
    return p, nrm


def band_on(rings, y0, y1, thick=0.016, segs=32, out=0.004):
    """A belt or tape band hugging a lofted body between heights y0 and y1."""
    rx, rz, n, cx, cz = radius_at(rings, (y0 + y1) * 0.5)
    return vm.band(y0, y1, rx + thick + out, rz + thick + out, n, thick, segs=segs, cx=cx, cz=cz)


def seam_line(rings, ang, y0, y1, steps=10, out=0.006):
    """Points and normals running down a lofted body at angle `ang` (for
    ribbons: stitched quilt seams, piping, straps)."""
    pts, nrm = [], []
    for k in range(steps + 1):
        y = vm.lerp(y0, y1, k / steps)
        p, n = on_surface(rings, y, ang, out)
        pts.append(tuple(p))
        nrm.append(n)
    return pts, nrm


def quilt(rings, seams, depth=0.012, width=0.018):
    """Dense rings (from smooth) with a soft groove pressed in round each
    height in `seams`: the stitched lines of an inflated, quilted suit."""
    out = []
    for r in rings:
        r = list(r) + [0.0] * (6 - len(r))
        d = sum(depth * math.exp(-((r[0] - y) / width) ** 2) for y in seams)
        out.append((r[0], r[1] - d, r[2] - d, r[3], r[4], r[5]))
    return out
