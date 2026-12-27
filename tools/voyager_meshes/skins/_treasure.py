"""Shapes shared by Compactor's higher tier skins: planks, iron straps, coins
in heaps, cut gems and boxes with a real opening in front."""

import math
import random

import vm
from skins import _islands as isle
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

GOLDS = ("FFC93C", "F2A92A", "FFDD6E", "D98E1F")


def heap(wide, deep, high, n, seed=1, r=.045, floor=0.0, thick=.012, segs=8, power=1.6):
    """Coins lying on a mound: [(mesh, color)], one mesh a tone."""
    rnd, groups = random.Random(seed), {}
    for i in range(n):
        a, q = rnd.uniform(0, 2 * math.pi), math.sqrt(rnd.random())
        x, z = math.cos(a) * q, math.sin(a) * q
        y = floor + high * (1 - q ** power)
        lean = high / max(wide, .01) * 62 * q
        m = tr(x * wide, y, z * deep) @ rot(x=lean * math.sin(a) + rnd.uniform(-22, 22), z=-lean * math.cos(a) + rnd.uniform(-22, 22)) @ rot(y=rnd.uniform(0, 360))
        groups.setdefault(GOLDS[rnd.randrange(4)], []).append(vm.moved(isle.coin(r * rnd.uniform(.85, 1.15), thick, segs), m))
    return [(vm.merge(*v), c) for c, v in groups.items()]


def mound(wide, deep, high, segs=16, power=1.6):
    """What the coins lie on."""
    return vm.loft([(-.01, wide, deep, 2.2)] + [(high * (1 - q ** power), wide * q, deep * q, 2.2) for q in (.85, .6, .35, .1)], segs, 0.0, 0.0)


def gem(r, h, segs=6):
    """A cut stone: a table on top, a point below."""
    return vm.lathe([(.001, -h * .62), (r, 0), (r * .62, h * .38)], segs)


def cup(r, h, segs=12):
    """A goblet standing on y 0."""
    from skinkit import turned
    return turned([(0, 0), (r * .72, 0), (r * .70, h * .06), (r * .16, h * .16), (r * .13, h * .30), (r * .24, h * .36), (r * .14, h * .42), (r * .62, h * .52), (r * .95, h * .74), (r, h), (r * .90, h), (r * .82, h * .76), (0, h * .60)], segs)


def crown(r, h, points=5):
    """A crown standing on y 0: a band with points and a ball on each."""
    bms = [vm.band(0, h * .42, r, r, 2.0, r * .10, points * 4)]
    for i in range(points):
        m = rot(y=360 / points * i) @ tr(0, h * .40, r * .95)
        bms.append(vm.moved(vm.slab([(-r * .42, 0), (r * .42, 0), (0, h * .52)], r * .10, .002, 1), m))
        bms.append(vm.moved(vm.ellipsoid(r * .12, r * .12, r * .12, 6, 4), m @ tr(0, h * .56, 0)))
    return vm.merge(*bms)


def strap(pen, path, wide, thick, color, metal=True, local=None):
    """A flat band of metal bent along `path` (its width along X)."""
    pts = [Vector(p) for p in path]
    rows = []
    for x in (-wide / 2, wide / 2):
        rows.append([(p.x + x, p.y, p.z) for p in pts])
    out, back = k.shell(rows, thick)
    isle.plain(pen, vm.merge(out, back), color, local, True, metal=metal, ink=True)
