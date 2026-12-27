"""Shared by the things Truss builds (Opus 5.6, Dec 2026): his site paints on
one surface, small uninked marks, and the shapes the three have in common."""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._o6 import flat_tone

BASE = "FFFFFF"  # the paint under every color here (TrussModel.LOOK)
WHITE, STEEL, DARK = "F4F1E8", "8B96A1", "40454E"
AMBER, TEAL, HOSE, BRIGHT, PIT = "FFBE3A", "5FB79B", "E86B33", "C6CED3", "17191C"
TEAM, LAMP = "part:TeamLight", "part:Lamp"


def body(b, bm, c, bone, at="", local=None, **kw):
    """An inked piece in paint `c`; all of them share one surface per node."""
    b.add(bm, "paint", bone, at=at, local=local, color=flat_tone(c, BASE), **kw)


def mark(b, bm, c, bone, at="", local=None, **kw):
    """A small piece without an outline."""
    col = tuple(k.srgb(c))
    b.add(bm, "part:Detail", bone, at=at, local=local, color=lambda co: col, **kw)


def light(b, bm, role, bone, at="", local=None, **kw):
    b.add(bm, role, bone, at=at, local=local, ao=False, **kw)


def rod(a, c, r, segs=6):
    return vm.tube([a, c], r, segs)


def tower(rings, w=.012):
    """A block with cut corners through square rings (y, half width, corner)."""
    bm = bmesh.new()
    loops = []
    for y, h, c in rings:
        i = h - c
        loops.append([bm.verts.new((x, y, z)) for x, z in ((h, -i), (h, i), (i, h), (-i, h), (-h, i), (-h, -i), (-i, -h), (i, -h))])
    for a, d in zip(loops, loops[1:]):
        for i in range(8):
            j = (i + 1) % 8
            bm.faces.new((a[i], a[j], d[j], d[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, w)


def chevron(w, h, t, depth=.006):
    """An upward arrow stripe in the XY plane, w wide, arms t thick."""
    w, h = w / 2, h / 2
    return vm.slab([(-w, -h), (0, h - t), (w, -h), (w, t - h), (0, h), (-w, t - h)], depth, 0, 1)


def slant(w, h, lean, depth=.006):
    """One slanted warning stripe."""
    return vm.slab([(-w / 2 - lean / 2, -h / 2), (w / 2 - lean / 2, -h / 2), (w / 2 + lean / 2, h / 2), (-w / 2 + lean / 2, h / 2)], depth, 0, 1)


def bolt(b, bone, at, m, r=.013, c=STEEL):
    """A hex head on a surface whose outside is +Z in `m`."""
    mark(b, vm.moved(vm.cylinder(r, r * .8, r * .8, 6), rot(x=90)), c, bone, at, m, flat=True)


def ring(profile, segs=24):
    """A closed ring spun round +Z from (radius, z) points."""
    bm = bmesh.new()
    loops = [[bm.verts.new((r * math.sin(2 * math.pi * i / segs), r * math.cos(2 * math.pi * i / segs), z)) for r, z in profile] for i in range(segs)]
    for a, c in zip(loops, loops[1:] + loops[:1]):
        for i in range(len(profile)):
            j = (i + 1) % len(profile)
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def arc(r, y, a0, a1, section, n=8):
    """A bar bent round +Y from angle a0 to a1 (degrees, 0 = front)."""
    pts = [(r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), y, r * math.cos(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    return k.sweep(pts, (0, 1, 0), section)


DIGITS = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "bcfg", "7": "abc"}


def stencil(b, bone, at, m, text, s, c=PIT):
    """Painted unit number, cut like a stencil."""
    t = s * .24
    bars = {"a": (0, s, 0), "g": (0, 0, 0), "d": (0, -s, 0), "f": (-s * .5, s * .5, 1), "b": (s * .5, s * .5, 1), "e": (-s * .5, -s * .5, 1), "c": (s * .5, -s * .5, 1)}
    for i, ch in enumerate(text):
        x0 = (i - (len(text) - 1) / 2) * s * 1.75
        for seg in DIGITS[ch]:
            x, y, up = bars[seg]
            mark(b, k.bar(t, s * .82, .004) if up else k.bar(s * .82, t, .004), c, bone, at, m @ tr(x0 + x, y, 0), ao=False)


class Dome:
    """An ellipsoid shell and plates lying on it, in hard-hat angles: `lat`
    out to the side, `phi` from the front (0) over the top (90) to the back."""

    def __init__(self, rx, ry, rz):
        self.r = Vector((rx, ry, rz))

    def on(self, lat, phi, lift=0.0):
        a, f = math.radians(lat), math.radians(phi)
        d = Vector((math.sin(a), math.cos(a) * math.sin(f), math.cos(a) * math.cos(f)))
        r = self.r
        p = d / math.sqrt((d.x / r.x) ** 2 + (d.y / r.y) ** 2 + (d.z / r.z) ** 2)
        n = Vector((p.x / r.x ** 2, p.y / r.y ** 2, p.z / r.z ** 2)).normalized()
        return p + n * lift, n

    def panel(self, u0, u1, v0, v1, lift, thick, nu=5, nv=6, edge=.07, cut=.10):
        """A thick plate with a bevelled rim and cut corners."""
        us = [0, edge] + [vm.lerp(edge, 1 - edge, i / nu) for i in range(1, nu)] + [1 - edge, 1]
        e = edge * abs(u1 - u0) / max(abs(v1 - v0), 1e-6)
        vs = [0, e] + [vm.lerp(e, 1 - e, i / nv) for i in range(1, nv)] + [1 - e, 1]
        bm = bmesh.new()
        grid = []
        for i, u in enumerate(us):
            col = []
            for j, v in enumerate(vs):
                rim = i in (0, len(us) - 1) or j in (0, len(vs) - 1)
                c = cut if j in (0, len(vs) - 1) else cut * .45 if j in (1, len(vs) - 2) else 0.0
                col.append(bm.verts.new(self.on(vm.lerp(u0, u1, c + (1 - 2 * c) * u), vm.lerp(v0, v1, v), lift - (.008 if rim else 0))[0]))
            grid.append(col)
        faces = []
        n, m = len(us), len(vs)
        for i in range(n - 1):
            for j in range(m - 1):
                faces.append(bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])))
        loop = [(i, 0) for i in range(n)] + [(n - 1, j) for j in range(1, m)] + [(i, m - 1) for i in range(n - 2, -1, -1)] + [(0, j) for j in range(m - 2, 0, -1)]
        low = [bm.verts.new(grid[i][j].co * (1 - thick / grid[i][j].co.length)) for i, j in loop]
        for q in range(len(loop)):
            s = (q + 1) % len(loop)
            (i0, j0), (i1, j1) = loop[q], loop[s]
            bm.faces.new((grid[i1][j1], grid[i0][j0], low[q], low[s]))
        bm.normal_update()
        f = faces[len(faces) // 2]
        if f.normal.dot(f.calc_center_median()) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        return bm
