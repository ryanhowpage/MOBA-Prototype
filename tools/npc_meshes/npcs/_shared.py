"""Shared by the gear every team uses (visuals/shared_gear.gd): wards, probe,
beacon, pod, cells, Repair Node, salvage crate and satellite.

They are small and several can lie side by side, so each has one inked paint
surface per node, colored per vertex, and one without ink for small marks.
"""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

PAINT, MARK = "rgb:FFFFFF", "part:Detail"
WHITE, STEEL, DARK, PIT, BRASS = "ECEEF1", "98A3AE", "3C424D", "17191D", "C79A4B"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node of the model, painted by hex color."""

    def __init__(self, b, node=""):
        self.b, self.at, self.bone = b, node, b.bone(node)

    def __call__(self, bm, c, m=None, role=PAINT, **kw):
        self.b.add(bm, role, self.bone, at=self.at, local=m, color=flat(c) if isinstance(c, str) else c, **kw)

    def mark(self, bm, c, m=None, **kw):
        self(bm, c, m, MARK, **kw)

    def lit(self, bm, part, m=None, **kw):
        """A piece in the glow of the model's part `part`."""
        self.b.add(bm, "part:" + part, self.bone, at=self.at, local=m, ao=False, **kw)

    def bolt(self, m, r=.012, c=STEEL):
        """A hex head on a surface whose outside is +Z in `m`."""
        self.mark(vm.moved(vm.cylinder(r, r * .8, r * .8, 6), rot(x=90)), c, m, flat=True, ao=False)


def spin(n, phase=0.0):
    """n turns round Y, evenly spread; +Z is out."""
    return [rot(y=phase + 360.0 * i / n) for i in range(n)]


def poly(sides, phase=.5):
    """Unit corners of a polygon round Y; at phase .5 a flat side faces +Z."""
    return [(math.sin(2 * math.pi * (i + phase) / sides), math.cos(2 * math.pi * (i + phase) / sides)) for i in range(sides)]


def prism(rings, sides, w=.01, phase=.5):
    """A many-sided body through (y, corner radius) rings, edges bevelled."""
    bm = bmesh.new()
    c = poly(sides, phase)
    loops = [[bm.verts.new((x * r, y, z * r)) for x, z in c] for y, r in rings]
    for a, d in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], d[j], d[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, w) if w else bm


def hoop(sides, profile, phase=.5):
    """A closed many-sided frame round Y from a loop of (corner radius, y)."""
    bm = bmesh.new()
    loops = [[bm.verts.new((x * r, y, z * r)) for r, y in profile] for x, z in poly(sides, phase)]
    n = len(profile)
    for a, d in zip(loops, loops[1:] + loops[:1]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], d[j], d[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def arc(r, y, a0, a1, section, n=6):
    """A bar bent round +Y from angle a0 to a1 (degrees, 0 = front); the
    section is (up, out) points."""
    pts = [(r * math.sin(math.radians(vm.lerp(a0, a1, i / n))), y, r * math.cos(math.radians(vm.lerp(a0, a1, i / n)))) for i in range(n + 1)]
    return k.sweep(pts, (0, 1, 0), section)


def dome(rx, ry, rz, lo, hi, rings=4, segs=16):
    """The slice of an ellipsoid between heights lo and hi (shares of ry)."""
    out = []
    for i in range(rings):
        a = vm.lerp(math.asin(lo), math.asin(hi), i / (rings - 1))
        out.append((ry * math.sin(a), rx * math.cos(a), rz * math.cos(a), 2.0))
    return vm.loft(out, segs, cap0=0, cap1=0)


def cross(size, arm, depth, w=.008):
    """A plus sign in the XY plane, facing +Z."""
    a, s = arm / 2, size / 2
    return vm.slab([(-a, -s), (a, -s), (a, -a), (s, -a), (s, a), (a, a), (a, s), (-a, s), (-a, a), (-s, a), (-s, -a), (-a, -a)], depth, w, 1)


def rod(a, c, r, segs=5):
    return vm.tube([a, c], r, segs)


def stripe(w, h, lean, depth=.006):
    """One slanted warning stripe."""
    return vm.slab([(-w / 2 - lean / 2, -h / 2), (w / 2 - lean / 2, -h / 2), (w / 2 + lean / 2, h / 2), (-w / 2 + lean / 2, h / 2)], depth, 0, 1)


def sentry_legs(b, paint, dark, toe, bulk=1.0):
    """The folding tripod wards and buoys stand on: knuckle, twin rails, a
    sliding shin and a pad that lies flat once the leg is splayed."""
    level = rot(x=-28)
    for i in range(3):
        g = Kit(b, "Leg%d" % i)
        g(vm.moved(vm.cylinder(.030 * bulk, .030 * bulk, .084 * bulk, 10), tr(-.042 * bulk, -.030, 0) @ rot(z=-90)), dark, flat=True)
        for s in (-1, 1):
            g(k.block(.018 * bulk, .235, .042 * bulk, .005), paint, tr(.026 * s * bulk, -.150, 0), flat=True)
        g(k.block(.036 * bulk, .220, .030 * bulk, .005), dark, tr(0, -.275, 0), flat=True)
        g(k.block(.074 * bulk, .040, .052 * bulk, .008), toe, tr(0, -.262, 0), flat=True)
        g(k.block(.104 * bulk, .030, .130 * bulk, .008, (.7, .7)), dark, tr(0, -.392, 0) @ level @ tr(0, 0, -.012), flat=True)
