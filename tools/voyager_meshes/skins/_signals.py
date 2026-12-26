"""Shapes shared by the Signals Flagships: round letters, screens, satellites,
orbits, capes and paint helpers. Everything faces +Z unless it says otherwise."""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def mix(a, c, t):
    a, c = (rgb(q) if isinstance(q, str) else q for q in (a, c))
    return tuple(p * (1 - t) + q * t for p, q in zip(a, c))


def fade(low, high, y0, y1, axis=1):
    return lambda co: mix(low, high, smoothstep(y0, y1, co[axis]))


def swaps(rows, f):
    """{old paint: (form 1, form 2, form 3)} -> the rows of one form."""
    return {a: to[f] for a, to in rows.items()}


def circle(r, n, z=0.0, a0=0.0, a1=360.0):
    """Points round the Z axis, clockwise from the top."""
    full = a1 - a0 >= 360
    return [Vector((math.sin(math.radians(lerp(a0, a1, i / n))) * r, math.cos(math.radians(lerp(a0, a1, i / n))) * r, z)) for i in range(n if full else n + 1)]


def hoop(r, w, d=None, n=32, a0=0.0, a1=360.0):
    """A ring round Z with a six-sided section, `w` across and `d` deep."""
    d = d or w
    return k.sweep(circle(r, n, 0, a0, a1), (0, 0, 1), k.ring_pts(d / 2, w / 2, 6), close=a1 - a0 >= 360)


def flat_hoop(r, w, n=32):
    """The same lying flat, round Y."""
    return vm.moved(hoop(r, w, None, n), rot(x=90))


def glyph(r, seed, w=.12, n=18, sides=4):
    """A round letter: a ring drawn with a brush, thick and thin, with a few
    curls and blots. `w` is the brush against the radius."""
    q = random.Random(seed)
    at = [q.uniform(0, 360) for _ in range(3)]
    size = [q.uniform(.5, 1.5) for _ in range(3)]

    def brush(a):
        return w * r * (.45 + sum(s * max(0.0, math.cos(math.radians(a - b))) ** 10 for s, b in zip(size, at)))
    line = [Vector((p.x, p.y, 0)) * (1 + .05 * math.sin(3 * i + seed)) for i, p in enumerate(circle(r, n))]
    line.append(line[0].copy())
    parts = [vm.tube(line, .01, sides, [brush(360 * i / n) for i in range(n + 1)])]
    for b, s in zip(at, size):
        out = 1 if q.random() < .6 else -1
        turn = q.choice((-1, 1))
        a = math.radians(b)
        pts = []
        for j in range(4):
            t = j / 3
            d = a + turn * t * t * .75
            pts.append(Vector((math.sin(d), math.cos(d), 0)) * r * (1 + out * .40 * t))
        parts.append(vm.tube(pts, .01, sides, [w * r * s * (1 - .85 * j / 3) for j in range(4)]))
    if r > .05:
        for _ in range(2):
            d, m = math.radians(q.uniform(0, 360)), q.uniform(1.30, 1.45)
            parts.append(vm.ellipsoid(w * r * .7, w * r * .7, w * r * .5, 6, 4))
            vm.moved(parts[-1], tr(math.sin(d) * r * m, math.cos(d) * r * m, 0))
    return vm.merge(*parts)


def sat(pen, m, s=1.0, body="E9EDF4", gold="E8B04A", wing="1D3F8F", lamp="team", rich=True):
    """A small satellite: a foil box, two solar wings along X, a dish on +Y and
    a lamp underneath. About .30 wide at size 1."""
    m = m @ vm.scl(s, s, s)
    pen.add(k.block(.062, .076, .062, .008), gold + "m", m, flat=True)
    pen.add(k.bar(.066, .018, .066), body + "n", m @ tr(0, .014, 0), flat=True)
    for e in (-1, 1):
        pen.add(k.bar(.030, .010, .010), body + "n", m @ tr(.045 * e, 0, 0), flat=True)
        pen.add(k.block(.092, .074, .010, .003), wing, m @ tr(.106 * e, 0, 0) @ rot(x=-24), flat=True)
        if rich:
            pen.add(k.bar(.096, .006, .014), body + "n", m @ tr(.106 * e, 0, 0) @ rot(x=-24), flat=True)
            pen.add(k.bar(.006, .078, .014), body + "n", m @ tr(.106 * e, 0, 0) @ rot(x=-24), flat=True)
    pen.add(vm.lathe([(.006, .036), (.012, .054), (.034, .070), (.030, .070), (.0, .058)], 10, False, False), body, m)
    pen.add(vm.ellipsoid(.016, .012, .016, 8, 4), lamp, m @ tr(0, -.044, 0))


