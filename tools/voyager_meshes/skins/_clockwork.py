"""Clockwork and iron, shared by skins: cogs, winding keys, rivets, faces."""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

FRONT = rot(x=90)  # turns what is built up +Y to face +Z


def cog(outer, inner, teeth, thick, back=True, deep=.18):
    """A toothed ring in the XY plane, z 0 to `thick`. Without `back` it is
    open behind: for one that lies on a surface."""
    pts = []
    for i in range(teeth):
        for f, r in ((0, outer * (1 - deep)), (.14, outer), (.40, outer), (.54, outer * (1 - deep))):
            a = 2 * math.pi * (i + f) / teeth
            pts.append((math.sin(a), math.cos(a), r))
    n, bm = len(pts), bmesh.new()
    loops = [[bm.verts.new((x * r, y * r, 0)) for x, y, r in pts], [bm.verts.new((x * r, y * r, thick)) for x, y, r in pts],
             [bm.verts.new((x * inner, y * inner, thick)) for x, y, _ in pts], [bm.verts.new((x * inner, y * inner, 0)) for x, y, _ in pts]]
    for j in range(4 if back else 3):
        a, b = loops[j], loops[(j + 1) % 4]
        for i in range(n):
            m = (i + 1) % n
            bm.faces.new((a[m], a[i], b[i], b[m]))
    return bm


def spokes(r, n, w, thick, lift=0.0):
    """Arms from the middle out to `r`, in the XY plane, z from `lift`."""
    return vm.merge(*[vm.moved(k.bar(w, r, thick), rot(z=360 / n * i) @ tr(0, r / 2, lift + thick / 2)) for i in range(n)])


def rivets(points, r=.012, high=.6, n=6):
    """Round heads at (place, normal)s, as one piece."""
    out = []
    for p, q in points:
        out.append(vm.moved(vm.sphere_patch(r, 0, 360, 8, 90, n, 2, ry=r * high), k.place(p, q) @ FRONT))
    return vm.merge(*out)


def key(pen, m, size, metal, dark):
    """A butterfly winding key: its shaft runs along -Z of `m`, the bow at the
    end lies across X. About 3.6 `size` wide."""
    pen.add(vm.cylinder(size * .24, size * .24, size * 2.2, 10, size * .05), metal, m @ rot(x=-90) @ tr(0, 0, 0))
    pen.add(vm.cylinder(size * .40, size * .40, size * .34, 12, size * .08), dark, m @ rot(x=-90) @ tr(0, size * .3, 0))
    for s in (-1, 1):
        bow = [Vector((s * size * (1.02 + .86 * math.cos(a) * (1.06 - .12 * s * math.cos(a) * s)), size * .84 * math.sin(a), 0)) for a in [2 * math.pi * i / 16 for i in range(16)]]
        pen.add(k.sweep(bow, (0, 0, 1), k.chamfered(size * .36, size * .42, size * .10), close=True), metal, m @ tr(0, 0, -size * 2.1), flat=True)
    pen.add(k.block(size * .56, size * .74, size * .42, size * .1), metal, m @ tr(0, 0, -size * 2.1), flat=True)


def framed(outer, inner, z0, z1, n=48):
    """A plate with a round hole: `outer(angle)` is how far out it goes."""
    bm, loops = bmesh.new(), []
    for z, out in ((z0, True), (z1, True), (z1, False), (z0, False)):
        loops.append([bm.verts.new(((outer(a) if out else inner) * math.cos(a), (outer(a) if out else inner) * math.sin(a), z)) for a in [2 * math.pi * i / n for i in range(n)]])
    for j in range(4):
        a, b = loops[j], loops[(j + 1) % 4]
        for i in range(n):
            m = (i + 1) % n
            bm.faces.new((a[i], a[m], b[m], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


SEGMENTS = {"0": "abcdef", "1": "bc", "3": "abcdg", "7": "abc"}


def digits(p, text, m, size, color, thick=.004):
    c, w = size, size * .30
    bars = {"a": (0, c, 0), "g": (0, 0, 0), "d": (0, -c, 0), "f": (-c * .5, c * .5, 1), "b": (c * .5, c * .5, 1), "e": (-c * .5, -c * .5, 1), "c": (c * .5, -c * .5, 1)}
    for i, ch in enumerate(text):
        x0 = (i - (len(text) - 1) / 2) * c * 1.75 - (c * .3 if ch == "1" else 0)
        for seg in SEGMENTS[ch]:
            x, y, up = bars[seg]
            p.add(k.bar(w, c * 1.25, thick) if up else k.bar(c * 1.25, w, thick), color, m @ tr(x0 + x, y, 0))
