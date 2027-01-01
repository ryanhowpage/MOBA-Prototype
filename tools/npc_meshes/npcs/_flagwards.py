"""Shared by the wards of the second Flagship set: a choice of stands, a head
that leans back by itself, and the small shapes most of them use.

A ward here is stand(...), which gives it a hub, mast, tripod and the lit mast
band, and a Head with an eye(), a beacon() (the lit tip) and a back() light.
See _wards.py for what every ward has to keep.
"""

import math
import random

import vm
from vm import rot, scl, tr
from voyagers import o6kit as k

from npcs._shared import BRASS, DARK, PIT, STEEL, WHITE, Kit, dome, prism, spin
from npcs._wards import FOOT, UP, Leg, curve, horn, knuckle, lens, ring, spike, star4

GOLD, WOOD, BARK, ICE = "E3B04B", "A8703F", "6A4630", "BFE6F8"


# ------------------------------------------------------------ small shapes

def ball(x, y=None, z=None, segs=10, rings=7):
    return vm.ellipsoid(x, y or x, z or x, segs, rings)


def disc(r, depth, segs=16, back=None):
    """A round plate from z 0 to `depth`, facing +Z; `back` its rear radius."""
    return vm.moved(vm.loft([(0, back or r, back or r, 2.0), (depth, r, r, 2.0)], segs, 0, 0), rot(x=90))


def hoop(r, w, segs=18, sides=5):
    """A ring facing +Z."""
    return vm.moved(vm.torus(r, w, segs, sides), rot(x=90))


def ngon(n, r, phase=0.0, sx=1.0, sy=1.0):
    """Corners of a regular shape, counter-clockwise, the first one on top."""
    return [(-math.sin(2 * math.pi * (i / n) + math.radians(phase)) * r * sx, math.cos(2 * math.pi * (i / n) + math.radians(phase)) * r * sy) for i in range(n)]


def starry(points, r, inner, depth):
    """A flat star with `points` tips, facing +Z."""
    n = points * 2
    return vm.slab([(-math.sin(2 * math.pi * i / n) * (inner if i % 2 else r), math.cos(2 * math.pi * i / n) * (inner if i % 2 else r)) for i in range(n)], depth, 0, 1)


def feather(w, l, depth=.012):
    """A round-tipped blade standing on the origin."""
    return vm.slab([(-w * .22, 0), (w * .22, 0), (w * .5, l * .55), (w * .34, l * .88), (0, l), (-w * .34, l * .88), (-w * .5, l * .55)], depth, 0, 1)


def moon(r, inner, shift, depth, n=14):
    """A crescent open toward +X."""
    a0 = math.acos(max(-1, min(1, (r * r + shift * shift - inner * inner) / (2 * r * shift))))
    out = [(r * math.cos(a), r * math.sin(a)) for a in (vm.lerp(a0, 2 * math.pi - a0, i / n) for i in range(n + 1))]
    tip = math.atan2(out[0][1], out[0][0] - shift)
    back = [(shift + inner * math.cos(a), inner * math.sin(a)) for a in (vm.lerp(2 * math.pi - tip, tip, i / n) for i in range(1, n))]
    return vm.slab(out + back, depth, 0, 1)


def mirrored(points, s):
    """A slab outline for side `s`, still counter-clockwise."""
    return [(x * s, y) for x, y in (points if s > 0 else points[::-1])]


def bend(points, s):
    """Tube points for side `s`."""
    return [(p[0] * s, p[1], p[2]) for p in points]


def gem(length, r, sides=5):
    """A light k.crystal, for wards that carry a crowd of them."""
    return vm.moved(vm.lathe([(r * .7, 0), (r, length * .2), (r * .72, length * .62), (.001, length)], sides), rot(x=90))


def rock(rx, ry, rz, seed=1, n=16):
    """A faceted boulder."""
    r = random.Random(seed)
    pts = []
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        q = math.sqrt(1 - y * y)
        j = r.uniform(.86, 1.08)
        pts.append((rx * q * math.cos(a) * j, ry * y * j, rz * q * math.sin(a) * j))
    return k.shard(pts, .005)


# ---------------------------------------------------------------- the head