def screen(pen, m, w, h, shell, face, line, deep=.05, dark="0A1512", rows=(), wave=None, bezel=.018):
    """A picture tube in a rounded case. `rows` are lit lines (x, y, length) and
    `wave` a curve f(x -1..1) -> -1..1 drawn across it."""
    pen.add(k.block(w, h, deep, .012), shell, m, flat=True)
    pen.add(k.block(w - bezel * 2, h - bezel * 2, .010, .004), dark + "n", m @ tr(0, 0, deep / 2 + .002), flat=True)
    z = deep / 2 + .009
    iw, ih = w - bezel * 2, h - bezel * 2
    for x, y, ln in rows:
        pen.add(k.bar(ln * iw, .0075, .003), line, m @ tr(x * iw, y * ih, z), flat=True)
    if wave:
        pts = [Vector((u * iw * .44, wave(u) * ih * .36, z)) for u in [i / 9 * 2 - 1 for i in range(19)] if u <= 1.0001]
        pen.add(vm.tube(pts, .0042, 4), line, m)


def globe(r, land, sea, seed=1, segs=20, rings=12, size=2.6, level=.05):
    """(bmesh, paint) of a little world with continents."""
    def paint(co):
        d = Vector(co).normalized()
        return mix(sea, land, smoothstep(level - .05, level + .05, continent(d.x * size, d.y * size, d.z * size, seed)))
    return vm.ellipsoid(r, r, r, segs, rings), paint


def continent(x, y, z=0.0, seed=0):
    """Smooth noise about -1..1: over 0 is land."""
    s = seed * 1.7
    return (math.sin(x * 1.7 + s) * math.cos(y * 1.3 - s * .6) + .6 * math.sin(y * 2.9 + x * 1.1 + s * 2) * math.cos(z * 2.3 + s) + .45 * math.sin(x * 4.1 - y * 3.3 + z * 2.0 + s * 3) + .3 * math.sin(z * 5.1 + y * 4.7 - s)) / 1.7


class Cape:
    """A cape from the shoulders in torso coordinates: at(u, t, lift), u -1..1
    across and t 0..1 down, hung on two pivots (`top` and `low`)."""

    def __init__(self, s, top, low, y=.70, long=1.30, w0=.21, w1=.42, z0=-.15, z1=-.46, folds=3.0, deep=.022, hem=None):
        self.s, self.hem = s, hem
        self.v = (y, long, w0, w1, z0, z1, folds, deep)
        b = s.b
        here = b.mat(top).inverted() @ b.mat("torso")
        joint = (b.mat("torso").inverted() @ b.mat(low)).to_translation().y
        hi, lo = b.bone(top), b.bone(low)
        y0 = (here @ Vector((0, joint, 0))).y

        def rule(co):
            t = smoothstep(y0 + .22, y0 - .22, co[1])
            return {hi: 1 - t, lo: t}
        self.pen = s.on(top, rule, like="torso")

    def at(self, u, t, lift=0.0):
        y, long, w0, w1, z0, z1, folds, deep = self.v
        if self.hem:
            t = t * (1 - self.hem(u) * t * t)

        def p(u_, t_):
            w = lerp(w0, w1, max(t_, 0) ** .7)
            wave = math.cos(u_ * math.pi * folds) * deep * smoothstep(.05, .7, t_)
            curl = .075 * u_ * u_ * (1 + .5 * t_)
            return Vector((u_ * w, y - long * t_ - .025 * u_ * u_ * (1 - t_), lerp(z0, z1, t_ ** 1.15) - .03 * math.sin(math.pi * min(t_ * 2.2, 1)) + curl - wave))
        q = p(u, t)
        if lift:
            n = (p(u + .02, t) - p(u - .02, t)).cross(p(u, t + .01) - p(u, max(t - .01, 0))).normalized()
            q = q + (n if n.z < 0 else -n) * lift
        return q

    def normal(self, u, t):
        return (self.at(u, t, .01) - self.at(u, t)).normalized()

    def cloth(self, out, lining, edge=None, nx=24, ny=12, thick=.012, bead=.008):
        a, c = k.shell([[self.at(i / nx * 2 - 1, j / ny) for j in range(ny + 1)] for i in range(nx + 1)], thick)
        self.pen.add(a, out)
        self.pen.add(c, lining)
        if edge:
            line = [self.at(-1, j / 8) for j in range(8)] + [self.at(i / nx * 2 - 1, 1) for i in range(nx + 1)] + [self.at(1, 1 - j / 8) for j in range(1, 9)]
            self.pen.add(vm.tube(line, bead, 5), edge)

    def strip(self, t, color, w=.034, reach=.86, n=18, lift=.010, thick=.012):
        us = [lerp(-reach, reach, i / n) for i in range(n + 1)]
        self.pen.add(vm.ribbon([self.at(u, t, lift) for u in us], [self.normal(u, t) for u in us], w, thick), color)

    def line(self, pts, color, w=.012, lift=.007, thick=.008):
        """A stripe through (u, t) points."""
        self.pen.add(vm.ribbon([self.at(u, t, lift) for u, t in pts], [self.normal(u, t) for u, t in pts], w, thick), color)

    def ring(self, u, t, r, color, w=.010, n=20, a0=0.0, a1=360.0, lift=.007):
        """A circle sewn on at (u, t), `r` meters wide."""
        y, long = self.v[0], self.v[1]
        out = []
        for i in range(n + 1):
            a = math.radians(lerp(a0, a1, i / n))
            tt = t - math.cos(a) * r / long
            half = lerp(self.v[2], self.v[3], max(tt, 0) ** .7)
            out.append((u + math.sin(a) * r / half, tt))
        self.line(out, color, w, lift)

    def spot(self, u, t, lift=.010):
        """The place at (u, t) for a piece built facing +Z."""
        return k.place(self.at(u, t, lift), self.normal(u, t))


