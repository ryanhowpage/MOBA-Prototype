"""Thousand Lanterns (Flagship): Knell, who carries one for everyone.

Form 1, One Lantern: a plain gray traveling cloak, a paper hat, a bamboo staff
with one small bell, and a single paper lantern on her shoulder.
Form 2, The River: a robe painted like dark water with lanterns afloat along
its hem, a wide lacquered hat, a bronze bell.
Form 3, All Of Them: plum and gold with small lit lanterns from the shoulders
to the hem, a tail of lanterns behind her and a great golden bell.

Pivots of its own (entities/models/skins/knell_thousand_lanterns.gd): `_fan`
with `_ribs`, `_lights`, `_robe_l`, `_robe_r`, `_robe_back` with `_low`, `_ribbon`.
"""

import math

import vm
from skinkit import Skin
from skins import _night as night
from skins import _sea_life as sea
from skins._court import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import knell as own
from voyagers import o6kit as k

LIT, PAPER = "FFBE62g", "FFE2A6g"
LOOKS = [
    dict(robe="8F8B82", over="68645D", low="4E4A44", mantle="76716A", lining="3A3733", gold="A58A5Cm", bronze="8E7A58", cord="CDBE9E", stole="B9B09C", stole_dk="8C8474", wood="6A4F34", dark="33291F", iron="55504A", glove="5E5444", mask="7A6A52", mask_dk="4A4034"),
    dict(robe="1E3B3E", over="17292D", low="0E1B20", mantle="203438", lining="0C1518", gold="D2A04Cm", bronze="B5763A", cord="E8D6A8", stole="E9DDC0", stole_dk="A89B78", wood="4A2A20", dark="24150F", iron="3A3330", glove="3A3E3C", mask="B5763A", mask_dk="6A3E1E"),
    dict(robe="6A2A58", over="4A1A40", low="2C0F28", mantle="5A224C", lining="240C20", gold="F0BC58m", bronze="E2AC48", cord="FFE2A0", stole="F6E2B0", stole_dk="C79A48", wood="5A2A28", dark="2C1218", iron="8A6430", glove="F2E4C8", mask="EBBB5C", mask_dk="8A5A1E"),
]


def by_height(low, top, y0, y1):
    a, b = sea.rgb(low), sea.rgb(top)
    return lambda co: sea.blend(a, b, smoothstep(y0, y1, co[1]))


def lantern(pen, at, r, look, color=LIT, sides=8, tail=True, cord=.03):
    """A small round paper lantern hanging from the place `at`."""
    m = tr(*(Vector(at) + Vector((0, -cord, 0))))
    prof = [(.52, .0), (.94, -.45), (.94, -1.45), (.50, -1.90)] if sides < 8 else [(.52, .0), (.92, -.42), (1.0, -.95), (.90, -1.48), (.50, -1.90)]
    pen.add(vm.lathe([(x * r, y * r) for x, y in prof], sides, cap0=False, cap1=False), color, m, ao=False)
    for y, q in ((.06, 1), (-1.96, -1)):
        pen.add(vm.cylinder(r * .54, r * .54, r * .20, min(sides, 6)), look["dark"] + "n", m @ tr(0, r * (y - .10), 0))
    if cord > 0:
        pen.add(vm.tube([(0, cord, 0), (0, 0, 0)], r * .07, 3), look["cord"] + "n", m)
    if tail:
        pen.add(vm.tube([(0, -2.0 * r, 0), (0, -2.9 * r, 0)], r * .13, 4, [r * .08, r * .17]), look["gold"][:6] + "n", m)


# ------------------------------------------------------------------ cloth

