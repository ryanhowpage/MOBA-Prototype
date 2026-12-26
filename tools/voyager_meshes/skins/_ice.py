"""Ice, snow and fur for the winter skins: painted crystals, icicles, snow that
lies on things, snowflakes, fringes of fur, bushy tails and spots.
"""

import math
import random

import bmesh
import numpy as np
import vm
from mathutils.bvhtree import BVHTree
from skinkit import look, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

DEEP, BLUE, PALE, SNOW = "2F7FC4", "6FC0EE", "D8F5FF", "FFFFFF"


def fade(a, c, y0, y1, axis=1):
    """From color `a` at y0 to `c` at y1, in the piece's own space."""
    a, c = rgb(a), rgb(c)

    def at(co):
        t = max(0.0, min(1.0, (co[axis] - y0) / (y1 - y0)))
        t = t * t * (3 - 2 * t)
        return tuple(lerp(p, q, t) for p, q in zip(a, c))
    return at


def bright(pen, bm, color, local=None, flat=False, ink=True):
    """Adds a piece brighter than plain paint: snow, and ice with light in it.
    `color` is a hex or a function of the point; `ink=False` for small things
    whose outline would swallow them."""
    paint = color if callable(color) else (lambda c: lambda co: c)(rgb(color))
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF+bright" + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, color=paint, flat=flat)
    return pen


def aim(p, d, roll=0.0):
    """A place at `p` whose +Z looks along `d`."""
    return k.place(p, Vector(d)) @ rot(z=roll)


def crystal(pen, p, d, length, r, low=BLUE, high=PALE, sides=6, roll=0.0, w=.10):
    bright(pen, k.crystal(length, r, sides, w=w), fade(low, high, 0, length * .85, 2), aim(p, d, roll), True, r > .02)


def cluster(pen, p, d, size, n=6, seed=1, spread=.75, low=BLUE, high=PALE, sides=6):
    """Crystals fanning out of one root: the tallest in the middle."""
    rnd = random.Random(seed)
    d = Vector(d).normalized()
    a = d.orthogonal().normalized()
    b = d.cross(a)
    crystal(pen, p, d, size, size * .17, low, high, sides, w=.1)
    for i in range(n - 1):
        t = 2 * math.pi * (i + rnd.uniform(-.2, .2)) / (n - 1)
        lean = spread * rnd.uniform(.65, 1.1)
        out = d + (a * math.cos(t) + b * math.sin(t)) * lean
        s = size * rnd.uniform(.42, .74)
        crystal(pen, Vector(p) + (out - d) * size * .06, out, s, s * .19, low, high, 5, rnd.uniform(0, 70), 0)


def icicles(pen, pts, long, seed=3, r=.016, low=PALE, high=BLUE):
    """Icicles hanging (-Y) from each point, no two alike."""
    rnd = random.Random(seed)
    parts = []
    for i, p in enumerate(pts):
        n = long * (rnd.uniform(.75, 1.0) if i % 2 == 0 else rnd.uniform(.35, .6))
        q = r * lerp(.7, 1.0, n / long)
        x, y, z = p
        parts.append(vm.tube([(x, y + q * .6, z), (x, y - n * .45, z), (x, y - n, z)], q, 5, [q, q * .62, .001]))
    top = max(p[1] for p in pts)
    bright(pen, vm.merge(*parts), fade(high, low, top - long, top), ink=False)


def snow(pen, spots, center=None, cols=20, rows=9, reach=.5, under=-.6, shade="BFD9EE"):
    """A drift of snow: soft lumps [(place, (rx, ry, rz))] melted into one. The
    first has to touch all the others."""
    center = center or spots[0][0]

    def field(p):
        d = None
        for c, r in spots:
            e = k.ell(p, c, r)
            d = e if d is None else k.su(d, e, .05)
        return d
    bm = k.sculpt(field, center, [360 * i / cols for i in range(cols)], [lerp(-70, 78, j / (rows - 1)) for j in range(rows)], reach)
    ys = [v.co.y for v in bm.verts]
    bright(pen, bm, fade(shade, SNOW, min(ys), lerp(min(ys), max(ys), .6)))


