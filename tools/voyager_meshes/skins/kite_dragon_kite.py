"""Dragon Kite (Deep Space): Kite.

The festival dragon, carried by one. A sculpted paper dragon's head over her
sealed helmet with a jaw that works, a body of eight painted discs that rides
the wind behind her (`_body`), silk fans at her back, a kite sewn on her
chest, and three paper lanterns where the drones were.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from skins import _silk as si
from voyagers import kite as kt
from voyagers import o6kit as k

RED, DARK, HOT = "D8322A", "8E1A1E", "F2643C"
GOLD, THREAD = "E8B443m", "F0C258mn"
AMBER, CREAM = "FFB93E", "FFF2DA"
TEAL, SEA = "1C9DB0", "0F5C78"
C = np.array((0.0, .03, .06))
STEP = .165


def head_field(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .055, -.015), (.200, .180, .205))
    d = k.su(d, k.ell(q, (0, -.020, .185), (.112, .072, .150)), .07)       # snout
    d = k.su(d, k.ell(q, (.052, .022, .292), (.046, .042, .044)), .030)     # nostrils
    d = k.su(d, k.ell(q, (.112, .165, .110), (.075, .036, .082)), .035)     # brows
    d = k.su(d, k.ell(q, (.160, -.045, .060), (.062, .064, .095)), .045)    # cheeks
    d = k.ss(d, k.ell(q, (.054, .026, .345), (.016, .015, .030)), .012)
    return k.ss(d, k.ell(q, (0, -.175, .140), (.125, .085, .260)), .025)     # the mouth's roof


def on(yaw, pitch, lift=0.0):
    return k.on_field(head_field, C, yaw, pitch, lift, reach=.5)


def dragon(s):
    h = s.on("_dragon")
    red, dark, hot, gold, cream = (si.rgb(c) for c in (RED, DARK, HOT, "F5C04A", CREAM))

    def paint(co):
        x, y, z = abs(co[0]), co[1], co[2]
        c = si.blend(dark, red, smoothstep(-.10, .06, y))
        c = si.blend(c, hot, .7 * smoothstep(.12, .24, y))
        c = si.blend(c, gold, smoothstep(.255, .285, z) * smoothstep(-.02, .01, y))    # a gold nose
        rim = smoothstep(.030, .012, abs(y + .085)) * smoothstep(-.02, .06, z)
        c = si.blend(c, cream, rim)                                                     # lips
        return si.blend(c, gold, .85 * smoothstep(.020, .008, x) * smoothstep(.02, .10, y))
    h.add(k.sculpt(head_field, C, k.dense_front(26, 12), [-78, -60, -46, -35, -26, -18, -10, -2, 6, 14, 23, 33, 45, 60, 78], reach=.5), paint)
    for q in (-1, 1):
        # Big round eyes under the brows, looking a little outward.
        m = tr(.104 * q, .098, .150) @ rot(y=24 * q, x=-6)
        h.add(vm.ellipsoid(.066, .066, .050, 12, 7), "FFFFFFb", m)
        h.add(vm.torus(.062, .012, 14, 5), GOLD, m @ tr(0, 0, .010) @ rot(x=90))
        h.add(vm.ellipsoid(.034, .036, .016, 10, 5), "14100En", m @ tr(-.006 * q, -.004, .044))
        h.add(vm.ellipsoid(.011, .011, .008, 6, 4), "FFFFFFb", m @ tr(.006, .012, .058))
        # Horns with a fork, ears, and a curl of gold on each cheek.
        horn = [(.095 * q, .205, .02), (.135 * q, .300, -.015), (.130 * q, .390, -.075), (.175 * q, .470, -.095), (.235 * q, .520, -.070)]
        h.add(vm.tube(si.smooth(horn, 2), .026, 7, [.032, .031, .029, .026, .023, .020, .016, .011, .004]), GOLD)
        h.add(vm.tube([(.130 * q, .372, -.062), (.095 * q, .430, -.130), (.100 * q, .480, -.160)], .015, 6, [.018, .013, .003]), GOLD)
        ear = [(-.030, 0), (.030, 0), (.060, .070), (.012, .155), (-.050, .075)]
        h.add(si.blade(ear, .012, -.012, (0, .06, .004), w=.003), TEAL, tr(.185 * q, .115, -.020) @ rot(y=-18 * q, z=-62 * q), flat=True)
        curl = []
        for i in range(12):
            f = i / 11
            g, r = 200 - 420 * f, lerp(.064, .008, f)
            curl.append(Vector((.192 * q, -.040 + r * math.sin(math.radians(g)), .070 + r * math.cos(math.radians(g)) * 1.1)) + Vector((.018 * q * (1 - f * .2), 0, 0)))
        h.add(vm.tube(curl, .008, 5), THREAD)
        # Upper teeth: two fangs and a row.
        for x, z, r, ln in ((.080, .245, .014, .062), (.050, .300, .010, .036), (.018, .318, .010, .034), (.098, .180, .010, .034), (.108, .120, .010, .030)):
            h.add(vm.tube([(x * q, -.070, z), (x * q * .96, -.080 - ln, z + .006)], r, 6, [r, .002]), CREAM + "n")
        w = s.on("_whisker_" + ("l" if q > 0 else "r"), like="_dragon")
        line = [(.100 * q, -.005, .270), (.180 * q, .030, .310), (.270 * q, .010, .300), (.340 * q, -.060, .250), (.400 * q, -.060, .200), (.440 * q, .000, .180)]
        w.add(vm.tube(si.smooth(line, 3), .010, 6, [lerp(.013, .003, i / 15) for i in range(16)]), GOLD)
        # The team light: a round lamp on each cheek.
        h.add(vm.lathe([(.052, -.010), (.054, .008), (.040, .016)], 14), GOLD, tr(.205 * q, .035, -.050) @ rot(z=-90 * q))
        h.add(vm.cylinder(.038, .034, .010, 12), "team", tr(.216 * q, .035, -.050) @ rot(z=-90 * q))
    # A pearl on the brow in a gold flame-shaped setting of petals.
    for i in range(5):
        h.add(si.ray(.075 if i == 2 else .055, .014, .016, w=0), THREAD, tr(0, .195, .135) @ rot(x=-32, z=-56 + 28 * i) @ tr(0, .018, 0), flat=True)
    h.add(vm.ellipsoid(.028, .028, .022, 10, 6), "7FF0FFb", tr(0, .195, .148))
    # The mane: silk petals all round the back of the head, two rows.
    for row, (n, r, ln, z, cols) in enumerate(((11, .150, .20, -.085, (AMBER, RED, "FF8A34")), (10, .135, .27, -.135, (TEAL, DARK, HOT)))):
        for i in range(n):
            a = lerp(-128, 128, i / (n - 1))
            pet = [(-.022, 0), (.022, 0), (.048, ln * .55), (0, ln), (-.048, ln * .55)]
            m = tr(0, .030, z) @ rot(z=-a) @ tr(0, r, 0) @ rot(x=-24 - 14 * row)
            h.add(si.blade(pet, .007, -.007, (0, ln * .5, .016), w=0), cols[i % 3], m, flat=True)
    h.add(k.block(.17, .036, .020, .005), GOLD, tr(0, .035, -.228), flat=True)
    h.add(k.block(.14, .024, .020, .005), "team", tr(0, .035, -.236), flat=True)
    # The lower jaw: a tongue, teeth and a short white beard.
    j = s.on("_jaw", like="_dragon")
    m = rot(x=0)

    def jaw_field(p):
        q = k.mirror(p)
        d = k.su(k.ell(q, (0, -.150, .165), (.098, .036, .135)), k.ell(q, (.085, -.130, .040), (.045, .045, .075)), .04)
        return k.ss(d, k.ell(q, (0, -.110, .165), (.076, .030, .110)), .012)
    j.add(k.sculpt(jaw_field, (0, -.158, .14), [i * 18 for i in range(20)], [-75, -45, -20, 0, 14, 26, 38, 52, 72], reach=.3),
          lambda co: si.blend(red, si.rgb("5A0E14"), smoothstep(-.150, -.138, co[1])), m)
    j.add(vm.ellipsoid(.045, .014, .100, 8, 5), "F2708An", tr(0, -.128, .185))
    for q in (-1, 1):
        for x, z in ((.074, .235), (.040, .278), (.084, .170)):
            j.add(vm.tube([(x * q, -.132, z), (x * q, -.092, z)], .009, 5, [.010, .002]), CREAM + "n")
    for i in range(5):
        x = (i - 2) * .034
        ln = .15 - .022 * abs(i - 2)
        j.add(si.blade([(-.018, 0), (.018, 0), (.022, -ln * .5), (0, -ln), (-.022, -ln * .5)], .007, -.007, (0, -ln * .5, .012), w=0), CREAM, tr(x, -.176, .235 - .012 * abs(i - 2)) @ rot(x=14), flat=True)


def helmet(s):
    """The sealed helmet that looks out through the open jaws."""
    h = s.on("head")
    h.add(vm.ellipsoid(.140, .150, .150, 14, 9), "E9E2D4", tr(0, .005, -.010))
    h.add(vm.ellipsoid(.118, .062, .075, 12, 6), "10202Cc", tr(0, -.010, .092))
    h.add(vm.loft([(-.19, .070, .066, 2), (-.09, .078, .076, 2)], 12), DARK)


def disc(s, i):
    p = s.on("_body[%d]" % i)
    r = lerp(.186, .108, i / 7)
    face, rim = ((RED, AMBER), (AMBER, RED), (TEAL, CREAM), (CREAM, RED))[i % 4]
    # The painted drum: a rim band, two faces, a gold hoop on each edge.
    p.add(vm.lathe([(0, -.030), (r * .80, -.030), (r, -.020), (r, .020), (r * .80, .030), (0, .030)], 20), lambda co, a=si.rgb(face), b=si.rgb(rim): si.blend(a, b, smoothstep(.62, .66, math.hypot(co[0], co[2]) / r) * smoothstep(.88, .84, math.hypot(co[0], co[2]) / r)))
    for y in (-.022, .022):
        p.add(vm.torus(r, .0085, 20, 4), THREAD, tr(0, y, 0))
    if i in (0, 2, 4, 6):
        p.add(vm.band(-.012, .012, r + .002, r + .002, 2.0, .006, 20), "team")
    # Silk between this disc and the next, gathered in the middle.
    if i < 7:
        n = lerp(.186, .108, (i + 1) / 7)
        p.add(vm.lathe([(r * .66, .026), (r * .52, STEP * .5), (n * .66, STEP - .026)], 12), (DARK, SEA, DARK, HOT)[i % 4])
    # A crest on the outside of the curve, feet on the inside.
    p.add(si.ray(.115 - .006 * i, .026, .030, w=0), GOLD, tr(r - .008, 0, 0) @ rot(z=-90), flat=True)
    for q in (-1, 1):
        p.add(si.blade([(-.026, 0), (.026, 0), (.018, .085), (-.024, .070)], .005, -.005, (0, .04, .010), w=0), (AMBER, HOT)[i % 2], rot(y=-38 * q) @ tr(r - .008, 0, 0) @ rot(z=-90), flat=True)
    if i % 2:
        m = tr(-r, 0, 0) @ rot(z=-90)
        p.add(vm.lathe([(.008, .0), (.016, -.012), (.016, -.030)], 7), GOLD, m)
        p.add(vm.lathe([(.013, -.028), (.017, -.070), (.022, -.115)], 7), RED, m)


def tail(s):
    t = s.on("_tail")
    t.add(vm.lathe([(.075, -.085), (.052, -.02), (.020, .03)], 12), HOT)
    t.add(vm.torus(.052, .009, 12, 4), THREAD, tr(0, -.018, 0))
    for n, (x, c, ln) in enumerate(((-.035, RED, .52), (.0, AMBER, .64), (.035, TEAL, .48))):
        pts = [(x * (1 + 3 * f) + .03 * math.sin(f * 6 + n), ln * f, .040 * math.sin(f * 7 + 2 * n)) for f in (0, .2, .4, .6, .8, 1)]
        t.add(si.streamer(pts, (1, 0, .35), [.035, .06, .068, .068, .06, .02], .008), c)


def fins(s):
    """Silk fans on bamboo, four leaves a side."""
    for q, name in ((1, "_fin_l"), (-1, "_fin_r")):
        f = s.on(name)
        for i, (a, ln, c, e) in enumerate(((22, .50, RED, AMBER), (47, .56, AMBER, RED), (73, .52, HOT, AMBER), (99, .42, TEAL, CREAM))):
            m = rot(y=-16 * q) @ rot(z=-a * q) @ tr(0, .02, -.012 * i)
            leaf = [(-.018, 0), (.018, 0), (.082, ln * .58), (.050, ln * .82), (0, ln), (-.050, ln * .82), (-.082, ln * .58)]
            f.add(si.blade(leaf, .007, -.007, (0, ln * .55, .018), w=0), c, m, flat=True)
            inner = [(0, ln * .34), (.044, ln * .62), (0, ln * .86), (-.044, ln * .62)]
            for z, y in ((.016, 0), (-.006, 180)):
                f.add(si.badge(inner, .006), e + "n", m @ tr(0, 0, z) @ rot(y=y), flat=True)
            f.add(vm.tube([(0, -.01, .012), (0, ln * .98, .012)], .0065, 5), THREAD, m)
        f.add(vm.ellipsoid(.040, .040, .035, 9, 6), GOLD, tr(0, .01, -.01))


def clothes(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .12, .18))
    # The kite on her chest: red silk, gold frame, a sun where the spars cross.
    def cloth_point(x, y, lift):
        return kt.BODY.on(x, y, lift)[0]
    cx, top, low, wide, mid = 0, .640, .270, .135, .520
    for q in (-1, 1):
        for y0, y1, c in ((top, mid, "FFE9BE"), (low, mid, "2FB4C8")):
            grid = [[cloth_point(q * wide * (i / 4) * (j / 4), lerp(y0, y1, j / 4), .040) for j in range(5)] for i in range(5)]
            t.add(k.shell(grid if (q > 0) == (y0 < y1) else grid[::-1], .010)[0], c, flat=True)
        edge = [cloth_point(q * wide * f, lerp(top, mid, f), .044) for f in (0, .5, 1)] + [cloth_point(q * wide * (1 - f), lerp(mid, low, f), .044) for f in (.33, .66, 1)]
        t.add(vm.tube(edge, .0095, 5), RED)
        spar = [cloth_point(q * wide * f, mid, .047) for f in (0, .5, 1)]
        t.add(vm.tube(spar, .006, 4), THREAD)
    t.add(vm.tube([cloth_point(0, y, .047) for y in (top, .55, .45, .36, low)], .006, 4), THREAD)
    p, n = kt.BODY.on(0, mid, .048)
    m = k.place(p, n)
    t.add(vm.cylinder(.038, .036, .012, 14), "FFE28Ab", m @ rot(x=90))
    for i in range(10):
        t.add(si.ray(.030, .009, .010, w=0), RED + "n", m @ rot(z=36 * i) @ tr(0, .038, .002), flat=True)
    # A sash in two turns with a knot at the hip.
    w = s.on("torso", s.b.bone("hips"))
    for y, r, c in ((.215, .165, RED), (.185, .170, AMBER)):
        w.add(vm.moved(vm.torus(1, .12, 18, 5), vm.scl(r, .15, r * .80)), c, tr(0, y, 0) @ rot(z=3))
    w.add(vm.ellipsoid(.036, .040, .030, 8, 6), RED, tr(-.160, .200, .065))
    e = s.on("_sash", like="torso")
    for n, (c, ln, dx) in enumerate(((RED, .36, .0), (AMBER, .28, -.035))):
        pts = [Vector((-.160 + dx - .05 * f, .190 - ln * f, .085 + .03 * math.sin(f * 5 + n))) for f in (0, .33, .66, 1)]
        e.add(si.streamer(pts, (.5, 0, .85), [.04, .07, .075, .08], .008), c)
    # The team light at the waist, front and back.
    for a in (0, 180):
        p, n = kt.BODY.around(a, .200, .048)
        w.add(k.block(.13, .030, .020, .005), "team", k.place(p, n), flat=True)


def lantern(s, i):
    node = "%d/0" % (i + 1)
    p = s.on(node)
    paper, deep = ((AMBER, "FF7A2A"), ("FF9C7A", "E23A30"), ("FFE9A8", "FFB02E"))[i]
    prof = [(.050, .105), (.086, .075), (.102, .030), (.102, -.030), (.086, -.075), (.050, -.105)]
    p.add(vm.lathe(prof, 12, True, True), paper + "g")
    for y, r in ((.075, .087), (.030, .103), (-.030, .103), (-.075, .087)):
        p.add(vm.torus(r, .0050, 12, 3), deep + "n", tr(0, y, 0))
    for y, d in ((.105, 1), (-.105, -1)):
        p.add(vm.lathe([(.060, 0), (.062, .016 * d), (.030, .030 * d)][::d], 12, True, True), GOLD, tr(0, y, 0))
    p.add(vm.torus(.026, .006, 10, 4), GOLD, tr(0, .155, 0) @ rot(x=90))
    p.add(vm.ellipsoid(.030, .036, .030, 8, 5), "core", tr(0, 0, .084))
    # The tassel, from the bottom cap.
    si.tassel(s.on("_ribbons[%d]" % i), (0, .040, 0), .16, .018, (RED, TEAL, RED)[i], GOLD)


def build(b):
    s = Skin(b, __file__)
    red, cream, dark = si.rgb(RED), si.rgb(CREAM), si.rgb(DARK)

    def change(p):
        if p["i"] in (0, 94, 108):
            p["role"], p["color"] = "rgb:FFFFFF+ink", si.flat("15627A")
        elif p["i"] in (1, 121, 142):
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: cream
        elif p["i"] in (122, 143, 99, 113, 101, 115):
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: red
    drop = list(range(2, 9)) + [33, 34, 35, 36, 28, 29, 30, 31, 32, 27, 73, 77, 102, 103, 104, 116, 117, 118, 120]
    drop += [i for i in range(9, 27)] + list(range(37, 50)) + list(range(50, 73)) + list(range(74, 94)) + list(range(156, 195)) + ["drone"]
    s.body(drop=drop, change=change)
    helmet(s)
    dragon(s)
    for i in range(8):
        disc(s, i)
    tail(s)
    fins(s)
    clothes(s)
    for i in range(3):
        lantern(s, i)