def panels(s, form):
    """The over-robe in three hanging parts, each in two halves."""
    c, b = s.look, s.b
    long = (1.22, 1.16, 1.24)[form - 1]
    for name, d0, d1, off in (("_robe_back", 122, 238, .0), ("_robe_l", 25, 128, .010), ("_robe_r", 232, 335, .010)):
        up, low = b.bone(name), b.bone(name + "_low")

        def rule(co, up=up, low=low):
            w = smoothstep(-.20, -.40, co[1])
            return {q: x for q, x in {up: 1 - w, low: w}.items() if x > 0}
        pen = s.on(name, weights=rule, like="robe")

        def at(u, t, lift=0.0, d0=d0, d1=d1, off=off):
            q = own.over_pt(lerp(d0, d1, u), t * long, off + lift)
            if form == 1:   # a frayed traveling cloak
                q.y += .012 * math.sin(u * 31) * t ** 6
            return q
        n, ts = 14, [0, .13, .28, .43, .58, .72, .86, 1]
        out, lin = k.shell([[at(i / n, t) for t in ts] for i in range(n + 1)], .012)
        if form == 2:
            paint = water(c)
        else:
            paint = by_height(c["low"], c["over"], -.66, -.10)
        pen.add(out, paint)
        pen.add(lin, c["lining"] + "n")
        rim = [at(i / n, .985, .003) for i in range(n + 1)]
        pen.add(vm.tube(rim, .0085, 5), c["gold"] if form > 1 else c["low"])
        for u in (0, 1):
            pen.add(vm.tube([at(u, j / 8, .003) for j in range(9)], .0075, 5), c["gold"] if form > 1 else c["over"])
        pen.add(k.sweep([at(lerp(.02, .98, i / n), .80, .005) for i in range(n + 1)], (0, 1, 0), k.ring_pts(.0110, .0060, 4)), "team", ao=False)
        if form == 1 and name != "_robe_r":     # it has been mended
            for u, t, w in ((.35, .55, .055), (.68, .36, .045)):
                p = at(u, t, .010)
                e = (at(u + .03, t) - at(u - .03, t)).cross(at(u, t - .03) - at(u, t + .03))
                m = k.place(p, e if e.dot(Vector((p.x, 0, p.z))) > 0 else -e)
                pen.add(k.block(w * 1.7, w * 1.9, .008, .003), "A79C86", m @ rot(z=12), flat=True)
                for i in range(4):
                    pen.add(k.bar(.004, .018, .004), c["cord"] + "n", m @ rot(z=12) @ tr(w * (-.6 + .4 * i), w * .95, .005))
        if form == 2:       # the current, in thin pale lines
            for j, t in enumerate((.42, .55, .66, .90)):
                line = [at(i / 20, t + .022 * math.sin(i * .9 + j * 2 + d0), .006) for i in range(1, 20)]
                pen.add(vm.tube(line, .004, 4, [.0042 * math.sin(math.pi * (i + .5) / 19) + .0006 for i in range(19)]), "8FB5A4n")
        if form == 3:       # gold clouds along the hem
            for i in range(5):
                u = (i + .5) / 5
                for dx, dt, r in ((-.035, 0, .024), (0, -.03, .031), (.035, 0, .024)):
                    p = at(u + dx * 1.3, .915 + dt, .007)
                    e = (at(u + .03, .9) - at(u - .03, .9)).cross(at(u, .86) - at(u, .94))
                    pen.add(vm.torus(r, .0045, 9, 3), c["gold"], k.place(p, e if e.dot(Vector((p.x, 0, p.z))) > 0 else -e) @ rot(x=90))


def water(c):
    deep, mid, light = sea.rgb(c["low"]), sea.rgb(c["robe"]), sea.rgb("4E7A74")

    def paint(co):
        a = math.atan2(co[0], co[2])
        w = math.sin(co[1] * 24 + 2.0 * math.sin(a * 3 + co[1] * 5))
        q = sea.blend(deep, mid, .5 + .5 * w)
        return sea.blend(q, light, .55 * smoothstep(.72, 1.0, w) * smoothstep(.15, -.55, co[1]))
    return paint


