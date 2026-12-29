"""Shared pieces of the armored and robed skins: laced plates, skirts that
follow the legs, cloaks on a pivot, curved swords."""

import math

import bmesh
import bpy
import vm
from skinkit import rgb
from vm import Vector, lerp, smoothstep
from voyagers import o6kit as k


def blend(a, c, t):
    """From color a to color c ("RRGGBB" or r, g, b), t 0..1."""
    a, c = (rgb(x) if isinstance(x, str) else x for x in (a, c))
    t = min(max(t, 0), 1)
    return tuple(x + (y - x) * t for x, y in zip(a, c))


def around(deg, rx, rz, y, cz=0.0):
    """A point of an ellipse round the body: 0 in front, 90 on the left."""
    a = math.radians(deg)
    return Vector((math.sin(a) * rx, y, cz + math.cos(a) * rz))


def sheet(grid, thick):
    """Both sides of a sheet through a grid of points, as one closed piece."""
    bm = vm.merge(*k.shell(grid, thick))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def lame(d0, d1, top, bottom, thick=.016, cols=8, cz=0.0, scallop=0.0):
    """One curved plate round the body from angle d0 to d1. `top` and `bottom`
    are (rx, rz, y) of its edges."""
    grid = []
    for i in range(cols + 1):
        d = lerp(d0, d1, i / cols)
        drop = scallop * (i % 2)
        grid.append([around(d, top[0], top[1], top[2], cz), around(d, bottom[0], bottom[1], bottom[2] + drop, cz)])
    return sheet(grid, thick)


def cords(d0, d1, top, bottom, n, w=.012, out=.005, cz=0.0):
    """The silk lacing over a plate: n pairs of upright cords."""
    bits = []
    for i in range(n):
        d = lerp(d0, d1, (i + .5) / n)
        for off in (-1, 1):
            q = d + off * math.degrees(w * .75 / max(top[0], .01))
            a, c = around(q, top[0] + out, top[1] + out, top[2], cz), around(q, bottom[0] + out, bottom[1] + out, bottom[2], cz)
            n_ = around(q, 1, 1, 0)
            bits.append(vm.ribbon([a, c], [n_, n_], w, .008))
    return vm.merge(*bits)


def legs(b, soft=.10, hold=.80, top=.04, low=-.24):
    """Weights for a skirt written in torso (or hips) coordinates: the waist
    stays, the hem goes with the thighs, shared out in the middle."""
    waist = b.bone("hips")
    left, right = b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0]

    def rule(co):
        back = smoothstep(.06, -.08, co[2])
        w = smoothstep(top, low, co[1]) * lerp(hold, hold * .62, back)
        side = smoothstep(-lerp(soft, soft * 1.7, back), lerp(soft, soft * 1.7, back), co[0])
        return {q: v for q, v in {waist: 1 - w, left: w * side, right: w * (1 - side)}.items() if v > 0}
    return rule


def layered_cloak(b, pivot, swing):
    """Share one shoulder-pivot transform across cloth, lining and embroidery.

    Different triangulations must agree even between rows. A uniform blend
    keeps their offsets intact and lets the pivot drive the hem by leverage.
    """
    weights = {b.bone("torso"): 1 - swing, b.bone(pivot): swing}
    return lambda co: weights


def cloak_rule(b, pivot, up0=.28, up1=.54):
    """Weights for a cloak drawn in torso coordinates: the collar stays on the
    shoulders, the cloth swings on `pivot` and follows the legs a little."""
    torso, swing = b.bone("torso"), b.bone(pivot)
    here = b.mat("torso").inverted() @ b.mat(pivot)
    thighs = (b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0])

    def rule(co):
        co = here @ Vector(co)
        up = smoothstep(up0, up1, co[1])
        leg = (1 - up) * smoothstep(-.05, -.60, co[1]) * .38
        left = smoothstep(-.16, .16, co[0])
        return {q: v for q, v in {torso: up, swing: 1 - up - leg, thighs[0]: leg * left, thighs[1]: leg * (1 - left)}.items() if v > 0}
    return rule


def slim(b, ratio, least=120, skip=()):
    """Takes triangles out of every piece with more than `least` of them, down
    to `ratio` of what it has (never under `least`), where they show least.
    Flat plates, and pieces whose material is named in `skip`, stay whole."""
    for p in b.pieces:
        bm = p["bm"]
        bmesh.ops.triangulate(bm, faces=bm.faces)
        if p["flat"] or len(bm.faces) <= least or any(k in p["role"] for k in skip):
            continue
        me = bpy.data.meshes.new("slim")
        bm.to_mesh(me)
        ob = bpy.data.objects.new("slim", me)
        bpy.context.scene.collection.objects.link(ob)
        mod = ob.modifiers.new("fewer", 'DECIMATE')
        mod.ratio = max(ratio, least / len(bm.faces))
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        out = bmesh.new()
        out.from_mesh(ev.to_mesh())
        ev.to_mesh_clear()
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
        p["bm"] = out