class Head(Kit):
    """The sweeping node. Everything on it leans back with UP, so the match
    camera sees the lens."""

    def __init__(self, b, lean=UP):
        super().__init__(b, "Head")
        self.lean = lean

    def __call__(self, bm, c, m=None, *a, **kw):
        super().__call__(bm, c, self.lean @ (m or tr()), *a, **kw)

    def lit(self, bm, part, m=None, **kw):
        super().lit(bm, part, self.lean @ (m or tr()), **kw)

    def cut(self, bm, c, m=None, **kw):
        """A hard-edged piece."""
        self(bm, c, m, flat=True, **kw)

    def eye(self, rim, z=.106, y=0.0, r=.060, w=.012):
        lens(self, rim, r, (0, y, z), w, lean=tr())

    def beacon(self, c, y=.300, x=0.0, z=-.050, base=.110, r=.010):
        """The lit tip on its stalk."""
        self(vm.cylinder(r, r * .7, y - base, 6), c, tr(x, base, z), ao=False)
        self.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tr(x, y + .014, z))

    def back(self, z=-.150, y=-.030, w=.085):
        self.lit(k.bar(w, .018, .012), "Tip", tr(0, y, z), flat=True)

    def wing(self, c, s, at, n=5, l=.17, w=.050, a0=30, a1=100, tip=None, turn=20, depth=.012):
        """A fan of feathers on side `s` from the point `at`, a0 to a1 degrees
        from straight up."""
        m = tr(at[0] * s, at[1], at[2]) @ rot(y=turn * s)
        for i in range(n):
            t = i / max(1, n - 1)
            f = m @ tr(0, 0, -.006 * i) @ rot(z=-vm.lerp(a0, a1, t) * s)
            q = l * (1 - .38 * t)
            self.cut(feather(w, q, depth), c, f, ao=False)
            if tip:
                self.cut(feather(w * .62, q * .34, depth * 1.3), tip, f @ tr(0, q * .66, 0), ao=False)


# --------------------------------------------------------------- the stand

def stand(b, main, dark, trim, hub="ring", mast="post", leg="strut", foot="pad"):
    """Hub, mast and tripod, each from the lists below; returns the root kit."""
    r = Kit(b)
    HUBS[hub](r, main, dark, trim)
    MASTS[mast](r, main, dark, trim)
    r.lit(vm.band(.728, .746, .056, .056, 2, .018, 12), "Tip")
    r(vm.lathe([(.036, .752), (.074, .780), (.074, .802), (.040, .822)], 12), trim)
    for g in (Leg(b, "Leg%d" % i) for i in range(3)):
        knuckle(g, dark)
        LEGS[leg](g, main, dark, trim)
        FEET[foot](g, main, dark, trim)
    return r


def _ring(r, main, dark, trim):
    r(vm.lathe([(.050, .285), (.096, .302), (.108, .330), (.100, .392), (.078, .414), (.050, .420)], 12), main)
    r(vm.band(.336, .364, .116, .116, 2, .014, 12), trim)


def _drum(r, main, dark, trim):
    r(vm.cylinder(.104, .104, .110, 14, .010), main, tr(0, .295, 0))
    for y in (.300, .384):
        r(vm.band(y, y + .018, .112, .112, 2, .014, 14), trim)


def _block(r, main, dark, trim):
    r(k.block(.200, .050, .200, .010), dark, tr(0, .318, 0), flat=True)
    r(k.block(.160, .040, .160, .008), main, tr(0, .364, 0), flat=True)
    r(k.block(.120, .034, .120, .007), trim, tr(0, .400, 0), flat=True)


def _rock(r, main, dark, trim):
    r(rock(.128, .078, .124, 4, 18), dark, tr(0, .345, 0), flat=True)
    for a, s in ((40, .046), (160, .054), (280, .040)):
        r(rock(s, s * .8, s, int(a), 10), main, rot(y=a) @ tr(0, .396, .072), flat=True)


def _cloud(r, main, dark, trim):
    r(ball(.100, .056, .100), dark, tr(0, .340, 0))
    for i, m in enumerate(spin(6)):
        r(ball(.056 if i % 2 else .046, .044, .050, 7, 5), main, m @ tr(0, .356, .074))


def _cog(r, main, dark, trim):
    r(k.gear(.122, .050, 8, .040, .020), trim, tr(0, .345, 0) @ rot(x=90), flat=True)
    r(vm.cylinder(.078, .078, .096, 12, .008), dark, tr(0, .300, 0))
    r(vm.cylinder(.056, .050, .030, 12), main, tr(0, .394, 0))


def _leaves(r, main, dark, trim):
    r(ball(.080, .056, .080), dark, tr(0, .350, 0))
    for i, m in enumerate(spin(7)):
        r(feather(.074, .110, .012), main if i % 2 else trim, m @ tr(0, .340, .050) @ rot(x=52), flat=True, ao=False)


def _tub(r, main, dark, trim):
    r(vm.lathe([(.086, .290), (.112, .350), (.104, .412), (.070, .414)], 14), main)
    for y, w in ((.310, .100), (.382, .116)):
        r(vm.band(y, y + .018, w, w, 2, .014, 14), trim)
    for m in spin(7, 12):
        r.mark(k.bar(.005, .050, .006), dark, m @ tr(0, .354, .110), ao=False)