def hat(s, form):
    c, h = s.look, s.on("head")
    if form == 3:
        # A crown of gold pins over the hood, a small lantern moon in the middle.
        for i in range(7):
            a = math.radians(-66 + 22 * i)
            root = Vector((math.sin(a) * .150, .255 + math.cos(a) * .062, .010))
            d = Vector((math.sin(a), math.cos(a), -.18)).normalized()
            ln = .165 - .020 * abs(i - 3)
            h.add(vm.tube([root, root + d * ln * .5, root + d * ln], .008, 6, [.009, .007, .004]), c["gold"])
            h.add(vm.ellipsoid(.016, .016, .016, 8, 6), PAPER, tr(*(root + d * ln)), ao=False)
        h.add(vm.tube([Vector((math.sin(math.radians(x)) * .165, .245 + math.cos(math.radians(x)) * .070, .016)) for x in range(-84, 85, 12)], .015, 7), c["gold"])
    else:
        wide, high = ((.300, .150), (.375, .125))[form - 1]
        top = (0, .300, -.030)
        if form == 1:
            prof = [(.0, high), (.040, high * .90), (.150, high * .45), (.255, high * .04), (wide, -high * .18)]
            paint = by_height("E9DCBE", "C9B58C", .28, .46)
        else:
            prof = [(.0, high), (.055, high * .93), (.120, high * .55), (.250, high * .20), (.345, high * .06), (wide, high * .16)]
            paint = by_height("5A2016", "2A0F0C", .30, .42)
        m = tr(*top) @ rot(x=-7)
        h.add(vm.lathe(prof, 28, cap1=False), paint, m)
        h.add(vm.lathe([(r * .985, y - .012) for r, y in prof], 24, cap1=False), ("8A7850" if form == 1 else "C79A4C") + "n", m)
        for i in range(12 if form == 1 else 16):
            a = math.tau * i / (12 if form == 1 else 16)
            pts = [m @ Vector((math.sin(a) * r, y + .003, math.cos(a) * r)) for r, y in prof[1:]]
            h.add(vm.tube(pts, .003, 4), ("A8925F" if form == 1 else "D2A04C") + "n")
        r, y = prof[-1]
        h.add(vm.torus(r, .008, 30, 5), "A8925F" if form == 1 else c["gold"], m @ tr(0, y, 0))
        h.add(vm.ellipsoid(.022, .022, .022, 8, 6), c["cord"] if form == 1 else c["gold"], m @ tr(0, high, 0))
        # Cords that tie it under the chin.
        for q in (-1, 1):
            h.add(vm.tube([(.170 * q, .300, .045), (.150 * q, .10, .120), (.070 * q, -.085, .150), (0, -.115, .150)], .006, 5), c["cord"] + "n")
    p = s.on("_ribbon")
    for q, ln in ((-1, .46), (1, .56)) if form > 1 else ((1, .26),):
        g = []
        for i in range(3):
            x = (i - 1) * .022
            g.append([Vector((x + q * (.018 + .070 * v), .0 - ln * v, -.020 - .090 * math.sin(v * 2.2) + .012 * math.sin(v * 7 + q))) for v in [j / 9 for j in range(10)]])
        o, l = k.shell(g, .005)
        col = ("CDBE9E", "D2A04C", "F6D27C")[form - 1]
        p.add(o, col)
        p.add(l, col + "n")
        if form > 1:
            lantern(p, g[1][-1], .024, c, tail=False, cord=.0)


# ------------------------------------------------------------------ staff and bell

def staff(s, form):
    c, pen = s.look, s.on("_staff")
    line = [(-1.16, 0, .020), (-.80, .003, .021), (-.40, -.003, .021), (0, 0, .0205), (.40, .004, .0205), (.80, -.002, .0205), (1.05, -.012, .0200), (1.22, -.012, .0195),
            (1.33, .022, .0190), (1.395, .090, .0180), (1.415, .175, .0170), (1.385, .262, .0155), (1.320, .320, .0145), (1.262, .342, .0135)]
    bark = [("C2A662", "8E7440"), ("5A2016", "2A0F0C"), ("F2C468", "A8742C")][form - 1]
    pen.add(vm.tube([(0, y, z) for y, z, _ in line], .02, 10, [r for _, _, r in line]), by_height(bark[1], bark[0], -1.1, .9))
    for i, y in enumerate((-1.02, -.74, -.46, -.18, .20, .48, .76, 1.04)):
        z = -.010 if y > 1 else 0
        pen.add(vm.torus(.0225, .0052, 12, 5), ("8A7038", "D2A04Cm", "FFE09Am")[form - 1], tr(0, y, z))
    pen.add(vm.lathe([(.0, -1.200), (.020, -1.200), (.028, -1.180), (.027, -1.110), (.0, -1.105)], 12), c["iron"] if form == 1 else c["gold"])
    if form == 1:       # two leaves it still has, and a cord round the crook
        for a, y in ((40, 1.02), (215, .76)):
            d = Vector((math.sin(math.radians(a)), .25, math.cos(math.radians(a))))
            from skins import _sky as sky
            pen.add(sky.leaf(.150, .034, .005, .02), "8E9A58", tr(0, y, 0) @ rot(y=a) @ rot(x=72))
        for j in range(4):
            pen.add(vm.torus(.0245, .0060, 10, 4), c["cord"] + "n", tr(0, 1.13 + .012 * j, -.012))
    if form == 3:       # little lanterns down the crook
        for y, z, r in ((1.402, .110, .026), (1.330, .016, .022)):
            lantern(pen, (0, y, z), r, c, PAPER, tail=False, cord=.02)
        pen.add(vm.moved(vm.torus(.052, .009, 20, 6), rot(z=90)), c["gold"], tr(0, 1.475, .175))
    pen.add(vm.torus(.0205, .0062, 12, 5), c["iron"] + "m", tr(0, 1.245, .345) @ rot(z=90))


def great_bell(s, form):
    c, bell, clap = s.look, s.on("_bell"), s.on("_clapper")
    if form == 1:
        z = .46
        bell.add(vm.tube([(0, .010, 0), (0, -.075, 0)], .005, 5), c["cord"] + "n")
        bell.add(vm.lathe([(r * z, y * z - .055) for r, y in own.BELL], 20, cap1=False), "9A7A4Am")
        bell.add(vm.lathe([(.084, -.271), (.058, -.200), (.045, -.120), (.0, -.095)], 16, cap0=False), "4A3A26n")
        for y, r in ((-.115, .051), (-.250, .089)):
            bell.add(vm.torus(r, .0040, 20, 4), "C9A768m", tr(0, y, 0))
        bell.add(vm.torus(.070, .0050, 18, 4), "var:_ring_mat", tr(0, -.262, 0), ao=False)
        clap.add(vm.tube([(0, .02, 0), (0, -.130, 0)], .004, 4), c["iron"] + "m")
        clap.add(vm.ellipsoid(.020, .020, .020, 8, 6), c["iron"] + "m", tr(0, -.140, 0))
        return
    # The bell of the later forms is the old one, cast again: bronze, then gold.
    lo, hi = (("6A3E1E", "C08A48"), ("9A5E1C", "F4C262"))[form - 2]
    bell.add(vm.torus(.022, .0072, 12, 5), c["iron"] + "m", tr(0, -.014, 0) @ rot(x=90))
    bell.add(vm.lathe(own.BELL, 26, cap1=False), hi + "m")
    bell.add(vm.lathe([(.186, -.470), (.162, -.420), (.128, -.330), (.106, -.220), (.092, -.120), (.0, -.080)], 22, cap0=False), ("3A2212n", "FFD27Eg")[form - 2])
    for y, r, w in ((-.128, .1085, .0062), (-.238, .1215, .0066), (-.332, .1425, .0070), (-.418, .1800, .0062)):
        bell.add(vm.torus(r, w, 24, 4), lo + "m", tr(0, y, 0))
    for i in range(10):         # a row of small round lanterns cast in its side
        a = math.tau * i / 10
        p = Vector((math.sin(a) * .131, -.286, math.cos(a) * .131))
        bell.add(vm.ellipsoid(.017, .022, .010, 8, 6), LIT if form == 3 else lo + "m", k.place(p, (math.sin(a), -.18, math.cos(a))), ao=form < 3)
    bell.add(vm.torus(.168, .0075, 28, 5), "var:_ring_mat", tr(0, -.452, 0), ao=False)
    clap.add(vm.tube([(0, .02, 0), (0, -.20, 0), (0, -.345, 0)], .0085, 6), c["iron"] + "m")
    clap.add(vm.lathe([(.0, -.405), (.026, -.396), (.036, -.372), (.030, -.345), (.0, -.330)], 12), c["iron"] + "m")


