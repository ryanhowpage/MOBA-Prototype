"""Old bones, rusty chain, leaves and brass for the swamp, bone and harbor
skins. Everything returns a bmesh or (bmesh, paint), in Godot's axes; add one
with `pen.add(bm, paint)` or `_sea_life.put`.
"""

import math

import bmesh
import vm
from mathutils import noise
from skins._sea_life import blend, rgb, smooth
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

IVORY, BONE, STAIN, MARROW = "F3E8CC", "DCCBA2", "9A7C4E", "4A3622"
RUST = ["4A2A1C", "7E4524", "A8642E"]


def cloudy(lo, hi, size=9.0, mid=None, seed=0.0):
    """A color function that drifts between two or three colors in soft patches."""
    a, b, c = rgb(lo), rgb(hi), rgb(mid) if mid else None
    off = Vector((seed, seed * .7, -seed))

    def paint(co):
        t = smoothstep(-.55, .55, noise.noise(Vector(co) * size + off))
        return blend(a, b, t) if c is None else (blend(a, c, t * 2) if t < .5 else blend(c, b, t * 2 - 1))
    return paint


def bony(seed=0.0, size=8.0):
    """Ivory with patches of old brown."""
    base = cloudy(BONE, IVORY, size, seed=seed)
    brown = rgb(STAIN)
    off = Vector((seed + 3.1, 1.7, seed))
    return lambda co: blend(base(co), brown, .75 * smoothstep(.18, .62, noise.noise(Vector(co) * size * 1.3 + off)))


def along(pts, radii, segs=6, flat=1.0, side=(1, 0, 0), per=3):
    """A limb through `pts`: `radii` one per point, `flat` squeezes it across
    `side`. Smooth, closed, round ended."""
    line = smooth([Vector(p) for p in pts], per)
    n = len(line) - 1
    rs = []
    for i in range(n + 1):
        t = i / n * (len(radii) - 1)
        j = min(int(t), len(radii) - 2)
        rs.append(max(lerp(radii[j], radii[j + 1], t - j), .0006))
    sec = [(math.cos(2 * math.pi * i / segs), math.sin(2 * math.pi * i / segs)) for i in range(segs)]
    return k.sweep([tuple(p) for p in line], side, [[(a * r * flat, b * r) for a, b in sec] for r in rs])