def snowflake(r, thick, depth, twigs=((.45, .30), (.70, .20)), n=6, bevel=.004):
    """A six-armed flake in the XY plane: each arm with its pairs of twigs."""
    parts = []
    for i in range(n):
        turn = rot(z=360 / n * i)
        parts.append(vm.moved(vm.slab([(-thick, 0), (thick, 0), (thick * .8, r * .93), (0, r), (-thick * .8, r * .93)], depth, bevel, 1), turn))
        for at, ln in twigs:
            for q in (1, -1):
                a = math.radians(38)
                p0 = Vector((0, r * at - thick, 0))
                d = Vector((math.sin(a) * q, math.cos(a), 0))
                s = Vector((d.y, -d.x, 0)) * thick * .62
                e = p0 + d * r * ln
                o = [p0 - s, p0 + s, e + s * .8, e + d * thick * .9, e - s * .8]
                if q < 0:
                    o.reverse()
                area = sum(o[i].x * o[(i + 1) % 5].y - o[(i + 1) % 5].x * o[i].y for i in range(5))
                if area < 0:
                    o.reverse()
                parts.append(vm.moved(vm.slab([(v.x, v.y) for v in o], depth * .9, bevel, 1), turn))
    return vm.merge(*parts)


# ---------------------------------------------------------------- fur

def fringe(points, out, down, long, puff=.03, close=False, short=.62, thick=.012, seed=5):
    """One layer of fur along `points`: locks hanging `down` from it, bulging
    `out` (a direction per point, or a function of the point). Lay several over
    each other like shingles, the lowest first."""
    rnd = random.Random(seed)
    n = len(points)
    give = lambda f, i: Vector(f(points[i]) if callable(f) else (f[i] if isinstance(f, list) else f)).normalized()
    bm = bmesh.new()
    rows = []
    for i, p in enumerate(points):
        p, o, d = Vector(p), give(out, i), give(down, i)
        lock = i % 2 == 0
        ln = long * (rnd.uniform(.88, 1.08) if lock else short * rnd.uniform(.9, 1.1))
        rise = 1.0 if lock else .72
        rows.append([bm.verts.new(v) for v in (p - o * thick, p + o * puff * .35, p + d * ln * .45 + o * puff * rise, p + d * ln + o * puff * (.55 if lock else .30), p + d * ln * .5 - o * thick)])
    pairs = list(zip(rows, rows[1:])) + ([(rows[-1], rows[0])] if close else [])
    for a, b in pairs:
        for j in range(5):
            m = (j + 1) % 5
            bm.faces.new((a[j], a[m], b[m], b[j]))
    if not close:
        bm.faces.new(rows[0])
        bm.faces.new(rows[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def oval(y, rx, rz, n, cz=0.0, a0=0.0, a1=360.0, dy=None):
    """Points of an oval round Y, from 0 (front) towards his left. `dy(angle)`
    may lift each."""
    close = abs(a1 - a0) >= 360
    out = []
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n if close else n - 1))
        out.append(Vector((math.sin(a) * rx, y + (dy(math.degrees(a)) if dy else 0), math.cos(a) * rz + cz)))
    return out


def away(co):
    return Vector((co[0], .15, co[2]))


def frames(pts):
    """A steady side vector per point of a line, and its direction."""
    pts = [Vector(p) for p in pts]
    out, side = [], None
    for i in range(len(pts)):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.orthogonal() if side is None else side
        side = (side - d * side.dot(d)).normalized()
        out.append((pts[i], d, side, d.cross(side)))
    return out