def _ice(r, main, dark, trim):
    r(vm.lathe([(.050, .290), (.100, .312), (.096, .380), (.050, .410)], 8), dark, flat=True)
    for i, m in enumerate(spin(6, 15)):
        r(k.crystal(.120 if i % 2 else .086, .024, 5), main if i % 2 else trim, m @ tr(0, .350, .040) @ rot(x=-24), flat=True, ao=False)


HUBS = {"ring": _ring, "drum": _drum, "block": _block, "rock": _rock, "cloud": _cloud, "cog": _cog, "leaves": _leaves, "tub": _tub, "ice": _ice}


def _post(r, main, dark, trim):
    r(vm.cylinder(.042, .036, .400, 10), dark, tr(0, .405, 0))
    r(vm.band(.540, .600, .052, .050, 2, .016, 10), main)


def _cord(r, main, dark, trim):
    r(vm.cylinder(.038, .034, .400, 10), dark, tr(0, .405, 0))
    for i in range(6):
        r(vm.torus(.040, .011, 7, 4), main if i % 3 else trim, tr(0, .470 + i * .038, 0))


def _fluted(r, main, dark, trim):
    r(vm.cylinder(.044, .038, .400, 9), main, tr(0, .405, 0), flat=True)
    for y in (.424, .690):
        r(vm.torus(.052, .013, 12, 5), trim, tr(0, y, 0))


def _screw(r, main, dark, trim):
    r(vm.cylinder(.036, .034, .400, 8), dark, tr(0, .405, 0))
    pts = [(math.cos(a) * .040, .440 + .250 * i / 40, math.sin(a) * .040) for i, a in ((i, i * math.pi / 4) for i in range(41))]
    r(vm.tube(pts, .010, 4), main)


def _truss(r, main, dark, trim):
    for i in range(4):
        a, c = [(math.sin(math.radians(45 + 90 * j)) * .046, math.cos(math.radians(45 + 90 * j)) * .046) for j in (i, i + 1)]
        r(vm.tube([(a[0], .400, a[1]), (a[0], .800, a[1])], .009, 4), main)
        for j in range(3):
            y = .420 + j * .100
            e, f = (a, c) if (i + j) % 2 else (c, a)
            r(vm.tube([(e[0], y, e[1]), (f[0], y + .100, f[1])], .006, 4), trim)


def _trunk(r, main, dark, trim):
    r(vm.tube([(0, .400, 0), (.012, .520, .006), (-.010, .640, -.004), (0, .800, 0)], .040, 7, radii=[.054, .040, .036, .044]), main, flat=True)
    r(horn([(.010, .560, 0), (.050, .600, .010), (.066, .646, .012)], .014, .005, 5), main)
    r(ball(.026, .018, .022, 7, 5), trim, tr(.068, .652, .012))


def _crystal(r, main, dark, trim):
    r(k.crystal(.460, .048, 6), main, tr(0, .390, 0) @ rot(x=-90), flat=True)
    for a, l in ((30, .150), (160, .110), (270, .180)):
        r(k.crystal(l, .022, 5), trim, rot(y=a) @ tr(0, .410, .030) @ rot(x=-74), flat=True)


def _bamboo(r, main, dark, trim):
    for i in range(4):
        r(vm.cylinder(.036, .032, .092, 9), main, tr(0, .410 + i * .098, 0))
        r(vm.torus(.034, .009, 9, 4), trim, tr(0, .506 + i * .098, 0))


def _chain(r, main, dark, trim):
    r(vm.cylinder(.022, .022, .400, 6), dark, tr(0, .405, 0))
    for i in range(5):
        r(vm.moved(vm.torus(.034, .010, 8, 4), scl(1, 1, 1.25)), main if i % 2 else trim, tr(0, .458 + i * .060, 0) @ rot(y=90 * i) @ rot(x=90))


def _striped(r, main, dark, trim):
    for i in range(5):
        r(vm.cylinder(.056 - i * .003, .053 - i * .003, .066, 10), trim if i % 2 else main, tr(0, .400 + i * .066, 0))


MASTS = {"post": _post, "cord": _cord, "fluted": _fluted, "screw": _screw, "truss": _truss, "trunk": _trunk, "crystal": _crystal, "bamboo": _bamboo,
         "chain": _chain, "striped": _striped}


def _strut(g, main, dark, trim):
    g(k.block(.054, .280, .044, .008, (1.15, 1.1)), main, tr(0, -.180, 0), flat=True)
    g(k.block(.068, .034, .056, .007), trim, tr(0, -.306, 0), flat=True)
    g(k.block(.040, .090, .034, .005), dark, tr(0, -.350, 0), flat=True)


def _rod(g, main, dark, trim):
    g(vm.tube([(0, -.380, 0), (0, -.020, 0)], .017, 7), main)
    for y in (-.130, -.270):
        g(ball(.028, .020, .028, 6, 4), trim, tr(0, y, 0))


