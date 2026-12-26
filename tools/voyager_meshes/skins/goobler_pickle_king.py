"""Pickle King (Flagship): Goobler.

1 Pickle Cart: rolled sleeves, a striped apron, a curled mustache, a paper crown
and a whole pickle cart, awning and all, on the back.
2 Royal Robe: a purple robe with an ermine collar, a gold crown and a throne
whose back is a pane of brine with pickles in it.
3 Jar Kingdom: a great glowing jar with a castle in it, houses for shoulder
plates, and the Pickler, a giant to them, on guard on the lid.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _silk as si
from skins._desert import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import goobler as go
from voyagers import o6kit as k

GOLD, GOLD_DK = "F0BC3Cm", "B57A22m"
PICKLE = ("55701C", "86A232", "B9CC58")
BRINE = "C4E84A"
LOOK = {
    1: dict(suit="FFF3DC", pants="6A4A32", joint="8A6A4A", glove="E9C9A0", boot="4A3122", trim="6C8F2E", shell="FFF3DC", band="6C8F2E", metal="C98F3A"),
    2: dict(suit="5B2A78", pants="F4E9D2", joint="3A1A52", glove="FFF6E4", boot="3A1A52", trim="F0BC3C", shell="F0BC3C", band="5B2A78", metal="F0BC3C"),
    3: dict(suit="B9DC3E", pants="F0BC3C", joint="2C5A34", glove="FFF6E4", boot="B57A22", trim="F0BC3C", shell="FFF3DC", band="F0BC3C", metal="F0BC3C"),
}


class Moved:
    """A pen whose pieces are all moved (and sized) by one transform first."""

    def __init__(self, pen, m):
        self.pen, self.m = pen, m

    def add(self, bm, color, local=None, flat=False):
        self.pen.add(bm, color, self.m @ local if local is not None else self.m, flat=flat)


def pickle(long, fat, bend=.10, n=9, bumps=9, seed=1):
    """A pickle along Y, bent a little, with bumps. (bmesh, paint)"""
    rows = 9
    pts, r = [], []
    for i in range(rows):
        t = i / (rows - 1)
        pts.append((bend * long * math.sin(math.pi * t), long * (t - .5), 0))
        r.append(fat * max(.12, math.sin(math.pi * (.06 + .88 * t)) ** .55))
    parts = [vm.tube(pts, fat, n, r)]
    rnd = random.Random(seed)
    for i in range(bumps):
        t, a = rnd.uniform(.12, .88), rnd.uniform(0, 6.283)
        j = min(int(t * (rows - 1)), rows - 2)
        q = Vector(pts[j]).lerp(Vector(pts[j + 1]), t * (rows - 1) - j)
        rr = lerp(r[j], r[j + 1], t * (rows - 1) - j) * .96
        parts.append(vm.moved(vm.ellipsoid(fat * .17, fat * .17, fat * .17, 5, 3), tr(q.x + rr * math.cos(a), q.y, rr * math.sin(a))))
    c = [si.rgb(x) for x in PICKLE]

    def paint(co):
        s = .5 + .5 * math.cos(5 * math.atan2(co[2], co[0]))
        return si.blend(si.blend(c[0], c[1], .35 + .65 * s), c[2], .5 * smoothstep(.75, 1.0, s) + .25 * smoothstep(.2 * long, .5 * long, co[1]))
    return vm.merge(*parts), paint


def dill(pen, at, ln, seed=1):
    """A sprig of dill: a stem and feathery leaves."""
    rnd = random.Random(seed)
    pen.add(vm.tube([(0, 0, 0), (.02 * ln, ln * .5, 0), (.10 * ln, ln, 0)], ln * .028, 4), "6E8F2E", at)
    for i in range(9):
        t = .28 + .72 * i / 8
        for q in (-1, 1):
            w = ln * .34 * (1.15 - t) + ln * .05
            pen.add(vm.tube([(.10 * ln * t * t, ln * t, 0), (q * w * .7, ln * t + w * .55, rnd.uniform(-.2, .2) * w), (q * w, ln * t + w * 1.1, 0)], ln * .016, 3), ("8DB03A", "A9C850")[i % 2] + "n", at)


def dress(s, c):
    ink, bare = "rgb:FFFFFF+ink", "rgb:FFFFFF"
    col = {q: si.rgb(v) for q, v in c.items()}
    who = {0: "suit", 1: "pants", 3: "joint", 209: "shell", 210: "band", 236: "joint", 242: "joint", 245: "trim", 248: "trim", 254: "metal", 255: "trim", 256: "joint"}
    for j, q in {0: "pants", 1: "joint", 14: "pants", 15: "trim", 16: "boot", 18: "metal", 19: "boot", 20: "metal"}.items():
        who[95 + j] = who[123 + j] = q
    for j, q in {0: "suit", 1: "joint", 2: "suit" if s.form > 1 else "glove", 3: "boot", 4: "trim", 5: "glove"}.items():
        who[151 + j] = who[167 + j] = q
    metal = {254, 113, 115, 141, 143}

    def change(p):
        i = p["i"]
        if i in who:
            q = col[who[i]]
            p["role"], p["color"] = (ink + "+metal" if i in metal else ink if p["role"].endswith("ink") else bare), lambda co: q
    keep = list(who) + [2, 4, 5, 112, 140, 164, 176, 218, 219, 220, 243, 244, 246, 247, 237, 238, 239, 240, 241, 249, 257] + list(range(225, 234))
    s.body(keep=keep, change=change)


def stripes(a, b, n):
    """Upright stripes round an axis."""
    a, b = si.rgb(a), si.rgb(b)
    return lambda co: a if math.cos(math.atan2(co[0], co[2]) * n) > 0 else b


def apron(s, c):
    p = s.on("_apron", like="hips")
    f = s.form
    long, wide = (.52, .50, .54)[f - 1], (.27, .13, .15)[f - 1]
    us = [1 - i / 20 for i in range(41)]

    def at(u, t):
        x = wide * u * (1 + .10 * t)
        tip = (.0, .10, .08)[f - 1] * (1 - abs(u)) * t
        return Vector((x, .15 - long * t - tip, .222 - .75 * x * x + .055 * t + (.010 * math.cos(u * 15.7) * t if f == 1 else 0)))
    out, _ = k.shell([[at(u, t) for t in (0, .25, .5, .75, 1)] for u in us], .012)
    ca, cb, cg = si.rgb("7E9E36"), si.rgb("FFF3DC"), si.rgb("F0BC3C")
    cloth = si.rgb({1: "FFF3DC", 2: "FFF6E4", 3: "2F6E52"}[f])
    if f == 1:
        p.add(out, lambda co: ca if math.sin(co[0] * 58 + 1.57) > 0 else cb)
    else:
        p.add(out, lambda co: cg if abs(co[0]) > wide * .84 else cloth)
    rim = [at(u, 1) for u in us]
    p.add(vm.tube(rim, .010, 5), {1: "5E7A24", 2: GOLD, 3: GOLD}[f])
    if f == 1:
        t = s.on("torso")  # the bib, its straps and a bow tie
        g = [[go.BODY.around(lerp(38, -38, i / 24), y, .016)[0] for y in (.53, .42, .30, .18)] for i in range(25)]
        t.add(k.shell(g, .010)[0], lambda co: ca if math.sin(co[0] * 58 + 1.57) > 0 else cb)
        for q in (-1, 1):
            t.add(vm.tube([go.BODY.around(a * q, y, .022)[0] for a, y in ((37, .52), (40, .60), (55, .67), (110, .67), (150, .56))], .013, 5), "7E9E36")
            t.add(vm.slab([(0, -.012), (.080 * q, -.045), (.080 * q, .045), (0, .012)][:: q], .022, .005, 1), "B0432E", tr(0, .60, .225) @ rot(x=-14), flat=True)
        t.add(vm.ellipsoid(.020, .022, .020, 8, 5), "8E3222", tr(0, .60, .236))
        p.add(k.block(.17, .12, .020, .006), "FFF3DC", tr(0, -.12, .262) @ rot(x=-7), flat=True)
        p.add(vm.merge(pickle(.13, .022, n=7, bumps=5)[0]), "86A232", tr(0, -.03, .272) @ rot(z=20))
    else:
        bm, paint = pickle(.17, .030, seed=4)
        p.add(bm, paint, tr(0, -.16, .262) @ rot(z=24))
        for i in range(8):  # a sunburst of gold behind it
            p.add(si.ray(.105, .018, .012, .003), GOLD, tr(0, -.16, .238) @ rot(z=45 * i), flat=True)


def mustache(s):
    h = s.on("head")
    for q in (-1, 1):
        pts = [(.0, -.112, .245), (.045 * q, -.122, .250), (.095 * q, -.132, .232), (.140 * q, -.112, .205), (.158 * q, -.075, .190), (.135 * q, -.060, .200)]
        h.add(vm.tube(si.smooth(pts, 2), .02, 7, [.012, .020, .026, .028, .028, .026, .022, .017, .012, .008, .005][:11]), "9A5A2C")


def crown(s, c):
    f, h = s.form, s.on("_crown")
    r = (.200, .196, .205)[f - 1]
    tall = (.17, .15, .10)[f - 1]
    n = (7, 8, 8)[f - 1]
    m = tr(.01, 0, 0) @ rot(z=(-9, 0, 0)[f - 1], x=-5)
    rows = []
    for i in range(n * 4 + 1):
        a = 2 * math.pi * i / (n * 4)
        up = tall if i % 4 == 2 else tall * .62 if i % 2 else tall * .34
        flare = (.0, .035, .045)[f - 1]
        rows.append([Vector(((r + flare * max(0, y / tall) ** 1.5) * math.sin(a), y, (r + flare * max(0, y / tall) ** 1.5) * math.cos(a))) for y in (-.03, up * .5, up)])
    out, inn = k.shell(rows, .012)
    if f == 1:
        h.add(si.outside(out), "FFD43A", m)
        h.add(si.inside(inn), "E0A828", m)
        for i in range(n):  # crayon stones
            a = 2 * math.pi * (i + .5) / n
            p = Vector((r * math.sin(a), .030, r * math.cos(a)))
            h.add(si.badge([(.020 * math.cos(g), .020 * math.sin(g)) for g in (math.radians(45 * j) for j in range(8))], .006), ("B0432E", "3F7FC0", "86A232")[i % 3] + "n", m @ k.place(p * 1.02, Vector((p.x, 0, p.z))), flat=True)
        h.add(k.block(.05, .07, .006, .001), "FFF3DCn", m @ tr(0, .02, -r - .006), flat=True)  # a bit of tape
        return
    h.add(si.outside(out), si.fade(["B57A22", "F0BC3C", "FFE69A"], -.03, tall), m)
    h.add(si.inside(inn), "B57A22", m)
    h.add(vm.torus(r + .006, .017, 28, 6), GOLD, m @ tr(0, -.022, 0))
    for i in range(n):
        a = 2 * math.pi * i / n + math.pi / n
        p = Vector(((r + .045) * math.sin(a), tall + .012, (r + .045) * math.cos(a)))
        if f == 2:
            h.add(vm.ellipsoid(.018, .018, .018, 7, 5), "FFF6CCn", m @ tr(*p))
        q = Vector(((r + .012) * math.sin(a), .030, (r + .012) * math.cos(a)))
        h.add(vm.ellipsoid(.013, .026, .011, 7, 5), ("9FBE3E", "8E4FC0")[i % 2] + "b" if f == 2 else BRINE + "g", m @ k.place(q, Vector((q.x, 0, q.z))))
    if f == 3:
        for i in range(n):  # the points are towers of the town, lights on
            a = 2 * math.pi * i / n + math.pi / n
            house(h, m @ tr((r + .012) * math.sin(a), .0, (r + .012) * math.cos(a)), (.040, .030)[i % 2], (.150, .105)[i % 2], "FFF3DC", ("B0432E", "5B2A78")[i % 2], 2)
    # A velvet cap inside, and one very fine pickle on top.
    h.add(vm.ellipsoid(r * .96, .125, r * .96, 18, 6), "5B2A78" if f == 2 else "22553E", m @ tr(0, .0, 0))
    bm, paint = pickle(.17, .036, bend=.14, seed=2)
    h.add(vm.lathe([(.034, .105), (.044, .125), (.026, .14)], 10, False, False), GOLD, m)
    h.add(bm, paint, m @ tr(0, .21, 0) @ rot(z=-8))
    dill(h, m @ tr(-r * .9, .02, .05) @ rot(z=26), .20)


def scepter(s, c):
    """What the launcher is now: pickle tongs, then a scepter that throws its head."""
    f = s.form
    a, h = s.on("_launcher"), s.on("_hook")
    if f == 1:
        a.add(vm.cylinder(.052, .052, .22, 12, .006), "9C6A3C", tr(0, -.15, .10))
        for y in (-.13, .05):
            a.add(vm.torus(.054, .010, 14, 4), "C98F3Am", tr(0, y, .10))
        a.add(k.block(.07, .16, .10, .012), "7E9E36", tr(0, -.03, .03), flat=True)
        a.add(vm.torus(.052, .009, 14, 4), "var:_coil_mat", tr(0, -.04, .10))
        a.add(k.block(.03, .15, .012, .003), "team", tr(0, -.04, .158), flat=True)
        bm, paint = pickle(.24, .046, bend=.08, seed=3)  # speared on a fork
        h.add(bm, paint, tr(0, -.09, 0))
        for i in range(3):
            g = 2 * math.pi * i / 3
            h.add(vm.tube([(.018 * math.sin(g), .05, .018 * math.cos(g)), (.062 * math.sin(g), .0, .062 * math.cos(g)), (.060 * math.sin(g), -.13, .060 * math.cos(g))], .007, 5), "D9DEE4m")
        return
    glow = f == 3
    a.add(vm.lathe([(.020, -.24), (.034, -.20), (.028, -.15), (.040, -.10), (.030, -.02), (.044, .04), (.034, .10), (.0, .13)], 12), GOLD, tr(0, 0, .10))
    a.add(k.block(.09, .14, .09, .012), "5B2A78" if f == 2 else "22553E", tr(0, -.01, .03), flat=True)
    for y in (-.14, -.06, .02):
        a.add(vm.torus(.044, .008, 14, 4), "var:_coil_mat", tr(0, y, .10))
    a.add(k.block(.03, .15, .012, .003), "team", tr(0, -.04, .152), flat=True)
    # The head: a pickle in a cage of gold, crowned upside down.
    bm, paint = pickle(.17, .040, bend=.05, seed=6)
    h.add(bm, paint if not glow else BRINE + "g", tr(0, -.09, 0))
    for i in range(5):
        g = 2 * math.pi * i / 5
        x, z = math.sin(g), math.cos(g)
        h.add(vm.tube([(.026 * x, .02, .026 * z), (.066 * x, -.05, .066 * z), (.062 * x, -.13, .062 * z), (.020 * x, -.195, .020 * z)], .008, 5), GOLD)
    h.add(vm.torus(.030, .010, 12, 5), GOLD, tr(0, .022, 0))
    h.add(si.ray(.07, .020, .020, .003), GOLD, tr(0, -.185, 0) @ rot(x=180), flat=True)


def taps(pen, col):
    """Four brass spouts where his jets are: brine comes out of them now."""
    for q in (-1, 1):
        for y in (.22, .68):
            m = tr(.27 * q, y, -.34) @ rot(z=25 * q)
            pen.add(vm.lathe([(.0, .055), (.036, .045), (.040, .01), (.030, -.02), (.050, -.055), (.042, -.055)], 10, True, False), col, m)
            pen.add(vm.tube([(-.10 * q, .03, .05), (-.03 * q, .035, 0)], .020, 6), col, m)


def cart(s, c):
    """The pickle cart: a wooden box with jars on top, two wheels and an awning."""
    p, aw = s.on("_stand"), Moved(s.on("_awning"), tr(0, .12, 0))
    wood = lambda co: si.blend(si.rgb("8A5A34"), si.rgb("B07C4A"), .5 + .5 * math.sin(co[1] * 95))
    p.add(k.block(.50, .30, .28, .012), wood, tr(0, -.17, -.20), flat=True)
    for y in (-.30, -.035):
        p.add(k.block(.53, .035, .31, .008), "5E3B22", tr(0, y, -.20), flat=True)
    p.add(k.block(.34, .14, .016, .006), "FFF3DC", tr(0, -.17, -.348), flat=True)
    bm, paint = pickle(.22, .034, seed=8)
    p.add(bm, paint, tr(0, -.17, -.362) @ rot(z=78))
    p.add(k.block(.40, .040, .020, .005), "team", tr(0, -.268, -.350), flat=True)
    for i, x in enumerate((-.155, 0, .155)):
        m = tr(x, -.015, -.20)
        p.add(vm.lathe([(.066, .0), (.070, .02), (.070, .15), (.052, .18), (.052, .195)], 12, True, False), "D8F0A0c", m)
        p.add(vm.lathe([(.060, .008), (.062, .13), (.0, .132)], 12), "A9C43Aa", m)
        p.add(vm.cylinder(.060, .058, .028, 12, .005), ("E0A828m", "B0432E", "E0A828m")[i], m @ tr(0, .192, 0))
        q = s.on("_pickles[%d]" % i)
        for j in range(3):
            g = 2.1 * j + i
            bm, paint = pickle(.11, .019, n=6, bumps=0)
            q.add(bm, paint, tr(x * (1 - .12 / .155) + .026 * math.cos(g), -.055 + .01 * j, .026 * math.sin(g)) @ rot(z=8 * (j - 1), x=6))
    for x in (-.235, .235):
        for z in (-.32, -.08):
            aw.add(vm.tube([(x, -.53, z + .20), (x, .02, z + .20)], .013, 6), "7A4E2C")
    # Six stripes sloping to the back, with a scalloped edge.
    for i in range(8):
        x0, x1 = -.31 + .0775 * i, -.31 + .0775 * (i + 1)
        prof = [(.155, .000), (.150, .050), (.02, .115), (-.13, .070), (-.215, .015), (-.225, -.050)]
        g = [[Vector((x, y - (.022 * math.sin(math.pi * e) if j in (0, 5) else 0), z)) for j, (z, y) in enumerate(prof)] for x, e in ((x0, 0), ((x0 + x1) / 2, 1), (x1, 0))]
        out, inn = k.shell(g, .010)
        aw.add(out, ("7E9E36", "FFF3DC")[i % 2])
        aw.add(inn, "E3D2AE")
    for name, q in (("_wheel_l", 1), ("_wheel_r", -1)):
        w = s.on(name)
        w.add(vm.moved(vm.torus(.135, .016, 20, 6), rot(z=90)), "5E3B22")
        w.add(vm.moved(vm.cylinder(.030, .030, .05, 9, .004), rot(z=90)), "C98F3Am", tr(.025, 0, 0))
        for i in range(6):
            w.add(vm.tube([(0, 0, 0), (0, .13 * math.cos(math.pi * i / 3), .13 * math.sin(math.pi * i / 3))], .010, 4), "B07C4A")


def robe(s, c):
    f = s.form
    out_c, deep, lin = {2: ("6E3494", "3A1A52", "F4E9D2"), 3: ("2F7A58", "143A2B", "F0D88A")}[f]
    lo = s.b.bone("_robe_low")
    pen = s.on("_robe_top", vm.split(s.b.bone("_robe_top"), lo, -.60, .24), like="torso")

    def at(u, t, lift=0.0):
        a = math.pi - u * math.radians(lerp(128, 112, t))
        w = .022 * smoothstep(.1, .8, t) * math.cos(a * 9)
        rx = lerp(.30, .52, t ** .9) * (1 + w) + lift
        rz = lerp(.20, .50, t ** .9) * (1 + w) + lift
        return Vector((rx * math.sin(a), .68 - 1.30 * t + .06 * u * u * t, rz * math.cos(a)))
    us, ts = [-1 + i / 16 for i in range(33)], [0, .08, .2, .35, .5, .65, .8, .9, 1.0]
    out, inn = k.shell([[at(u, t) for t in ts] for u in us], .014)
    pen.add(si.outside(out), si.fade([deep, out_c, out_c] if f == 2 else ["D8F25A", "86A232", "2F6E52", "143A2B"], -.62, .68))
    pen.add(si.inside(inn), lin)
    # Ermine down both edges and along the hem: a fat white roll with dark tails.
    rim = [at(-1, t, .006) for t in ts] + [at(u, 1, .006) for u in us[2:-1:2]] + [at(1, t, .006) for t in ts[::-1]]
    pen.add(vm.tube(rim, .036, 7), "FFF8EA" if f == 2 else GOLD)
    for i in range(1, len(rim) - 1, 2) if f == 2 else ():
        p = rim[i]
        o = Vector((p.x, .1, p.z)).normalized()
        pen.add(si.ray(.045, .012, .010, .002), "3E4A18", k.place(p + o * .034, o) @ rot(z=180), flat=True)
    band = [[at(u, t, .010) for t in (.855, .895)] for u in us]
    pen.add(si.outside(k.shell(band, .008)[0]), "team")
    for u in (-.72, -.36, 0, .36, .72):  # gold pickles sewn on the back
        for t in ((.42, .70) if f == 2 else (.70,)):
            p = at(u, t, .012)
            pen.add(si.badge([(.022 * math.cos(g) + .008 * math.sin(g) ** 2, .050 * math.sin(g)) for g in (math.radians(36 * i) for i in range(10))], .008), "F0BC3Cn", k.place(p, Vector((p.x, .1, p.z)).normalized()) @ rot(z=20), flat=True)
    if f == 3:  # the town's lights, on the robe's sky
        rnd = random.Random(5)
        for i in range(34):
            u, t = rnd.uniform(-.92, .92), rnd.uniform(.30, .78)
            p = at(u, t, .010)
            pen.add(k.block(.016, .024, .008, .001), "FFE27Ag", k.place(p, Vector((p.x, .1, p.z)).normalized()), flat=True)
    # The ermine collar over both shoulders.
    t = s.on("torso")
    for n, (y, r, z, fat) in enumerate(((.700, .245, .200, .050), (.640, .315, .240, .060))):
        if f == 3:  # a ruff of dill in place of the fur
            for i in range(26):
                a = 2 * math.pi * (i + .5 * n) / 26
                t.add(si.ray(.13, .062, .016, .006), ("5F8A2A", "A9C850")[(i + n) % 2], tr(r * .80 * math.sin(a), y, z * .80 * math.cos(a)) @ rot(y=math.degrees(a)) @ rot(x=68 + 22 * n), flat=True)
            continue
        t.add(vm.torus(1, fat / r, 30, 7), "FFF8EA", tr(0, y, 0) @ vm.scl(r, r * .85, z))
        for i in range(11 + 3 * n):
            a = 2 * math.pi * i / (11 + 3 * n)
            o = Vector((math.sin(a), .35, math.cos(a))).normalized()
            t.add(si.ray(.050, .013, .010, .002), "3E4A18", k.place(Vector((r * math.sin(a), y, z * math.cos(a))) + o * fat * .96, o) @ rot(z=180), flat=True)
    # A chain of office with a jar seal.
    pts = [Vector((.21 * math.sin(math.radians(g)), .60 - .13 * math.cos(math.radians(g)) ** 2, .20 + .085 * math.cos(math.radians(g)))) for g in range(-75, 76, 15)]
    for p in pts:
        t.add(vm.ellipsoid(.021, .021, .014, 7, 5), GOLD, tr(*p))
    t.add(vm.moved(vm.cylinder(.056, .056, .022, 14, .005), rot(x=84)), GOLD, tr(0, .405, .262))
    t.add(vm.moved(vm.cylinder(.040, .040, .012, 12, .003), rot(x=84)), BRINE + "g", tr(0, .406, .283))


def throne(s, c):
    """A gold throne back round a pane of brine with pickles hanging in it."""
    p, aw = s.on("_stand"), Moved(s.on("_awning"), tr(0, .12, 0))
    for q in (-1, 1):
        p.add(vm.lathe([(.040, -.34), (.046, -.30), (.030, -.27), (.034, .30), (.046, .34), (.036, .38)], 10), GOLD, tr(.255 * q, 0, -.20))
        aw.add(vm.lathe([(.0, .0), (.036, .02), (.046, .055), (.030, .09), (.012, .11), (.0, .16)], 10), GOLD, tr(.255 * q, -.14, 0))
    p.add(k.block(.56, .075, .13, .014), GOLD, tr(0, -.32, -.20), flat=True)
    p.add(k.block(.50, .64, .060, .012), "B7DA3Ca", tr(0, .03, -.20), flat=True)
    for x in (-.246, .246):
        p.add(k.block(.010, .64, .085, .003), "E9FFD0c", tr(x, .03, -.20), flat=True)
    p.add(k.block(.38, .045, .020, .006), "team", tr(0, -.32, -.272), flat=True)
    for i in range(3):
        q = s.on("_pickles[%d]" % i)
        for j, (y, lean) in enumerate(((-.16, 14), (.10, -18))):
            bm, paint = pickle((.21, .24, .20)[i], .036, bend=.12, seed=i + 3 * j)
            q.add(bm, paint, tr((-.02, 0, .02)[i], y + .03 * i, 0) @ rot(z=lean * (1, -1, 1)[i]))
    # The top: an arch of gold with a great crowned pickle in the middle.
    arch = [(-.29, -.16), (.29, -.16), (.27, -.05), (.19, .03), (.10, .06), (0, .13), (-.10, .06), (-.19, .03), (-.27, -.05)]
    aw.add(vm.slab(arch, .075, .012, 1), GOLD, flat=True)
    inner = [(x * .74, y * .62 - .035) for x, y in arch]
    aw.add(vm.slab(inner, .092, .006, 1), "5B2A78", flat=True)
    bm, paint = pickle(.24, .044, bend=.10, seed=12)
    for z in (-.052, .052):
        aw.add(vm.merge(bm), paint, tr(0, -.045, z) @ rot(z=62))
    for i in range(5):
        aw.add(si.ray(.13 - .03 * abs(i - 2), .024, .018, .003), GOLD, tr(0, .08, 0) @ rot(z=30 - 15 * i) @ tr(0, .02, 0), flat=True)
    taps(s.on("torso"), GOLD)


def house(pen, m, w, h, wall, roof, lit=2):
    """One tiny house or tower, its windows alight."""
    pen.add(vm.cylinder(w, w * .94, h, 8, .002), wall, m, flat=True)
    pen.add(vm.lathe([(w * 1.28, h), (w * .55, h + w * 1.5), (.0, h + w * 3.0)], 8), roof, m, flat=True)
    for i in range(lit):
        for g in range(4):
            a = math.radians(45 + 90 * g + 30 * i)
            pen.add(k.block(w * .34, w * .52, w * .16, .0008), "FFE27Ag", m @ tr(w * .96 * math.sin(a), h * (.38 + .36 * i), w * .96 * math.cos(a)) @ rot(y=math.degrees(a)), flat=True)


def kingdom(s, c):
    """The jar: a castle on a hill of dill, alight, in brine; the guard on the lid."""
    p, aw = s.on("_stand"), s.on("_awning")
    at = tr(0, 0, -.20)
    p.add(vm.lathe([(.0, -.425), (.245, -.425), (.252, -.400), (.252, -.365), (.235, -.350)], 24), GOLD, at)
    p.add(vm.torus(.252, .015, 30, 5), "team", at @ tr(0, -.365, 0))
    p.add(vm.lathe([(.235, -.355), (.258, -.30), (.262, -.05), (.258, .17), (.225, .255), (.200, .28), (.200, .335)], 26, False, False), "A9CC4Ac", at)
    p.add(vm.lathe([(.236, .10), (.240, .115), (.0, .118)], 22), "D8F25Aa", at)
    # The far wall of the brine, just clear of the robe, is solid and bright, so the castle stands out.
    wall = [[Vector((r * math.sin(g), y, min(r * math.cos(g), .02 + .06 * (y + .3)))) for r, y in ((.215, -.35), (.238, -.29), (.242, -.05), (.240, .10))] for g in (math.radians(12.5 * i - 100) for i in range(17))]
    p.add(vm.merge(*k.shell(wall, .006)), "9CC42Eg", at)
    at = at @ tr(0, -.08, 0)
    # The hill and the castle on it.
    p.add(vm.lathe([(.225, -.275), (.215, -.20), (.150, -.12), (.105, -.085), (.0, -.080)], 12), si.fade(["3E5A1C", "7C9A34", "C4E84A"], -.27, -.08), at, flat=True)
    house(p, at @ tr(0, -.085, 0), .056, .200, "FFF3DC", "B0432E", 3)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        house(p, at @ tr(.095 * math.sin(a), -.105, .095 * math.cos(a)), .031, .135, "FFF3DC", "5B2A78", 2)
    for i in range(9):
        a = math.radians(40 * i + 12)
        house(p, at @ tr(.175 * math.sin(a), -.185 - .012 * (i % 2), .175 * math.cos(a)), .021, .036, ("FFF3DC", "F2D9A0")[i % 2], ("86A232", "B0432E", "C98F3A")[i % 3], 1)
    for i in range(3):  # pickles pass overhead like whales
        q = s.on("_pickles[%d]" % i)
        bm, paint = pickle(.13, .025, bend=.12, seed=i, n=7, bumps=6)
        q.add(bm, paint, tr((-.02, .02, -.01)[i], (-.07, -.01, -.12)[i], (.13, -.13, .10)[i]) @ rot(y=70 * i, z=80))
    aw.add(vm.lathe([(.0, .06), (.232, .06), (.246, .045), (.246, -.060), (.228, -.075), (.215, -.06)], 26, True, False), GOLD)
    for i in range(20):
        a = math.radians(18 * i)
        aw.add(vm.ellipsoid(.010, .040, .010, 5, 3), GOLD_DK, tr(.246 * math.sin(a), -.008, .246 * math.cos(a)))
    aw.add(vm.torus(.236, .012, 30, 5), "team", tr(0, .058, 0))
    # The Pickler, small as a cat and a giant to the town below.
    g, gh, ga = (Moved(s.on(q), vm.scl(.78, .78, .78)) for q in ("_guard", "_guard_head", "_guard_arm"))
    hull, coat = "4B505E", "B0432E"
    g.add(vm.moved(vm.loft([(-.17, .06, .05, 2.6), (-.13, .095, .085, 2.8), (.02, .105, .095, 2.8), (.12, .092, .085, 2.6), (.16, .05, .045, 2.4)], 14), rot(x=90)), coat, tr(0, .155, 0))
    g.add(vm.torus(.108, .012, 20, 5), "FFF8EA", tr(0, .155, .03) @ rot(x=90))
    g.add(vm.ellipsoid(.040, .040, .022, 10, 6), "core", tr(0, .150, .158))
    g.add(vm.torus(.044, .010, 12, 5), GOLD, tr(0, .150, .158) @ rot(x=90))
    for x in (-.075, .075):
        for z in (-.10, .09):
            g.add(vm.tube([(x, .13, z), (x * 1.35, .07, z), (x * 1.25, .012, z + .01)], .02, 6, [.026, .020, .018]), hull)
            g.add(k.block(.045, .022, .065, .006), "team", tr(x * 1.25, .008, z + .02), flat=True)
        g.add(vm.ellipsoid(.030, .018, .030, 8, 4), GOLD, tr(x * 1.25, .235, .08))
        g.add(k.block(.10, .010, .15, .003), "3F4A86", tr(x * 2.0, .215, -.06) @ rot(z=-16 if x > 0 else 16), flat=True)
    gh.add(vm.ellipsoid(.072, .064, .082, 12, 8), hull, tr(0, 0, .02))
    gh.add(k.block(.090, .020, .02, .004), BRINE + "g", tr(0, .0, .095), flat=True)
    gh.add(vm.torus(.076, .008, 16, 4), GOLD, tr(0, -.012, .02) @ rot(x=6))
    gh.add(vm.loft([(.03, .078, .078, 2), (.07, .092, .092, 2), (.17, .094, .094, 2), (.225, .070, .070, 2), (.245, .03, .03, 2)], 12), "1C1A22", tr(0, 0, .005))
    gh.add(vm.ellipsoid(.014, .045, .014, 6, 4), "9FBE3Eb", tr(.09, .15, .01))
    ga.add(vm.tube([(0, -.17, 0), (0, .30, 0)], .010, 6), "7A4E2C")
    ga.add(vm.slab([(.0, -.05), (.075, -.075), (.095, .0), (.075, .06), (.0, .035)], .014, .004, 1), "D9DEE4m", tr(.006, .24, 0), flat=True)
    ga.add(si.ray(.11, .016, .014, .002), "D9DEE4m", tr(0, .28, 0), flat=True)
    taps(s.on("torso"), GOLD)
    # A quarter of the town on each shoulder.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        a = s.on(name)
        a.add(vm.ellipsoid(.125, .085, .155, 14, 7), "86A232", tr(.045 * q, .045, 0))
        a.add(vm.torus(1, .10, 22, 5), GOLD, tr(.045 * q, .030, 0) @ vm.scl(.125, .13, .155))
        for i, (x, z, w, h) in enumerate(((.045, 0, .036, .085), (.075, .080, .024, .045), (.070, -.085, .026, .050), (.005, .085, .020, .035), (.0, -.08, .020, .034))):
            house(a, tr(x * q, .110 - abs(z) * .45, z), w, h, ("F6E3B0", "FFF3DC")[i % 2], ("5B2A78", "B0432E", "C98F3A")[i % 3], 2 if i == 0 else 1)


def build(b, form):
    s = Skin(b, __file__, form)
    c = LOOK[form]
    dress(s, c)
    apron(s, c)
    crown(s, c)
    scepter(s, c)
    mustache(s)
    if form == 1:
        cart(s, c)
        r = s.on("_robe_top", like="torso")  # the bow and tails of his apron strings
        for q in (-1, 1):
            r.add(vm.tube([(.0, .16, -.205), (.06 * q, .19, -.225), (.085 * q, .15, -.225), (.0, .155, -.210)], .012, 5), "7E9E36")
        dill(s.on("head"), tr(.215, .02, -.03) @ rot(z=-20), .17)
        for name in ("arm_l", "arm_r"):  # sleeve garters
            s.on(name).add(vm.torus(.098, .011, 18, 5), "B0432E", tr(0, -.12, 0))
    else:
        robe(s, c)
        (throne if form == 2 else kingdom)(s, c)
    slim(b, 24600)