# ------------------------------------------------------------------ lanterns

def first(s, form):
    """The first lantern. It never changes."""
    c, t, q = s.look, s.on("torso"), s.on("_lantern")
    t.add(vm.tube([(.195, .610, -.06), (.230, .660, -.075), (.262, .840, -.075), (.262, .955, -.050), (.240, .985, -.020), (.235, .972, -.020)], .009, 6), "8E7440" if form < 3 else c["gold"])
    prof = [(.038, .238), (.070, .205), (.084, .145), (.080, .080), (.056, .034), (.036, .024)]
    q.add(vm.lathe(prof[::-1], 16, cap0=False, cap1=False), "FFD68Ag", ao=False)
    for r, y in prof[1:-1]:
        q.add(vm.torus(r + .001, .0030, 16, 4), "9A7038n", tr(0, y, 0))
    for y in (.012, .236):
        q.add(vm.cylinder(.042, .042, .018, 12), "4A3322", tr(0, y, 0))
    q.add(vm.tube([(0, .252, 0), (0, .274, 0)], .004, 4), "4A3322n")
    q.add(vm.tube([(0, .012, 0), (0, -.060, 0)], .006, 5, [.004, .009]), "CDBE9En")


def lights(s, form):
    c = s.look
    left, right, back = (s.on("_lights[%d]" % i, like="robe") for i in range(3))
    if form == 1:       # a folded paper charm on a string
        for pen, q in ((left, 1), (right, -1)):
            p = own.over_pt(62 * q, .12, .030)
            pen.add(vm.tube([p + Vector((0, .03, 0)), p + Vector((0, -.10, .006))], .004, 4), c["cord"] + "n")
            n = Vector((p.x, 0, p.z)).normalized()
            m = k.place(p + Vector((0, -.10, .008)), n)
            for i in range(4):
                pen.add(k.block(.040, .040, .006, .002), "F4EEDC", m @ tr(.014 * (1 if i % 2 else -1), -.026 - .036 * i, .003 * i) @ rot(z=14 if i % 2 else -14), flat=True)
    elif form == 2:     # afloat along the hem, each on a ring of its own light
        for pen, degs in ((left, (38, 68, 98)), (right, (322, 292, 262)), (back, (138, 180, 222))):
            for i, d in enumerate(degs):
                p = own.robe_pt(d, .955, .058)
                m = tr(*p) @ rot(y=d)
                r = .046 if i == 1 else .038
                pen.add(k.block(r * 2.3, .012, r * 2.3, .003), "6A4526", m, flat=True)
                pen.add(vm.moved(k.block(r * 1.8, r * 2.3, r * 1.8, .006, (1.10, 1.10)), tr(0, r * 1.25, 0)), LIT, m, flat=True, ao=False)
                for x in (-1, 1):
                    for z in (-1, 1):
                        pen.add(k.bar(.005, r * 2.3, .005), "6A4526n", m @ tr(x * r * .92, r * 1.25, z * r * .92))
                pen.add(vm.torus(r * 1.75, .0035, 20, 4), PAPER, m @ tr(0, -.004, 0), ao=False)
    else:               # row under row, from her belt to the hem
        for pen, d0, d1 in ((left, 34, 118), (right, 326, 242), (back, 132, 228)):
            for j, (t, n, r) in enumerate(((.20, 4, .021), (.50, 4, .025), (.80, 5, .029))):
                cord = [own.over_pt(lerp(d0, d1, i / 12), t * 1.22 + .030 * math.sin(math.pi * (i / 12 * (n - 1) % 1.0)), .024) for i in range(13)]
                pen.add(vm.tube(cord, .0042, 4), c["gold"])
                for i in range(n):
                    p = own.over_pt(lerp(d0, d1, i / (n - 1)), t * 1.22, .036)
                    lantern(pen, p, r, c, LIT if (i + j) % 2 else PAPER, 6, tail=j == 2, cord=.010)


