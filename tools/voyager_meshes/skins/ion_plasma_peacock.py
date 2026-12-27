"""Plasma Peacock (Deep Space): Ion.

The storm-caller in silk and feathers. Nine long tail feathers, each with a
short one before it, stand in a fan behind the back (_fan, _feathers[0..8]),
every eye with a lit middle; a deep blue hood with a gold beak and pale cheeks
over the sealed helmet, a crest of seven plumes (_crest), a collar of small
feathers, and a violet robe with a train of feathers down its front (_train).
"""

import math

import vm
from skinkit import Skin, curve, turned
from skins import _court as c
from skins._court import blend
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BLUE, NAVY, TEAL, AQUA = "2848C8", "141E56", "0E8A90", "35D6CF"
VIOLET, PLUM, LILAC = "7A34D0", "34166E", "B88CFF"
GOLD, BRONZE = "E8B84A", "A8762A"
PALE = "E6F6FF"


def eye(pen, m, r, lit="var:_dish_mat"):
    """The eye of a feather, in rings, facing +Z."""
    m = m @ rot(x=90)
    pen.add(turned([(0, -.012), (r, -.010), (r * 1.02, .004), (r * .80, .012), (0, .012)], 14), GOLD + "m", m @ vm.scl(1, 1, 1.18))
    pen.add(turned([(r * .80, .004), (r * .74, .018), (0, .020)], 12), AQUA + "n", m @ vm.scl(1, 1, 1.18))
    pen.add(turned([(r * .60, .010), (r * .54, .026), (0, .028)], 12), "4A1FC0n", m @ tr(0, 0, r * .06) @ vm.scl(1, 1, 1.12))
    pen.add(turned([(r * .32, .016), (r * .26, .036), (0, .040)], 8), lit, m @ tr(0, 0, r * .10))


def feather(pen, m, length, wide, lo, hi, bend=.10, rows=9, look=eye):
    """One feather along +Y, curling toward +Z at the tip, its vane frayed."""
    def at(u, t, off=0.0):
        w = wide * (math.sin(math.pi * min(1, .10 + t * .82)) ** .7) * (.55 + .62 * t) * (1.0 if u == 0 else 1.0)
        return Vector((u * w, length * t - abs(u) * wide * .34 * (1 - t), bend * t ** 2.4 * length + off - abs(u) ** 1.5 * .030))
    grid = []
    for i in range(7):
        u = i / 3 - 1
        col = []
        for j in range(rows + 1):
            t = .10 + .90 * j / rows
            fray = 1 - (.20 if j % 2 else 0) * (abs(u) > .9)
            col.append(at(u * fray, t))
        grid.append(col)
    shade = lambda co: blend(blend(lo, hi, smoothstep(.15, .75, co.y / length)), AQUA, smoothstep(.45, 1.0, abs(co.x) / wide) * .55)
    pen.add(c.sheet(grid, .010), shade, m)
    pen.add(vm.tube([at(0, t, .004) for t in (0, .25, .5, .75, .95)], .012, 5, [.016, .014, .011, .008, .004]), BRONZE, m)
    # Pale barbs along the quill.
    barbs = []
    for t in (.24, .36, .48, .60):
        for q in (-1, 1):
            a, d = at(0, t, .010), at(q * .74, t + .10, .010)
            barbs.append(vm.tube([a, d], .005, 3, [.006, .002]))
    pen.add(vm.merge(*barbs), hi + "n" if isinstance(hi, str) else AQUA + "n", m)
    if look is not None:
        p = at(0, .84, .012)
        look(pen, m @ tr(p.x, p.y, p.z) @ rot(x=-10), wide * .92)


def fan(s):
    for i in range(9):
        pen = s.on("_feathers[%d]" % i)
        lo, hi = ((NAVY, BLUE), (PLUM, TEAL))[i % 2]
        feather(pen, tr(0, .04, -.016 - .010 * (i % 2)), 1.02, .125, lo, hi)
        if i < 8:
            feather(pen, rot(z=-12.5) @ tr(0, .04, .030), .68, .098, *((PLUM, TEAL), (NAVY, BLUE))[i % 2], rows=7)
    # The knot the feathers grow from, with the team's light on its back.
    hub = s.on("_fan")
    hub.add(turned([(0, -.060), (.105, -.050), (.120, -.010), (.095, .030), (0, .044)], 16), GOLD + "m", rot(x=90))
    hub.add(vm.ellipsoid(.050, .050, .030, 12, 6), "var:_dish_mat", tr(0, 0, .038))
    hub.add(vm.torus(.082, .017, 18, 6), "team", tr(0, 0, -.058) @ rot(x=90))


def leaf(w, h, thick=.010):
    """A small body feather, pointing down, bowed out a little."""
    grid = [[Vector((x * w, -h * t + (.18 * h * (1 - abs(x)) * t), .016 * math.sin(math.pi * t) - .012 * abs(x))) * 1.0 for t in (0, .45, 1)] for x in (-1, -.5, 0, .5, 1)]
    for col, x in zip(grid, (-1, -.5, 0, .5, 1)):
        col[2] = Vector((x * w * .30, -h * (1 - .10 * abs(x)), .0))
    return c.sheet(grid, thick)


def collar(s):
    """Three rows of feathers round the shoulders and down the chest."""
    t = s.on("torso")
    for row, (y, rx, rz, n, w, h, lo, hi) in enumerate(((.520, .262, .200, 15, .062, .150, PLUM, VIOLET), (.600, .238, .182, 14, .058, .135, NAVY, BLUE), (.670, .196, .160, 12, .052, .120, TEAL, AQUA))):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            p = c.around(a, rx, rz, y - .045 * max(0, math.cos(math.radians(a))) ** 2 + .020 * abs(math.sin(math.radians(a))))
            if 128 < a < 232 and row == 0:
                continue
            t.add(leaf(w, h), lambda co, lo=lo, hi=hi, h=h: blend(hi, lo, smoothstep(-h * .2, -h, co.y)), tr(*p) @ rot(y=a) @ rot(x=-16))
    t.add(vm.torus(.165, .022, 24, 6), GOLD + "m", tr(0, .690, -.005) @ vm.scl(1, 1, .84))
    eye(t, tr(0, .445, .222) @ rot(x=-6), .058, "core")


def mask(s):
    h = s.on("head")
    # The beak: hooked, with nostrils and a line for the mouth.
    line = curve([Vector((0, .055, .150)), Vector((0, .048, .215)), Vector((0, .010, .268)), Vector((0, -.052, .282))], 3)
    n = len(line) - 1
    h.add(vm.moved(vm.tube(line, .05, 10, [lerp(.060, .003, (i / n) ** 1.25) for i in range(n + 1)]), vm.scl(.80, 1, 1)), lambda co: blend(GOLD, "7A4E1C", smoothstep(.02, -.05, co.y)))
    for q in (-1, 1):
        h.add(vm.ellipsoid(.006, .010, .014, 6, 4), NAVY, tr(q * .034, .040, .204))
        # Pale bands over and under each eye.
        for pts, r in ((((.028, .128, .176), (.075, .148, .172), (.125, .128, .138)), .013), (((.040, .030, .176), (.085, .030, .166), (.130, .058, .130)), .013)):
            h.add(vm.tube(curve([Vector((q * x, y, z)) for x, y, z in pts], 3), r, 6, [r * f for f in (.4, .8, 1, 1, .9, .7, .3)]), PALE)
    cr = s.on("_crest")
    cr.add(vm.ellipsoid(.075, .030, .060, 12, 6), GOLD + "m")
    for i in range(7):
        a = 17 * (i - 3)
        ln = .235 - .010 * abs(i - 3)
        m = rot(z=-a) @ rot(x=-8)
        cr.add(vm.tube([(0, 0, 0), (0, ln * .5, .012), (0, ln, 0)], .006, 5), GOLD + "m", m)
        cr.add(k.plate([(0, -.050), (.026, -.006), (.018, .030), (0, .048), (-.018, .030), (-.026, -.006)], .016, .004), BLUE if i % 2 else TEAL, m @ tr(0, ln + .035, 0), flat=True)
        cr.add(vm.ellipsoid(.013, .018, .013, 6, 5), "var:_dish_mat", m @ tr(0, ln + .035, .006))


