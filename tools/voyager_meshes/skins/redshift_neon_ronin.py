"""Neon Ronin (Deep Space): Redshift.

A masterless sword in a city of signs. A wide straw hat of black lacquer
(_hat) with a neon tube under its brim and tassels (_cords), a half mask with
lit teeth, layered shoulder guards on the arms (_sode_l, _sode_r), a split
skirt of plates that follows the legs, and an empty sheath (_sheath): the
curved sword of light is already in her hand. The scarf is her own.
"""

import math

import vm
from skinkit import Skin, curve, turned
from skins import _court as c
from skins._court import blend
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BLACK, COAL, INDIGO, PLUM = "15131D", "262232", "2C2A5C", "4A1E5E"
PINK, TEAL = "FF2A8Ag", "3AF0E0g"
STEEL, STRAW = "B8BCCB", "3A3348"


def hat(s):
    pen = s.on("_hat")
    n, R = 36, .345
    prof = [(.0, .150), (.045, .143), (.100, .112), (.165, .066), (.235, .018), (.300, -.022), (R, -.044)]

    def at(i, j, off=0.0):
        r, y = prof[j]
        a = 2 * math.pi * i / n
        rib = .0045 if i % 3 == 0 else -.002
        # Bent a little over the shoulders, lifted over the eyes.
        sag = -.030 * math.sin(a) ** 2 * (r / R) ** 2 + .016 * math.cos(a) * (r / R) ** 2
        return Vector((math.sin(a) * r, y + sag + off + rib * min(1, r / .1), math.cos(a) * r))
    top = c._skin([[at(i, j) for i in range(n)] for j in range(1, 7)] + [[at(i, 6, -.014) for i in range(n)]] + [[at(i, j, -.016) for i in range(n)] for j in (5, 4, 3)])
    pen.add(top, lambda co: blend(BLACK, STRAW, .75 * abs(math.sin(math.hypot(co.x, co.z) * 90)) * smoothstep(.02, .10, math.hypot(co.x, co.z))))
    # Bamboo ribs, the binding rings, the lit tube below the rim.
    for i in range(0, n, 6):
        pen.add(vm.tube([at(i, j, .005) for j in range(1, 7)], .006, 4), INDIGO)
    for j, r in ((3, .006), (5, .006)):
        pen.add(vm.tube([at(i, j, .005) for i in range(n + 1)], r, 4), PLUM)
    pen.add(vm.tube([at(i, 6, -.006) for i in range(n + 1)], .010, 5), COAL)
    pen.add(vm.tube([at(i, 6, -.026) * 1.0 for i in range(n + 1)], .009, 5), PINK)
    pen.add(turned([(.050, .138), (.052, .150), (.030, .166), (0, .172)], 12), STEEL + "m")
    # A sign painted in light on the front: a circle with one stroke through it.
    face = [at(0, 4, .010)]
    m = tr(0, .052, .205) @ rot(x=-54)
    pen.add(vm.tube([Vector((math.cos(a) * .046, math.sin(a) * .046, 0)) for a in [math.radians(110 + 300 * i / 16) for i in range(17)]], .0065, 4, [.004 + .004 * math.sin(math.pi * i / 16) for i in range(17)]), TEAL, m)
    pen.add(vm.tube([(-.030, -.022, .004), (0, .004, .006), (.050, .040, .004)], .006, 4, [.003, .007, .002]), PINK, m)
    cord = s.on("_cords")
    for q in (-1, 1):
        o = Vector((q * .215, -.030, .060))
        cord.add(vm.tube([o, o + Vector((q * .008, -.09, .004)), o + Vector((0, -.19, 0))], .0065, 5), PLUM)
        for j, y in enumerate((-.075, -.130)):
            cord.add(vm.ellipsoid(.017, .017, .017, 8, 6), TEAL if j else STEEL + "m", tr(o.x + q * .006, o.y + y, o.z + .003))
        cord.add(turned([(.006, .0), (.016, -.012), (.020, -.080), (0, -.082)], 8), PINK, tr(o.x, o.y - .185, o.z))


def mask(s):
    h = s.on("head")

    def at(a, v):
        r = math.radians(a)
        out = .036 * math.exp(-(a / 10) ** 2) * smoothstep(-.1, .25, v) * smoothstep(.42, .28, v) + .010 * math.exp(-((abs(a) - 40) / 14) ** 2) * (1 - v) - .012 * math.exp(-(a / 40) ** 2 - ((v - .62) / .11) ** 2)
        shrink = 1 - .24 * v * v
        return Vector((math.sin(r) * (.138 + out) * shrink, lerp(-.034, -.172, v) - .012 * math.cos(r) * v, -.004 + math.cos(r) * (.172 + out) * shrink))
    out, back = k.shell([[at(a, v / 8) for v in range(9)] for a in range(-81, 82, 9)], .012)
    h.add(out, lambda co: blend("3A3454", BLACK, smoothstep(-.04, -.15, co.y)))
    h.add(back, BLACK)
    for i in range(6):
        x = (i - 2.5) * .026
        a = math.degrees(math.asin(max(-1, min(1, x / .135))))
        p = at(a, .62) + Vector((0, 0, .010))
        h.add(k.plate([(-.009, .020), (0, -.022), (.009, .020)][::1], .010, .002), TEAL, tr(*p) @ rot(y=a), flat=True)
    for q in (-1, 1):
        h.add(vm.tube([at(q * a, v) + Vector((0, 0, .003)) for a, v in ((76, .10), (50, .20), (24, .06))], .005, 4), PINK)
        h.add(vm.tube([at(q * 74, .5), at(q * 74, .5) + Vector((q * .012, .06, -.06)), Vector((q * .130, .04, -.08))], .008, 5), PLUM)


