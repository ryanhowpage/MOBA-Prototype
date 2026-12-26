"""Feathers, fur, moth wings and feelers for skins (Raven Court, Owl Strike,
Moth, Lunar Moth, Void Mantis). Everything hangs down -Y with its face to +Z,
in Godot's axes; a wing is drawn for the left side (+X) and mirrored in the
mesh, so its faces keep facing out.
"""

import math

import bmesh
import vm
from mathutils.kdtree import KDTree
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def hexes(h):
    return Vector(k.srgb(h))


def mix(a, b, t):
    return a + (b - a) * min(max(t, 0.0), 1.0)


def spots(points, colors):
    """A paint that gives every point the color of the nearest of `points`."""
    tree = KDTree(len(points))
    for i, p in enumerate(points):
        tree.insert(p, i)
    tree.balance()
    return lambda co: tuple(colors[tree.find(co)[1]])


def closed(front, back):
    """A closed sheet between two grids of points of the same size."""
    bm = bmesh.new()
    f, b = ([[bm.verts.new(p) for p in col] for col in g] for g in (front, back))
    nu, nv = len(f), len(f[0])
    for i in range(nu - 1):
        for j in range(nv - 1):
            bm.faces.new((f[i][j], f[i + 1][j], f[i + 1][j + 1], f[i][j + 1]))
            bm.faces.new((b[i][j], b[i][j + 1], b[i + 1][j + 1], b[i + 1][j]))
    rim = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
    for (i, j), (m, n) in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((f[i][j], b[i][j], b[m][n], f[m][n]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ feathers

ROUND = ((0, .22), (.10, .62), (.30, .92), (.55, 1.0), (.78, .92), (.92, .62), (.985, .25))
BROAD = ((0, .24), (.16, .74), (.50, 1.0), (.84, .84), (.97, .34))
SHORT = ((0, .30), (.30, 1.0), (.70, .84), (.94, .26))
POINT = ((0, .24), (.12, .66), (.36, 1.0), (.62, .94), (.82, .62), (.94, .28), (.985, .10))


def feather(length, width, shape=ROUND, bend=0.0, cup=.10, ridge=.10, thick=.006, lean=.0, rows=None):
    """One feather: a raised quill, edges that cup back, a closed underside.
    `lean` moves the tip sideways. `rows` adds heights (0..1) for bars."""
    ts = sorted({t for t, _ in shape} | set(rows or ()))

    def wide(t):
        for (a, u), (b, v) in zip(shape, shape[1:]):
            if t <= b:
                return lerp(u, v, smoothstep(a, b, t))
        return shape[-1][1]
    bm, loops = bmesh.new(), []
    for t in ts:
        w, y = wide(t) * width * .5, -length * t
        z, x = bend * t * t, lean * t * t
        loops.append([bm.verts.new(p) for p in ((x + w, y, z - cup * w), (x, y, z + ridge * width * (1 - .7 * t)), (x - w, y, z - cup * w), (x, y, z - thick))])
    for a, b in zip(loops, loops[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    tip = bm.verts.new((lean, -length, bend))
    for i in range(4):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % 4], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def plume(length, low, high, quill=None, start=.15, end=1.0, back=None):
    """Feather paint from the root to the tip, with a pale quill. `back` is
    the underside."""
    a, b = hexes(low), hexes(high)
    q = hexes(quill) if quill else None
    c = hexes(back) if back else None

    def fn(co):
        t = -co[1] / length
        col = mix(a, b, smoothstep(start, end, t))
        if abs(co[0]) < .0012 + .001:
            if c is not None and co[2] < -.002:
                return tuple(c)
            if q is not None:
                col = mix(col, q, .65)
        return tuple(col)
    return fn


def barred(length, base, bar, n=4, first=.30, last=.95, wide=.36, back=None, tip=None):
    """(rows, paint) for a feather with `n` crisp bars across it."""
    step = (last - first) / n
    bands = [(first + i * step, first + (i + wide) * step) for i in range(n)]
    rows = [t + d for a, b in bands for t, d in ((a, -.012), (a, .012), (b, -.012), (b, .012))]
    a, b = hexes(base), hexes(bar)
    c, e = hexes(back) if back else None, hexes(tip) if tip else None

    def fn(co):
        t = -co[1] / length
        dark = any(lo < t < hi for lo, hi in bands)
        ground = a if c is None or co[2] > -.004 else c
        if e is not None:
            ground = mix(ground, e, smoothstep(.55, 1.0, t))
        return tuple(b if dark else ground)
    return rows, fn


def soft(pen, bm, paint, m=None, back=(0, 0, -1)):
    """Adds a small feather or tuft that lies close to others: no outline, and
    no faces toward `back`, the side that is pressed against the body."""
    back = Vector(back)
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.dot(back) > .35], context="FACES")
    if pen.place is not None:
        m = pen.place @ m if m is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF", pen.w, at=pen.at, local=m, color=paint)


def hang(at, out, flare=8.0, spin=0.0):
    """Where a feather goes: rooted at `at`, facing the way `out` points
    (degrees round Y from +Z), its tip lifted `flare` degrees off the body."""
    return tr(*at) @ rot(y=out) @ rot(x=-flare) @ rot(z=spin)


# ------------------------------------------------------------------ fur

def tuft(length, r, droop=.35, flat=.75, segs=4):
    """A lock of fur growing along +Z, its tip drooping."""
    pts = [Vector((0, -droop * length * t * t, length * t)) for t in (0, .40, .78, 1.0)]
    bm = vm.tube(pts, r, segs, [r * .75, r, r * .62, r * .06])
    return vm.moved(bm, vm.scl(1, flat, 1))


def fur(length, low, high, start=.1, end=.95):
    a, b = hexes(low), hexes(high)
    return lambda co: tuple(mix(a, b, smoothstep(start, end, co[2] / length)))


def ruff(pen, rings, colors, seed=1, segs=4):
    """Rings of tufts. A ring is (y, rx, rz, count, length, radius, pitch down,
    first angle, last angle[, cz]); angles go round Y from the front."""
    n = 0
    for q, ring in enumerate(rings):
        y, rx, rz, count, length, r, pitch, a0, a1 = ring[:9]
        cz = ring[9] if len(ring) > 9 else 0.0
        whole = a1 - a0 >= 360
        for i in range(count):
            n += 1
            w = math.sin(n * 12.9898 + seed * 78.233) * 43758.5453
            w -= math.floor(w)
            a = lerp(a0, a1, (i + .5 * (q % 2) * whole) / (count if whole else count - 1)) + (w - .5) * 6
            g = math.radians(a)
            s = .84 + .32 * w
            low, high = colors[(i + q) % len(colors)]
            m = tr(math.sin(g) * rx, y, cz + math.cos(g) * rz) @ rot(y=a) @ rot(x=pitch + (w - .5) * 16) @ rot(z=(w - .5) * 50)
            soft(pen, tuft(length * s, r * s, segs=segs), fur(length * s, low, high), m, (0, -1, 0))


# ------------------------------------------------------------------ feelers

def feeler(pen, path, side, r=.010, pairs=11, reach=.085, colors=("8A7A68", "E8DCC8"), droop=.35, first=.12):
    """A moth's comb of a feeler along `path` (for the left side), with two
    rows of barbs that are longest in the middle."""
    from skinkit import curve
    pts = curve([Vector(p) for p in path], 4)
    flip = vm.scl(side, 1, 1)
    n = len(pts) - 1
    a, b = hexes(colors[0]), hexes(colors[1])
    soft(pen, vm.moved(vm.tube(pts, r, 5, [r * (1 - .75 * i / n) for i in range(n + 1)]), flip), lambda co: tuple(a), None, (0, 0, 0))

    def at(t):
        i = min(int(t * n), n - 1)
        return pts[i].lerp(pts[i + 1], t * n - i), (pts[i + 1] - pts[i]).normalized()
    for i in range(pairs):
        t = lerp(first, .97, i / (pairs - 1))
        p, d = at(t)
        w = reach * (.30 + .70 * math.sin(math.pi * min(1, .12 + t * .92))) * (1 - .35 * t)
        out = Vector((0, 0, 1)).cross(d).normalized()
        for s in (-1, 1):
            e = p + out * (s * w) + d * (w * .55) + Vector((0, 0, w * droop))
            m = p.lerp(e, .55) + d * (-w * .10)
            bm = vm.moved(vm.tube([p, m, e], r * .5, 3, [r * .62, r * .55, r * .22]), flip)
            root = Vector((p.x * side, p.y, p.z))
            soft(pen, bm, lambda co, root=root, w=w: tuple(mix(a, b, (Vector(co) - root).length / w)), None, (0, 0, 0))


# ------------------------------------------------------------------ moth wings

class Wing:
    """A moth's wing in the XY plane, for the left side: `edge` is its outline
    from the leading edge round to the body, `root` where the veins meet.
    `cup` bows it, `veins` pleats it. Paint is paint(u, v): u 0..1 along the
    outline, v 0..1 from the root out."""

    def __init__(self, edge, root=(0, 0), cup=.05, veins=7, pleat=.006, scallop=0.0, thick=.010, per=5):
        from skinkit import curve
        self.root, self.veins = Vector((*root, 0)), veins
        pts = curve([Vector((x, y, 0)) for x, y in edge], per)
        # Even steps along the outline.
        run = [0.0]
        for a, b in zip(pts, pts[1:]):
            run.append(run[-1] + (b - a).length)
        self.pts, self.run = pts, run
        self.cup, self.pleat, self.scallop, self.thick = cup, pleat, scallop, thick
        self.size = max((p - self.root).length for p in pts)

    def rim(self, u):
        d = min(max(u, 0), 1) * self.run[-1]
        for a, b, p, q in zip(self.run, self.run[1:], self.pts, self.pts[1:]):
            if d <= b:
                return p.lerp(q, (d - a) / max(b - a, 1e-9))
        return self.pts[-1]

    def flat(self, u, v):
        e = self.rim(u)
        cut = 1 - self.scallop * (.5 + .5 * math.cos(u * 2 * math.pi * self.veins)) * smoothstep(.05, .2, u) * smoothstep(1, .85, u) * v ** 6
        return self.root.lerp(e, v * cut)

    def at(self, u, v, lift=0.0):
        p = self.flat(u, v)
        r = (p - self.root).length / self.size
        z = -self.cup * r * r + self.pleat * math.cos(u * 2 * math.pi * self.veins) * smoothstep(.12, .5, v)
        return Vector((p.x, p.y, z + lift))

    def build(self, pen, side, m, paint, vs, nu=28, under=None):
        """Adds the wing at `m` (left side; mirrored for side -1). `vs` are the
        rows; `under(u, v)` paints the back, or the same paint. `paint` may
        be a plain color as well (clear glass)."""
        under = under or paint
        us = [i / (nu - 1) for i in range(nu)]
        front = [[self.at(u, v, self.thick / 2) for v in vs] for u in us]
        back = [[self.at(u, v, -self.thick / 2) for v in vs] for u in us]
        self.place = vm.scl(side, 1, 1) @ m
        self.pen = pen
        if isinstance(paint, str):
            pen.add(vm.moved(closed(front, back), self.place), paint)
            return
        go = lambda p: self.place @ p
        pts = [go(p) for g in (front, back) for col in g for p in col]
        cols = [hexes(f(u, v)) if isinstance(f(u, v), str) else f(u, v) for f in (paint, under) for u in us for v in vs]
        pen.add(vm.moved(closed(front, back), self.place), spots(pts, cols))

    def disc(self, u, v, r0, r1, color, lift=.004, squash=1.0, n=16, both=True, shift=(0, 0), turn=0.0):
        """A flat ring (or disc, r0 = 0) painted on the wing, on both sides."""
        c = self.flat(u, v)
        c.x, c.y = c.x + shift[0], c.y + shift[1]
        g = math.radians(turn)
        for way in (1, -1) if both else (1,):
            bm, rows = bmesh.new(), []
            for r in (r0, r1):
                row = []
                for i in range(n):
                    a = 2 * math.pi * i / n
                    x, y = r * math.cos(a), r * math.sin(a) * squash
                    p = Vector((c.x + x * math.cos(g) - y * math.sin(g), c.y + x * math.sin(g) + y * math.cos(g), 0))
                    q = (p - self.root).length / self.size
                    p.z = -self.cup * q * q + way * (self.thick / 2 + self.pleat + lift)
                    row.append(bm.verts.new(p))
                    if r == 0:
                        break
                rows.append(row)
            a, b = rows
            for i in range(n):
                j = (i + 1) % n
                f = bm.faces.new((a[0], b[i], b[j]) if len(a) == 1 else (a[i], b[i], b[j], a[j]))
            bm.normal_update()
            if next(iter(bm.faces)).normal.z * way < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            self.pen.add(vm.moved(bm, self.place), color)

    def strip(self, v0, v1, u0, u1, color, n=16, lift=.005):
        """A closed band across the wing, showing on both sides."""
        us = [lerp(u0, u1, i / (n - 1)) for i in range(n)]
        h = self.thick / 2 + lift
        g = [[[self.at(u, v, s * h) for v in (v0, v1)] for u in us] for s in (1, -1)]
        self.pen.add(vm.moved(closed(*g), self.place), color)

    def vein(self, u, v0, v1, r, color, segs=4):
        pts = [self.at(u, lerp(v0, v1, i / 4)) for i in range(5)]
        self.pen.add(vm.moved(vm.tube(pts, r, segs, [r * lerp(1.0, .35, i / 4) for i in range(5)]), self.place), color)

    def spar(self, r, color, u=0.0, segs=6, tip=.3):
        """The thick leading edge."""
        pts = [self.at(u, i / 7) for i in range(8)]
        self.pen.add(vm.moved(vm.tube(pts, r, segs, [r * lerp(1.0, tip, i / 7) for i in range(8)]), self.place), color)


def ringed(bone_a, bone_b, x0=.17, x1=.27, most=.35):
    """For a mantle on `torso`: its sides follow the arms a little."""
    torso, left, right = bone_a, *bone_b

    def rule(co):
        w = smoothstep(x0, x1, abs(co[0])) * most
        return {torso: 1 - w, left if co[0] > 0 else right: w} if w > 0 else {torso: 1.0}
    return rule
