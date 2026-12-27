"""Pieces the Fire And Rock skins share: lava cracks, glass shards, horns,
chains of bones for tails, and beasts' heads cut from soft distance fields."""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def blend(a, c, t):
    t = min(max(t, 0.0), 1.0)
    return tuple(x + (y - x) * t for x, y in zip(a, c))


def noise(co, f=9.0, seed=0.0):
    """Smooth blotches, 0..1."""
    x, y, z = co[0] * f + seed, co[1] * f + seed * 1.7, co[2] * f - seed
    return .5 + .25 * (math.sin(x * 1.3 + 1.7 * math.sin(y * .9 + z * .4)) + math.sin(y * 1.6 + z * 1.1 + 1.3 * math.sin(x * .7)))


def mottled(dark, light, f=9.0, seed=0.0, mid=.5, soft=.3):
    a, c = rgb(dark), rgb(light)
    return lambda co: blend(a, c, smoothstep(mid - soft, mid + soft, noise(co, f, seed)))


def crack(points, r, tail=.25, segs=5):
    """A glowing crack along `points`: thick in the middle, thin at its ends."""
    pts = [Vector(p) for p in points]
    line = []
    for a, c in zip(pts, pts[1:]):
        line += [a, (a + c) / 2]
    line.append(pts[-1])
    n = len(line) - 1
    return vm.tube(line, r, segs, [r * max(tail, math.sin(math.pi * lerp(.12, .9, i / n)) ** .7) for i in range(n + 1)])


def on_body(skin, rows, lift=.002):
    """(degrees round the body, height) rows as points on it."""
    return [skin.around(d, y, lift)[0] for d, y in rows]


