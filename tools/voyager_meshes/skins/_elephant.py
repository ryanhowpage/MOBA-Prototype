"""Matriarch's body for her higher tier skins: the default elephant's own parts
in other colors, and ways to lay things on her hide. Written, like the default
body, in the concept sheet's axes (X her left, Y back, Z up, meters); `m.at`
brings a point to the game's space."""

import math
import random

import bmesh
import bpy
import numpy as np
import vm
from mathutils import noise
from mathutils.kdtree import KDTree
from skins._sea_life import Paint, blend, ramp, rgb, smooth
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import matriarch as m
from voyagers import o6kit as k

INKED, PLAIN, S = m.INKED, m.PLAIN, m.S
METAL = "rgb:FFFFFF+metal+ink"
GRAY = np.array(rgb("8B8794"))
SEAT = Vector((0, .34, 2.20))  # where a rider sits
DOWN = Vector((0, 0, -1))


def colors(**named):
    """Sets the default body's own colors (HIDE="8B8794" ...) for this build."""
    for name, h in named.items():
        setattr(m, name, h)


def back(co):
    """A point of the game's space in the concept sheet's."""
    return Vector((co[0] / S, m.MID - co[2] / S, co[1] / S))


class Herd:
    """The default elephant, part by part. Each method adds that part and
    returns its pieces, whose "color", "role" or "bm" a skin may change."""

    def __init__(self, b):
        self.b = b
        self.body, self.neck, self.head = b.bone("_body"), b.bone("_neck"), b.bone("head")
        self.bones = {"body": self.body, "neck": self.neck, "head": self.head}
        for i in range(4):
            self.bones["leg%d" % i], self.bones["shin%d" % i], self.bones["foot%d" % i] = (b.bone(n % i) for n in m.LEGS[0])
        self.nose = [b.bone("_trunk[%d]" % i) for i in range(7)]
        self.field = None

    def part(self, fn, *args):
        first = len(self.b.pieces)
        fn(self.b, *args)
        return self.b.pieces[first:]

    def drop(self, pieces):
        gone = {id(p) for p in pieces}
        self.b.pieces[:] = [p for p in self.b.pieces if id(p) not in gone]

    def hide(self, tris=5600, paint=None):
        """Her skin and toenails. `paint(p, tone, n)` colors a concept point;
        `tone` is the default's light and shade there, about 1."""
        real = m.surface
        m.surface = lambda f, lo, hi, res, _: real(f, lo, hi, res, tris)
        try:
            pieces = self.part(m.hide, self.bones)
        finally:
            m.surface = real
        self.field = m.HIDE_AT[-1]
        skin = pieces[0]
        verts = [v.co.copy() for v in skin["bm"].verts]
        self.tree = KDTree(len(verts))
        for i, v in enumerate(verts):
            self.tree.insert(v, i)
        self.tree.balance()
        was = skin["weights"]
        self.shares = [was(v) for v in verts]
        if paint is not None:
            self.repaint(pieces[:1], paint)
        return pieces

    def repaint(self, pieces, paint):
        base = np.array(k.srgb(m.HIDE))
        for p in pieces:
            p["color"] = (lambda was: lambda co: paint(back(co), float(np.mean(np.array(was(co)) / base))))(p["color"])

    def wear(self, co):
        """How the hide nearest to a point (game space) moves."""
        return self.shares[self.tree.find(co)[1]]

    def fixed(self, p):
        """Weights for a small thing that sits at concept point p."""
        w = self.wear(m.at(p))
        return lambda co: w

    def land(self, inside, ways, start=.2):
        """Where rays from points inside her leave the hide: (points, normals)."""
        c, d = np.array(inside, float), np.array(ways, float)
        d /= np.linalg.norm(d, axis=1)[:, None]
        t = np.full(len(c), float(start))
        for _ in range(140):
            t += np.clip(-self.field(c + d * t[:, None]), -.03, .03) * .7
        p = c + d * t[:, None]
        return p, self.normal(p)

    def normal(self, p):
        e = .012
        n = np.stack([self.field(p + np.eye(3)[i] * e) - self.field(p - np.eye(3)[i] * e) for i in range(3)], 1)
        return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)

    def flank(self, y, deg):
        """Rays out of the barrel at `y`: 0 deg is straight up, 90 her left."""
        a = math.radians(deg)
        return (0, y, 1.50), (math.sin(a), 0, math.cos(a))

    def set(self, p, n, bm, color, role=INKED, turn=0.0, lift=0.0, **kw):
        """Stands a piece built up +Y (game meters) on the hide."""
        p = Vector(p) + Vector(n) * lift
        self.b.add(bm, role, self.fixed(p), local=m.aim(p, n) @ rot(y=turn), color=m.flat(color) if isinstance(color, str) else color, **kw)

    def ears(self, make):
        """`make(side, weights, inner, tip)` builds each ear; `weights` bends
        like the default's for points on or near it."""
        for side, a, c in ((1, "_ear_l", "_ear_tip_l"), (-1, "_ear_r", "_ear_tip_r")):
            old = self.part(m.ear, side, self.b.bone(a), self.b.bone(c), self.head)
            self.drop(old)
            make(side, old[0]["weights"], self.b.bone(a), self.b.bone(c))

    def girth(self, y, wide, thick, color, role=INKED, n=24):
        """A strap right round the barrel."""
        rows = []
        for f, dy in ((1.0, -wide / 2), (1.0 + thick, -wide / 2), (1.0 + thick, wide / 2), (1.0, wide / 2), (1.0, -wide / 2)):
            rows.append([m.at((x * f, y + dy, 1.50 + z * f - (.09 if z < 0 else 0))) for x, z in vm.superellipse(m.width(y) * 1.065, .69, 2.1, n)])
        bm = m.grid(rows, True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.b.add(bm, role, self.body, color=m.flat(color) if isinstance(color, str) else color)


def drape(lift=0.0, y0=-.12, y1=.80, low=20):
    """The riding blanket's shape as fn(u, v): u over her back from right to
    left, v from front to back."""
    def fn(u, v):
        a, y = math.radians(180 + low - (180 + 2 * low) * u), lerp(y0, y1, v)
        return (m.width(y) * (1.045 + lift) * math.cos(a), y, 1.50 + .02 * (1 - abs(2 * v - 1)) + (.665 + lift) * math.sin(a) - .03 * (y - .2) ** 2)
    return fn


def fan_noise(p, f):
    return noise.noise(Vector(p) * f)


def thin(bm, ratio):
    """The same shape with fewer triangles. Paint it with a function of the
    point: its own vertices move a little."""
    me = bpy.data.meshes.new("thin")
    bm.to_mesh(me)
    ob = bpy.data.objects.new("thin", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.modifiers.new("less", "DECIMATE").ratio = ratio
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = bmesh.new()
    out.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    return out


def thinner(pieces, ratio):
    for p in pieces:
        p["bm"] = thin(p["bm"], ratio)


def anklets(b, h, rope, lamp=None, z=.52, r=.032):
    """A cord round each front leg with the team's light on it, seen from the front."""
    for i, x in enumerate((.32, -.32)):
        ring = [(x + math.cos(a) * .205, -.45 + math.sin(a) * .205, z) for a in (2 * math.pi * j / 12 for j in range(13))]
        bone = h.bones["shin%d" % i]
        b.add(vm.tube([m.at(p) for p in ring], r * S, 4), INKED, bone, color=m.flat(rope) if isinstance(rope, str) else rope)
        for dx in (0,) if lamp is None else lamp:
            a = math.radians(-90 + dx)
            p = (x + math.cos(a) * .225, -.45 + math.sin(a) * .225, z)
            b.add(vm.moved(vm.ellipsoid(.052 * S, .052 * S, .052 * S, 9, 6), tr(*m.at(p))), "team", bone, ao=False)


def studs(b, h, color, ys=(-.03, .70), degs=(88, 106), r=.038, role=INKED):
    """The team's light in round settings on her flanks, on the girths."""
    for y in ys:
        for deg in degs:
            for q in (1, -1):
                (p,), (n,) = h.land(*[[v] for v in h.flank(y, deg * q)])
                h.set(p, n, vm.lathe([(r * 1.32, .0), (r * 1.46, r * .9), (r * .95, r * 1.1)], 7, False, False), color, role, lift=.015)
                h.set(p, n, vm.moved(vm.ellipsoid(r, r, r, 7, 5), tr(0, r * 1.36, 0)), None, "team", lift=.015, ao=False)


def ribbon(points, normals, wide, high, closed=False, taper=False):
    """A flat strip laid along concept points on the hide: `wide` across and
    `high` proud of it (concept meters). `taper` draws both ends to a point."""
    n = len(points)
    rows = []
    for i in range(n):
        a, c = (points[(i - 1) % n], points[(i + 1) % n]) if closed else (points[max(i - 1, 0)], points[min(i + 1, n - 1)])
        nr = Vector(normals[i])
        side = nr.cross(Vector(c) - Vector(a)).normalized()
        w = wide * .5 * (min(1.0, .12 + 2.6 * min(i, n - 1 - i) / (n - 1)) if taper else 1)
        p = Vector(points[i])
        rows.append([m.at(p - side * w - nr * .008), m.at(p - side * w * .75 + nr * high), m.at(p + side * w * .75 + nr * high), m.at(p + side * w - nr * .008)])
    if closed:
        rows.append(rows[0])
    bm = m.grid(rows, True)
    if closed:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    else:
        bm.verts.ensure_lookup_table()
        bm.faces.new(bm.verts[:4])
        bm.faces.new(bm.verts[-4:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def hoop(h, center, wide, high, n=13):
    """A strip round a leg at concept point `center`."""
    ways = [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n), 0) for i in range(n)]
    p, nr = h.land([center] * n, ways, .05)
    return ribbon(p, nr, wide, high, True)
