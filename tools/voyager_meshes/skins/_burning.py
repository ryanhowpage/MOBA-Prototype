"""Shared pieces of the Falling And Burning skins: a full repaint of a default
body, surfaces cracked into plates, blades and rays, clock dials, capes."""

import math
import random

import bmesh
import vm
from skinkit import WHITE, Pen, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def mix(a, c, t):
    a, c = (rgb(x) if isinstance(x, str) else x for x in (a, c))
    t = min(max(t, 0.0), 1.0)
    return tuple(x + (y - x) * t for x, y in zip(a, c))


def ramp(stops, axis=1):
    """A paint through [(place on `axis`, "RRGGBB"), ...], low to high."""
    cols = [(a, rgb(c)) for a, c in stops]

    def fn(co):
        v = co[axis]
        if v <= cols[0][0]:
            return cols[0][1]
        for (a, p), (b, q) in zip(cols, cols[1:]):
            if v <= b:
                return mix(p, q, (v - a) / (b - a))
        return cols[-1][1]
    return fn


def lum(c):
    return .3 * c[0] + .59 * c[1] + .11 * c[2]


def repaint(table, only=None):
    """A `change` for Skin.body(): paints every default piece itself instead of
    letting the game swap it. `table` maps "hull", "trim", "accent", "tint",
    "core" and default hex colors to a new color: a hex (with the pens' flags)
    or fn(point on the standing Voyager) -> rgb. Painted pieces take the color
    of the nearest hex in the table, keeping how light or dark they were.
    `only(p)` may return a table key, or False to drop the piece."""
    hexes = [(h, rgb(h)) for h in table if len(h) == 6 and all(x in "0123456789ABCDEF" for x in h)]

    def near(c):
        return min(hexes, key=lambda q: sum((a - b) ** 2 for a, b in zip(q[1], c)))

    def change(p):
        key = only(p) if only is not None else None
        if key is False:
            return False
        base, _, flags = p["role"].partition("+")
        flags = "+" + flags if flags else ""
        was = p["color"]
        if key is None:
            if base in table:
                key = base
            elif base.startswith("rgb:") and base != WHITE:
                key = base[4:] if base[4:] in table else near(rgb(base[4:]))[0]
            elif base != WHITE or was is None:
                return True
        if key is None:
            place = p["place"]

            def paint(co):
                c = was(co)
                h, src = near(c)
                to = table[h]
                to = to(place @ Vector(co)) if callable(to) else rgb(to)
                g = min(max(lum(c) / max(lum(src), .03), .55), 1.35)
                return tuple(min(x * g, 1.0) for x in to)
            p["color"] = paint
            return True
        to = table[key]
        if callable(to):
            place = p["place"]
            p["role"], p["color"] = WHITE + flags, lambda co: to(place @ Vector(co))
            return True
        if len(to) > 6 and any(f in to[6:] for f in "gac"):
            p["role"], p["color"], p["ao"] = {"g": "glow:", "a": "ghost:", "c": "glass:"}[to[6]] + to[:6], None, False
            return True
        if "m" in to[6:] and "+metal" not in flags:
            flags = "+metal" + flags
        if "x" in to[6:]:
            flags = flags.replace("+metal", "")
        c = rgb(to)
        p["role"], p["color"] = WHITE + flags, lambda co: c
        return True
    return change


def lit(pen, bm, paint, local=None, ink=False):
    """A piece painted per vertex, brighter than paint and without shade: hot
    metal, or a body of light."""
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, WHITE + "+bright" + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, ao=False, color=paint)


# ------------------------------------------------------------------ cracked surfaces

def cells(n, seed, wide=1.0, tall=1.0, relax=2):
    """`n` irregular tiles of a wide x tall sheet: a list of (middle, outline)."""
    rnd = random.Random(seed)
    pts = [Vector((rnd.uniform(0, wide), rnd.uniform(0, tall))) for _ in range(n)]
    for step in range(relax + 1):
        out = []
        for i, p in enumerate(pts):
            poly = [Vector((0, 0)), Vector((wide, 0)), Vector((wide, tall)), Vector((0, tall))]
            for j, q in enumerate(pts):
                if i == j or not poly:
                    continue
                mid, d, nxt = (p + q) / 2, q - p, []
                for a, b in zip(poly, poly[1:] + poly[:1]):
                    sa, sb = (a - mid).dot(d), (b - mid).dot(d)
                    if sa <= 0:
                        nxt.append(a)
                    if (sa < 0) != (sb < 0) and abs(sa - sb) > 1e-9:
                        nxt.append(a + (b - a) * (sa / (sa - sb)))
                poly = nxt
            c = sum(poly, Vector((0, 0))) / max(len(poly), 1)
            out.append((c, poly))
        if step < relax:
            pts = [c for c, _ in out]
    return out