def tooth(length, w, lean=0.0, thick=.55, segs=5):
    """A tooth from the origin down -Y, its tip bent `lean` toward +Z."""
    bm = bmesh.new()
    rings = []
    for t, r in ((-.10, .86), (.22, 1.0), (.60, .62)):
        rings.append([bm.verts.new((math.cos(2 * math.pi * i / segs) * w * r, -t * length, math.sin(2 * math.pi * i / segs) * w * r * thick + lean * t * t)) for i in range(segs)])
    tip = bm.verts.new((0, -length, lean))
    for a, b in zip(rings, rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for i in range(segs):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % segs], tip))
    bm.faces.new(rings[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def toothy(length):
    lo, hi = rgb("C9A868"), rgb("FFFBEC")
    return lambda co: blend(lo, hi, smoothstep(0, -length * .55, co[1]))


def teeth(spots, thick=.55, segs=5):
    """Teeth at (point, direction, length, width) as one (bmesh, paint)."""
    out, tips = [], []
    for p, d, ln, w in spots:
        y = -Vector(d).normalized()
        x = y.cross(Vector((0, 0, 1)))
        x = x.normalized() if x.length > .05 else Vector((1, 0, 0))
        z = x.cross(y)
        m = tr(*p) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
        out.append(vm.moved(tooth(ln, w, 0.0, thick, segs), m))
        tips.append((Vector(p), Vector(p) + Vector(d).normalized() * ln))
    lo, hi = rgb("C2A062"), rgb("FFFBEC")

    def paint(co):
        co = Vector(co)
        root, tip = min(tips, key=lambda q: min((co - q[0]).length, (co - q[1]).length))
        return blend(lo, hi, (co - root).length / max((tip - root).length, 1e-6) * 1.8)
    return vm.merge(*out), paint


def vertebra(r, length, spine=0.0, lean=.35, wing=0.0, thick=.4, segs=6):
    """One link of a backbone lying along Z: a waisted spool with a blade of
    bone standing up (+Y, leaning to -Z) and a stub out to each side."""
    parts = [vm.moved(vm.lathe([(r * .82, -length * .5), (r, -length * .38), (r * .70, 0), (r, length * .38), (r * .82, length * .5)], segs), rot(x=90))]
    if spine > 0:
        parts.append(along([(0, r * .5, 0), (0, r + spine * .5, -spine * lean * .4), (0, r + spine, -spine * lean)], [length * .30, length * .24, length * .13], 4, thick, per=1))
    if wing > 0:
        for q in (-1, 1):
            parts.append(along([(r * .5 * q, 0, 0), ((r + wing) * q, -wing * .15, -wing * .35)], [length * .22, length * .12], 4, .6, (0, 1, 0), per=1))
    return vm.merge(*parts)


def aim(p, d, up=(0, 1, 0)):
    """A transform with +Z along `d` and +Y as near `up` as it can be."""
    z = Vector(d).normalized()
    x = Vector(up).cross(z)
    x = x.normalized() if x.length > .01 else Vector((1, 0, 0))
    y = z.cross(x)
    return tr(*p) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def link(length, w, r, segs=10, sides=5):
    """One oval chain link along Z, lying in XZ."""
    bm = vm.torus(1.0, 1.0, segs, sides)
    bm.free()
    path = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        path.append((math.cos(a) * w, 0, math.sin(a) * w + (length - w) * (1 if math.sin(a) > 0.01 else -1 if math.sin(a) < -.01 else 0)))
    sec = [(math.cos(2 * math.pi * i / sides) * r, math.sin(2 * math.pi * i / sides) * r) for i in range(sides)]
    return k.sweep(path, (0, 1, 0), sec, close=True)


def chain(pts, length=.045, w=.026, r=.009, per=6, segs=8, sides=4, out=None):
    """Links along a curve, each a quarter turn from the last. `out(p)` gives
    the way away from what the chain lies on."""
    line = smooth([Vector(p) for p in pts], per)
    dist = [0.0]
    for a, b in zip(line, line[1:]):
        dist.append(dist[-1] + (b - a).length)
    step = (length - r) * 2 * .86
    n = max(int(dist[-1] / step), 1)
    parts = []
    for i in range(n + 1):
        d = dist[-1] * i / n
        j = next((q for q in range(1, len(dist)) if dist[q] >= d - 1e-6), len(dist) - 1)
        t = (d - dist[j - 1]) / max(dist[j] - dist[j - 1], 1e-6)
        p, way = line[j - 1].lerp(line[j], t), line[j] - line[j - 1]
        up = out(p) if out else Vector((0, 1, 0))
        parts.append(vm.moved(link(length, w, r, segs, sides), aim(p, way, up) @ rot(z=45 + 90 * (i % 2))))
    return vm.merge(*parts)


def rusty(seed=0.0):
    return cloudy(RUST[0], RUST[2], 22.0, RUST[1], seed)


# ---------------------------------------------------------------- leaves

def frond(length, width, bow=.10, tip=.06, stops=("2C4A20", "4F7A30", "86A848"), twist=0.0, rows=4, notch=0.0, thick=.010):
    """A hanging leaf from the origin down -Y: pinched at the root, creased
    along the middle, bowed out to +Z and curled at its end."""
    bm, tone = bmesh.new(), {}
    grid = []
    for i in range(rows + 1):
        t = i / rows
        w = width * .5 * (math.sin(math.pi * (.16 + .84 * t) ** .85) if i < rows else 0.0)
        a = twist * t
        z = bow * math.sin(math.pi * t * .8) + tip * t * t
        row = []
        for u, dip in ((-1, 0), (0, .16), (1, 0)):
            x = u * w * (1 - notch * (i % 2) * abs(u))
            row.append(Vector((x * math.cos(a), -length * t, z + x * math.sin(a) + dip * width * (1 - t) * (1 if i else .4))))
        grid.append(row)
    sides = []
    for off in (0.0, -thick):
        side = []
        for i, row in enumerate(grid):
            if i == rows:
                side.append([bm.verts.new(row[1] + Vector((0, 0, off * .3)))])
            else:
                side.append([bm.verts.new(p + Vector((0, 0, off))) for p in row])
        sides.append(side)
    f, g = sides
    for s, way in ((f, 1), (g, -1)):
        for i in range(rows):
            for u in range(2):
                if i == rows - 1:
                    q = (s[i][u], s[i + 1][0], s[i][u + 1])
                else:
                    q = (s[i][u], s[i + 1][u], s[i + 1][u + 1], s[i][u + 1])
                bm.faces.new(q if way > 0 else tuple(reversed(q)))
    for u in (0, 2):
        for i in range(rows):
            a, b = f[i][u], g[i][u]
            c, d = (f[i + 1][0], g[i + 1][0]) if i == rows - 1 else (f[i + 1][u], g[i + 1][u])
            bm.faces.new((a, b, d, c))
    bm.faces.new((f[0][0], f[0][1], f[0][2], g[0][2], g[0][1], g[0][0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    cols = [rgb(c) for c in stops]

    def paint(co):
        t = min(max(-co[1] / length, 0), 1)
        c = blend(cols[0], cols[1], t * 1.6) if t < .62 else blend(cols[1], cols[2], (t - .62) / .38)
        return blend(c, cols[2], .30 * smoothstep(width * .10, 0, abs(co[0])))
    return bm, paint


def around(rx, rz, deg):
    """Where an oval of leaves or bolts puts one, and the turn that faces it out."""
    a = math.radians(deg)
    n = Vector((math.sin(a) / rx, 0, math.cos(a) / rz)).normalized()
    return Vector((rx * math.sin(a), 0, rz * math.cos(a))), math.degrees(math.atan2(n.x, n.z))