def tint(s, color, only=("tint", "core")):
    """Turns the Voyager's own lit parts to a fixed glow, for s.body(change=)."""
    def change(p):
        if p["role"] in only:
            p["role"] = "glow:" + color
    return change


def count(b):
    return sum(sum(len(f.verts) - 2 for f in p["bm"].faces) for p in b.pieces)


def trim(b, most=24600, small=70, floor=.30):
    """Under `most` triangles: large smooth pieces give up the same share."""
    from skins import _desert
    n = count(b)
    if n > most:
        for _ in range(3):
            _desert.slim(b, most, small, floor)
            if count(b) <= most:
                break
    print("built from %d to %d triangles, %d surfaces" % (n, count(b), len({p["role"] for p in b.pieces})))


def coat(s, body, y0, y1, color, lining, edge, collar=.745, v=.46, thick=.012, seam=14, segs=20):
    """A closed jacket on the torso over `body` (o6kit.Skin): open in a V down
    to height `v`, with a hem at y0 and shoulders at y1."""
    pen = s.on("torso")

    def top(a):
        a = (a + 180) % 360 - 180
        return lerp(v, y1, smoothstep(2, 30, abs(a)))
    grid = [[body.around(360 / segs * i, lerp(y0, top(360 / segs * i), j / 7))[0] for j in range(8)] for i in range(segs + 1)]
    out, inside = k.shell(grid, thick)
    pen.add(out, color)
    pen.add(inside, lining + "n")
    if edge:
        pen.add(vm.tube([g[0] for g in grid], .0065, 5), edge)
        line = [body.around(seam, lerp(y0, v - .01, i / 6), .004) for i in range(7)]
        pen.add(vm.ribbon([p for p, _ in line], [n for _, n in line], .008, .006), edge)
    return pen


def lapels(pen, body, color, edge, v=.46, y1=.690, wide=1.0, lift=.016):
    """Two lapels folded back from a V."""
    for q in (-1, 1):
        ys = [lerp(v - .02, y1, i / 5) for i in range(6)]
        inner = [q * a for a in (2, 9, 14, 18, 22, 30)]
        outer = [q * a * wide for a in (8, 26, 36, 38, 38, 42)]
        out, inside = body.sheet(inner, outer, ys, lift, .012, 4)
        pen.add(vm.merge(out, inside), color)
        if edge:
            pen.add(vm.tube([body.around(a, y, lift + .004)[0] for a, y in zip(outer, ys)], .005, 4), edge)


def stud(pen, m, r, color):
    """A button or knob facing +Z."""
    pen.add(vm.moved(vm.lathe([(r, -.004), (r, .006), (r * .7, .011)], 8, False, True), rot(x=90)), color, m)
