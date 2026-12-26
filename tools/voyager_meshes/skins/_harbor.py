"""Harbor pieces for the High Tide Flagship skins: sails, masts, chain, rope,
planks, rivets and ship's lanterns. Shapes are bmeshes in Godot's axes; colors
come from _sea_life (rgb, blend, ramp, put).
"""

import math

import vm
from skins import _sea_life as sea
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE = "rgb:FFFFFF"


def noise(*q):
    """0 to 1, the same every time for the same numbers."""
    return math.sin(sum(v * w for v, w in zip(q, (12.9898, 78.233, 37.719)))) * 43758.5453 % 1.0


def repaint(paint, metal=False):
    """For Skin.body(change=...): paints a piece with a function of the point."""
    def go(p):
        p["role"] = WHITE + ("+metal" if metal else "") + "+ink"
        p["color"] = paint if callable(paint) else (lambda c: lambda co: c)(sea.rgb(paint))
    return go


def fade(low, high, a, b, axis=1):
    lo, hi = sea.rgb(low), sea.rgb(high)
    return lambda co: sea.blend(lo, hi, smoothstep(a, b, co[axis]))


def rust(base, spot, deep, size=1.0, share=.5):
    """Weathered metal: patches of `spot` and streaks of `deep` on `base`."""
    a, b, c = sea.rgb(base), sea.rgb(spot), sea.rgb(deep)

    def paint(co):
        x, y, z = (q * size for q in co)
        n = math.sin(x * 17 + 1.3 * math.sin(y * 11)) * math.sin(z * 19 + 2.1) + .6 * math.sin(y * 23 + x * 9 - z * 13)
        streak = max(0.0, math.sin(x * 41 + z * 37)) ** 3
        out = sea.blend(a, b, smoothstep(.55 - share, 1.05 - share, n * .5 + .25))
        return sea.blend(out, c, streak * smoothstep(-.2, .9, n) * .7)
    return paint


def planks(base, gap, axis=1, wide=.06, tone=.10):
    """Planking: boards `wide` along an axis, each its own shade, dark between."""
    b, g = sea.rgb(base), sea.rgb(gap)

    def paint(co):
        t = co[axis] / wide
        i, f = math.floor(t), t % 1.0
        shade = 1 + tone * (noise(i, 3.1) * 2 - 1)
        return sea.blend(tuple(min(q * shade, 1) for q in b), g, 1 - smoothstep(.0, .13, min(f, 1 - f)))
    return paint


def stripes(a, b, wide, axis=1, off=0.0):
    x, y = sea.rgb(a), sea.rgb(b)
    return lambda co: sea.blend(x, y, smoothstep(-.12, .12, math.sin((co[axis] + off) / wide * math.pi)))


def sail(w0, w1, high, belly, torn=.0, nx=12, ny=7, bow=.0, thick=.008, seed=1, lift=None):
    """A sail hanging from its yard (y 0), bellying toward -Z: (outside, lining,
    edge) with edge the points of its foot. `torn` eats into the foot."""
    cols, foot = [], []
    for i in range(nx + 1):
        u = i / nx * 2 - 1
        cut = 1 - torn * (.35 + .65 * noise(i, seed)) * (1 if i % 2 else .25)
        col = []
        for j in range(ny + 1):
            t = j / ny * cut
            w = lerp(w0, w1, t ** .8) / 2
            fill = math.sin(math.pi * min(t * .82 + .06, 1)) * (1 - .55 * u * u)
            p = Vector((u * w * (1 - bow * math.sin(math.pi * t)), -t * high, -belly * fill + .012 * math.sin(u * 11) * t))
            col.append(lift(p, u, t) if lift else p)
        cols.append(col)
        foot.append(col[-1])
    out, lining = k.shell(cols, thick)
    return out, lining, foot


def canvas(cream, stain, w, high, seams=4):
    """Sailcloth: seams down it, stained toward the foot."""
    a, b = sea.rgb(cream), sea.rgb(stain)

    def paint(co):
        x = (co[0] / max(w, .01) + .5) * seams % 1.0
        seam = 1 - smoothstep(.0, .07, min(x, 1 - x))
        low = smoothstep(.35, 1.05, -co[1] / high + .12 * math.sin(co[0] * 31))
        return sea.blend(a, b, min(low * .85 + seam * .45, 1))
    return paint


def spar(a, b, r, taper=.55, segs=7):
    """A round pole from a to b, thickest in the middle."""
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, t) for t in (0, .25, .5, .75, 1)]
    return vm.tube(pts, r, segs, [r * taper, r * lerp(taper, 1, .7), r, r * lerp(taper, 1, .7), r * taper])


def pole(a, b, r0, r1, segs=7):
    a, b = Vector(a), Vector(b)
    return vm.tube([a, a.lerp(b, .5), b], r0, segs, [r0, lerp(r0, r1, .5), r1])