def shard(length, r, sides=5, lean=(0, 0), waist=.30, seed=0):
    """A splinter of volcanic glass along +Y, its root at the origin."""
    bm = bmesh.new()
    rings = []
    for q, (t, w) in enumerate(((0, .62), (waist, 1.0), (.74, .52))):
        ring = []
        for i in range(sides):
            a = 2 * math.pi * (i + .23 * math.sin(seed * 3.1 + i * 2.3)) / sides
            f = r * w * (1 + .18 * math.sin(seed + i * 4.7 + q))
            ring.append(bm.verts.new((math.cos(a) * f + lean[0] * t * t, t * length, math.sin(a) * f * .62 + lean[1] * t * t)))
        rings.append(ring)
    tip = bm.verts.new((lean[0], length, lean[1]))
    for a, c in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], c[j], c[i]))
    for i in range(sides):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % sides], tip))
    bm.faces.new(rings[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def aim(p, d, roll=0.0):
    """A transform that stands a piece built along +Y at p, pointing along d."""
    q = Vector((0, 1, 0)).rotation_difference(Vector(d).normalized())
    return tr(*p) @ q.to_matrix().to_4x4() @ rot(y=roll)


def spline(pts, per=5):
    pts, out = [Vector(p) for p in pts], []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


def horn(pts, r0, r1, segs=8, ridges=0, deep=.12, per=4, power=1.0):
    """A horn through `pts`, ringed by growth ridges."""
    line = spline(pts, per)
    n, rows, radii = len(line) - 1, [], []
    if ridges:
        fine = []
        m = ridges * 2
        for i in range(m + 1):
            x = i / m * n
            a = min(int(x), n - 1)
            fine.append(line[a].lerp(line[a + 1], x - a))
        line, n = fine, m
    for i, p in enumerate(line):
        t = i / n
        r = lerp(r0, r1, t ** power)
        if ridges:
            r *= 1 + (deep if i % 2 else 0) * (1 - t * .6)
        rows.append(p)
        radii.append(max(r, .0015))
    return vm.tube(rows, r0, segs, radii)


def chain(s, names, root, line):
    """A pen for a piece that bends along a chain of pivots. `line` is the
    piece's middle in `root`'s space, and the pivots sit on it in order."""
    b = s.b
    into = b.mat(root).inverted()
    at = [into @ b.mat(n).translation for n in names]
    line = [Vector(p) for p in line]
    run = [0.0]
    for a, c in zip(line, line[1:]):
        run.append(run[-1] + (c - a).length)

    def along(p):
        i = min(range(len(line)), key=lambda q: (line[q] - p).length_squared)
        best = run[i]
        for q in (i - 1, i):
            if 0 <= q < len(line) - 1:
                d = line[q + 1] - line[q]
                t = min(max((p - line[q]).dot(d) / max(d.length_squared, 1e-9), 0), 1)
                if (line[q] + d * t - p).length <= (line[i] - p).length + 1e-6:
                    best = run[q] + d.length * t
        return best
    stops = [along(p) for p in at]
    bones = [b.bone(n) for n in names]
    out = b.mat(names[0]).inverted() @ b.mat(root)
    back = out.inverted()

    def weights(co):
        x = along(back @ co)
        for i in range(len(stops) - 1, 0, -1):
            soft = .35 * min(stops[i] - stops[i - 1], (stops[i + 1] - stops[i]) if i + 1 < len(stops) else 1e9)
            if x > stops[i] - soft:
                w = smoothstep(stops[i] - soft, stops[i] + soft, x)
                return {bones[i]: 1.0} if w >= .999 else {bones[i]: w, bones[i - 1]: 1.0 - w}
        return {bones[0]: 1.0}
    return s.on(names[0], weights=weights, like=root)


def ear(w, h, cup=.55, point=.5, thick=.010, nu=6, nv=5):
    """An open ear facing +Z, its root at the origin: (outside, inside)."""
    g = []
    for i in range(nu + 1):
        u = i / nu * 2 - 1
        col = []
        for j in range(nv + 1):
            v = j / nv
            wide = w * (1 - v ** 2.4) ** point * (1 - .10 * (1 - v)) if v < 1 else 0.0
            col.append((u * wide, v * h, -cup * w * math.cos(u * math.pi / 2) * (1 - v * .7) + .012 * v))
        g.append(col)
    return k.shell(g, thick)


def surface(field, center, x, y, reach=.5):
    """Where a ray from the front at (x, y) meets a distance field."""
    import numpy as np
    z = center[2] + reach
    for _ in range(140):
        d = float(field(np.array([[x, y, z]]))[0])
        if d < .0006:
            break
        z -= max(min(d, .03), .0006) * .7
        if z < center[2] - reach:
            break
    return Vector((x, y, z))


def cone_band(r0, r1, y0, y1, thick, segs=20):
    return vm.lathe([(r0 + thick, y0), (r1 + thick, y1)], segs)


def metal(pen, bm, paint, local=None, flat=False, ink=True):
    """Adds a painted metal piece: `paint` is a color or a function of the point."""
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    if isinstance(paint, str):
        c = rgb(paint)
        paint = lambda co: c
    pen.b.add(bm, "rgb:FFFFFF+metal" + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, flat=flat, color=paint)


def on_field(field, center, yaw, pitch, lift=0.0, reach=.9):
    """The point of a distance field seen from `center` along a direction (degrees)."""
    import numpy as np
    a, q = math.radians(yaw), math.radians(pitch)
    d, c = Vector((math.sin(a) * math.cos(q), math.sin(q), math.cos(a) * math.cos(q))), Vector(center)
    t = reach
    for _ in range(160):
        x = float(field(np.array([c + d * t]))[0])
        if x < .0006:
            break
        t -= max(min(x, .03), .0006) * .7
    return c + d * (t + lift)


def drill(length, r, turns=3.0, deep=.30, segs=16, rows=30, tip=.004, power=.85):
    """A drill bit along +Y: a cone with one screw thread cut round it."""
    bm, loops = bmesh.new(), []
    for j in range(rows + 1):
        t = j / rows
        base = lerp(r, tip, t ** power)
        loop = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            saw = (t * turns - i / segs) % 1.0
            f = 1 - deep * (saw ** 1.5) * (1 - t * .4)
            loop.append(bm.verts.new((math.cos(a) * base * f, t * length, math.sin(a) * base * f)))
        loops.append(loop)
    for a, c in zip(loops, loops[1:]):
        for i in range(segs):
            n = (i + 1) % segs
            bm.faces.new((a[i], a[n], c[n], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def scale_plate(skin, deg, wide, y0, y1, lift, thick=.022, bulge=.020, nu=4, nv=4):
    """A pointed scale lying on a body, `wide` degrees across, from y0 down to its point at y1."""
    g = []
    for i in range(nu + 1):
        u = i / nu * 2 - 1
        col = []
        for j in range(nv + 1):
            v = j / nv
            w = 1.0 if v < .5 else 1 - ((v - .5) / .5) ** 1.6
            up = lift + bulge * (1 - u * u) * (.4 + .6 * v) + .012 * v
            col.append(skin.around(deg + u * w * wide / 2, lerp(y0, y1, v), up)[0])
        g.append(col)
    return k.shell(g, thick)[0]
