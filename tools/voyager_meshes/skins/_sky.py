"""Cloth, crescents, stars, small moons and leaves for the sky skins (Twin
Oracles, Day And Night, Aurora, Star Atlas, Moon Goddess). Shapes come back as
bmeshes in Godot's axes; the ones that take a Skin add themselves.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def mix(a, c, t):
    a, c = (k.srgb(q) if isinstance(q, str) else q for q in (a, c))
    return tuple(p * (1 - t) + q * t for p, q in zip(a, c))


def fade(low, high, y0, y1):
    """A paint that goes from `low` at height y0 to `high` at y1."""
    return lambda co: mix(low, high, smoothstep(y0, y1, co[1]))


# ------------------------------------------------------------------ cloth

def follow(b, node, like, lo, hi, share=.5, across=.12):
    """Weights for cloth on the pivot `node`, given in `like`'s space: it
    swings with the pivot, and below `hi` the thighs push it, up to `share`
    at `lo`, so that a stride does not come through."""
    swing, legs = b.bone(node), (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))
    here = b.mat(like).inverted() @ b.mat(node)

    def rule(co):
        co = here @ co
        leg = smoothstep(hi, lo, co[1]) * share
        left = smoothstep(-across, across, co[0])
        return {swing: 1 - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    return rule


def hang(a0, a1, y0, y1, top, foot, folds=6, deep=.018, hem=None, curve=1.3):
    """The surface of hanging cloth as f(u, t): u 0..1 across, from angle a0
    to a1 round the body (0 front, 90 its left), t 0..1 from y0 down to y1.
    top and foot are its half widths (x, z); hem(u) shortens it (0..1)."""
    def at(u, t, lift=0.0):
        d = t * (1 - (hem(u) if hem else 0.0) * t)
        a = math.radians(lerp(a0, a1, u))
        w = d ** curve
        wave = math.cos(2 * math.pi * folds * u) * deep * smoothstep(0, .55, d)
        rx, rz = lerp(top[0], foot[0], w) + wave + lift, lerp(top[1], foot[1], w) + wave + lift
        return Vector((math.sin(a) * rx, lerp(y0, y1, d), math.cos(a) * rz))
    return at


def cloth(pen, at, nu, nv, out, lining, edge=None, thick=.012, bead=.008, sides=False):
    """Adds the surface at(u, t) as cloth: outside, lining and a hem of `edge`."""
    grid = [[at(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)]
    a, c = k.shell(grid, thick)
    pen.add(a, out)
    pen.add(c, lining)
    if edge:
        rim = [g[-1] for g in grid]
        if sides:
            rim = grid[0][:-1] + rim + grid[-1][-2::-1]
        pen.add(vm.tube([Vector(p) for p in rim], bead, 5), edge)


def strip(at, u0, u1, t0, t1, n=18, lift=.006, thick=.010, sway=None):
    """A band lying on cloth at(u, t, lift) from u0 to u1, between t0 and t1."""
    bm, rows = bmesh.new(), []
    for i in range(n + 1):
        u = lerp(u0, u1, i / n)
        s = sway(u) if sway else 0.0
        p, q = at(u, t0 + s, lift), at(u, t1 + s, lift)
        c = at(u, (t0 + t1) / 2 + s, lift + thick)
        d = c - at(u, (t0 + t1) / 2 + s, lift)
        rows.append([bm.verts.new(v) for v in (p - d, p + d, q + d, q - d)])
    for a, c in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def pin(at, u, t, lift=.012):
    """The place on cloth at(u, t) to put a piece built facing +Z."""
    p = at(u, t, lift)
    n = (at(u + .01, t) - at(u - .01, t)).cross(at(u, t + .02) - at(u, t - .02)).normalized()
    if n.dot(Vector((p.x, 0, p.z))) < 0:
        n = -n
    return k.place(p, n)


# ------------------------------------------------------------------ stars, leaves, crescents, moons

def star(size, waist=.26, points=4, thick=.014, long=1.0):
    """A star facing +Z with a ridge down every point. `long` stretches the
    upright points."""
    bm = bmesh.new()
    n = points * 2
    ring = []
    for i in range(n):
        a = 2 * math.pi * i / n
        r = size if i % 2 == 0 else size * waist
        ring.append(bm.verts.new((math.sin(a) * r, math.cos(a) * r * (long if points == 4 and i % 4 == 0 else 1.0), 0)))
    f, g = bm.verts.new((0, 0, thick)), bm.verts.new((0, 0, -thick))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ring[i], f, ring[j]))
        bm.faces.new((ring[j], g, ring[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def leaf(length, wide, thick=.010, bend=.0):
    """A pointed leaf growing along +Y, its midrib raised toward +Z."""
    bm, rows, n = bmesh.new(), [], 5
    for i in range(1, n):
        t = i / n
        w = wide * math.sin(math.pi * t ** .8) ** .8 * .5
        y, z = t * length, bend * t * t
        rows.append([bm.verts.new(v) for v in ((-w, y, z), (0, y, z + thick), (w, y, z), (0, y, z - thick * .5))])
    ends = [bm.verts.new((0, 0, 0)), bm.verts.new((0, length, bend))]
    for a, c in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], c[j], c[i]))
    for e, r in ((ends[0], rows[0]), (ends[1], rows[-1])):
        for i in range(4):
            bm.faces.new((e, r[i], r[(i + 1) % 4]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def crescent(r, wide, thick, a0=-140, a1=140, n=24, off=0.0):
    """A crescent in the XY plane, open at the angle opposite its middle: angle
    0 is straight down (its fattest part), its horns end at a0 and a1."""
    bm, loops = bmesh.new(), []
    for i in range(n + 1):
        t = i / n
        a = math.radians(lerp(a0, a1, t))
        w = max(math.sin(math.pi * t), 0) ** .75
        d = Vector((math.sin(a), -math.cos(a), 0))
        h, q = wide * w * .5 + .0015, thick * w * .5 + .0015
        c = d * (r - h * .9 + off)
        loops.append([bm.verts.new(c + d * x + Vector((0, 0, z))) for x, z in ((h, 0), (h * .35, q), (-h * .55, q * .8), (-h, 0), (-h * .55, -q * .8), (h * .35, -q))])
    for a, c in zip(loops, loops[1:]):
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


CRATERS = [((.5, .3, .8), .40), ((-.5, .1, .85), .30), ((.0, -.55, .8), .34), ((-.2, .75, .6), .24), ((.8, -.3, -.4), .42), ((-.7, -.4, -.5), .36), ((.1, .4, -.9), .44), ((.4, -.8, -.3), .26), ((-.85, .45, -.1), .28)]


def moon(r, pale="EEF1FA", dark="A9B0CC", segs=20, rings=12):
    """(bmesh, paint): a small moon with shallow craters pressed into it."""
    spots = [(Vector(d).normalized(), w) for d, w in CRATERS]

    def dent(d):
        low = 0.0
        for c, w in spots:
            q = d.angle(c) / w
            low = max(low, smoothstep(1.0, .75, q)) if q < 1 else low
        return low

    def push(co):
        d = Vector(co).normalized()
        return d * r * (1 - .075 * dent(d))
    return vm.deform(vm.ellipsoid(r, r, r, segs, rings), push), lambda co: mix(pale, dark, dent(Vector(co).normalized()))


# ------------------------------------------------------------------ faces

class Mask:
    """A smooth theater mask facing +Z round the origin: half widths rx, ry and
    how far it stands out, rz."""

    def __init__(self, rx, ry, rz, chin=.24, nose=.030):
        self.r, self.chin, self.nose = (rx, ry, rz), chin, nose

    def on(self, x, y, lift=0.0):
        rx, ry, rz = self.r
        v = y / ry
        w = rx * (1 - self.chin * smoothstep(.1, -1.0, v))
        z = rz * math.sqrt(max(0.0, 1 - min((x / w) ** 2 + v * v, 1.0)))
        # Nose, brow and the hollows of the eyes.
        nx = rx * .11
        z += self.nose * math.exp(-(x / nx) ** 2) * smoothstep(.28, -.02, v) * smoothstep(-.32, -.20, v)
        z += self.nose * .5 * math.exp(-((v - .30) / .10) ** 2) * math.exp(-((abs(x) - rx * .42) / (rx * .34)) ** 2)
        z -= self.nose * .55 * math.exp(-((v - .08) / .11) ** 2) * math.exp(-((abs(x) - rx * .42) / (rx * .24)) ** 2)
        return Vector((x, y, z + lift))

    def shell(self, x0=-1.0, x1=1.0, nx=20, ny=22, thick=.014):
        """(outside, inside) of the mask between x0 and x1 (-1..1 of its width)."""
        rx, ry, _ = self.r
        cols = []
        for i in range(nx + 1):
            s = lerp(x0, x1, i / nx)
            a = math.sin(s * math.pi / 2)
            col = []
            for j in range(ny + 1):
                v = math.cos(math.pi * (.012 + .976 * j / ny))
                w = rx * (1 - self.chin * smoothstep(.1, -1.0, v)) * math.sqrt(max(0, 1 - v * v))
                col.append(self.on(a * w * .999, v * ry))
            cols.append(col)
        return k.shell(cols, thick)

    def eye(self, side, size=1.0, lid=0.0, lift=.003, tilt=8):
        """An almond on the mask; lid 0 is wide open and 1 a line."""
        rx, ry, _ = self.r
        cx, cy = side * rx * .42, ry * .08
        hw, hh = rx * .235 * size, ry * .085 * size * lerp(1.0, .16, lid)
        top, low = [], []
        for i in range(9):
            t = i / 8 * 2 - 1
            y = cy + t * side * hw * math.tan(math.radians(tilt)) - (hh * 1.2 * (1 - t * t) if lid > .7 else 0)
            c = (1 - t * t) ** .8
            top.append(self.on(cx + t * hw, y + hh * c, lift))
            low.append(self.on(cx + t * hw, y - hh * .8 * c, lift))
        bm = bmesh.new()
        a, b = [bm.verts.new(p) for p in top], [bm.verts.new(p) for p in low[1:-1]]
        b = [a[0]] + b + [a[-1]]
        for i in range(8):
            f = [a[i], b[i], b[i + 1], a[i + 1]]
            f = [v for q, v in enumerate(f) if v not in f[:q]]
            bm.faces.new(f)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        if sum(f.normal.z for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        return bm, top, low

    def line(self, pts, r, lift=.002, taper=True):
        """A painted line through (x, y) points, as shares of the mask."""
        p = [self.on(x * self.r[0], y * self.r[1], lift) for x, y in pts]
        n = len(p)
        return vm.tube(p, r, 5, [r * (.35 + .65 * math.sin(math.pi * i / (n - 1))) if taper else r for i in range(n)])


# ------------------------------------------------------------------ fur, long silk, constellations

def bend(b, first, second, joint, soft=.10, axis=1, sign=-1):
    """Weights for a strip on two pivots: `first` holds it up to `joint` along
    the axis (given in first's space), then `second` takes over."""
    one, two = b.bone(first), b.bone(second)

    def rule(co):
        w = smoothstep(joint - soft, joint + soft, sign * co[axis])
        return {one: 1 - w, two: w}
    return rule


def tuft(length, r, droop=.3):
    """A lock of fur growing along +Y, its tip curling toward +Z."""
    return vm.tube([(0, 0, 0), (0, length * .45, length * droop * .25), (0, length, length * droop)], r, 5, [r, r * .82, r * .10])


def constellation(pen, at, points, links, size=.026, color="FFE9A6g", line="F2C65Abn", lift=.012, back=False):
    """Stars sewn on cloth at(u, t) with gold thread between them."""
    spots = [at(u, t, lift) for u, t in points]
    for i, j in links:
        (u0, t0), (u1, t1) = points[i], points[j]
        pen.add(vm.tube([at(lerp(u0, u1, q), lerp(t0, t1, q), lift) for q in (0, .34, .67, 1)], .0045, 4), line)
    for n, (p, (u, t)) in enumerate(zip(spots, points)):
        pen.add(star(size * (1.45 if n % 3 == 1 else 1.0), .30, 4, .010, 1.25), color, pin(at, u, t, lift), flat=True)