def rope(pts, r, per=3, segs=5, smooth=True):
    line = sea.smooth([Vector(p) for p in pts], per) if smooth else [Vector(p) for p in pts]
    return vm.tube(line, r, segs, [r * (1.0 if i % 2 else .80) for i in range(len(line))])


def braid(pts, r, twist=3.0, per=4, segs=5, taper=.35):
    """Three strands plaited along a line."""
    line = sea.smooth([Vector(p) for p in pts], per)
    n = len(line) - 1
    out = []
    for s in range(3):
        row, rad = [], []
        for i, p in enumerate(line):
            d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
            x = d.cross(Vector((0, 0, 1)))
            x = x.normalized() if x.length > .01 else Vector((1, 0, 0))
            z = d.cross(x)
            a = 2 * math.pi * (i / n * twist + s / 3)
            f = lerp(1, taper, (i / n) ** 1.5)
            row.append(p + x * math.cos(a) * r * .75 * f + z * math.sin(2 * a) * r * .40 * f)
            rad.append(r * .62 * f)
        out.append(vm.tube(row, r, segs, rad))
    return vm.merge(*out)


def link(ln, wide, r, segs=10, minor=5):
    """One chain link, long along Y, lying in XY."""
    pts = []
    h = max(ln / 2 - wide / 2, 0)
    for i in range(segs):
        a = 2 * math.pi * i / segs
        pts.append((wide / 2 * math.cos(a), wide / 2 * math.sin(a) + (h if math.sin(a) >= 0 else -h), 0))
    return k.sweep(pts, (0, 0, 1), k.ring_pts(r, r, minor), close=True)


def chain(pts, ln, wide, r, segs=8, minor=4, per=6):
    """Links along a line of points, every other one turned."""
    line = sea.smooth([Vector(p) for p in pts], per)
    legs = [(b - a).length for a, b in zip(line, line[1:])]
    total = sum(legs)
    step = (ln - 2 * r) * .92
    n = max(int(total / step), 1)
    out = []

    def at(d):
        for a, b, q in zip(line, line[1:], legs):
            if d <= q or b is line[-1]:
                return a.lerp(b, min(d / q, 1.0)), (b - a).normalized()
            d -= q
    for i in range(n):
        p, d = at((i + .5) * total / n)
        q = Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()
        out.append(vm.moved(link(ln, wide, r, segs, minor), Matrix.Translation(p) @ q @ rot(y=90 * (i % 2) + 20)))
    return vm.merge(*out)


def rivets(spots, r=.011):
    """Round heads: (point, normal) each."""
    return vm.merge(*[vm.moved(vm.ellipsoid(r, r, r * .6, 5, 3), k.place(Vector(p), Vector(n))) for p, n in spots])


def lantern(pen, m, size, glow, frame="C9A24E", glass=None, sides=6):
    """A ship's lantern standing on the origin of `m`."""
    f = size
    pen.add(vm.lathe([(.36 * f, 0), (.40 * f, .06 * f), (.30 * f, .14 * f)], sides), frame + "m", m, flat=True)
    pen.add(vm.lathe([(.23 * f, .14 * f), (.28 * f, .42 * f), (.22 * f, .72 * f)], 8), glow + "g", m)
    bars = [vm.moved(k.bar(.045 * f, .66 * f, .045 * f), rot(y=360 * i / sides) @ tr(.31 * f, .43 * f, 0)) for i in range(sides)]
    pen.add(vm.merge(*bars), frame + "m", m)
    pen.add(vm.lathe([(.40 * f, .74 * f), (.36 * f, .82 * f), (.16 * f, 1.02 * f), (.07 * f, 1.06 * f), (.07 * f, 1.14 * f)], sides), frame + "m", m, flat=True)
    if glass:
        pen.add(vm.lathe([(.36 * f, .16 * f), (.42 * f, .45 * f), (.36 * f, .72 * f)], 10), glass + "a", m)


def star(r, inner, deep, points=5):
    """A faceted star in XY: raised in the middle, front and back."""
    import bmesh
    bm = bmesh.new()
    rim = [bm.verts.new(((r if i % 2 == 0 else inner) * math.sin(math.pi * i / points), (r if i % 2 == 0 else inner) * math.cos(math.pi * i / points), 0)) for i in range(points * 2)]
    f, b = bm.verts.new((0, 0, deep)), bm.verts.new((0, 0, -deep))
    for i in range(points * 2):
        j = (i + 1) % (points * 2)
        bm.faces.new((f, rim[j], rim[i]))
        bm.faces.new((b, rim[i], rim[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def hull_loft(rows, segs):
    """vm.loft lying along Z: rows of (z, half width, half height, squareness, x, y)."""
    import bmesh
    bm = vm.loft(rows, segs)
    for v in bm.verts:
        v.co = Vector((v.co.x, v.co.z, v.co.y))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm
