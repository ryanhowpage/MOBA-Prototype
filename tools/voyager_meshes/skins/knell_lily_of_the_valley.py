"""Lily Of The Valley (Deep Space): Knell, a flower that walks.

Her robe is long folded leaves, her hood a white bell flower with turned-up
tips, and her staff a tall bent stem: one huge blossom for a bell and a row of
five small ones that ring after it. Dew drops hang at her belt, and a blossom
of light holds the lantern's place.

Pivots of its own (entities/models/skins/knell_lily_of_the_valley.gd):
`_petals`, `_blossoms`, `_leaf_l`, `_leaf_r`, `_leaf_back` with `_low` halves.
"""

import math

import numpy as np
import vm
from skinkit import Pen, Skin
from skins import _night as night
from skins import _sea_life as sea
from skins import _sky as sky
from skins._court import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import knell as own
from voyagers import o6kit as k

DEEP, DUSK, MOSS, FRESH, PALE = "2F4238", "4B6656", "6E8A74", "93AD7C", "C9DBA4"
WHITE, IVORY, HEART = "FFFFFF", "F1F4DC", "FFF3C8"
STEM, STEM_LO = "8FB468", "4F7242"


def on(y, top, low, span=1.0):
    """Paint from `low` color at height y to `top` at y + span."""
    a, b = sea.rgb(low), sea.rgb(top)
    return lambda co: sea.blend(a, b, smoothstep(y, y + span, co[1]))


# ------------------------------------------------------------------ leaves

def robe_rule(b):
    thighs = [b.leg(n, -.50, -.945)[0] for n in ("leg_l", "leg_r")]
    robe = b.bone("robe")

    def rule(co):
        low = smoothstep(-.15, -.85, co[1]) * .38
        left = smoothstep(-.12, .12, co[0])
        return {q: w for q, w in {robe: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    return rule


def blade(deg, half, t0, t1, off, curl=.05, fold=.022):
    """A broad leaf lying on the robe from t0 to its point at t1: f(u, v)."""
    def at(u, v, lift=0.0):
        w = half * math.sin(math.pi * min(.20 + .80 * v ** 1.15, 1.0)) ** .72
        t = lerp(t0, t1, v)
        d = off + lift - fold * (1 - abs(u)) ** 1.5 * (1 - .4 * v) + curl * v ** 5
        return own.robe_pt(deg + u * w, min(t, 1.0), d) + Vector((0, -.9 * max(t - 1.0, 0), 0))
    return at


def leaf(pen, at, top, low, vein, nu=8, nv=10, y=(-.9, .1)):
    grid = [[at(2 * i / nu - 1, j / nv) for j in range(nv + 1)] for i in range(nu + 1)]
    out, lin = k.shell(grid, .010)
    pen.add(out, on(y[0], top, low, y[1] - y[0]))
    pen.add(lin, DEEP + "n")
    pen.add(vm.tube([at(0, .03 + .94 * j / 10, .007) for j in range(11)], .006, 5, [lerp(.0075, .0025, j / 10) for j in range(11)]), vein + "n")
    for u in (-.5, .5):
        pen.add(vm.tube([at(u * (1 - .15 * j / 8), .06 + .80 * j / 8, .005) for j in range(9)], .003, 4, [lerp(.0038, .0015, j / 8) for j in range(9)]), vein + "n")


def robe(s):
    b = s.b
    rule = robe_rule(b)
    pen = Pen(b, "robe", rule)
    # A plain skirt of dusk green under it all.
    n, ts = 40, [0, .2, .4, .6, .8, 1]
    out, _ = k.shell([[own.robe_pt(360 * i / n, t, -.030) for t in ts] for i in range(n + 1)], .010)
    pen.add(out, on(-.9, DUSK, DEEP, .9))
    # Four leaves that stay with the robe, between the three that swing.
    for deg, half, t1 in ((23, 25, .97), (-23, 25, .97), (121, 34, 1.0), (-121, 34, 1.0)):
        leaf(pen, blade(deg, half, .02, t1, .002), MOSS, DUSK, FRESH)
    # A ring of team light that shows between them, low down.
    pen.add(k.sweep([own.robe_pt(360 * i / n, .90, -.010) for i in range(n)], (0, 1, 0), k.ring_pts(.012, .008, 5), close=True), "team", ao=False)
    # The three that swing, in two halves each.
    for name, deg, half, t1 in (("_leaf_l", 70, 38, 1.03), ("_leaf_r", -70, 38, 1.03), ("_leaf_back", 180, 42, 1.04)):
        up, low = b.bone(name), b.bone(name + "_low")
        both = lambda co, up=up, low=low: (lambda w: {q: x for q, x in {up: 1 - w, low: w}.items() if x > 0})(smoothstep(-.20, -.36, co[1]))
        swing = s.on(name, weights=both, like="robe")
        leaf(swing, blade(deg, half, .0, t1, .020, .075), PALE if name == "_leaf_back" else FRESH, MOSS, "E4EFC8")


def mant(deg, t, off=0.0):
    """The slope of her shoulders, as the mantle lies on it."""
    a = math.radians(deg)
    rx = float(np.interp(t, [0, .22, .48, .75, 1], [.104, .196, .292, .336, .346]))
    rz = float(np.interp(t, [0, .22, .48, .75, 1], [.098, .138, .172, .206, .226]))
    low = .358 + .022 * abs(math.sin(a)) - .035 * max(0, -math.cos(a)) ** 3
    y = lerp(.752 - .030 * math.cos(a), low, t) + .060 * math.sin(math.pi * min(1, t * 1.05)) * abs(math.sin(a))
    return Vector((math.sin(a) * (rx + off), y, math.cos(a) * (rz + off) - .004))


def collar(s):
    b = s.b
    torso, arms = b.bone("torso"), (b.bone("arm_l", "upper"), b.bone("arm_r", "upper"))

    def rule(co):
        t = smoothstep(.15, .28, abs(co[0])) * .55 * smoothstep(.72, .55, co[1])
        return {torso: 1 - t, arms[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}
    pen = Pen(b, "torso", rule)

    def lay(deg, half, t0, t1, off):
        def at(u, v, lift=0.0):
            w = half * math.sin(math.pi * min(.26 + .74 * v ** 1.1, 1.0)) ** .75
            return mant(deg + u * w, min(lerp(t0, t1, v), 1.0), off + lift - .014 * (1 - abs(u)) ** 1.5 + .030 * v ** 5)
        return at
    for i in range(8):
        leaf(pen, lay(22.5 + 45 * i, 27, .10, .92, .016), "B9D08E", MOSS, "EEF6D0", 6, 6, (.36, .66))
    # A ruff of small white petals under the chin.
    for i in range(9):
        a = 40 * i
        at = lay(a, 24, .0, .36, .030)
        grid = [[at(u / 3 - 1, v / 4) + Vector((0, .018 * (v / 4) ** 2, 0)) for v in range(5)] for u in range(7)]
        out, lin = k.shell(grid, .008)
        pen.add(out, IVORY)
        pen.add(lin, "DCE6BEn")


# ------------------------------------------------------------------ blossoms

def bell(r, h, lobes=6, flare=.16, curl=.10, nu=36, nv=10, thick=.05):
    """A white bell hanging from the origin, h long, its rim in turned-out
    points. Returns (outside, inside)."""
    grid = []
    for i in range(nu + 1):
        a = math.tau * i / nu
        c = .5 + .5 * math.cos(a * lobes)
        col = []
        for j in range(nv + 1):
            v = j / nv
            body = r * math.sin(min(v * 1.45, 1.0) * math.pi / 2) ** .80 + r * .04
            end = smoothstep(.72, 1.0, v)
            q = body * (1 - .035 * (1 - c) * min(v * 2, 1)) + r * flare * 1.25 * end * (.30 + .70 * c)
            y = -h * v + h * curl * end ** 2 * c - h * .06 * (1 - c) * -end
            col.append(Vector((math.sin(a) * q, y, math.cos(a) * q)))
        grid.append(col)
    return k.shell(grid, r * thick)


def hung(pen, r, h, stalk=.03, lit=False, heart=True):
    """A small blossom on its pivot: calyx, bell and yellow heart."""
    out, lin = bell(r, h, nu=18, nv=6)
    m = tr(0, -stalk, 0)
    pen.add(out, on(-h, IVORY, WHITE, h * .9), m)
    pen.add(lin, HEART + ("g" if lit else "bn"), m)
    pen.add(vm.tube([(0, .006, 0), (0, -stalk - .004, 0)], .0055, 5), STEM + "n")
    pen.add(vm.lathe([(.0, .010), (r * .34, .004), (r * .44, -.010), (r * .30, -.014)], 10), "A9C878n", m)
    if heart:
        pen.add(vm.ellipsoid(r * .20, r * .30, r * .20, 8, 6), "FFE08Ag", m @ tr(0, -h * .86, 0), ao=False)


def staff(s):
    pen = s.on("_staff")
    line = [(-1.19, .0, .010), (-1.05, .003, .022), (-.80, .004, .021), (-.40, -.003, .0215), (0, 0, .0205), (.40, .004, .0205), (.80, -.002, .0200), (1.05, -.012, .0195), (1.22, -.012, .0185),
            (1.33, .022, .0175), (1.395, .090, .0165), (1.415, .175, .0150), (1.385, .262, .0130), (1.320, .320, .0115), (1.225, .345, .0100)]
    pen.add(vm.tube([(0, y, z) for y, z, _ in line], .02, 10, [r for _, _, r in line]), on(-1.1, "A9CC78", STEM_LO, 1.9))
    # Sheaths where it has grown, and a root like a small bulb.
    for y in (-.55, .18, .62):
        pen.add(vm.lathe([(.022, -.030), (.031, .0), (.028, .035), (.022, .050)], 12), "7C9C5Cn", tr(0, y, .001))
    pen.add(vm.lathe([(.0, -1.200), (.014, -1.198), (.034, -1.165), (.036, -1.125), (.024, -1.075), (.018, -1.055)], 12), "D8CBA2")
    # Two long leaves that hold on to the stem.
    for a, y, ln, w in ((205, .30, .62, .115), (150, -.92, .42, .090)):
        grid = []
        d, q = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a)))), Vector((math.cos(math.radians(a)), 0, -math.sin(math.radians(a))))
        for i in range(7):
            u = i / 3 - 1
            col = []
            for j in range(10):
                v = j / 9
                half = w * .5 * math.sin(math.pi * min(.10 + .90 * v ** .9, 1)) ** .8
                col.append(Vector((0, y + ln * v - .10 * v ** 4, 0)) + d * (.016 + .115 * v ** 2.0 + .030 * abs(u) * (1 - v)) + q * u * half)
            grid.append(col)
        out, lin = k.shell(grid, .008)
        pen.add(out, on(y, PALE, MOSS, ln))
        pen.add(lin, "A9C08An")
    # The stalks of the five small bells.
    spots = [(0, 1.395, .215), (.05, 1.33, .02), (-.05, 1.19, .03), (.05, 1.05, .03), (-.05, .90, .035)]
    for i, p in enumerate(spots):
        p = Vector(p)
        if i:
            root = Vector((0, p.y - .055, -.010 if p.y < 1.25 else .010))
            pen.add(vm.tube([root, root.lerp(p, .45) + Vector((0, .034, 0)), p + Vector((0, .010, 0)), p], .005, 5), STEM + "n")
        small = s.on("_blossoms[%d]" % i)
        z = (1.0, 1.06, 1.12, 1.18, 1.24)[i]
        hung(small, .046 * z, .080 * z, .022)
    # The great blossom.
    p = s.on("_bell")
    out, lin = bell(.185, .420, 6, .20, .15, 42, 12, .045)
    m = tr(0, -.030, 0)
    pale, green, white = sea.rgb(IVORY), sea.rgb("C4D896"), sea.rgb(WHITE)

    def skin(co):
        a = math.atan2(co[0], co[2])
        rib = max(0.0, math.cos(a * 6)) ** 6
        c = sea.blend(green, white, smoothstep(-.035, -.17, co[1]))
        return sea.blend(c, pale, .75 * (1 - rib) * smoothstep(-.42, -.1, co[1]))
    p.add(out, skin, m)
    p.add(lin, HEART + "bn", m)
    p.add(vm.lathe([(.0, .030), (.018, .026), (.050, .006), (.078, -.030), (.062, -.040)], 18), "8FB068", m)
    for i in range(6):
        p.add(vm.moved(sky.leaf(.090, .046, .008, -.020), rot(x=180)), "9DBE74", m @ rot(y=60 * i + 30) @ tr(0, -.010, .072) @ rot(x=-32))
    p.add(vm.torus(.150, .0085, 30, 5), "var:_ring_mat", tr(0, -.375, 0), ao=False)
    # A ring of dew on the rim, and a last drop on the pistil.
    for i in range(6):
        a = math.tau * (i + .5) / 6
        p.add(vm.ellipsoid(.012, .015, .012, 8, 6), "F4FFF4bn", tr(math.sin(a) * .200, -.425, math.cos(a) * .200))
    c = s.on("_clapper")
    c.add(vm.tube([(0, .02, 0), (0, -.18, 0), (0, -.330, 0)], .010, 6, [.007, .009, .014]), "C8DC86n")
    c.add(vm.ellipsoid(.030, .036, .030, 12, 8), "FFE08Ag", tr(0, -.345, 0), ao=False)
    for i in range(6):
        a = math.tau * i / 6
        c.add(vm.tube([(0, -.05, 0), (math.sin(a) * .045, -.15, math.cos(a) * .045), (math.sin(a) * .060, -.25, math.cos(a) * .060)], .004, 4), "E8E6A8n")


