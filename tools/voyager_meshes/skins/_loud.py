"""Organ pipes, brass horns, stained glass, roses, ropes and checkers for the
Loud set (Last Aria, Cathedral, Last Trumpet, Heavyweight, Before The Bell),
and `Paints`, which repaints a Voyager's whole body by what each piece was.
Shapes are bmeshes in Godot's axes; paint goes on per vertex, so many colors
stay one surface.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from skins import _silk as silk
from voyagers import o6kit as k

WHITE = "rgb:FFFFFF"
rgb, flat, blend, ramp, fade = silk.rgb, silk.flat, silk.blend, silk.ramp, silk.fade


def paint(c):
    return c if callable(c) else flat(c) if isinstance(c, str) else lambda co: tuple(c)


def put(pen, bm, color, local=None, kind="+ink", flat=False):
    """Adds `bm` in a per-vertex paint (a color or a function of the point in
    the piece's own space). `kind`: "+ink" outlined, "" plain, "+metal",
    "+metal+ink", "+bright" (paler than any light on it: glass, light)."""
    local = local if pen.place is None else (pen.place @ local if local is not None else pen.place)
    pen.b.add(bm, WHITE + kind, pen.w, at=pen.at, local=local, ao="bright" not in kind, flat=flat, color=paint(color))


class Paints:
    """Repaints the default body: `table` maps the colors its pieces have to a
    new color or a function of the place on the standing Voyager. `named` does
    the same for named paints ("hull", "paint2", "trim"). `kind` changes how a
    piece shines: {"E8EEF1": "+bright"}."""

    def __init__(self, table, named=None, kind=None, special=None):
        self.table = [(np.array(rgb(h)), h, paint(c)) for h, c in table.items()]
        self.named = {h: paint(c) for h, c in (named or {}).items()}
        self.kind, self.special = kind or {}, special

    def near(self, c):
        c = np.array(c)
        return min(self.table, key=lambda row: float(((row[0] - c) ** 2).sum()))

    def __call__(self, p):
        if self.special is not None:
            out = self.special(p)
            if out is not None:
                return out
        role, was = p["role"], p["color"]
        base, _, rest = role.partition("+")
        rest = "+" + rest if rest else ""
        place = p["place"].copy()
        if base in self.named:
            fn, key = self.named[base], base
        elif base.startswith("rgb:"):
            if base != WHITE or was is None:
                row = self.near(rgb(base[4:]))
            else:
                rows, table = {}, self.near
                key = table(was(p["bm"].verts[:][0].co))[1] if len(p["bm"].verts) else "FFFFFF"

                def many(co):
                    c = tuple(round(x, 2) for x in was(co))
                    if c not in rows:
                        rows[c] = table(c)[2]
                    return rows[c](place @ co)
                p["role"], p["color"] = WHITE + self.kind.get(key, rest), many
                return True
            fn, key = row[2], row[1]
        else:
            return True
        p["role"] = WHITE + self.kind.get(key, rest)
        p["color"] = lambda co: fn(place @ co)
        return True


# ------------------------------------------------------------------ organ pipes

def pipe(pen, m, length, r, low="C98F2E", high="FFE9A8", segs=10, mouth="2A1A0C", kind="+metal+ink", glow=None, cap=True):
    """An organ pipe standing on its foot, up +Y from `m`, its mouth to +Z.
    `glow` lights the mouth and the open top."""
    foot = min(r * 2.6, length * .22)
    y0 = foot + r * .9
    body = [(r * .34, 0), (r * .98, foot), (r, foot + .001), (r, length - r * .35), (r * 1.10, length - r * .30), (r * 1.10, length)]
    put(pen, vm.lathe(body, segs, True, False), fade([low, high, low, high], 0, length), m, kind)
    put(pen, vm.lathe([(r * 1.0, length), (r * .86, length - r * .02), (r * .80, length - r * 1.1), (0, length - r * 1.1)], segs, False, False), glow or mouth, m, "+bright" if glow else "")
    w, h = r * 1.15, r * .75
    put(pen, k.bar(w, h, r * .5), glow or mouth, m @ tr(0, y0 - h * .1, r * .80), "+bright" if glow else "")
    arch = [(-w * .62, 0), (w * .62, 0), (w * .5, r * 1.1), (0, r * 1.9), (-w * .5, r * 1.1)]
    put(pen, vm.slab(arch, r * .25, 0), high, m @ tr(0, y0 + h * .4, r * .90), "+metal", True)
    put(pen, k.bar(w * 1.1, r * .22, r * .5), high, m @ tr(0, y0 - h * .55, r * .92), "+metal", True)


# ------------------------------------------------------------------ brass

def horn(pen, pts, r0, bell, low="B9791F", high="FFDF86", segs=14, per=5, flare=.30, inside="5A3410", lip="FFF0B8", kind="+metal+ink", glow=None, sides=None):
    """A brass horn along `pts` (from the mouthpiece): a tube that opens into a
    bell of radius `bell` over the last `flare` of it, with a rolled lip and a
    dark (or glowing) throat. Returns (the bell's middle, its direction)."""
    line = silk.smooth(pts, per)
    n = len(line) - 1
    walk = [0.0]
    for a, b in zip(line, line[1:]):
        walk.append(walk[-1] + (b - a).length)
    total = walk[-1]
    # More rings where it opens.
    ts = [i / n for i in range(n + 1) if walk[i] / total < 1 - flare]
    ts = [walk[int(round(t * n))] / total for t in ts] + [1 - flare + flare * q for q in (0, .22, .42, .58, .70, .80, .88, .94, 1.0)]

    def at(t):
        d = t * total
        for i in range(n):
            if d <= walk[i + 1] or i == n - 1:
                f = (d - walk[i]) / max(walk[i + 1] - walk[i], 1e-6)
                return line[i].lerp(line[i + 1], f)

    def rad(t):
        q = max((t - (1 - flare)) / flare, 0.0)
        return lerp(r0, r0 * 1.7, min(t / (1 - flare), 1.0)) + (bell - r0 * 1.7) * (.22 * q + .78 * q ** 4.5)
    pos = [at(t) for t in ts]
    rr = [rad(t) for t in ts]
    end = (pos[-1] - pos[-2]).normalized()
    tube = open_tube(pos, rr, segs)
    base = pos[0]
    span = (pos[-1] - base).length or 1.0
    put(pen, tube, lambda co: ramp([low, high, low, high, lip], min((Vector(co) - base).length / span, 1.0)), None, kind)
    # The inside of the bell.
    ins = [(p - end * bell * .02, r * .955) for p, r, t in zip(pos, rr, ts) if t > 1 - flare * .62][::-1]
    throat = open_tube([p for p, _ in ins] + [ins[-1][0] - end * .002], [r for _, r in ins] + [.0005], segs, True)
    put(pen, throat, lambda co: ramp([inside, high if glow is None else glow], smoothstep(.15, 1.0, (Vector(co) - ins[-1][0]).dot(end) / max((ins[0][0] - ins[-1][0]).dot(end), 1e-5))), None, "+bright" if glow else "")
    q = Vector((0, 1, 0)).rotation_difference(end).to_matrix().to_4x4()
    put(pen, vm.moved(vm.torus(bell, bell * .045 + .002, segs + 4, 5), tr(*pos[-1]) @ q), lip, None, "+metal")
    return pos[-1], end


def open_tube(pts, radii, segs, inward=False):
    """A tube with open ends, its rings turned as little as they can be."""
    bm, loops, side = bmesh.new(), [], None
    n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.orthogonal().normalized() if side is None else (side - d * side.dot(d)).normalized()
        up = d.cross(side)
        loops.append([bm.verts.new(p + (side * math.cos(2 * math.pi * j / segs) + up * math.sin(2 * math.pi * j / segs)) * radii[i]) for j in range(segs)])
    for a, b in zip(loops, loops[1:]):
        for j in range(segs):
            q = (j + 1) % segs
            bm.faces.new((a[j], a[q], b[q], b[j]) if inward else (a[j], b[j], b[q], a[q]))
    bm.normal_update()
    # Outward is away from the tube's line.
    f = list(bm.faces)[0]
    out = f.normal.dot(f.calc_center_median() - (pts[0] + pts[1]) * .5) > 0
    if out == inward:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ stained glass

def lancet(w, h, spring=.55, n=5):
    """A pointed arch: half width w, height h, straight up to `spring`."""
    y = h * spring
    side = [(w * math.cos(a) ** .9, y + (h - y) * math.sin(a)) for a in [math.pi / 2 * i / n for i in range(n)]]
    return [(-w, 0), (w, 0)] + side + [(0, h)] + [(-x, q) for x, q in reversed(side)]


def inside(poly, x, y):
    hit = False
    for (a, b), (c, d) in zip(poly, poly[1:] + poly[:1]):
        if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a:
            hit = not hit
    return hit


def clip(poly, nx, ny, d):
    """The part of a polygon with nx*x + ny*y <= d."""
    out = []
    for (a, b), (c, e) in zip(poly, poly[1:] + poly[:1]):
        p, q = nx * a + ny * b - d, nx * c + ny * e - d
        if p <= 0:
            out.append((a, b))
        if (p < 0) != (q < 0) and p != q:
            t = p / (p - q)
            out.append((a + (c - a) * t, b + (e - b) * t))
    return out


def cells(outline, seeds):
    """The outline cut into the cells nearest to each seed (it may be a little
    hollow: panes past its edge are cut against its hull edge by edge)."""
    out = []
    for i, (x, y) in enumerate(seeds):
        poly = list(outline)
        for j, (u, v) in enumerate(seeds):
            if i != j:
                nx, ny = u - x, v - y
                poly = clip(poly, nx, ny, (u * u + v * v - x * x - y * y) / 2)
                if len(poly) < 3:
                    break
        out.append(poly if len(poly) > 2 else None)
    return out


def shrink(poly, gap):
    """A convex polygon moved in by `gap` on every side."""
    area = sum(a * d - c * b for (a, b), (c, d) in zip(poly, poly[1:] + poly[:1]))
    s = 1 if area > 0 else -1
    out = poly
    for (a, b), (c, d) in zip(poly, poly[1:] + poly[:1]):
        ln = math.hypot(c - a, d - b)
        if ln < 1e-6:
            continue
        nx, ny = s * (d - b) / ln, -s * (c - a) / ln
        out = clip(out, nx, ny, nx * a + ny * b - gap)
        if len(out) < 3:
            return None
    return out


def glass(pen, m, outline, seeds, colors, lead="17131F", gap=.006, thick=.012, both=True, bow=None, rim=None):
    """A leaded window in the XY plane facing +Z: one pane round each seed, its
    colors by turn (or colors(i, x, y)). `bow(x, y)` -> z bends the whole."""
    bend = (lambda bm: vm.deform(bm, lambda v: Vector((v.x, v.y, v.z + bow(v.x, v.y))))) if bow else (lambda bm: bm)
    plate = bmesh.new()
    polys = [(i, p) for i, p in enumerate(cells(outline, seeds)) if p]
    for z in (thick * .5, -thick * .5):
        for _, p in polys:
            vs = [plate.verts.new((x, y, z)) for x, y in p]
            plate.faces.new(vs if z > 0 else vs[::-1])
    a = sum(x * d - c * y for (x, y), (c, d) in zip(outline, outline[1:] + outline[:1]))
    if a < 0:
        bmesh.ops.reverse_faces(plate, faces=plate.faces)
    edge = bmesh.new()
    f = [edge.verts.new((x, y, thick * .5)) for x, y in outline]
    g = [edge.verts.new((x, y, -thick * .5)) for x, y in outline]
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        edge.faces.new((f[i], g[i], g[j], f[j]) if a > 0 else (f[j], g[j], g[i], f[i]))
    put(pen, bend(vm.merge(plate, edge)), lead, m, "+ink", True)
    panes, tint, spots = bmesh.new(), [], []
    for i, p in polys:
        q = shrink(p, gap)
        if not q:
            continue
        c = rgb(colors(i, *seeds[i]) if callable(colors) else colors[i % len(colors)])
        for z in ((1, -1) if both else (1,)):
            vs = [panes.verts.new((x, y, z * (thick * .5 + .0022))) for x, y in q]
            panes.faces.new(vs if (z > 0) == (a > 0) else vs[::-1])
            mid = sum((v.co for v in vs), Vector()) / len(vs)
            for v in vs:                     # lit from the middle
                spots.append((v, blend(c, (1, 1, 1), .10)))
                tint.append(mid)
    look = {}
    panes.verts.index_update()
    for v, c in spots:
        look[tuple(round(x, 5) for x in v.co)] = c
    flat_look = dict(look)

    def color(co):
        key = (round(co[0], 5), round(co[1], 5), round(co[2] - (bow(co[0], co[1]) if bow else 0), 5))
        if key in flat_look:
            return flat_look[key]
        return min(flat_look.items(), key=lambda kv: sum((x - y) ** 2 for x, y in zip(kv[0], key)))[1]
    put(pen, bend(panes), color, m, "+bright", True)
    if rim:
        line = [(x, y, bow(x, y) if bow else 0) for x, y in outline]
        put(pen, k.sweep(line, (0, 0, 1), k.chamfered(thick * 2.0, rim[1], thick * .3), close=True), rim[0], m, rim[2] if len(rim) > 2 else "+ink", True)


def rose_seeds(r, rings=((1, 0), (8, .36), (12, .72))):
    """Seeds of a round window: (how many, how far out) for each ring."""
    out = []
    for q, (n, d) in enumerate(rings):
        out += [(r * d * math.sin(2 * math.pi * (i + .5 * (q % 2)) / n), r * d * math.cos(2 * math.pi * (i + .5 * (q % 2)) / n)) for i in range(n)]
    return out


def disc(r, n=24):
    return [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]


# ------------------------------------------------------------------ flowers, ropes, checkers

def rose(pen, m, r, dark="7A0C1E", light="E2314A", leaves=True):
    """A rose facing +Z: three rings of cupped petals round a tight heart."""
    for q, (n, rr, lift, tilt) in enumerate(((5, 1.0, 0, 62), (4, .74, .20, 40), (3, .48, .38, 20))):
        for i in range(n):
            a = 360 / n * i + 33 * q
            g = []
            for u in (-1, 0, 1):
                g.append([Vector((u * r * rr * .62 * (1 - .15 * v), r * rr * v, -abs(u) * r * .10 * (1 - v) + r * .10 * (v > .9))) for v in (0, .6, 1.0 - .12 * abs(u))])
            bm = silk.badge([(-.60 * r * rr, 0), (.60 * r * rr, 0), (.66 * r * rr, .62 * r * rr), (.30 * r * rr, .98 * r * rr), (-.30 * r * rr, .98 * r * rr), (-.66 * r * rr, .62 * r * rr)], r * .10)
            put(pen, bm, fade([dark, light], 0, r * rr * .95), m @ tr(0, 0, r * lift) @ rot(z=a) @ rot(x=90 - tilt), "", True)
    put(pen, vm.ellipsoid(r * .30, r * .30, r * .34, 6, 4), dark, m @ tr(0, 0, r * .52), "")
    if leaves:
        for a in (70, 200, 310):
            put(pen, silk.badge([(-r * .25, 0), (r * .25, 0), (r * .32, r * .7), (0, r * 1.35), (-r * .32, r * .7)], r * .06), fade(["1E4A26", "4E8A3E"], 0, r * 1.3), m @ rot(z=a) @ tr(0, r * .45, -r * .10) @ rot(x=14), "", True)


def rope(pts, r, turns, segs=6, strands=3, close=False):
    """A laid rope: a tube whose round section is a clover that turns."""
    n = len(pts)
    secs = []
    for i in range(n):
        a0 = 2 * math.pi * turns * i / (n if close else n - 1) / strands
        secs.append([(r * (1 + .16 * math.cos(strands * (a - a0))) * math.cos(a), r * (1 + .16 * math.cos(strands * (a - a0))) * math.sin(a)) for a in [2 * math.pi * j / segs for j in range(segs)]])
    return k.sweep(pts, (0, 1, 0), secs, close=close)


def checks(at, nu, nv, a="FFFFFF", b="14141A", thick=.010, fray=0.0, sub=1):
    """A checkered cloth between points at(u, v), u and v 0..1: hard squares,
    two-sided. Returns (cloth, paint)."""
    ca, cb = rgb(a) if isinstance(a, str) else a, rgb(b) if isinstance(b, str) else b
    out, spot = bmesh.new(), {}
    e = 1e-4
    for i in range(nu):
        for j in range(nv):
            us = [lerp(i, i + 1, q / sub) / nu for q in range(sub + 1)]
            pts = [[Vector(at(u, (j + q) / nv)) for q in (0, 1)] for u in us]
            c = ca if (i + j) % 2 == 0 else cb
            for (p, q), (s, t) in zip(pts, pts[1:]):
                nr = (s - p).cross(q - p)
                nr = nr.normalized() if nr.length > 1e-9 else Vector((0, 0, 1))
                for side in (1, -1):
                    vs = [out.verts.new(x + nr * side * thick * .5) for x in (p, s, t, q)]
                    out.faces.new(vs if side > 0 else vs[::-1])
                    mid = (p + s + t + q) / 4
                    for v in vs:
                        v.co += (mid + nr * side * thick * .5 - v.co) * e * 20
                        spot[tuple(round(x, 5) for x in v.co)] = c
    keys = np.array(list(spot))
    cols = list(spot.values())

    def look(co):
        key = tuple(round(x, 5) for x in co)
        if key in spot:
            return spot[key]
        return cols[int(((keys - np.array(co)) ** 2).sum(1).argmin())]
    return out, look


def cloth(pen, top, bottom, w0, w1, z0, z1, paint, trim="DDA42E", curve=.0, n=12, rows=8, wave=.012, fringe=True, side=1, folds=3, lining_c="2F1766", two=None):
    """A panel hanging in front (side 1) or behind (-1), with a gold border."""
    def at(u, t):
        w = lerp(w0, w1, t)
        return Vector((u * w, lerp(top, bottom, t) + .02 * u * u * t, side * (lerp(z0, z1, t ** 1.3) - curve * u * u + wave * math.cos(u * math.pi * folds) * t)))
    g = [[at(i / n * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(n + 1)]
    if side < 0:
        g = g[::-1]
    out, lining = k.shell(g, .014)
    put(pen, out, paint)
    put(pen, lining, lining_c, kind="")
    if two:
        bm, look = checks(lambda u, v: at(u * 2 - 1, v) + Vector((0, 0, .013 * side)), 2, 2, two[0], two[1], .004, sub=5)
        put(pen, bm, look, flat=True)
    line = [at(-1, j / rows) for j in range(rows + 1)] + [at(i / n * 2 - 1, 1) for i in range(1, n)] + [at(1, j / rows) for j in range(rows, -1, -1)]
    put(pen, vm.tube(line, .013, 5), trim, kind="+metal+ink")
    if fringe:
        for i in range(9):
            silk.tassel(pen, at(lerp(-.92, .92, i / 8), 1) + Vector((0, -.006, 0)), .060, .012, "FFE9A8", trim + "m", 5)
    return at


def legs_rule(b, upper, lo=-.05, hi=-.45, most=.72, knee=-.49, foot=-.90, wide=.10):
    """Cloth below the waist (hips coordinates): the farther down, the more it
    goes with the legs."""
    thighs = (b.leg("leg_l", knee, foot)[0], b.leg("leg_r", knee, foot)[0])

    def rule(co):
        leg = smoothstep(lo, hi, co[1]) * most
        left = smoothstep(-wide, wide, co[0])
        return {q: w for q, w in {upper: 1 - leg, thighs[0]: leg * left, thighs[1]: leg * (1 - left)}.items() if w > 0}
    return rule


def staff(at, us, off=(0, 1, 2, 3, 4)):
    """The five lines of a staff along a ribbon: at(u, v), v 0..1 across."""
    return [[at(u, .22 + .14 * i) for u in us] for i in off]


def ribbon(at, nu, nv=4, thick=.006):
    """A two-sided ribbon through at(u, v). (outside, lining)"""
    return k.shell([[at(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], thick)


def note(size):
    """The outline pieces of an eighth note, facing +Z: (head, stem and flag)."""
    s = size
    head = [(s * (.30 * math.cos(a) * 1.15), s * (.22 * math.sin(a) + .10 * math.cos(a))) for a in [2 * math.pi * i / 8 for i in range(8)]]
    stem = [(s * .26, s * .05), (s * .34, s * .05), (s * .34, s * .86), (s * .66, s * .56), (s * .60, s * .86), (s * .34, s * 1.18), (s * .26, s * 1.18)]
    return head, stem


def chain(b, names, stops, axis=1):
    """Weights down a chain of pivots: names[0] above stops[0], then each next
    one, bending softly over the stops (heights in the piece's own space)."""
    bones = [b.bone(n) for n in names]

    def rule(co):
        out, left = {}, 1.0
        for bone, y in zip(bones, stops):
            go = smoothstep(y + .09, y - .09, co[axis])
            out[bone] = left * (1 - go)
            left *= go
        out[bones[len(stops)]] = left
        return {q: w for q, w in out.items() if w > .001}
    return rule
