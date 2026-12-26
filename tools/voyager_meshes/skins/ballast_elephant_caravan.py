"""Elephant Caravan (Deep Space): Ballast.

An elephant's mask with brass tusks over the sealed helmet, and in place of
the freight container a howdah: a carved floor with carpets over its sides, a
rail, cushions, and a turquoise roof with a lantern under each corner.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _desert as d
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HIDE, HIDE_DK, PINKISH = "8E97AE", "5F677E", "E7A6B0"
RED, TEAL, GOLD, CREAM, ORANGE = "C22A34", "1FA3A6", d.GOLD, "FFEFD2", "EE8A34"
WOOD, WOOD_DK = "8A4E2A", "5C3019"
C = Vector((0, .050, .010))


def head_field(p):
    q = k.mirror(p)
    f = k.ell(q, (0, .070, -.010), (.195, .185, .185))
    f = k.su(f, k.ell(q, (.072, .175, .025), (.098, .088, .105)), .045)  # the two domes
    f = k.su(f, k.ell(q, (.100, -.050, .075), (.080, .100, .085)), .05)  # cheeks
    f = k.su(f, k.cap(q, (0, .060, .140), (0, -.040, .245), .088, .078), .06)  # root of the trunk
    f = k.su(f, k.cap(q, (0, -.110, .080), (0, -.165, .165), .062, .040), .04)  # jaw
    f = k.su(f, k.cap(q, (.075, .085, .155), (.150, .075, .100), .022, .016), .03)  # brow
    f = k.su(f, k.cap(q, (.075, -.060, .140), (.092, -.115, .185), .042, .036), .03)  # tusk sockets
    return k.ss(f, k.ell(q, (.122, .042, .150), (.032, .020, .028)), .014)


def near(x, y, z, lift=0.0):
    v = Vector((x, y, z)) - C
    return k.on_field(head_field, C, math.degrees(math.atan2(v.x, v.z)), math.degrees(math.asin(v.y / v.length)), lift, .6)[0]


def hide(co):
    a, b = k.srgb(HIDE), k.srgb(HIDE_DK)
    t = .55 * smoothstep(.05, -.20, co[1]) + .25 * smoothstep(-.02, -.16, co[2])
    return tuple(a + (b - a) * min(t, 1))


def mask(s):
    h = s.on("head")
    half = [5, 10, 16, 22, 28, 34, 40, 47, 56, 68, 84, 106, 134]
    yaws = [-a for a in half[::-1]] + [0] + half + [180]
    pitch = [-80, -60, -50, -42, -35, -28, -22, -16, -10, -4, 2, 8, 14, 20, 27, 35, 44, 55, 70, 84]
    h.add(k.sculpt(head_field, C, yaws, pitch, .6), hide)
    for side in (-1, 1):
        e = near(.120 * side, .042, .15)
        h.add(vm.ellipsoid(.021, .016, .012, 9, 6), "FFC860g", tr(*e) @ rot(y=38 * side))
        h.add(vm.ellipsoid(.009, .012, .007, 7, 5), "1A1622", tr(*(e + Vector((.007 * side, 0, .010)))))
        lid = [near(x * side, y, z, .003) for x, y, z in ((.090, .040, .17), (.106, .062, .16), (.132, .064, .14), (.154, .044, .11))]
        h.add(vm.tube(lid, .008, 5, [.004, .008, .008, .003]), HIDE_DK)
        # Brass tusks with two rings.
        tusk = d.k_smooth([(.086 * side, -.095, .160), (.112 * side, -.170, .225), (.132 * side, -.240, .310), (.130 * side, -.262, .400), (.112 * side, -.238, .475)], 3)
        h.add(vm.tube(tusk, .03, 9, d.taper([.034, .033, .028, .020, .004], len(tusk))), "F0C050m")
        for i, r in ((3, .034), (6, .030)):
            run = (tusk[i + 1] - tusk[i - 1]).normalized()
            h.add(vm.torus(r, .009, 12, 5), RED if i == 3 else TEAL, k.place(tusk[i], run) @ rot(x=90))
    # The brow cloth: red with a gold edge, a lit gem, tassels at its corners.
    def cloth(u, t):
        yaw, pitch_ = u * lerp(46, 5, t ** .9), lerp(74, 17, t)
        return Vector(k.on_field(head_field, C, yaw, pitch_, .011, .6)[0])
    d.sheet(h, cloth, [-1, -.80, -.4, 0, .4, .80, 1], [0, .12, .3, .48, .66, .84, 1], lambda u, t: GOLD + "m" if abs(u) > .80 or t < .12 else RED, thick=.012, out=(0, .5, 1))
    g = cloth(0, .52)
    n = d.normal(cloth, 0, .52, (0, .4, 1))
    h.add(vm.moved(vm.ellipsoid(.034, .046, .016, 8, 5), k.place(g + n * .006, n)), "7FF6FFg", flat=True)
    h.add(vm.moved(vm.torus(.040, .008, 14, 5), k.place(g + n * .004, n) @ rot(x=90) @ vm.scl(.92, 1, 1.2)), GOLD + "mn")
    for t in (.25, .80):
        for side in (-1, 1):
            q = cloth(0 if t > .7 else .45 * side, t) + n * .008
            h.add(vm.ellipsoid(.013, .013, .010, 7, 5), TEAL + "n", tr(*q))
    for side in (-1, 1):
        for t in (.10, .45):
            q = cloth(1.0 * side, t)
            d.tassel(h, q + Vector((.006 * side, 0, .006)), .062, ORANGE, GOLD + "mn")
    h.add(vm.cylinder(.105, .130, .14, 14), HIDE_DK, tr(0, -.21, -.01))


def ears(s):
    for side, name in ((1, "_ear_l"), (-1, "_ear_r")):
        p = s.on(name, like="head")

        def at(u, t, side=side):
            wide = .315 * math.sin(math.pi * (.13 + .80 * t)) ** .62 * (1 - .20 * t)
            y = lerp(.245, -.235, t) + .035 * u * (1 - t) - .03 * u * t
            wave = .016 * math.sin(t * 13) * u * u
            return Vector(((.150 + u * wide) * side, y, .000 - .125 * u ** 1.3 + wave))
        us, ts = [0, .14, .34, .56, .76, .90, 1], [0, .08, .18, .30, .42, .54, .66, .78, .90, 1]
        d.sheet(p, at, us, ts, lambda u, t: PINKISH if .14 < u < .76 and .08 < t < .90 else HIDE, lining=HIDE_DK, thick=.022, out=(0, 0, 1))
        # Painted dots round the edge, and a brass ring with a tassel.
        for i in range(6):
            q = at(.83, .16 + .125 * i)
            p.add(vm.ellipsoid(.012, .012, .007, 7, 4), (CREAM if i % 2 else ORANGE) + "n", tr(q.x, q.y, q.z + .003))
        e = at(.93, .76)
        p.add(vm.torus(.030, .007, 14, 5), GOLD + "mn", tr(e.x, e.y - .018, e.z) @ rot(y=25 * side) @ rot(x=90))
        d.tassel(p, (e.x, e.y - .050, e.z), .060, RED, GOLD + "mn")


TRUNK = [(0, .040, .195, .088), (0, -.030, .262, .088), (0, -.115, .315, .080), (0, -.200, .342, .072), (0, -.305, .355, .062), (0, -.400, .360, .054), (0, -.485, .370, .047), (0, -.560, .392, .042), (0, -.612, .435, .037), (0, -.632, .490, .033), (0, -.612, .540, .029)]


def trunk(s):
    b = s.b
    bones = [b.bone(q) for q in ("_trunk", "_trunk_mid", "_trunk_tip", "_trunk_end")]
    pts = d.k_smooth([q[:3] for q in TRUNK], 2)
    n = len(pts)
    along = np.array([tuple(p) for p in pts])

    def rule(co):
        i = int(np.argmin(((along - np.array(tuple(co))) ** 2).sum(1)))
        q, w, left = i / (n - 1) * (len(TRUNK) - 1), {}, 1.0
        for j, bone in zip((3, 5, 7), bones):
            t = smoothstep(j - .6, j + .6, q)
            w[bone] = left * (1 - t)
            left *= t
        w[bones[3]] = left
        return {a: v for a, v in w.items() if v > .001}
    p = s.on("head", rule)
    rad = d.taper([q[3] for q in TRUNK], n)
    # Folds across it, deeper on top.
    rad = [r * (1.03 if i % 2 else .965) for i, r in enumerate(rad)]
    p.add(vm.tube(pts, .08, 12, rad), hide)
    end, run = pts[-1], (pts[-1] - pts[-2]).normalized()
    p.add(vm.torus(.022, .010, 10, 5), HIDE_DK, k.place(end, run) @ rot(x=90))
    p.add(vm.ellipsoid(.016, .012, .016, 7, 5), "2A2230", k.place(end, run))
    # Painted bands.
    for i, col in ((5, GOLD + "m"), (6, RED), (7, GOLD + "m")):
        r2 = (pts[i + 1] - pts[i - 1]).normalized()
        p.add(vm.torus(rad[i] * 1.0, .010, 16, 5), col, k.place(pts[i], r2) @ rot(x=90))


FX, FZ, FLOOR = .42, .30, -.18


def howdah(s):
    p = s.on("_crate")
    # The floor: a carved plinth, and the two brackets that hold it to his back.
    p.add(k.block(FX * 2 + .06, .050, FZ * 2 + .06, .012), WOOD, tr(0, FLOOR, 0), flat=True)
    p.add(k.block(FX * 2 + .10, .022, FZ * 2 + .10, .006), GOLD + "m", tr(0, FLOOR + .034, 0), flat=True)
    p.add(k.block(FX * 2 - .06, .060, FZ * 2 - .06, .010), WOOD_DK, tr(0, FLOOR - .050, 0), flat=True)
    for side in (-1, 1):
        p.add(vm.tube(d.k_smooth([(.19 * side, -.60, .235), (.20 * side, -.46, .16), (.22 * side, -.30, .04), (.24 * side, -.23, -.10)], 3), .03, 7), GOLD + "m")
    p.add(k.block(.44, .34, .05, .010), WOOD_DK, tr(0, -.40, .235), flat=True)
    # Carpets over the sides and the back.
    def side_rug(side):
        def at(u, t):
            out = .035 + .030 * smoothstep(0, .2, t) + .035 * t + .010 * math.cos(u * 8) * t
            return Vector(((FX + out) * side, FLOOR + .052 - .47 * t, u * (FZ - .015)))
        return at

    def back_rug(u, t):
        out = .035 + .030 * smoothstep(0, .2, t) + .035 * t + .010 * math.cos(u * 10) * t
        return Vector((u * (FX - .02), FLOOR + .052 - .56 * t, -(FZ + out)))
    ts = [0, .06, .14, .18, .46, .52, .60, .66, .82, .86, .94, 1]
    us = [-1, -.90, -.80, -.4, 0, .4, .80, .90, 1]

    def rug(u, t):
        a = abs(u)
        if a > .90 or t < .06 or t > .94:
            return GOLD
        if .52 < t < .60:
            return "team"
        if a > .80 or .14 < t < .18 or .82 < t < .86 or .46 < t < .52 or .60 < t < .66:
            return TEAL if a > .80 else ORANGE
        return RED
    for at, out, m in ((side_rug(1), (1, 0, 0), 5), (side_rug(-1), (-1, 0, 0), 5), (back_rug, (0, 0, -1), 7)):
        d.sheet(p, at, us, ts, rug, lining="7A1A24", thick=.014, out=out)
        for row, r in ((.32, .046), (.74, .032)):
            stars, dots = [], []
            for i in range(3 if m == 5 else 5):
                u = (i - (1 if m == 5 else 2)) * (.52 if m == 5 else .34)
                stars.append(d.wrapped(at, d.star(r, 8, .55, .006), u, row, out, 1, .006))
                dots.append(d.wrapped(at, d.star(r * .5, 4, .6, .006), u, row, out, 1, .011))
            p.add(vm.merge(*stars), (CREAM if row < .5 else GOLD) + "n", flat=True)
            p.add(vm.merge(*dots), TEAL + "n", flat=True)
        d.fringe(p, [at(-.94 + 1.88 * i / 10, 1) for i in range(11)], .050, GOLD, .018)
    # Posts, a rail with turned balusters, and arches under the roof.
    for x in (-1, 1):
        for z in (-1, 1):
            px, pz = x * (FX - .045), z * (FZ - .045)
            p.add(vm.lathe([(.034, FLOOR + .04), (.034, FLOOR + .10), (.022, FLOOR + .13), (.030, FLOOR + .19), (.020, FLOOR + .24), (.019, .27), (.028, .31), (.020, .35), (.030, .43)], 9), GOLD + "m", tr(px, 0, pz))
    rail = FLOOR + .22
    X, Z = FX - .045, FZ - .045
    for a, c in (((-X, Z), (-X, -Z)), ((-X, -Z), (X, -Z)), ((X, -Z), (X, Z)), ((-X, Z), (X, Z))):
        p.add(vm.tube([(a[0], rail, a[1]), (c[0], rail, c[1])], .015, 6), RED)
        n = 4 if a[0] == c[0] else 6
        bars = [vm.moved(vm.lathe([(.009, 0), (.015, .05), (.008, .10), (.012, .17)], 6), tr(lerp(a[0], c[0], (i + .5) / n), FLOOR + .045, lerp(a[1], c[1], (i + .5) / n))) for i in range(n)]
        p.add(vm.merge(*bars), GOLD + "mn")
    # Cushions, a rolled carpet and a brass pot.
    for x, y, z, r, col in ((-.17, .02, -.06, 12, TEAL), (.05, .02, -.08, -10, ORANGE), (.22, .02, -.05, 24, "8E3A9A"), (-.05, .09, -.10, 6, RED)):
        m = tr(x, FLOOR + .085 + y, z) @ rot(z=r) @ rot(x=-14)
        p.add(vm.ellipsoid(.125, .062, .100, 10, 6), col, m)
        p.add(vm.torus(.098, .007, 14, 4), GOLD + "mn", m @ vm.scl(1.22, 1, .96))
    p.add(vm.cylinder(.055, .055, .50, 12), "2350A8", tr(-.25, FLOOR + .105, .14) @ rot(z=-90))
    for x in (-.24, -.10, .10, .23):
        p.add(vm.cylinder(.058, .058, .022, 12), CREAM if abs(x) > .2 else GOLD, tr(x, FLOOR + .105, .14) @ rot(z=-90))


def roof_pt(deg, t, lift=0.0):
    a = math.radians(deg)
    c, q = math.cos(a), math.sin(a)
    n = 5.0
    unit = (abs(c) ** n + abs(q) ** n) ** (-1 / n)
    corner = smoothstep(1.02, 1.17, unit)
    shrink = (1 - t) ** 1.0
    y = .015 + .400 * t ** 1.75 + .055 * corner * (1 - t) ** 3
    return Vector((q * unit * (.055 + .565 * shrink + lift), y + lift, c * unit * (.050 + .425 * shrink + lift)))


def canopy(s):
    p = s.on("_canopy")
    n = 32
    us = []
    for i in range(16):
        us += [i / 16, i / 16 + .012 * (1 if i % 2 == 0 else .7)]
    us.append(1)
    ts = [0, .05, .11, .15, .30, .48, .66, .84, 1]

    def paint(u, t):
        if t < .05 or .11 < t < .15:
            return GOLD + "m"
        if t < .11:
            return "team"
        k_ = u * 16
        if k_ - int(k_) < .20:
            return GOLD + "m"
        return TEAL if int(k_) % 2 else "2BC0B8"
    d.sheet(p, lambda u, t: roof_pt(360 * u, t), us, ts, paint, lining="B0442E", thick=.014)
    # The scalloped cloth under the eaves.
    def valance(u, t):
        q = roof_pt(360 * u, .02)
        return Vector((q.x * .985, q.y - .012 - (.045 + .055 * abs(math.sin(math.pi * 16 * u))) * t, q.z * .985))
    m = 64
    d.sheet(p, valance, [i / m for i in range(m + 1)], [0, .72, 1], lambda u, t: GOLD if t > .72 else (RED if int(u * 16) % 2 else ORANGE), lining="7A1A24", thick=.008)
    # The finial, and a tassel on each side.
    p.add(vm.lathe([(.075, .400), (.085, .418), (.040, .436), (.055, .470), (.060, .500), (.040, .535), (.016, .552), (.020, .575), (0, .640)], 14), GOLD + "m")
    for a in (0, 90, 180, 270):
        q = valance(a / 360 + 1 / 32, .9)
        d.tassel(p, q, .085, TEAL, GOLD + "mn")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["towers"] + list(range(144, 167)) + [28, 29, 31] + list(range(32, 40)))
    mask(s)
    ears(s)
    trunk(s)
    howdah(s)
    canopy(s)
    for i in range(4):
        d.lantern(s.on("_lamps[%d]" % i), "var:_lamp_mats[%d]" % i, (0, .02, 0), 1.15)
    # Toenails on the boots, painted bands on the shins.
    for leg in ("leg_l", "leg_r"):
        p = s.on(leg)
        for x in (-.066, 0, .066):
            p.add(vm.ellipsoid(.030, .032, .024, 8, 5), CREAM, tr(x, -.795, .196 - abs(x) * .35))
    # A broad caparison collar over the chest straps, with a bell.
    t = s.on("torso")

    def bib(u, q):
        a = math.radians(62 * u)
        r = lerp(.235, .300, q)
        return Vector((math.sin(a) * r * 1.15, .665 - .155 * q * (1 - .55 * u * u), math.cos(a) * lerp(.205, .262, q)))
    d.sheet(t, bib, [-1, -.75, -.5, -.25, 0, .25, .5, .75, 1], [0, .16, .5, .84, 1], lambda u, q: GOLD + "m" if q > .84 or q < .16 else (RED if int((u + 1) * 4) % 2 else TEAL), thick=.014, out=(0, 0, 1))
    d.bell(t, bib(0, 1) + Vector((0, -.006, .012)), .040)
    d.slim(b, 26500)