def _twin(g, main, dark, trim):
    for s in (-1, 1):
        g(vm.tube([(.026 * s, -.030, 0), (.012 * s, -.380, 0)], .011, 5), main)
    for y in (-.130, -.250):
        g(k.block(.066, .024, .034, .005), trim, tr(0, y, 0), flat=True)


def _plank(g, main, dark, trim):
    g(k.block(.074, .370, .030, .005, (.8, 1)), main, tr(0, -.200, 0), flat=True)
    g.mark(k.bar(.005, .250, .034), dark, tr(.010, -.190, 0), ao=False)
    g(k.block(.082, .030, .042, .005), trim, tr(0, -.300, 0), flat=True)


def _beast(g, main, dark, trim):
    g(vm.loft([(-.030, .044, .046, 2.0), (-.140, .040, .046, 2.0), (-.250, .026, .028, 2.0), (-.385, .030, .032, 2.0)], 8, 0, 0), main)


def _root(g, main, dark, trim):
    g(vm.tube([(0, -.010, 0), (.014, -.130, .016), (-.010, -.260, -.010), (0, -.385, .010)], .030, 6, radii=[.034, .026, .024, .034]), main, flat=True)
    g(ball(.024, .016, .020, 6, 4), trim, tr(.022, -.170, .020))


def _shard(g, main, dark, trim):
    g(k.crystal(.375, .036, 5), main, tr(0, -.385, 0) @ rot(x=-90), flat=True)
    g(k.crystal(.130, .016, 5), trim, tr(.022, -.330, .008) @ rot(x=-80), flat=True)


def _wavy(g, main, dark, trim):
    g(vm.tube([(0, -.010, 0), (0, -.120, .026), (0, -.250, -.018), (0, -.385, .012)], .024, 7, radii=[.030, .028, .024, .028]), main)
    g(vm.torus(.032, .009, 9, 4), trim, tr(0, -.300, -.010))


LEGS = {"strut": _strut, "rod": _rod, "twin": _twin, "plank": _plank, "beast": _beast, "root": _root, "shard": _shard, "wavy": _wavy}


def _pad(g, main, dark, trim):
    g(k.block(.096, .034, .126, .010, (.7, .7)), dark, FOOT, flat=True)


def _claw(g, main, dark, trim):
    for a in (-32, 0, 32):
        g(vm.moved(vm.tube([(0, 0, 0), (0, .062, 0)], .017, 5), rot(x=90)), main, FOOT @ rot(y=a) @ tr(0, .002, .004), flat=True)
        g(vm.cylinder(.012, .001, .038, 4), trim, FOOT @ rot(y=a) @ tr(0, -.003, .068) @ rot(x=96), flat=True)


def _paw(g, main, dark, trim):
    g(ball(.050, .030, .060, 10, 6), main, FOOT @ tr(0, .004, .010))
    for x in (-.030, 0, .030):
        g(ball(.018, .020, .022, 6, 4), trim, FOOT @ tr(x, .000, .058 - abs(x) * .3))


def _hoof(g, main, dark, trim):
    g(vm.lathe([(.052, -.022), (.044, .014), (.030, .044)], 9), dark, FOOT @ tr(0, 0, .010))
    g(vm.torus(.036, .012, 8, 4), trim, FOOT @ tr(0, .044, .008))


def _ballfoot(g, main, dark, trim):
    g(ball(.040, .032, .040, 8, 5), trim, FOOT @ tr(0, .008, 0))


def _wheel(g, main, dark, trim):
    g(vm.moved(vm.cylinder(.044, .044, .034, 14), tr(-.017, 0, 0) @ rot(z=-90)), dark, FOOT @ tr(0, .022, 0), flat=True)
    g(vm.moved(vm.cylinder(.026, .026, .044, 10), tr(-.022, 0, 0) @ rot(z=-90)), trim, FOOT @ tr(0, .022, 0), flat=True)


def _boot(g, main, dark, trim):
    g(k.block(.062, .070, .066, .010), main, FOOT @ tr(0, .022, -.012), flat=True)
    g(k.block(.066, .038, .070, .010, (.9, .7)), main, FOOT @ tr(0, .004, .046), flat=True)
    g(k.block(.074, .014, .146, .004), dark, FOOT @ tr(0, -.018, .014), flat=True)


def _disc(g, main, dark, trim):
    g(vm.lathe([(.060, -.018), (.060, .000), (.040, .016), (.022, .030)], 12), trim, FOOT)


def _stone(g, main, dark, trim):
    g(rock(.058, .032, .066, 7, 12), main, FOOT @ tr(0, .004, .008), flat=True)


FEET = {"pad": _pad, "claw": _claw, "paw": _paw, "hoof": _hoof, "ball": _ballfoot, "wheel": _wheel, "boot": _boot, "disc": _disc, "stone": _stone}