def brush(pts, radius, layers, n=16, long=.10, puff=.02, seed=7, core=True):
    """A furry tail along `pts`: [(bmesh, t along it)] from tip to root, plus the
    core. `radius(t)` is how thick it is."""
    rows = frames(pts)
    parts = []
    m = len(rows) - 1
    if core:
        parts.append((vm.tube([r[0] for r in rows], .05, 10, [max(radius(i / m) * .86, .002) for i in range(m + 1)]), None))
    for j in range(layers):
        t = lerp(.02, .93, j / (layers - 1))
        x = t * m
        i = min(int(x), m - 1)
        f = x - i
        c = rows[i][0].lerp(rows[i + 1][0], f)
        d = rows[i][1].lerp(rows[i + 1][1], f).normalized()
        s = rows[i][2].lerp(rows[i + 1][2], f).normalized()
        u = d.cross(s)
        ring, outs = [], []
        for q in range(n):
            a = 2 * math.pi * (q + (j % 2)) / n
            o = s * math.cos(a) + u * math.sin(a)
            ring.append(c + o * radius(t) * .80)
            outs.append(o)
        parts.append((fringe(ring, outs, d, long * lerp(1, .8, t), puff, True, seed=seed + j), t))
    return parts


def chain(b, names, pts):
    """A weight rule for a piece placed in model space that runs along `pts`,
    the places of the pivots `names`: it bends smoothly from one to the next."""
    bones = [b.bone(n) for n in names]
    pts = [Vector(p) for p in pts]

    def fn(co):
        best = (9e9, 0.0)
        for i in range(len(pts) - 1):
            e = pts[i + 1] - pts[i]
            t = max(0.0, min(1.0, (Vector(co) - pts[i]).dot(e) / e.dot(e)))
            q = (Vector(co) - pts[i] - e * t).length
            if q < best[0] - 1e-6:
                best = (q, i + t)
        # Bone i turns what lies between pivot i and pivot i + 1.
        x = best[1] - .5
        i = max(0, min(len(bones) - 1, int(math.floor(x))))
        j = min(i + 1, len(bones) - 1)
        f = smoothstep(.15, .85, x - i) if x > 0 else 0.0
        return {bones[i]: 1 - f, bones[j]: f} if j != i else {bones[i]: 1.0}
    return fn


# ---------------------------------------------------------------- things that lie on a surface

class Surface:
    """What some pieces add up to, to lay spots on: hit from outside."""

    def __init__(self, bms):
        verts, faces = [], []
        for bm in bms:
            base = len(verts)
            bm.verts.index_update()
            verts += [v.co.copy() for v in bm.verts]
            faces += [[base + v.index for v in f.verts] for f in bm.faces]
        self.tree = BVHTree.FromPolygons(verts, faces)

    def hit(self, p, d, lift=.004):
        """Where a ray from `p` along `d` lands, lifted off, and the normal there."""
        at, n, _, _ = self.tree.ray_cast(Vector(p), Vector(d).normalized())
        if at is None:
            return None, None
        if n.dot(Vector(d)) > 0:
            n = -n
        return at + n * lift, n