def hood(s):
    """The white bell over her head, open in front."""
    h = s.on("head")
    mid = Vector((0, 0, -.030))

    def at(deg, v, lift=0.0):
        a = math.radians(deg)
        away = abs((deg + 180) % 360 - 180)
        rim = lerp(.262, -.035, smoothstep(24, 66, away)) + .022 * math.exp(-(away / 9) ** 2)
        y = lerp(.352, rim, v ** 1.15)
        t = (.352 - y) / .387
        r = .206 * math.sin(min(t * 1.55 + .02, 1.0) * math.pi / 2) ** .62 + .014 * smoothstep(.70, 1.0, t) + lift
        rib = .006 * math.cos(math.radians(deg - 12) * 6) * min(t * 3, 1)
        return mid + Vector((math.sin(a) * (r + rib), y, math.cos(a) * (r + rib) * 1.02))
    n = 48
    grid = [[at(360 * i / n, .02 + .98 * j / 12) for j in range(13)] for i in range(n + 1)]
    out, lin = k.shell(grid, .011)
    white, green, shade = sea.rgb(WHITE), sea.rgb("C6DA98"), sea.rgb("E6EBCB")

    def skin(co):
        a = math.atan2(co[0], co[2] + .03) - math.radians(12)
        c = sea.blend(white, green, smoothstep(.235, .345, co[1]))
        return sea.blend(c, shade, .8 * max(0.0, -math.cos(a * 6)) ** 3 * smoothstep(-.05, .10, co[1]))
    h.add(out, skin)
    h.add(lin, "DDE8BEn")
    h.add(k.sweep([at(360 * i / n, 1.0, .002) for i in range(n)], (0, 1, 0), k.ring_pts(.0085, .0085, 6), close=True), "F7F9E6")
    # Calyx and the bent end of a stalk on the crown.
    for i in range(6):
        h.add(vm.moved(sky.leaf(.120, .070, .010, -.030), rot(x=180)), "8FB068", tr(0, .352, -.030) @ rot(y=60 * i + 12) @ tr(0, .0, .012) @ rot(x=-72))
    h.add(vm.tube([(0, .335, -.030), (0, .375, -.040), (0, .402, -.075), (0, .398, -.115)], .016, 8, [.024, .017, .014, .017]), "9DBE74")
    # The six turned-up tips.
    for i, deg in enumerate((58, 104, 150, 210, 256, 302)):
        pen = s.on("_petals[%d]" % i)
        g = []
        for u in range(9):
            x = u / 4 - 1
            col = []
            for v in range(8):
                f = v / 7
                a = math.radians(x * 24 * (1 - f ** 1.7))
                r = .212 + .072 * math.sin(f * 1.75) + .006 * (1 - abs(x))
                y = -.002 - .052 * math.sin(f * 2.1) + .062 * f * f
                col.append(Vector((math.sin(a) * r, y, math.cos(a) * r - .205)))
            g.append(col)
        o, l = k.shell(g, .010)
        pen.add(o, WHITE)
        pen.add(l, "EEF3D6n")