class Cloak:
    """A hanging cloak in torso coordinates: at(u, t) with u -1..1 across and
    t 0..1 from the shoulders to the hem."""

    def __init__(self, top=.70, length=1.40, w0=.24, w1=.50, back=.19, sweep=.24, wrap=.15, folds=4, deep=.024, hem=None):
        self.v = (top, length, w0, w1, back, sweep, wrap, folds, deep)
        self.hem = hem or (lambda u: 1.0)

    def at(self, u, t, off=0.0, even=False):
        top, length, w0, w1, back, sweep, wrap, folds, deep = self.v
        t = t * lerp(1, self.hem(u), t * t) if not even else t
        fold = math.cos((u + 1) * math.pi * folds) * deep * smoothstep(.05, .6, t)
        return Vector((u * lerp(w0, w1, t ** .75), top - length * t, -back - sweep * t - .05 * t * t + (wrap - .02 * t) * u * u - fold - off))

    def cloth(self, cols=32, rows=10, thick=.012):
        """(outside, lining)"""
        return k.shell([[self.at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)], thick)

    def strip(self, t0, t1, reach=.88, n=26, off=.006):
        """A band across the back, such as the team light."""
        return sheet([[self.at((i / n * 2 - 1) * reach, t, off, True) for t in (t0, t1)] for i in range(n + 1)], .012)

    def edge(self, t=1.0, n=32):
        return [self.at(i / n * 2 - 1, t) for i in range(n + 1)]

    def badge(self, outline, size, t, off=.016, depth=.008):
        """A flat shape sewn on the middle of the back."""
        w, length = self.v[3], self.v[1]
        bm = vm.slab(outline, depth, 0)
        for _ in range(2):
            bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() * size > .05], cuts=1)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        return vm.deform(bm, lambda v: self.at(-v.x * size / w, t - v.y * size / length, off + v.z))


def maple(n=5):
    """A maple leaf's outline, about 1 tall."""
    pts = []
    for a, r in ((-90, .10), (-62, .34), (-40, .62), (-22, .40), (-8, .52), (10, .95), (26, .46), (44, .58), (58, .86), (70, .44), (90, 1.05)):
        pts.append((r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
    return pts + [(-x, y) for x, y in pts[-2:0:-1]]


def blade(length, width, thick, bend, n=14, edge=.24):
    """A curved single-edged blade along +Y with its edge toward +Z, bending
    back to -Z. Returns (steel, edge)."""
    back, lit = [], []
    for i in range(n + 1):
        t = i / n
        w = width * (1 - .22 * t)
        tip = smoothstep(.90, 1.0, t)
        z = -bend * t * t
        y = length * t
        lo, hi = z - w / 2 * (1 - .4 * tip), z + w / 2 * (1 - 1.5 * tip)
        cut = lerp(hi, lo, edge)
        h = thick / 2 * (1 - .7 * tip)
        back.append([Vector((0, y, lo)), Vector((h, y, lerp(lo, cut, .30))), Vector((h * .8, y, cut)), Vector((-h * .8, y, cut)), Vector((-h, y, lerp(lo, cut, .30)))])
        lit.append([Vector((h * .8, y, cut)), Vector((0, y, hi)), Vector((-h * .8, y, cut))])
    return tuple(_skin(r) for r in (back, lit))


def _skin(rows):
    bm = bmesh.new()
    v = [[bm.verts.new(p) for p in r] for r in rows]
    m = len(rows[0])
    for a, c in zip(v, v[1:]):
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(v[0])
    bm.faces.new(v[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def hilt(pen, at, length, r, wrap, under, metal, n=6):
    """A sword's wrapped handle along +Y from `at`, with its cap."""
    pen.add(vm.cylinder(r, r * .92, length, 10), under, at @ vm.tr(0, length / 2, 0))
    for q in (1, -1):
        line = [Vector((math.cos(q * i * math.pi / 3) * r * 1.08, length * i / (n * 3), math.sin(q * i * math.pi / 3) * r * 1.08)) for i in range(n * 3 + 1)]
        pen.add(vm.tube(line, r * .20, 4), wrap, at)
    pen.add(vm.lathe([(r * 1.15, 0), (r * 1.2, r * .5), (r * .7, r * .9)], 10), metal, at @ vm.tr(0, length, 0))
