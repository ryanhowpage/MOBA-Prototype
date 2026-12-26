"""Sun And Moon Dance (Deep Space): Solstice.

The festival's two dancers in one body. A closed porcelain mask with a gold
day half and a silver night half under black lacquered hair, a fan of rays and
moons for a crown, long ribbons and bells, three pleated skirts split down the
middle, and a fan in each hand that opens leaf by leaf (`_sun_fan`,
`_moon_fan`): gold with the sun on it, silver with the moon.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from skins import _silk as si
from voyagers import o6kit as k
from voyagers import solstice as so

CREAM = "FFF6E4"
GOLD, THREAD = "E6B24Am", "EDBE58mn"
SILVER, WIRE = "CFD8F2m", "D9E2FBmn"
RED, ORANGE = "E8452F", "FF8A3A"
BLUE, DEEP, ICE = "3448C4", "1B2470", "BFD0FF"
HAIR = "191622"
C = np.array((0.0, .01, 0.0))


def face_field(p):
    """A closed mask: a smooth oval with a brow, a small nose and full cheeks."""
    q = k.mirror(p)
    d = k.ell(q, (0, .030, .004), (.166, .190, .164))
    d = k.su(d, k.ell(q, (0, -.086, .040), (.098, .086, .108)), .07)
    d = k.su(d, k.ell(q, (.064, -.036, .118), (.044, .042, .036)), .04)
    d = k.su(d, k.cap(q, (0, .040, .166), (0, -.020, .190), .010, .017), .030)
    d = k.ss(d, k.ell(q, (.064, .026, .188), (.050, .020, .030)), .025)
    return k.su(d, k.ell(q, (0, -.080, .146), (.034, .020, .024)), .02)


def on(yaw, pitch, lift=0.0):
    return k.on_field(face_field, C, yaw, pitch, lift, reach=.4)


def mask(s):
    h = s.on("head")
    cream, day, night, blush = si.rgb(CREAM), si.rgb("FFD98A"), si.rgb("B9C8FA"), si.rgb("F5907C")

    def paint(co):
        c = cream
        edge = smoothstep(.10, .165, abs(co[0])) * .75
        c = si.blend(c, day if co[0] < 0 else night, edge)
        d = math.hypot(abs(co[0]) - .094, co[1] + .038)
        return si.blend(c, blush if co[0] < 0 else si.rgb("8FA4F0"), .7 * smoothstep(.036, .012, d) if co[2] > 0 else 0)
    h.add(k.sculpt(face_field, C, k.dense_front(22, 10), [-80, -64, -52, -42, -34, -27, -20, -13, -6, 1, 8, 15, 23, 33, 46, 62, 80], reach=.4), paint)
    h.add(vm.loft([(-.20, .070, .066, 2), (-.08, .072, .070, 2)], 12), "3A1A4A")
    for q in (-1, 1):
        # Smiling eyes: heavy painted lines with a lit slit between them.
        lid = [on(q * y, p, .004)[0] for y, p in ((9, 3), (15, 9.5), (23, 11), (31, 8), (37, 1.5))]
        h.add(vm.tube(si.smooth(lid, 3), .008, 6, [.003 + .007 * math.sin(math.pi * min(1, i / 12 + .12)) for i in range(13)]), HAIR + "n")
        lit = [on(q * y, p, .003)[0] for y, p in ((11, 1), (17, 5.5), (23, 6.5), (30, 4))]
        h.add(vm.tube(si.smooth(lit, 2), .006, 5), "FFC23Ag" if q < 0 else "BFD4FFg")
        for y, p, e in ((33, 12, 42), (29, 16, 36)):
            h.add(vm.tube([on(q * y, p, .003)[0], on(q * e, p + 5, .006)[0]], .004, 4, [.005, .001]), HAIR + "n")
        brow = [on(q * y, p, .004)[0] for y, p in ((10, 22), (18, 27), (27, 27), (35, 22))]
        h.add(vm.tube(si.smooth(brow, 2), .006, 5, [.004, .009, .010, .009, .008, .006, .002]), (RED if q < 0 else BLUE) + "n")
    # Lips, and the festival mark on the brow: half a sun, half a moon.
    for y, p, r in ((0, -26.5, .014), (5.5, -25.6, .011), (-5.5, -25.6, .011)):
        h.add(vm.ellipsoid(r * 1.25, r * .72, .008, 9, 5), "D62B3An", k.place(*on(y, p, .001)))
    m = k.place(*on(0, 33, .004))
    h.add(vm.cylinder(.026, .026, .008, 16), RED + "n", m @ rot(x=90))
    for i in range(5):
        h.add(si.ray(.022, .007, .008, w=0), THREAD, m @ rot(z=18 + 36 * i) @ tr(0, .030, .002), flat=True)
    h.add(vm.slab(so.phase(.021, .32), .006, 0), "F4F8FFn", m @ tr(.004, 0, .010), flat=True)
    # A gold rim where the mask is tied on, all the way round the face.
    rim = [on(a, p, .008)[0] for a, p in ((0, 47), (30, 44), (55, 34), (72, 14), (80, -8), (76, -30), (60, -46), (34, -58), (0, -64), (-34, -58), (-60, -46), (-76, -30), (-80, -8), (-72, 14), (-55, 34), (-30, 44))]
    h.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.011, .011, 6), close=True), GOLD)


def hair(s):
    """Lacquered black hair, combed up into two loops under the crown."""
    h = s.on("head")

    def field(p):
        q = k.mirror(p)
        d = k.ell(q, (0, .045, -.030), (.190, .200, .172))
        d = k.su(d, k.ell(q, (.090, .190, -.040), (.085, .080, .080)), .05)
        return k.su(d, k.ell(q, (0, -.070, -.090), (.120, .130, .085)), .06)
    lo, hi = si.rgb(HAIR), si.rgb("4A4470")

    def paint(co):
        g = math.atan2(co[1] - .02, co[0])
        return si.blend(lo, hi, max(0, math.cos(g * 22)) ** 3 * .55 + .25 * smoothstep(.12, .26, co[1]))
    bm = k.sculpt(field, (0, .05, -.04), [i * 18 for i in range(20)], [-60, -36, -14, 6, 24, 40, 56, 72, 84], reach=.45)
    # Off the face: open in front, below the hairline.
    import bmesh
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > .075 and f.calc_center_median().y < .145], context="FACES")
    h.add(bm, paint)
    h.add(vm.tube([(-.176, .02, -.10), (-.150, .10, -.185), (0, .13, -.222), (.150, .10, -.185), (.176, .02, -.10)], .014, 6), GOLD)
    # The team light: a clasp across the back and a jewel at each ear.
    h.add(k.block(.15, .034, .022, .006), "team", tr(0, .045, -.206), flat=True)
    for q in (-1, 1):
        h.add(vm.lathe([(.046, 0), (.050, .012), (.036, .024)], 14), GOLD if q < 0 else SILVER, tr(.176 * q, -.020, .010) @ rot(z=-90 * q))
        h.add(vm.cylinder(.030, .024, .010, 12), "team", tr(.196 * q, -.020, .010) @ rot(z=-90 * q))


def crown(s):
    """A half circle of blades, gold by day and silver by night, bells between."""
    c = s.on("_crown", like="head")
    m = tr(0, .185, -.020) @ rot(x=-8)
    c.add(k.sweep([(.150 * math.sin(math.radians(a)), .020 + .105 * math.cos(math.radians(a)) - .05, 0) for a in range(-90, 91, 15)], (0, 0, 1), k.chamfered(.050, .022, .006)), GOLD, m, flat=True)
    for i in range(9):
        a = -76 + 19 * i
        day = i < 4
        long_ = .30 - .012 * abs(i - 4) ** 1.5
        q = m @ rot(z=-a) @ tr(0, .100, .004 * (i % 2))
        paint = GOLD if day else (SILVER if i > 4 else "F2C860m")
        c.add(si.blade([(-.012, 0), (.012, 0), (.040, long_ * .74), (0, long_), (-.040, long_ * .74)], .016, -.008, (0, long_ * .66, .024), w=0), paint, q, flat=True)
        c.add(k.bar(.010, long_ * .40, .012), (RED if day else BLUE if i > 4 else CREAM) + "n", q @ tr(0, long_ * .30, .016), flat=True)
        if i < 8:
            si.bell(c, tuple((m @ rot(z=-(a + 9.5)) @ tr(0, .335, 0)).translation), .023, *(("E6B24A",) if day else ("C3CEEC", "1B2470")), small=True)
            c.add(vm.tube([(m @ rot(z=-(a + 9.5)) @ tr(0, r, 0)).translation for r in (.12, .325)], .0045, 4), THREAD if day else WIRE)
    # The great disc over the brow: a sun with the moon lying across it.
    d = m @ tr(0, .160, .042)
    for i in range(12):
        c.add(si.ray(.044, .011, .014, w=0), THREAD, d @ rot(z=30 * i) @ tr(0, .058, 0), flat=True)
    c.add(vm.lathe([(.062, -.010), (.064, .006), (.052, .014)], 20), "FF9A3Ab", d @ rot(x=90))
    c.add(vm.slab(so.phase(.054, .30), .012, .002, 1), "EAF0FFb", d @ tr(.004, 0, .018), flat=True)


def ribbons(s):
    """Two long ribbons from each temple on three joints, a bell at each end."""
    for q, name, cols in ((-1, "_ribbon_r", (RED, ORANGE)), (1, "_ribbon_l", (BLUE, "7F98FF"))):
        for n, (ln, w, dx, dz) in enumerate(((.86, .066, .13, -.16), (.66, .050, .05, -.10))):
            pts = []
            for i in range(10):
                f = i / 9
                pts.append((q * (.185 + dx * f + .030 * math.sin(f * 8 + n)), .055 - ln * f, -.06 + dz * f + .035 * math.sin(f * 7 + 1.5 * n)))
            for j in range(3):
                r = s.on("%s[%d]" % (name, j), like="head")
                r.add(si.streamer(pts[3 * j:3 * j + 4], (.5 * q, 0, 1), [w * (.5 if j + i == 0 else 1 + .06 * j) for i in range(4)]), si.fade([cols[1], cols[0], cols[0]], .055 - ln, .05))
            si.bell(r, (pts[-1][0], pts[-1][1] + .006, pts[-1][2]), .026, *(("E6B24A",) if q < 0 else ("C3CEEC", "1B2470")), n=7)
        s.on(name + "[0]", like="head").add(vm.ellipsoid(.034, .030, .030, 9, 6), cols[0], tr(.190 * q, .055, -.060))


FAN = .455


def fan(s, name, side):
    """Five leaves on five pivots that all turn round the rivet. Straight up is
    the middle of the open fan."""
    day = side < 0
    metal, wire = (GOLD, THREAD) if day else (SILVER, WIRE)
    mid, hi = ("FFB732b", "E8951Eg") if day else ("8FA6F5b", "8FA8F0g")
    half = 15.5
    for i in range(5):
        p = s.on("%s[%d]" % (name, i))
        z = (i - 2) * .007
        folds = 6
        grid = []
        for u in range(folds + 1):
            a = math.radians(lerp(-half, half, u / folds))
            zz = z + (.007 if u % 2 else -.007)
            grid.append([(math.sin(a) * r, math.cos(a) * r, zz * (.3 + .7 * r / FAN)) for r in (.165, .37, FAN + (.012 if u % 2 else 0))])
        # Deep silk below, a pale border above.
        for rows, paint in (([g[:2] for g in grid], mid), ([g[1:] for g in grid], hi)):
            out, back = k.shell(rows, .006)
            p.add(out, paint, flat=True)
            p.add(back, paint, flat=True)
        p.add(vm.tube([(g[-1][0], g[-1][1], g[-1][2]) for g in grid], .0075, 5), wire)
        # Three ribs from the rivet, both sides.
        for a in (-half * .9, 0) if i < 4 else (-half * .9, 0, half * .9):
            r = math.radians(a)
            p.add(k.sweep([(math.sin(r) * d, math.cos(r) * d, z) for d in (-.045, .06, FAN - .03)], (0, 0, 1), k.ring_pts(.012, .019, 4)), metal, flat=True)
        for q in (-1, 1):
            m = tr(0, .325, z + .020 * q) @ rot(y=0 if q > 0 else 180)
            if i == 2 and day:
                p.add(vm.cylinder(.060, .058, .010, 18), RED + "b", m @ rot(x=90))
                for j in range(10):
                    p.add(si.ray(.030, .008, .010, w=0), THREAD, m @ rot(z=36 * j) @ tr(0, .064, .004), flat=True)
            elif i == 2:
                p.add(vm.cylinder(.066, .064, .008, 18), DEEP, m @ rot(x=90))
                p.add(vm.slab(so.phase(.054, .34), .012, .002, 1), "FFFFFFb", m @ tr(.0, 0, .012), flat=True)
            else:
                p.add(si.badge(so.star(6 if day else 4, .026, .011)), (RED if day else "FFFFFF") + "n", m @ tr(0, .02 if i % 2 else -.02, 0), flat=True)
        if i in (0, 4):
            # Silk tails on the two outer ribs.
            a = math.radians(-half if i == 0 else half)
            si.tassel(p, (math.sin(a) * (FAN + .01), math.cos(a) * (FAN + .01), z), .12, .016, RED if day else BLUE, metal)
        if i == 2:
            p.add(vm.cylinder(.020, .020, .050, 10, .004), metal, tr(0, 0, -.025) @ rot(x=90))


def skirts(s):
    """Three tiers. Day on her right in warm silk, night on her left in cool."""
    tiers = (([(-.010, .200, .160), (-.120, .262, .235), (-.270, .345, .325)], 14, (RED, ORANGE), (BLUE, "6F88F2"), 0.0),
             ([(-.200, .285, .262), (-.360, .350, .330), (-.520, .425, .405)], 16, ("F6B23C", "FFDD8C"), ("9DB2F5", "DCE6FF"), .10),
             ([(-.450, .365, .345), (-.620, .420, .400), (-.790, .500, .480)], 18, ("B8281E", RED), (DEEP, BLUE), .10))
    for n, (rings, folds, warm, cool, t0) in enumerate(tiers):
        c = si.Pleats(rings, folds, .034, 0, .30, .008)
        pen = s.on("_skirts[%d]" % n, like="robe")
        y0, y1 = rings[0][0], rings[-1][0]
        for q, cols in ((-1, warm), (1, cool)):
            a0, a1 = (180, 360) if q < 0 else (0, 180)
            out, _ = c.cloth(a0, a1, t0, 1.0, folds * 2, 3, thick=.010)
            _, lining = c.cloth(a0, a1, t0, .99, folds, 1, thick=.012)
            pen.add(out, si.fade([cols[1], cols[0]], y1, lerp(y0, y1, .45)))
            pen.add(lining, "6E1E22n" if q < 0 else "161C50n")
            pen.add(c.cord(1.0, .010, 0, a0, a1), THREAD if q < 0 else WIRE)
            for i in range(folds // 2):
                # Little suns on the warm side, moons on the cool one.
                g = lerp(a0, a1, (i + .5) / (folds // 2))
                p = c.at(g, .70, .007)
                m = k.place(p, Vector((math.sin(math.radians(g)), .25, math.cos(math.radians(g)))))
                if q < 0:
                    pen.add(si.badge(so.star(6, .030, .015)), CREAM + "n", m, flat=True)
                else:
                    pen.add(si.badge(si.moon(.028)), "F4F8FFn", m, flat=True)
        if n == 1:
            band, _ = c.cloth(rows=1, cols=folds * 4, t0=.90, t1=.965, lift=.008, thick=.008)
            pen.add(band, "team")
        if n == 0:
            # A bell at every other fold of the top tier.
            for i in range(folds):
                p = c.at(360 / folds * (i + .5), 1.0, .010)
                si.bell(pen, (p.x, p.y, p.z), .021, *(("E6B24A",) if p.x < 0 else ("C3CEEC", "1B2470")), small=True)


def obi(s):
    """A broad stiff sash with a cord, a bow behind and a bell in front."""
    t = s.on("torso", s.b.bone("hips"))
    for y, c in ((.735, CREAM), (.715, RED)):
        s.on("torso").add(vm.moved(vm.torus(1, .16, 16, 5), vm.scl(.112, .12, .104)), c, tr(0, y, 0))
    for q, cols in ((-1, ["C98A2A", "F6CE6E"]), (1, ["8C9FE4", "E4EBFF"])):
        out, _ = so.BODY.sheet(0, 180 * q, [.245, .19, .13, .07, .02], .022, .014, 13)
        t.add(out, si.fade(cols, .02, .24))
    for y, r in ((.255, .010), (.008, .010), (.150, .013)):
        rx, rz = so.BODY.section(min(max(y, .04), .75))
        t.add(vm.moved(vm.torus(1, r / rx, 22, 4), vm.scl(rx + .028, rx, rz + .028)), RED if r > .012 else THREAD, tr(0, y, 0))
    t.add(vm.ellipsoid(.032, .026, .022, 9, 6), RED, tr(0, .150, .150))
    si.bell(t, (0, .130, .176), .036, n=10)
    # The bow behind: two stiff loops and a crossed knot.
    w = s.on("_bow", like="torso")
    for q in (-1, 1):
        loop = [Vector((0, .150, -.150)), Vector((.13 * q, .235, -.205)), Vector((.245 * q, .215, -.215)), Vector((.225 * q, .110, -.215)), Vector((.10 * q, .100, -.200)), Vector((0, .140, -.160))]
        w.add(si.streamer(loop, (0, .25, 1), [.05, .10, .12, .12, .10, .05], .012), RED if q < 0 else BLUE)
        tail = [Vector((.02 * q, .130, -.180)), Vector((.075 * q, .0, -.250)), Vector((.105 * q, -.17, -.330)), Vector((.135 * q, -.34, -.395))]
        w.add(si.streamer(tail, (1, .15 * q, 0), [.05, .085, .10, .115], .009), si.fade([ORANGE if q < 0 else "7F98FF", RED if q < 0 else BLUE], -.34, 0))
    w.add(k.block(.075, .095, .050, .012), GOLD, tr(0, .150, -.180), flat=True)


def build(b):
    s = Skin(b, __file__)
    drop = ["head", "veil", "orbs", "dial", "robe", "seam", 12, 13, 14, 27, 28, 29, 11, 26, 43, 44, 113, 117, 125]
    s.body(drop=drop)
    mask(s)
    hair(s)
    crown(s)
    ribbons(s)
    skirts(s)
    obi(s)
    fan(s, "_sun_fan", -1)
    fan(s, "_moon_fan", 1)
