"""Temple pieces for Olympus: veined marble, fluted columns, jars, laurel,
steps and a little shrine."""

import math

import vm
from mathutils import noise
from skins import _islands as isle
from skins import _myths as myths
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k


def marble(base="FFF8E8", shade="E2D4BE", vein="A9A4B0", f=5.0, seed=0.0):
    """White stone with soft clouds and a few thin veins."""
    a, b, v = isle.rgb(shade), isle.rgb(base), isle.rgb(vein)

    def fn(co):
        q = Vector((co[0] * f + seed, co[1] * f * .8, co[2] * f - seed))
        c = isle.mix(a, b, .62 + .8 * noise.noise(q))
        w = 1 - min(abs(noise.noise(q * .9 + Vector((3, 1, 7)))) * 14, 1)
        return isle.mix(c, v, .45 * w * w)
    return fn


def rect(w, d, ys, inset=None, n=12.0, segs=48, cap=True):
    """A slab w x d with soft corners, stacked through heights `ys`."""
    inset = inset or [0] * len(ys)
    return vm.loft([(y, w / 2 - i, d / 2 - i, n) for y, i in zip(ys, inset)], segs, 0.0 if cap else None, 0.0 if cap else None)


def fluted(r0, r1, h, n=10, deep=.12, rows=2):
    """A column's shaft along +Y, hollowed by `n` flutes."""
    import bmesh
    bm, rings, m = bmesh.new(), [], n * 2
    for j in range(rows + 1):
        t = j / rows
        r = lerp(r0, r1, t ** 1.5)
        rings.append([bm.verts.new((math.sin(2 * math.pi * i / m) * r * (1 if i % 2 else 1 - deep), h * t, math.cos(2 * math.pi * i / m) * r * (1 if i % 2 else 1 - deep))) for i in range(m)])
    for a, c in zip(rings, rings[1:]):
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def column(pen, at, r, h, stone, cap=None, base=None, flutes=9, metal=True):
    """A column standing at `at`: a base, a fluted shaft and a capital with two
    rolls. `cap` and `base` are colors of metal, or None for the stone."""
    bh, ch = r * .75, r * 1.5
    foot = vm.lathe([(r * 1.45, 0), (r * 1.50, bh * .25), (r * 1.38, bh * .55), (r * 1.12, bh * .72), (r * 1.18, bh * .92), (r * 1.0, bh)], 14)
    pen.add(foot, (base + "m") if base else stone, at)
    isle.plain(pen, fluted(r, r * .86, h - bh - ch, flutes), stone, at @ tr(0, bh, 0), bright=True, ink=True, ao=False)
    top = at @ tr(0, h - ch, 0)
    c = (cap + "m") if cap else stone
    pen.add(vm.lathe([(r * .90, 0), (r * 1.05, ch * .14), (r * .92, ch * .24), (r * 1.25, ch * .52)], 14), c, top)
    for q in (-1, 1):
        pen.add(vm.moved(vm.cylinder(r * .46, r * .46, r * 2.0, 10, r * .06), tr(q * r * 1.12, ch * .50, -r) @ rot(x=90)), c, top)
    pen.add(k.block(r * 2.9, ch * .32, r * 2.7, r * .10), c, top @ tr(0, ch * .84, 0), flat=True)


def amphora(h, segs=16):
    """(outside profile) A two-handled jar standing on y 0, `h` tall."""
    pts = [(.10, 0), (.13, .02), (.10, .05), (.21, .20), (.31, .40), (.335, .55), (.29, .70), (.17, .80), (.115, .86), (.115, .92), (.17, .97), (.165, 1.0)]
    return vm.lathe([(r * h, y * h) for r, y in pts], segs)


def handles(h, r=.028):
    out = []
    for q in (-1, 1):
        out.append(vm.tube(isle.smooth([(q * .12 * h, .93 * h, 0), (q * .27 * h, .95 * h, 0), (q * .34 * h, .84 * h, 0), (q * .28 * h, .69 * h, 0)], 3), r * h, 5))
    return vm.merge(*out)


def bands(h, spots, r=.004, segs=16):
    """Painted rings on an amphora: (from, to) in shares of its height."""
    pts = [(.10, .05), (.21, .20), (.31, .40), (.335, .55), (.29, .70), (.17, .80), (.115, .86)]

    def wide(y):
        for (r0, y0), (r1, y1) in zip(pts, pts[1:]):
            if y <= y1:
                return lerp(r0, r1, (y - y0) / (y1 - y0))
        return pts[-1][0]
    out = []
    for a, b in spots:
        out.append(vm.lathe([((wide(a + (b - a) * i / 2)) * h + r, (a + (b - a) * i / 2) * h) for i in range(3)], segs, cap0=False, cap1=False))
    return vm.merge(*out)


def laurel(path, n, length, wide, up=(0, 1, 0), open_=34, seed=0, taper=.45):
    """A branch along `path`: (stem mesh, leaves mesh). Leaves in pairs, lying
    to both sides of it, facing `up`."""
    line = isle.smooth(path, 5)
    m = len(line) - 1
    stem = vm.tube(line, .008, 5, [lerp(.010, .004, i / m) for i in range(m + 1)])
    leaves = []
    for i in range(n):
        t = (i + .6) / n * m
        j = min(int(t), m - 1)
        p = line[j].lerp(line[j + 1], t - j)
        d = (line[j + 1] - line[j]).normalized()
        z = Vector(up)
        z = (z - d * z.dot(d)).normalized()
        x = d.cross(z)
        s = 1 - taper * i / n
        for q in (-1, 1):
            a = math.radians(open_ + 7 * math.sin(i * 2.3 + seed + q))
            y = (d * math.cos(a) + x * q * math.sin(a)).normalized()
            side = y.cross(z).normalized()
            mat = tr(*p) @ vm.Matrix(((side.x, y.x, z.x, 0), (side.y, y.y, z.y, 0), (side.z, y.z, z.z, 0), (0, 0, 0, 1)))
            leaves.append(vm.moved(myths.leaf(length * s, wide * s, .22, .006), mat))
    leaves.append(vm.moved(myths.leaf(length * .7, wide * .7, .1, .006), tr(*line[-1]) @ rot(z=0)))
    return stem, vm.merge(*leaves[:-1])


def gable(w, d, h, over=.02, thick=.022):
    """A low roof, its ridge along Z, standing on y 0: (roof, front and back walls)."""
    a = w / 2 + over
    outline = [(-a, 0), (a, 0), (0, h)]
    body = vm.slab([(-w / 2 + .012, 0), (w / 2 - .012, 0), (0, h - .012)], d - .01, .002, 1)
    out = []
    ln, ang = math.hypot(a, h), math.degrees(math.atan2(h, a))
    for q in (-1, 1):
        out.append(vm.moved(k.block(ln + thick * .4, thick, d + over * 2, thick * .25), tr(q * a / 2, h / 2 + thick * .5, 0) @ rot(z=-q * ang)))
    return vm.merge(*out), body
