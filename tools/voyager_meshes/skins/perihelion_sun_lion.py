"""Sun Lion (Deep Space): Perihelion.

One lion, and the whole pride's gold. A lion's mask over her helmet with a jaw
that roars, a mane of metal sun rays that opens with her heat (`_mane`),
layered gold pauldrons, a cuirass with a burning sun, a round sun shield on
her left arm and a red cape with a gold hem.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from skins import _silk as si
from voyagers import o6kit as k
from voyagers import perihelion as pe

GOLD, PALE, THREAD = "F2A92A", "FFD15C", "FFC94An"
FUR, LIGHT, BROWN = "E9A03A", "FFE2A0", "7A3A14"
RED, WINE, EMBER = "C8322A", "7C1620", "F0662A"
C = np.array((0.0, .02, .03))


def lion(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .045, -.015), (.182, .172, .175))
    d = k.su(d, k.ell(q, (.036, -.058, .165), (.056, .046, .060)), .025)      # whisker pads
    d = k.su(d, k.cap(q, (0, .085, .130), (0, -.012, .205), .036, .036), .035)  # the broad nose
    d = k.su(d, k.ell(q, (.080, .092, .125), (.070, .026, .045)), .030)      # brows
    d = k.su(d, k.ell(q, (.125, -.035, .070), (.058, .062, .078)), .045)      # cheekbones
    d = k.ss(d, k.ell(q, (.078, .044, .180), (.044, .026, .034)), .022)      # eye hollows
    return k.ss(d, k.ell(q, (0, -.150, .120), (.105, .058, .150)), .022)


def on(yaw, pitch, lift=0.0):
    return k.on_field(lion, C, yaw, pitch, lift, reach=.45)


def head(s):
    h = s.on("head")
    fur, light, brown = si.rgb(FUR), si.rgb(LIGHT), si.rgb(BROWN)

    def paint(co):
        x, y, z = abs(co[0]), co[1], co[2]
        c = si.blend(fur, light, smoothstep(.135, .185, z) * smoothstep(.02, -.03, y))
        c = si.blend(c, light, .8 * smoothstep(.080, .100, y) * smoothstep(.125, .06, abs(y - .098) * 2) * smoothstep(.10, .14, z) * smoothstep(.02, .05, x))
        c = si.blend(c, brown, .8 * smoothstep(.022, .008, abs(x - .045 - (y - .0) * .25)) * smoothstep(.10, .15, z) * smoothstep(.0, .03, y) * smoothstep(.10, .07, y))
        return si.blend(c, brown, smoothstep(-.10, -.16, y))
    h.add(k.sculpt(lion, C, k.dense_front(26, 10), [-78, -58, -44, -34, -26, -19, -12, -5, 2, 9, 16, 24, 34, 47, 62, 80], reach=.45), paint)
    for q in (-1, 1):
        # Burning slits under heavy brows.
        eye = [on(q * a, b, .006)[0] for a, b in ((14, 6), (20, 10), (28, 11), (35, 14))]
        h.add(vm.tube(si.smooth(eye, 2), .010, 6, [.004, .010, .013, .013, .012, .009, .003]), "FFF0B0g")
        lid = [on(q * a, b, .010)[0] for a, b in ((11, 9), (20, 16), (29, 17), (40, 18))]
        h.add(vm.tube(si.smooth(lid, 2), .009, 5, [.004, .009, .010, .010, .009, .007, .002]), BROWN)
        for a, b in ((14, -16), (19, -19), (24, -17)):
            h.add(vm.ellipsoid(.005, .005, .004, 5, 3), BROWN + "n", tr(*on(q * a, b, .001)[0]))
        h.add(vm.tube([(.046 * q, -.088, .192), (.044 * q, -.150, .200)], .012, 7, [.013, .002]), "FFF8E4")
        ear = [(-.045, 0), (.045, 0), (.052, .050), (.022, .088), (-.022, .088), (-.052, .050)]
        m = tr(.128 * q, .165, -.005) @ rot(z=-36 * q, y=14 * q)
        h.add(si.blade(ear, .016, -.016, (0, .045, .004), w=.003), FUR, m, flat=True)
        h.add(si.badge([(x * .6, y * .72 + .008) for x, y in ear], .006), WINE + "n", m @ tr(0, 0, .012), flat=True)
        # The team lamp on each cheek, in a gold rose.
        h.add(vm.lathe([(.050, 0), (.054, .012), (.038, .020)], 12), GOLD, tr(.172 * q, .0, .0) @ rot(z=-90 * q))
        h.add(vm.cylinder(.036, .030, .010, 12), "team", tr(.190 * q, .0, .0) @ rot(z=-90 * q))
    nose = tr(0, -.005, .238)
    h.add(si.blade([(-.036, .018), (-.018, -.014), (0, -.026), (.018, -.014), (.036, .018), (0, .026)], .012, -.014, (0, .004, .020), w=.002), "3A1A14", nose @ rot(x=-12), flat=True)
    h.add(vm.tube([(0, -.030, .228), (0, -.075, .218)], .005, 5), "3A1A14n")
    # A small sun on the brow.
    b = k.place(*on(0, 40, .004))
    h.add(vm.cylinder(.028, .026, .012, 14), "var:_hot", b @ rot(x=90))
    for i in range(9):
        h.add(si.ray(.056 if i % 2 == 0 else .036, .010, .014, w=0), PALE + "n", b @ rot(z=40 * i) @ tr(0, .026, .004), flat=True)
    h.add(vm.loft([(-.215, .080, .076, 2), (-.10, .094, .090, 2)], 14), "3A2418")
    h.add(k.block(.16, .032, .022, .005), "team", tr(0, .02, -.196), flat=True)
    # The jaw, with a beard of short plates.
    j = s.on("_jaw", like="head")

    def jaw(p):
        q = k.mirror(p)
        d = k.su(k.ell(q, (0, -.128, .135), (.060, .030, .068)), k.ell(q, (.078, -.105, .045), (.040, .040, .066)), .04)
        return k.ss(d, k.ell(q, (0, -.092, .135), (.044, .024, .056)), .012)
    j.add(k.sculpt(jaw, (0, -.132, .115), [i * 20 for i in range(18)], [-75, -42, -15, 5, 22, 40, 60, 78], reach=.25),
          lambda co: si.blend(light, si.rgb(WINE), smoothstep(-.118, -.106, co[1]) * smoothstep(.050, .035, abs(co[0]))))
    for q in (-1, 1):
        j.add(vm.tube([(.036 * q, -.112, .178), (.036 * q, -.070, .184)], .009, 6, [.009, .002]), "FFF8E4")
    for i in range(5):
        x, ln = (i - 2) * .030, .125 - .022 * abs(i - 2)
        j.add(si.blade([(-.017, 0), (.017, 0), (.017, -ln * .55), (0, -ln), (-.017, -ln * .55)], .010, -.008, (0, -ln * .4, .016), w=0), (GOLD, PALE)[i % 2], tr(x, -.140, .150 - .016 * abs(i - 2)) @ rot(x=16), flat=True)


def mane(s):
    for i in range(11):
        m = s.on("_mane[%d]" % i)
        side = abs(i - 5) / 5
        ln = lerp(.330, .235, side) + (.035 if i % 2 else 0)
        # A long gold ray with a hot ridge, a red one behind, a short one before.
        m.add(si.ray(ln, .040, .036, w=.002), GOLD, tr(0, 0, 0), flat=True)
        m.add(k.shard([Vector((x, y, z)) for x, y, z in ((-.007, .06, .014), (.007, .06, .014), (0, ln * .78, .012), (0, .10, .030), (0, ln * .5, .026))], 0), "var:_hot", flat=True)
        for q in (-1, 1):
            if i in (0, 10) and q == (-1 if i == 0 else 1):
                continue
            m.add(si.ray(ln * .92, .036, .024, w=0), EMBER if q < 0 else RED, tr(.040 * q, -.010, -.040) @ rot(z=-9 * q), flat=True)
        m.add(si.ray(ln * .50, .030, .026, w=0), PALE, tr(.036, -.012, .030) @ rot(z=-8, x=14), flat=True)
    # The collar the rays stand in.
    h = s.on("head")
    h.add(k.sweep([(.168 * math.sin(math.radians(a)), .030 + .168 * math.cos(math.radians(a)), -.050) for a in range(-160, 161, 20)], (0, 0, 1), k.chamfered(.075, .030, .008)), GOLD, flat=True)


def armor(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .14, .22))
    ys = [.655, .60, .52, .44, .36, .29, .225]
    out, _ = pe.BODY.sheet([-46, -62, -72, -74, -66, -58, -50], [46, 62, 72, 74, 66, 58, 50], ys, .026, .020, 17)
    t.add(out, si.fade(["B87420", "F0B63A", "FFE08A"], .22, .66))
    back, _ = pe.BODY.sheet([118, 112, 108, 108, 112, 118, 124], [242, 248, 252, 252, 248, 242, 236], ys, .026, .018, 13)
    t.add(back, si.fade(["8A5216", "D89A30"], .22, .66))
    for y0, a in ((.655, 46), (.225, 50)):
        t.add(vm.tube([pe.BODY.around(x, y0, .034)[0] for x in np.linspace(-a, a, 9)], .010, 5), THREAD)
    for q in (-1, 1):
        t.add(vm.tube([pe.BODY.around(a * q, y, .034)[0] for a, y in zip((46, 62, 72, 74, 66, 58, 50), ys)], .009, 5), THREAD)
        # Muscle lines beaten into the plate.
        t.add(vm.tube(si.smooth([pe.BODY.around(a * q, y, .030)[0] for a, y in ((6, .395), (24, .375), (44, .405), (56, .47))], 2), .0065, 4), "A8661Emn")
    p, n = pe.BODY.on(0, .505, .030)
    m = k.place(p, n)
    t.add(vm.lathe([(.074, 0), (.076, .014), (.060, .022)], 18), PALE, m @ rot(x=90))
    t.add(vm.ellipsoid(.055, .055, .024, 14, 6), "var:_hot", m @ tr(0, 0, .018))
    for i in range(12):
        t.add(si.ray(.078 if i % 2 == 0 else .050, .015, .018, w=0), GOLD, m @ rot(z=30 * i) @ tr(0, .070, .006), flat=True)
    w = s.on("torso", s.b.bone("hips"))
    w.add(vm.ellipsoid(.050, .046, .026, 10, 6), PALE, tr(0, .150, .195))
    # Three-step pauldrons, a sunburst standing on each.
    o = s.on("torso")
    for q in (-1, 1):
        for n, (r, y, x, c) in enumerate(((.232, .690, .365, "C97A1C"), (.200, .755, .350, "EFA22A"), (.150, .815, .335, "FFC94A"))):
            o.add(vm.lathe([(r, -.030), (r * 1.02, .0), (r * .93, .050), (r * .62, .088), (0, .102)], 16), c, tr(x * q, y, 0) @ rot(z=-14 * q))
            o.add(vm.torus(r * 1.01, .011, 16, 4), THREAD, tr(x * q, y, 0) @ rot(z=-14 * q) @ tr(0, -.014, 0))
        for i in range(5):
            a = -56 + 28 * i
            o.add(si.ray(.180 - .018 * abs(i - 2), .030, .030, w=0), RED if i % 2 else EMBER, tr(.385 * q, .850, 0) @ rot(x=a) @ rot(z=-24 * q) @ tr(0, .015, 0), flat=True)


def shield(s):
    p = s.on("_shield")
    m = rot(z=-90)
    p.add(vm.lathe([(0, -.030), (.24, -.026), (.335, -.012), (.345, .006), (.330, .018)], 28, True, False), "8A4A1E", m)
    p.add(vm.lathe([(.332, .012), (.300, .022), (.200, .050), (.120, .064)], 28, False, False), si.flat("E2A035"), m)
    p.add(vm.torus(.334, .021, 28, 6), GOLD, m @ tr(0, .004, 0))
    p.add(vm.torus(.290, .010, 28, 4), "team", m @ tr(0, .030, 0))
    p.add(vm.torus(.168, .012, 22, 4), PALE, m @ tr(0, .056, 0))
    p.add(vm.ellipsoid(.112, .056, .112, 16, 7), GOLD, m @ tr(0, .056, 0))
    p.add(vm.ellipsoid(.062, .030, .062, 12, 5), "var:_hot", m @ tr(0, .092, 0))
    for i in range(12):
        # Beaten rays, long and short, lying on the slope.
        a = m @ rot(y=30 * i)
        p.add(si.ray(.115 if i % 2 else .150, .026, .022, w=0), (EMBER, PALE)[i % 2], a @ tr(0, .058, .165) @ rot(x=90 + 16), flat=True)
    p.add(k.bar(.09, .05, .16), "4A2A18", tr(-.065, 0, 0), flat=True)


def cape(s):
    top, low = s.on("_cape[0]"), s.on("_cape[1]")
    red, wine, gold = si.rgb(RED), si.rgb(WINE), si.rgb("F0B63A")

    def rows(y0, y1, w0, w1, n):
        g = []
        for i in range(19):
            u = i / 18 * 2 - 1
            col = []
            for j in range(n + 1):
                f = j / n
                y, w = lerp(y0, y1, f), lerp(w0, w1, f)
                d = -(y0 - y) * .085 if y0 == 0 else -(.58 - y) * .085 + .05
                col.append(Vector((u * w, y, d - .035 * (1 - u * u) + .020 * math.cos(u * 15) * smoothstep(.0, .35, -(y if y0 == 0 else y - .58)))))
            g.append(col)
        return g
    a = rows(0, -.60, .30, .385, 5)
    b_ = rows(0.02, -.52, .383, .45, 4)

    def dye(lo, hi):
        return lambda co: si.blend(wine, red, .35 + .65 * smoothstep(lo, hi, co[1]) + .15 * math.cos(co[0] * 38))
    for pen, g, c in ((top, a, dye(-.6, -.1)), (low, b_, dye(-.6, .0))):
        out, back = k.shell(g[::-1], .012)
        pen.add(out, c)
        pen.add(back, WINE)
    hem = [g[-1] for g in b_]
    low.add(vm.tube(hem, .013, 5), THREAD)
    low.add(k.sweep([g[-1] + Vector((0, .095, -.004)) for g in b_], (0, 1, 0), k.chamfered(.042, .030, .006)), "team")
    top.add(vm.tube([g[0] for g in a], .022, 6), GOLD)
    # A great sun sewn on the back.
    m = tr(0, -.30, -.092) @ rot(y=180) @ rot(x=5)
    top.add(vm.cylinder(.085, .083, .010, 18), "FFD24Ab", m @ rot(x=90))
    for i in range(14):
        top.add(si.badge([(-.022, 0), (.022, 0), (0, .105 if i % 2 == 0 else .070)], .008), "F0B63An", m @ rot(z=360 / 14 * i) @ tr(0, .090, 0), flat=True)


def tail(s):
    pts = [(.05, -.02, -.16), (.09, -.15, -.24), (.15, -.26, -.26), (.24, -.36, -.27), (.42, -.42, -.20), (.56, -.36, -.17)]
    for j in range(3):
        p = s.on("_tail[%d]" % j, like="hips")
        seg = si.smooth(pts[2 * j if j < 2 else 4:2 * j + 3 if j < 2 else 6], 2)
        p.add(vm.tube(seg, .026, 7, [lerp(.030 - .004 * j, .026 - .004 * j, i / (len(seg) - 1)) for i in range(len(seg))]), FUR)
        if j == 2:
            for i, a in enumerate((-26, 0, 26, 0)):
                p.add(si.ray(.150 if i != 3 else .120, .036, .050, w=0), BROWN if i != 1 else EMBER, tr(*pts[5]) @ rot(z=-50 + a, x=0 if i != 3 else 30) @ tr(0, -.02, 0), flat=True)


def build(b):
    s = Skin(b, __file__)

    def change(p):
        i, role = p["i"], p["role"]
        if role.startswith("trim") or i in (211, 232):
            c = si.rgb("9A5A22" if i not in (209, 230) else "E2A035")
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co, c=c: c
        elif role.startswith("rgb:5A5049") or role.startswith("rgb:8F8A86"):
            p["role"], p["color"] = "rgb:FFFFFF+metal+ink", si.flat("D8982E")
        elif role.startswith("hull"):
            p["role"], p["color"] = "rgb:FFFFFF+ink", si.flat("5A2A1C")
        elif i in (254, 298, 328, 338) or (203 < i < 244 and role == "rgb:FFFFFF"):
            p["role"], p["color"] = "rgb:FFFFFF", si.flat(RED)
        elif role.startswith("rgb:EADFCB"):
            p["role"], p["color"] = "rgb:FFFFFF+ink", si.flat("F2A92A")
        elif role == "rgb:FFFFFF":
            p["role"], p["color"] = "rgb:FFFFFF", si.flat("E8602A")
        elif i in (55, 61, 67):
            p["role"], p["color"] = "rgb:FFFFFF+ink", si.fade([WINE, RED], -.35, .10)
    drop = ["head", "faceplate", "plates", "@_halo", "pauldrons"] + list(range(2, 42)) + [44, 45, 46, 47] + list(range(48, 55)) + list(range(359, 440))
    drop += [57, 58, 63, 64, 69, 70]
    s.body(drop=drop, change=change)
    for q in (-1, 1):
        s.on("torso").add(vm.moved(vm.torus(1, .075, 18, 4), vm.scl(.226, .20, .236)), "team", tr(.372 * q, .655, 0) @ rot(z=-14 * q))
    head(s)
    mane(s)
    armor(s)
    shield(s)
    cape(s)
    tail(s)
