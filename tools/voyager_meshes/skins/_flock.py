"""Crows and coats of ragged feathers (Murder Of Crows)."""

import math
import random

import vm
from skins._court import sheet
from skins._spirit import flat
from skinkit import rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr

BLACK, SHEEN, RIME, HORN = "1E1D24", "4C485C", "DDE6F2", "6E675E"


def tint(low, high, edge, long, rim=.80):
    """A ragged feather's paint: dark root, paler middle, a cold white tip."""
    a, b, c = rgb(low), rgb(high), rgb(edge)

    def at(co):
        t = min(max(-co[1] / long, 0), 1)
        p = [lerp(x, y, smoothstep(.0, rim, t)) for x, y in zip(a, b)]
        q = smoothstep(rim, 1.0, t)
        return tuple(lerp(x, y, q) for x, y in zip(p, c))
    return at


def feather(long, wide, rng=None, thick=.007):
    """One coat feather hanging down -Y with its face to +Z, torn when `rng` is
    given: 20 triangles."""
    cut = (rng.uniform(-.12, .12), rng.uniform(-.10, .10)) if rng else (0, 0)
    rows = [(0, .34, 0), (.45, 1.0, .010), (.80, .80 + cut[0], .004), (1.0 + cut[1], .10, -.018)]
    g = [[Vector((u * wide * w / 2 + (cut[0] * .06 if t > .5 else 0), -long * t, z - .014 * abs(u))) for t, w, z in rows] for u in (-1, 0, 1)]
    return sheet(g, thick)


class Coat:
    """A coat of feathers round the body: at(deg, t), deg 0 in front and 90 on
    the left, t 0 at the shoulders to 1 at the hem."""

    def __init__(self, top, hem, rows=((.20, .165), (.30, .235), (.36, .30), (.40, .35)), cz=-.03):
        self.top, self.hem, self.rows, self.cz = top, hem, rows, cz

    def r(self, t):
        q = min(max(t, 0), 1) * (len(self.rows) - 1)
        i = min(int(q), len(self.rows) - 2)
        return tuple(lerp(a, c, q - i) for a, c in zip(self.rows[i], self.rows[i + 1]))

    def at(self, deg, t, off=0.0):
        rx, rz = self.r(t)
        a = math.radians(deg)
        return Vector((math.sin(a) * (rx + off), lerp(self.top, self.hem, t), self.cz + math.cos(a) * (rz + off)))

    def hang(self, deg, t, flare=14, off=.012, spin=0):
        return tr(*self.at(deg, t, off)) @ rot(y=deg) @ rot(x=-flare, z=spin)

    def cloth(self, d0, d1, t0=0.0, t1=1.0, cols=10, rows=5, off=0.0, ragged=0.0, thick=.010):
        g = []
        for i in range(cols + 1):
            end = t1 - ragged * (.5 + .5 * math.sin(i * 2.3))
            g.append([self.at(lerp(d0, d1, i / cols), lerp(t0, end, j / rows), off) for j in range(rows + 1)])
        return sheet(g, thick)

    def feathers(self, put_at, d0, d1, ts, step, long, wide, paint, seed=1, flare=(10, 20)):
        """Rows of feathers. put_at(t) gives the pen for a row; `long` and
        `wide` are (at the top, at the hem)."""
        rng = random.Random(seed)
        for j, t in enumerate(ts):
            n = max(1, round(abs(d1 - d0) / lerp(step[0], step[1], t)))
            for i in range(n):
                d = lerp(d0, d1, (i + (.5 if j % 2 else .28) + rng.uniform(-.1, .1)) / n)
                ln = lerp(*long, t) * rng.uniform(.88, 1.14)
                put_at(t)(feather(ln, lerp(*wide, t), rng), paint(ln), self.hang(d, t, rng.uniform(*flare), .014 + .006 * (i % 2), rng.uniform(-7, 7)))


def crow_head(put, m, size=1.0, eyes="FFFFFFg", beak=HORN):
    """A crow's head that looks along +Z."""
    m = m @ scl(size, size, size)
    put(vm.ellipsoid(.034, .032, .040, 8, 6), BLACK, m)
    put(vm.moved(vm.lathe([(.019, 0), (.016, .026), (.002, .078)], 6), scl(.8, 1, 1.1)), beak, m @ tr(0, -.006, .026) @ rot(x=98))
    for side in (-1, 1):
        put(vm.ellipsoid(.0095, .0095, .0075, 5, 4), eyes, m @ tr(.0255 * side, .008, .020))


def crow(put, m=None, size=1.0, eyes="FFFFFFg", folded=False):
    """A whole crow looking along +Z, without its open wings."""
    m = (m if m is not None else tr()) @ scl(size, size, size)
    put(vm.tube([(0, .004, -.110), (0, 0, -.050), (0, .002, .020), (0, .022, .072), (0, .040, .095)], .04, 7, [.012, .044, .052, .038, .026]), BLACK, m)
    crow_head(put, m @ tr(0, .050, .108), 1.0, eyes)
    for d in (-16, 0, 16):
        put(feather(.115, .042), tint(BLACK, SHEEN, RIME, .115), m @ tr(0, .004, -.090) @ rot(y=d) @ rot(x=90))
    if folded:
        for side in (-1, 1):
            put(feather(.170, .066), tint(BLACK, SHEEN, RIME, .170), m @ tr(.040 * side, .024, .050) @ rot(x=84) @ rot(y=52 * side))


def crow_wing(put, side, size=1.0, lift=18):
    """An open wing from its own root: an arm and six fingers."""
    m = rot(z=side * lift) @ scl(size, size, size)
    put(vm.tube([(0, 0, .02), (.070 * side, .012, .038), (.150 * side, .004, .020)], .012, 5, [.017, .015, .007]), BLACK, m)
    for i in range(6):
        t = i / 5
        ln = lerp(.105, .165, t)
        put(feather(ln, .052), tint(BLACK, SHEEN, RIME, ln, .56), m @ tr(lerp(.018, .150, t) * side, .003 * (i % 2), lerp(.026, .022, t)) @ rot(y=-side * lerp(2, 62, t)) @ rot(x=90))