def mantle_lights(s):
    """Form 3: a row of lanterns round the edge of her mantle."""
    c, t = s.look, s.on("torso")
    for i in range(14):
        a = math.radians(360 / 14 * (i + .5))
        p = Vector((math.sin(a) * .362, .372 + .022 * abs(math.sin(a)), math.cos(a) * .244))
        lantern(t, p, .022, c, LIT if i % 2 else PAPER, 6, cord=.008)


def fan(s):
    """Form 3: the open tail. Five long silk feathers, a lantern on every tip."""
    c = s.look
    hub = s.on("_fan")
    hub.add(vm.moved(vm.lathe([(.0, -.030), (.080, -.026), (.092, .0), (.080, .024), (.0, .034)], 20), rot(x=-90)), c["gold"])
    s.light("torso", (0, .400, -.275), .13)
    hub.add(vm.moved(vm.torus(.066, .010, 22, 5), rot(x=90)), "team", tr(0, 0, -.036), ao=False)
    plum, wine, gold = sea.rgb("7A3466"), sea.rgb("3E1636"), sea.rgb("F0BC58")
    for i in range(5):
        pen = s.on("_ribs[%d]" % i)
        ln = (.62, .70, .76, .70, .62)[i]
        half = lambda v: .118 * math.sin(math.pi * min(.06 + .80 * v ** 1.15, 1.0)) ** .9
        bow = lambda v: -.020 - .14 * math.sin(v * 1.5) * v
        g = [[Vector((u / 3 * half(v), .05 + (ln - .05) * v + .020 * (1 - (u / 3) ** 2) * v, bow(v) + .018 * (u / 3) ** 2)) for v in [j / 9 for j in range(10)]] for u in range(-3, 4)]
        o, l = k.shell(g, .008)

        def silk(co, ln=ln):
            v = co[1] / ln
            return sea.blend(sea.blend(wine, plum, smoothstep(.1, .8, v)), gold, smoothstep(.62, 1.0, abs(co[0]) / max(half(min(max(v, 0), 1)), .01)) * .9)
        pen.add(o, silk)
        pen.add(l, "5A224Cn")
        pen.add(vm.tube([Vector((0, .02 + (ln - .02) * j / 9, bow(j / 9) + .010)) for j in range(10)], .009, 6, [lerp(.012, .005, j / 9) for j in range(10)]), c["gold"])
        for v, r, col in ((.98, .046, LIT), (.70, .032, PAPER), (.45, .025, LIT)):
            lantern(pen, (0, ln * v + r * .9, bow(v) + (.012 if v > .9 else .045)), r, c, col, 9, tail=v > .9, cord=.0)


def build(b, form):
    s = Skin(b, __file__, form)
    s.look = c = LOOKS[form - 1]
    drop = list(range(13, 19)) + list(range(116, 127)) + list(range(129, 165))
    if form == 1:
        drop += list(range(24, 30)) + [21, 22, 23, 12, 8, 9] + list(range(30, 38)) + list(range(53, 61)) + [95, 97, 99]
    if form == 3:
        drop += [95] + list(range(38, 53)) + list(range(61, 76))
    robe = water(c) if form == 2 else by_height(c["low"], c["robe"], -.90, -.30)
    metal = lambda h: h + "m"
    change = night.repaint(s, {"B5763A": metal(c["bronze"]), "7C4C26": metal(c["mask_dk"]), "CFA653": c["gold"], "E4DBC2": c["stole"], "B9AC8C": c["stole_dk"], "F1EBDB": c["cord"], "6B4A30": c["wood"], "3E2A1B": c["dark"],
                               "4B4A45": metal(c["iron"]), "3F4A32": c["glove"], "1C1A16": "1C1714", "F0E6CC": c["cord"], "36402B": c["lining"], "60422B": c["wood"]},
                           {"hull": robe, "paint2": by_height(c["over"], c["mantle"], .36, .62)})
    s.body(drop=drop, change=change)
    panels(s, form)
    hat(s, form)
    staff(s, form)
    first(s, form)
    lights(s, form)
    if form == 3:
        mantle_lights(s)
        fan(s)
    slim(b, (.80, .70, .46)[form - 1], 56, skip=("team", "var", "glow"))
    great_bell(s, form)