def robe(s):
    """Violet silk to the shins, open in front, pleated, with a lit hem."""
    t = s.on("torso", c.legs(s.b, soft=.12, hold=.86, top=.05, low=-.30))

    def at(a, v, off=0.0):
        r = math.radians(a)
        f = math.cos(r * 12) * .017 * v
        flare = v ** .85
        return Vector((math.sin(r) * (.196 + .150 * flare + f + off), .150 - .800 * v, math.cos(r) * (.152 + .150 * flare + f + off) - .015 * v))
    grid = [[at(lerp(lerp(8, 26, j / 8), lerp(352, 334, j / 8), i / 48), j / 8) for j in range(9)] for i in range(49)]
    out, lining = k.shell(grid, .012)
    t.add(out, lambda co: blend(blend(VIOLET, "9A50F0", smoothstep(.1, -.25, co.y)), PLUM, smoothstep(-.30, -.66, co.y)))
    t.add(lining, NAVY)
    for v, r, col in ((1.0, .012, GOLD + "mn"), (.93, .006, GOLD + "mn")):
        t.add(vm.tube([at(lerp(26, 334, i / 40), v, .004) for i in range(41)], r, 4), col)
    for side in (0, -1):
        t.add(vm.tube([p + Vector((0, 0, .004)) for p in grid[side]], .010, 5), GOLD + "mn")
    t.add(c.sheet([[at(lerp(30, 330, i / 44), v, .010) for v in (.855, .885)] for i in range(45)], .010), "team")
    # Little eyes sewn round the hem.
    for i in range(7):
        a = lerp(62, 298, i / 6)
        p = at(a, .73, .006)
        t.add(turned([(0, -.004), (.040, -.004), (.036, .008), (0, .010)], 10), GOLD + "m", tr(*p) @ rot(y=a) @ rot(x=78))
        t.add(turned([(0, .0), (.024, .004), (.020, .014), (0, .015)], 8), AQUA + "n", tr(*p) @ rot(y=a) @ rot(x=78))
    tr_ = s.on("_train")
    for i, (x, ln, lo, hi) in enumerate(((-.125, .46, NAVY, BLUE), (.125, .46, NAVY, BLUE), (-.065, .56, PLUM, TEAL), (.065, .56, PLUM, TEAL), (0, .64, NAVY, BLUE))):
        feather(tr_, tr(x, .02, .012 * i - .02 - abs(x) * .25) @ rot(z=180 - x * 60) @ rot(x=-9) @ vm.scl(-1, 1, 1) @ vm.scl(-1, 1, 1), ln, .068, lo, hi, bend=.02, rows=7)


def cuffs(s):
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pen = s.on(name)
        for i in range(7):
            a = 360 * i / 7
            pen.add(leaf(.040, .115), lambda co: blend(AQUA, BLUE, smoothstep(-.01, -.10, co.y)), tr(.03 * q, -.330, -.090) @ rot(x=14) @ tr(*c.around(a, .070, .070, 0)) @ rot(y=a) @ rot(x=-24))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["headphones", "trophies", "skirt", "cape"] + list(range(30, 58)) + list(range(62, 68)) + [214] + list(range(225, 235)))
    fan(s)
    collar(s)
    mask(s)
    robe(s)
    cuffs(s)
    c.slim(s.b, .59, 70, skip=("_arc_mat",))
