"""Drowned Admiral (Deep Space): Keel.

The captain, back from the sea floor. The peaked cap is gone for a crusted
bicorne (_hat) with a starfish for a cockade; a beard of nine tentacles hangs
from the sealed helmet in three bunches (_beard: right, middle, left), more
creep out from under the coat, coral has taken his left shoulder and barnacles
the armor. The grav anchor is his own, wrapped in one long tentacle.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import keel, o6kit as k

SKIN = ["1A7470", "2BA892", "58D6AE", "A8FFD6"]
SUCKER = "F2D9C8"
HAT, HAT_IN, GOLD = "1E3F63", "122840", "D8B65A"
CORAL = ["C22A48", "F0525A", "FF8E78", "FFD0B0"]


def arm_of_the_sea(s, node, pts, r0, r1, face, segs=6, per=3, first=.12, step=2, size=.60, last=.92):
    """One tentacle with pale suckers along the side that looks at `face`."""
    bm, paint, line, radii = sea.tentacle(pts, r0, r1, SKIN, segs, per)
    sea.put(s, node, bm, paint)
    cups = sea.suckers(line, radii, face, first, last, step, size, segs=6)
    if cups is not None:
        sea.put(s, node, cups, SUCKER, ink=False)


# ------------------------------------------------------------------ the hat

def brim(u, v, side):
    """A point of the turned-up brim: u from his right tip to his left, v from
    the head up to the edge, side 1 in front and -1 behind."""
    a = abs(u)
    x = .345 * math.sin(u * math.pi / 2)
    low = -.088 + .050 * a ** 2.2
    high = lerp(.185 if side > 0 else .205, -.020, smoothstep(.0, 1.0, a) ** .85) + .030 * math.exp(-((a - .42) / .16) ** 2)
    round_ = math.cos(u * math.pi / 2) ** .62
    z = side * round_ * (.165 + .030 * v - .020 * (1 - a) * v * v * 2)
    return Vector((x, lerp(low, high, v), z + side * .006))


def hat(s):
    n = 14
    for side in (1, -1):
        cols = [[brim(lerp(-1, 1, i / n) * side, j / 3, side) for j in range(4)] for i in range(n + 1)]
        out, lining = k.shell(cols, .014)
        sea.put(s, "_hat", out, lambda co: sea.blend(sea.rgb(HAT), sea.rgb("3C7088"), smoothstep(-.02, .17, co.y)))
        sea.put(s, "_hat", lining, HAT_IN, ink=False)
        sea.put(s, "_hat", vm.tube([c[-1] for c in cols], .0125, 5), GOLD, metal=True)
    sea.put(s, "_hat", vm.ellipsoid(.138, .150, .150, 14, 7), HAT, local=tr(0, -.060, 0))
    # The starfish that took the cockade's place, over his left eye.
    p = brim(.24, .52, 1)
    turn = tr(p.x, p.y, p.z + .012) @ rot(y=16, x=-6)
    bm, paint = sea.starfish(.082, ("FFC46A", "F2682E"), h=.32)
    sea.put(s, "_hat", bm, paint, local=turn @ tr(0, 0, .010) @ rot(z=14))
    # Weed hanging from the tips, barnacles along the brim.
    for q in (-1, 1):
        for dx, ln in ((0, .15), (-.030, .10)):
            x = (.338 + dx) * q
            sea.put(s, "_hat", vm.tube([(x, -.030, 0), (x + .014 * q, -.030 - ln * .5, .012), (x - .004 * q, -.030 - ln, -.004)], .010, 4, [.008, .013, .003]), "4C8A3C")
    for u, v, side, r in ((-.50, .30, 1, .026), (-.38, .16, 1, .019), (-.60, .12, 1, .016), (.62, .20, 1, .020), (-.30, .35, -1, .028), (-.14, .22, -1, .020), (.40, .30, -1, .024)):
        crust(s, "_hat", brim(u, v, side), Vector((u * .8, .1, side)), r)


def crust(s, node, p, n, r, sides=5):
    bm, paint = sea.barnacle(r, 1.0, sides)
    sea.put(s, node, bm, paint, local=k.place(p, n) @ rot(x=90))


# ------------------------------------------------------------------ the beard

def beard(s):
    # (root, how far down, sideways drift, curl of the tip, thickness)
    bunches = {
        0: ((-.034, .030, -.012, .36, -.10, -1, .030), (-.006, .000, .008, .47, -.045, -1, .034), (.026, .004, .014, .40, .012, 1, .028)),
        1: ((-.030, .000, .022, .43, -.022, -1, .031), (.004, .000, .034, .56, .006, 1, .037), (.036, .002, .020, .46, .030, 1, .030)),
        2: ((-.024, .004, .014, .41, -.012, -1, .028), (.008, .000, .008, .49, .050, 1, .034), (.036, .030, -.012, .37, .105, 1, .030)),
    }
    for i, rows in bunches.items():
        for x, y, z, ln, drift, way, r in rows:
            pts = [(x, y, z - .012), (x * 1.25 + drift * .20, y - .035, z + .050), (x * 1.4 + drift * .45, y - ln * .30, z + .078), (x * 1.4 + drift * .72 - .014 * way, y - ln * .62, z + .090),
                   (x * 1.4 + drift, y - ln * .88, z + .098), (x * 1.4 + drift + .034 * way, y - ln, z + .118), (x * 1.4 + drift + .072 * way, y - ln * .95, z + .138), (x * 1.4 + drift + .070 * way, y - ln * .87, z + .146)]
            arm_of_the_sea(s, "_beard[%d]" % i, pts, r, .0085, (-.55 * way, .1, 1), per=2, first=.20, step=2, size=.58)
    # Two lit eyes behind the mirrored visor.
    for q in (-1, 1):
        p, n = keel.HELM.around(23 * q, -.014, .0145)
        s.on("head").add(vm.ellipsoid(.027, .0125, .005, 10, 4), "8CFFE4g", local=k.place(p, n) @ rot(z=16 * q))


# ------------------------------------------------------------------ what grows on him

def growth(s):
    bm, paint = sea.coral((.185, .665, -.045), (.42, 1, -.34), .50, CORAL, seed=11, levels=3, r=.034)
    sea.put(s, "torso", bm, paint)
    rnd = random.Random(4)
    # Right pauldron, both cuffs, belt and boots.
    for deg, up, r in ((-150, 40, .030), (-128, 22, .024), (-108, 48, .034), (-84, 30, .022), (-66, 52, .028), (-40, 26, .020)):
        a, q = math.radians(deg), math.radians(up)
        d = Vector((math.cos(a) * math.cos(q), math.sin(q), -math.sin(a) * math.cos(q)))
        crust(s, "arm_r", Vector((d.x * .112, .052 + d.y * .103, d.z * .112)), d, r)
    for name, deg in (("arm_l", (34, 78)), ("arm_r", (-40, -84))):
        for i, g in enumerate(deg):
            a = math.radians(g)
            d = Vector((math.sin(a), 0, math.cos(a)))
            crust(s, name, d * .080 + Vector((0, -.455 - .035 * (i % 2), 0)), d, (.022, .016, .020)[i])
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        for g, y, r in ((38, -.70, .024),):
            a = math.radians(g * q)
            d = Vector((math.sin(a), 0, math.cos(a)))
            crust(s, name, Vector((d.x * .078, y, d.z * .084)), d, r)


def creepers(s):
    """Tentacles out from under the coat: two a side, two behind."""
    for name, rows in (("_coat_l", ((.10, .13, 24, 1), (.14, -.06, 80, -1))), ("_coat_r", ((-.10, .13, -24, -1), (-.14, -.06, -80, 1))),
                       ("_coat_b", ((-.09, -.09, 200, 1), (.09, -.09, 160, -1)))):
        for x, z, deg, way in rows:
            a = math.radians(deg)
            d, side = Vector((math.sin(a), 0, math.cos(a))), Vector((math.cos(a), 0, -math.sin(a))) * way
            o = Vector((x, 0, z))
            pts = [o + Vector((0, -.60, 0)), o + d * .050 + Vector((0, -.78, 0)), o + d * .095 + side * .02 + Vector((0, -.95, 0)), o + d * .160 + side * .050 + Vector((0, -1.075, 0)),
                   o + d * .225 + side * .100 + Vector((0, -1.09, 0)), o + d * .245 + side * .150 + Vector((0, -1.05, 0)), o + d * .215 + side * .160 + Vector((0, -1.005, 0))]
            arm_of_the_sea(s, name, pts, .042, .010, side + Vector((0, .6, 0)), per=2, first=.40, step=3, size=.62)


def anchor(s):
    # One tentacle climbs the shaft, clear of his grip, and lies over a fluke.
    pts = [Vector((.40, -.44, .050)), Vector((.36, -.53, .062)), Vector((.27, -.635, .072)), Vector((.15, -.60, .100))]
    for i in range(12):
        t = i / 11
        a = 2 * math.pi * 2.3 * t + .9
        r = lerp(.098, .078, t)
        pts.append(Vector((math.sin(a) * r, lerp(-.52, .04, t), math.cos(a) * r * .92)))
    bm, paint, line, radii = sea.tentacle(pts, .036, .013, SKIN, 6, 2)
    sea.put(s, "_anchor", bm, paint)
    cups = []
    for i in range(10, len(line) - 3, 2):
        d = (line[i + 1] - line[i - 1]).normalized()
        n = Vector((line[i].x, 0, line[i].z)).normalized()
        n = (n - d * n.dot(d) + Vector((0, -.55, 0))).normalized()
        r = radii[i] * .55
        cups.append(vm.moved(vm.lathe([(r, -r * .1), (r * .62, r * .42)], 6, False, True), k.place(line[i] + n * radii[i] * .9, n) @ rot(x=90)))
    sea.put(s, "_anchor", vm.merge(*cups), SUCKER, ink=False)
    for x, y, z, n, r in ((-.12, -.60, .050, (-.4, .5, 1), .028), (-.145, -.72, .045, (-.8, -.1, 1), .022), (.10, -.79, .050, (.4, -.6, 1), .024), (-.33, -.585, .040, (-.3, .2, 1), .024),
                          (.05, -.90, .080, (0, 0, 1), .026), (.12, -.62, -.050, (.4, .5, -1), .028), (-.05, -.90, -.080, (0, 0, -1), .024)):
        crust(s, "_anchor", Vector((x, y, z)), Vector(n), r)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["cap"] + list(range(16, 51)) + list(range(55, 64)) + list(range(116, 128)) + list(range(134, 141)) + [148, 149]
           + list(range(187, 194)) + list(range(196, 203)))
    # The chest panel stays, without the buttons the beard would cover.
    hat(s)
    beard(s)
    growth(s)
    creepers(s)
    anchor(s)