def small(s):
    """Dew drops at the belt, the flower on the buckle, the shoulder light."""
    for name, q in (("_cords_l", 1), ("_cords_r", -1)):
        pen = s.on(name)
        c = Vector((.16 * q, .10, .15))
        for deg, ln, z in ((30, .27, 1.0), (47, .37, 1.2), (66, .24, .9), (92, .31, 1.05)):
            p = own.BODY.around(deg * q, .060, .066)[0] - c
            out = Vector((math.sin(math.radians(deg * q)) * .110, 0, math.cos(math.radians(deg)) * .120))
            path = [p + out * (t ** .9) + Vector((0, -ln * t, 0)) for t in (0, .25, .5, .75, 1)]
            pen.add(vm.tube(path, .0042, 5), "B9D190n")
            for t, r in ((.55, .010), (.78, .013), (1.0, .023)):
                e = p + out * t ** .9 + Vector((0, -ln * t - (.012 if t == 1 else 0), 0))
                if t < 1:
                    pen.add(vm.ellipsoid(r * z, r * z * 1.1, r * z, 7, 5), "D9F4E4bn", tr(*e), ao=False)
                    continue
                drop = [(.0, 1.9), (.18, 1.35), (.62, .60), (1.0, -.10), (.80, -.75), (.0, -1.08)]
                pen.add(vm.lathe([(x * r * z, y * r * z) for x, y in drop], 9), "E9FFF2g", tr(*e), ao=False)
    t = s.on("torso")
    p, n = own.BODY.around(0, .102, .050)
    m = k.place(p, n)
    for i in range(6):
        t.add(sky.leaf(.056, .040, .008, .014), "FFFFFF", m @ rot(z=60 * i) @ tr(0, .012, 0) @ rot(x=16))
    t.add(vm.ellipsoid(.017, .017, .012, 10, 6), "FFE08Ag", m @ tr(0, 0, .012), ao=False)
    # The blossom of light: a curved stalk from the shoulder, an open cup.
    t.add(vm.tube([(.190, .610, -.05), (.222, .645, -.045), (.235, .700, -.020), (.235, .722, -.020)], .012, 7), "9DBE74")
    q = s.on("_lantern")
    q.add(vm.lathe([(.0, .0), (.020, .002), (.040, .016), (.046, .034), (.036, .036)], 12), "8FB068")
    for i in range(6):
        g = []
        for u in range(7):
            x = u / 3 - 1
            col = []
            for v in range(7):
                f = v / 6
                a = math.radians(x * 34 * math.sin(math.pi * min(.30 + .70 * f, 1.0)) ** .8)
                r = .030 + .062 * math.sin(f * 1.9) + (.004 if i % 2 else 0)
                col.append(Vector((math.sin(a) * r, .018 + .165 * f - .020 * f ** 5, math.cos(a) * r)))
            g.append(col)
        o, l = k.shell(g, .007)
        q.add(o, on(.02, WHITE, "E3EEC2", .12), rot(y=60 * i))
        q.add(l, "FFF6D8bn", rot(y=60 * i))
    q.add(vm.ellipsoid(.030, .040, .030, 12, 8), "FFF0B8g", tr(0, .085, 0), ao=False)


def build(b):
    s = Skin(b, __file__)
    drop = list(range(8, 76)) + [95, 101, 102, 103, 104] + list(range(116, 127)) + list(range(129, 165))
    change = night.repaint(s, {"B5763A": "5E7A4E", "7C4C26": "2C3C2A", "CFA653": "E7EFC9", "E4DBC2": IVORY, "B9AC8C": "D5DDB8", "F1EBDB": WHITE, "6B4A30": "6C8258", "3E2A1B": "3F5638", "4B4A45": "4F7242",
                               "3F4A32": "FBFBF2", "1C1A16": "2A3A2C", "F0E6CC": IVORY, "36402B": DEEP},
                           {"hull": on(-.60, "A9C48E", MOSS, .50), "paint2": "3E5647"})
    s.body(drop=drop, change=change)
    robe(s)
    collar(s)
    hood(s)
    staff(s)
    small(s)
    slim(b, .62, 60, skip=("team", "var"))