def spot(surf, p, d, r, seed, blobs=3, lift=.005):
    """A leopard's rosette where the ray lands: a broken ring of blots, or one
    blot (blobs=1). None when it runs off the edge."""
    rnd = random.Random(seed)
    c, n = surf.hit(p, d, lift)
    if c is None:
        return None
    m = k.place(c, n)
    parts = []
    start = rnd.uniform(0, 6.28)
    for i in range(blobs):
        a0 = start + 2 * math.pi * i / blobs
        if blobs == 1:
            o = [(math.cos(t) * r * rnd.uniform(.8, 1.1), math.sin(t) * r * rnd.uniform(.7, .95)) for t in [2 * math.pi * j / 7 for j in range(7)]]
        else:
            span = 2 * math.pi / blobs * rnd.uniform(.62, .80)
            o = [(math.cos(a0 + span * j / 3) * r * rnd.uniform(.95, 1.12), math.sin(a0 + span * j / 3) * r * rnd.uniform(.95, 1.12)) for j in range(4)]
            o += [(math.cos(a0 + span * j / 3) * r * .50, math.sin(a0 + span * j / 3) * r * .50) for j in (3, 2, 1, 0)]
        ring = []
        for x, y in o:
            w = m @ Vector((x, y, 0))
            h, hn = surf.hit(w + n * .06, -n, lift)
            ring.append(h if h is not None and (h - w).length < r * 1.5 else w)
        bm = bmesh.new()
        v = [bm.verts.new(q) for q in ring]
        if blobs == 1:
            q = bm.verts.new(c + n * .001)
            for j in range(len(v)):
                bm.faces.new((q, v[j], v[(j + 1) % len(v)]))
        else:
            for j in range(3):
                bm.faces.new((v[j], v[j + 1], v[6 - j], v[7 - j]))
        bm.normal_update()
        if sum((f.normal * f.calc_area() for f in bm.faces), Vector()).dot(n) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        parts.append(bm)
    return vm.merge(*parts)


# ---------------------------------------------------------------- animal masks

def mask(field, center, front, back, pitches, reach=.5):
    """Yaws dense over a muzzle, coarse behind."""
    yaws = [-x for x in reversed(front)] + [0] + list(front) + [lerp(front[-1], 360 - front[-1], (i + 1) / (back + 1)) for i in range(back)]
    return k.sculpt(field, center, yaws, pitches, reach)


def cup(wide, high, deep, thick=.010, cols=8, rows=7, lean=0.0, point=.62):
    """An animal's ear standing on the origin, open toward +Z: (shell, lining)."""
    grid = []
    for i in range(cols + 1):
        u = i / cols * 2 - 1
        col = []
        for j in range(rows + 1):
            t = j / rows
            w = max(wide * (1 - t) ** point * (1 + .9 * t * (1 - t)), .0015)
            col.append(Vector((u * w + lean * t * t, high * t - .010 * (1 - u * u), -deep * (1 - u * u) * (1 - t) ** .5)))
        grid.append(col)
    a, c = k.shell(grid, thick)
    both = vm.merge(a, c)
    bmesh.ops.remove_doubles(both, verts=both.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(both, faces=both.faces)
    inner = [[Vector((p.x * .74, p.y * .84 + .006, p.z + .012)) for p in col[:-1]] for col in grid]
    a, c = k.shell(inner, .003)
    lining = vm.merge(a, c)
    bmesh.ops.remove_doubles(lining, verts=lining.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(lining, faces=lining.faces)
    return both, lining


def lens(points, rise):
    """An eye: a shallow lens over the ring `points`, bulging along `rise`."""
    bm = bmesh.new()
    mid = bm.verts.new(sum((Vector(p) for p in points), Vector()) / len(points) + Vector(rise))
    v = [bm.verts.new(p) for p in points]
    for i in range(len(v)):
        bm.faces.new((mid, v[i], v[(i + 1) % len(v)]))
    bm.normal_update()
    if sum((f.normal * f.calc_area() for f in bm.faces), Vector()).dot(Vector(rise)) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def claw(long, r, curl=.35):
    """A claw from the origin along +Z, its tip bent toward -Y."""
    pts = [(0, 0, 0), (0, .02 * long, long * .35), (0, -curl * .25 * long, long * .72), (0, -curl * .75 * long, long)]
    return vm.tube(pts, r, 6, [r, r * .92, r * .55, .001])


def recolor(colors, special=None):
    """`change` for skinkit's body(): material role -> "RRGGBB" (and flags) for
    the default pieces that would come out gray, and piece number -> color."""
    def change(p):
        to = (special or {}).get(p["i"], colors.get(p["role"].replace("+ink", "")))
        if to:
            p["role"], p["color"] = look(to)
    return change