def crust(at, n, seed, wide, tall, gap=.012, thick=.016, lift=0.0, skip=None, relax=2, jag=0.0, out=None):
    """The plates of a cracked surface at(u, v) (u and v 0..1; `wide` and
    `tall` its size in meters, so plates come out even). Gives [(bmesh, middle
    (u, v))]. `gap` is half a crack, `lift` how far a plate stands off:
    a number or fn(u, v). `out(u, v)` is the way out, if not the surface's normal."""
    rnd = random.Random(seed + 99)
    made = []

    def spot(q):
        u, v = min(max(q.x / wide, 0), 1), min(max(q.y / tall, 0), 1)
        p = Vector(at(u, v))
        if out is not None:
            return p, Vector(out(u, v)).normalized()
        e = .004
        du = Vector(at(min(u + e, 1), v)) - Vector(at(max(u - e, 0), v))
        dv = Vector(at(u, min(v + e, 1))) - Vector(at(u, max(v - e, 0)))
        m = du.cross(dv)
        return p, m.normalized() if m.length > 1e-12 else Vector((0, 1, 0))
    for c, poly in cells(n, seed, wide, tall, relax):
        if len(poly) < 3 or (skip is not None and skip(c.x / wide, c.y / tall)):
            continue
        rim = []
        for a, b in zip(poly, poly[1:] + poly[:1]):
            m = max(1, int((b - a).length / .07))
            for i in range(m):
                q = a.lerp(b, i / m)
                if jag and i:
                    q = q + (c - q).normalized() * rnd.uniform(-jag, jag)
                rim.append(q)
        r = sum((q - c).length for q in rim) / len(rim)
        if r < gap * 1.6:
            continue
        rim = [q + (c - q).normalized() * min(gap, (q - c).length * .6) for q in rim]
        up = lift(c.x / wide, c.y / tall) if callable(lift) else lift
        tilt = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * .12 * (1 if up else .3)
        bm = bmesh.new()
        rings = []
        for share, h in ((1.0, 0.0), (1.0, thick * .7), (.80, thick)):
            ring = []
            for q in rim:
                w = c + (q - c) * share
                p, m = spot(w)
                ring.append(bm.verts.new(p + m * (h + up + tilt.dot(q - c))))
            rings.append(ring)
        p, m = spot(c)
        top = bm.verts.new(p + m * (thick * 1.05 + up))
        for a, b in zip(rings, rings[1:]):
            for i in range(len(rim)):
                j = (i + 1) % len(rim)
                bm.faces.new((a[i], a[j], b[j], b[i]))
        for i in range(len(rim)):
            bm.faces.new((rings[-1][i], rings[-1][(i + 1) % len(rim)], top))
        bm.faces.new(rings[0][::-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        made.append((bm, (c.x / wide, c.y / tall)))
    return made


def tube_of(rings, a0=0.0, a1=360.0, n=2.0):
    """at(u, v) on a body of (y, rx, rz[, cx, cz]) rings, top to bottom: u round
    it from angle a0 to a1 (0 front, 90 the left), v down it."""
    ys = [r[0] for r in rings]

    def at(u, v):
        y = lerp(ys[0], ys[-1], v)
        for p, q in zip(rings, rings[1:]):
            if y >= q[0] or q is rings[-1]:
                t = (y - p[0]) / (q[0] - p[0]) if q[0] != p[0] else 0
                rx, rz = lerp(p[1], q[1], t), lerp(p[2], q[2], t)
                cx = lerp(p[3] if len(p) > 3 else 0, q[3] if len(q) > 3 else 0, t)
                cz = lerp(p[4] if len(p) > 4 else 0, q[4] if len(q) > 4 else 0, t)
                break
        a = math.radians(lerp(a0, a1, u))
        s, c = math.sin(a), math.cos(a)
        g = (abs(s) ** n + abs(c) ** n) ** (-1 / n)
        return Vector((cx + s * g * rx, y, cz + c * g * rz))
    return at


def away(at):
    """The way out for a surface round an upright middle."""
    def out(u, v):
        p, q = Vector(at(u, v)), (Vector(at(u, v)) + Vector(at((u + .5) % 1, v))) / 2
        return Vector((p.x - q.x, 0, p.z - q.z)) if (p - q).length > 1e-5 else Vector((0, 1, 0))
    return out


# ------------------------------------------------------------------ blades and rays

def blade(ln, w, thick=.012, tip=.35, bend=0.0, root=.55, steps=4):
    """A flat blade growing along +Y, a ridge down both faces, widest at
    (1 - tip) of its length. `bend` leans the point sideways."""
    rows = []
    for i in range(steps + 1):
        t = i / steps
        half = w * (lerp(root, 1, smoothstep(0, 1 - tip, t)) if t < 1 - tip else max(1 - (t - 1 + tip) / tip, 0) ** .75)
        half = max(half, .0012)
        x = bend * t * t
        h = thick * (1 - .75 * t)
        rows.append([(x + half, t * ln, 0), (x, t * ln, h), (x - half, t * ln, 0), (x, t * ln, -h)])
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rows]
    for p, q in zip(vs, vs[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(vs[0])
    bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def chunk(r, seed, squash=(1, 1, 1), n=11):
    """A rough stone about `r` in radius."""
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.399963 + rnd.uniform(-.3, .3)
        q = math.sqrt(1 - y * y)
        s = r * rnd.uniform(.78, 1.12)
        pts.append((q * math.cos(a) * s * squash[0], y * s * squash[1], q * math.sin(a) * s * squash[2]))
    return k.shard(pts, r * .06)


def crack(points, w, normals=None, thick=.007):
    """A glowing crack along points, thin at both ends."""
    pts = [Vector(p) for p in points]
    nrm = [Vector(n) for n in normals] if normals is not None else [Vector((0, 0, 1))] * len(pts)
    m = len(pts) - 1
    return vm.ribbon(pts, nrm, w, thick, [max(w * math.sin(math.pi * (.12 + .84 * i / m)) ** .7, .002) for i in range(m + 1)])


def hoop(r, w, d, seg=40, a0=0.0, a1=360.0):
    """A flat ring facing +Z: w wide, d deep. With angles (0 up, turning right) an arc."""
    full = a1 - a0 >= 360
    n = max(3, int(seg * (a1 - a0) / 360))
    pts = [(r * math.sin(math.radians(lerp(a0, a1, i / n))), r * math.cos(math.radians(lerp(a0, a1, i / n))), 0) for i in range(n if full else n + 1)]
    e = min(w, d) * .3
    return k.sweep(pts, (0, 0, 1), [(-d / 2, -w / 2), (d / 2 - e, -w / 2), (d / 2, -w / 2 + e), (d / 2, w / 2 - e), (d / 2 - e, w / 2), (-d / 2, w / 2)], close=full)


def disc(r, d, seg=40):
    """A round plate facing +Z."""
    return vm.moved(vm.lathe([(r * .985, -d / 2), (r, -d / 4), (r, d / 4), (r * .97, d / 2)], seg), rot(x=90))


ROMAN = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def numeral(text, high, thick=.006, stroke=.13):
    """A Roman numeral of bars facing +Z, its middle at the origin."""
    wide = {"I": .30, "V": .72, "X": .72}
    total = sum(wide[c] for c in text)
    x, bits = -total / 2, []
    for c in text:
        m = x + wide[c] / 2
        bars = {"I": [((m, -.5), (m, .5), 1)], "V": [((m - .27, .5), (m, -.5), 1.15), ((m + .27, .5), (m, -.5), .6)], "X": [((m - .26, .5), (m + .26, -.5), 1.15), ((m + .26, .5), (m - .26, -.5), .6)]}[c]
        for a, b, s in bars:
            a, b = Vector((*a, 0)) * high, Vector((*b, 0)) * high
            d = b - a
            bits.append(vm.moved(k.bar(stroke * s * high, d.length, thick), Matrix.Translation((a + b) / 2) @ rot(z=math.degrees(math.atan2(d.y, d.x)) - 90)))
        x += wide[c]
    return vm.merge(*bits)


def hand(ln, w, thick=.010, kind=0):
    """A clock hand growing along +Y from its hub."""
    if kind == 0:     # a spade
        o = [(w * .35, 0), (w * .22, ln * .60), (w, ln * .70), (w * .75, ln * .80), (0, ln)]
    else:             # a sword
        o = [(w * .5, 0), (w * .35, ln * .10), (w, ln * .30), (0, ln)]
    o = o + [(-x, y) for x, y in o[::-1] if x > 0]
    return k.plate(o, thick, .002)


def on_cloak(cl, x, y, off=.010):
    """Where a flat picture lies on a _court.Cloak: x across and y up from the
    middle of the back, in meters. For vm.deform()."""
    top, length, w0, w1 = cl.v[0], cl.v[1], cl.v[2], cl.v[3]
    t = (top - y) / length
    return cl.at(x / lerp(w0, w1, max(t, 0) ** .75), t, off, False)


def laid(bm, cl, y0, off=.010, cut=.05):
    """`bm`, drawn flat facing +Z, laid on the back of a cloak round height y0
    (mirrored, so it reads right from behind)."""
    for _ in range(2):
        long = [e for e in bm.edges if e.calc_length() > cut]
        if long:
            bmesh.ops.subdivide_edges(bm, edges=long, cuts=1)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    vm.deform(bm, lambda v: on_cloak(cl, -v.x, y0 + v.y, off + v.z))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def tris(b):
    return sum(len(f.verts) - 2 for p in b.pieces for f in p["bm"].faces)


__all__ = [n for n in dir() if not n.startswith("__")]