def shoulder(s, q):
    pen = s.on("_sode_l" if q > 0 else "_sode_r")

    def at(a, j, out=0.0):
        r = math.radians(a)
        return Vector((q * (math.cos(r) * (.078 + .016 * j + out) - .040 + .014 * j), .026 - .082 * j, math.sin(r) * (.148 + .010 * j + out)))
    for j in range(4):
        grid = [[at(lerp(-66, 66, i / 6), j), at(lerp(-66, 66, i / 6), j + 1, .012) + Vector((0, -.006, 0))] for i in range(7)]
        pen.add(c.sheet(grid, .018), INDIGO if j == 3 else COAL if j % 2 else BLACK)
        pen.add(vm.tube([g[1] + Vector((q * .003, .004, 0)) for g in grid], .0075, 4), PINK if j != 2 else TEAL)
        bits = []
        for i in (1.2, 3, 4.8):
            aa = lerp(-66, 66, i / 6)
            n = Vector((q * math.cos(math.radians(aa)), 0, math.sin(math.radians(aa))))
            bits.append(vm.ribbon([at(aa, j, .006), at(aa, j + .85, .014)], [n, n], .016, .008))
        pen.add(vm.merge(*bits), PLUM)
    cap = [[at(a, 0) + Vector((q * -.046 * v, .040 * math.sin(v * 1.6), 0)) for v in (0, .5, 1)] for a in range(-66, 67, 22)]
    pen.add(c.sheet(cap, .018), COAL)


def skirt(s):
    t = s.on("torso", c.legs(s.b, soft=.10, hold=.88, top=.02, low=-.26))
    for mid, ln in ((32, 4), (-32, 4), (88, 4), (-88, 4), (145, 4), (-145, 4)):
        half = 25
        for j in range(ln):
            y0, y1 = .115 - .118 * j, .115 - .118 * (j + 1) - .012
            r0, r1 = .186 + .026 * j, .186 + .026 * (j + 1) + .012
            top, low = (r0, r0 - .040, y0), (r1, r1 - .040, y1)
            t.add(c.lame(mid - half, mid + half, top, low, .016, 5), (BLACK, COAL, BLACK, INDIGO)[j])
            t.add(vm.tube([c.around(lerp(mid - half, mid + half, i / 5), low[0] + .002, low[1] + .002, low[2] + .004) for i in range(6)], .0065, 4), PINK if j == 3 else TEAL if j == 1 and abs(mid) < 40 else PLUM)
            t.add(c.cords(mid - half + 5, mid + half - 5, top, low, 2, .012, .006), PLUM)
    sash = s.on("torso")
    for y, r in ((.105, .019), (.078, .015)):
        sash.add(vm.tube([c.around(360 * i / 28, .192, .150, y) for i in range(29)], r, 6), PLUM)


def sheath(s):
    pen = s.on("_sheath")
    m = tr(.040, 0, .13) @ rot(x=-122) @ rot(z=6)
    line = [Vector((0, .82 * i / 9, -.080 * (i / 9) ** 2)) for i in range(10)]
    pen.add(vm.moved(vm.tube(line, .026, 8, [.028, .028] + [.026] * 7 + [.021]), vm.scl(.74, 1, 1)), BLACK, m)
    for t, col in ((0, STEEL + "m"), (2, PINK), (4, PINK), (9, STEEL + "m")):
        pen.add(vm.torus(.026 if t < 9 else .022, .008, 9, 4), col, m @ tr(*line[t]))
    pen.add(vm.tube([p + Vector((.021, 0, 0)) for p in line[2:9]], .0055, 4), TEAL, m)


def sword(s):
    """The curved blade: dark steel with an edge of light, a round guard, a
    wrapped handle."""
    pen = s.on("hand_r")
    m = tr(0, -.05, .055) @ rot(x=90) @ rot(y=180)
    pen.add(vm.lathe([(.058, -.006), (.064, 0), (.058, .010)], 16), STEEL + "m", m)
    pen.add(vm.torus(.046, .006, 14, 4), PINK, m @ tr(0, .010, 0))
    steel, lit = c.blade(.83, .078, .024, .085, 14, .40)
    pen.add(steel, COAL + "m", m @ tr(0, .006, 0))
    pen.add(lit, "var:_blade_mat", m @ tr(0, .006, 0))
    pen.add(vm.tube([Vector((0, .02 + .055 * i, -.085 * ((.02 + .055 * i) / .83) ** 2 - .036)) for i in range(14)], .0065, 4), TEAL, m)
    c.hilt(pen, m @ rot(x=180) @ tr(0, .002, 0), .185, .0195, PINK[:6], BLACK, STEEL + "m", 4)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = [n for n in s.design["hide"] if not n.startswith("_scarf")]
    s.body(drop=["courier", "blade"] + list(range(30, 42)) + [38, 42] + list(range(110, 114)) + list(range(129, 133)) + list(range(43, 47)) + [52, 53, 54] + [154, 155])
    hat(s)
    mask(s)
    shoulder(s, 1)
    shoulder(s, -1)
    skirt(s)
    sheath(s)
    sword(s)
    c.slim(s.b, .80, 150)
