"""Disc Jockey (Orbit): Retrograde behind the decks. A mirrored ball in big
headphones, a black record with a gold label behind his back, a shiny plum
bomber jacket with a high collar, and sliders on the forearms."""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _signals as sig
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import retrograde as base

PLUM, PLUM_L, PLUM_D = "7A2A68", "C25CA6", "3E1236"
BLACK, GOLD, CREAM, SILVER = "17151D", "E8B84Em", "F3ECE0", "C9CDD8"
GLOW = "var:_glow_mat"
JACKET = k.Skin([(.600, .092, .082), (.565, .160, .112), (.510, .204, .138), (.420, .212, .150), (.320, .204, .152), (.220, .190, .146), (.130, .172, .134), (.085, .150, .120)], 2.3)


def shine(co):
    """Satin: broad soft highlights that follow the folds."""
    t = math.sin(co[1] * 26 + 2.2 * math.sin(co[0] * 15) + co[2] * 9)
    return bu.mix(bu.mix(PLUM_D, PLUM, smoothstep(-1, .1, t)), PLUM_L, smoothstep(.55, 1, t) * .8)


def mirror_ball(s):
    pen = s.on("_globe")
    pen.add(vm.ellipsoid(.150, .142, .150, 24, 14), "2A2636")
    bm, rnd, tone = bmesh.new(), random.Random(7), {}
    shades = ["F6F4FF", "C9CDE0", "9AA0B8", "E8C8F0", "B48AD8", "FFE2A8", "787C94", "FFFFFF"]
    rows = 11
    for j in range(rows):
        e0, e1 = lerp(-84, 84, j / rows), lerp(-84, 84, (j + 1) / rows)
        n = max(6, int(30 * math.cos(math.radians((e0 + e1) / 2))))
        for i in range(n):
            a0, a1 = 360 / n * i, 360 / n * (i + 1)
            c = rnd.choice(shades)
            tilt = rnd.uniform(-.0022, .0022)
            vs = []
            for e, a, d in ((e0 + 1.3, a0 + 60 / n, 1), (e0 + 1.3, a1 - 60 / n, 1), (e1 - 1.3, a1 - 60 / n, -1), (e1 - 1.3, a0 + 60 / n, -1)):
                r = .159 + tilt * d
                v = bm.verts.new((r * math.sin(math.radians(a)) * math.cos(math.radians(e)), r * .95 * math.sin(math.radians(e)), r * math.cos(math.radians(a)) * math.cos(math.radians(e))))
                tone[tuple(round(x, 4) for x in v.co)] = c
                vs.append(v)
            f = bm.faces.new(vs)
            f.normal_update()
            if f.normal.dot(f.calc_center_median()) < 0:
                f.normal_flip()
    s.b.add(bm, "rgb:FFFFFF+metal", pen.w, at=pen.at, ao=False, flat=True, color=lambda co: bu.rgb(tone.get(tuple(round(x, 4) for x in co), "C9CDE0")))
    # Headphones: a padded band over the top and two big cups.
    h = s.on("head")
    pts = [(math.sin(math.radians(a)) * .196, math.cos(math.radians(a)) * .186, -.008) for a in range(-84, 85, 14)]
    h.add(k.sweep(pts, (0, 0, 1), k.chamfered(.062, .022, .006)), BLACK, flat=False)
    h.add(k.sweep([(x * 1.075, y * 1.075, z) for x, y, z in pts[3:-3]], (0, 0, 1), k.chamfered(.040, .012, .003)), PLUM)
    for q in (-1, 1):
        m = tr(.158 * q, -.004, -.004) @ rot(z=-90 * q)
        h.add(vm.lathe([(.060, 0), (.090, .006), (.094, .022), (.084, .036)], 22), CREAM, m)
        h.add(vm.lathe([(.082, .032), (.086, .046), (.076, .072), (.050, .078)], 22), BLACK, m)
        h.add(vm.torus(.068, .0085, 22, 5), GLOW, m @ tr(0, .076, 0), ao=False)
        h.add(vm.cylinder(.034, .030, .012, 16, .003), GOLD, m @ tr(0, .074, 0))
    h.add(vm.tube([(-.215, -.075, .0), (-.200, -.140, .05), (-.160, -.215, .070), (-.110, -.300, .118)], .007, 5), BLACK)


def record(s):
    pen = s.on("_halo")

    def vinyl(co):
        r, a = math.hypot(co[0], co[1]), math.atan2(co[0], co[1])
        if r < .150:
            return bu.rgb("FBF6EA" if r < .030 else ("B07A22" if .128 < r < .138 or .060 < r < .066 else "F0C257"))
        shine_ = max(0, math.cos(a * 2 - .9)) ** 14
        c = bu.mix("121018", "2E2A3A", .5 + .5 * math.sin(r * 520))
        return bu.mix("%02X%02X%02X" % tuple(int(x * 255) for x in c), "9A86C8", shine_ * .75)
    prof = [(0, .010), (.062, .010), (.149, .010), (.152, .014), (.2, .014), (.25, .014), (.3, .014), (.35, .014), (.40, .014), (.440, .014), (.460, .006), (.460, -.006), (.440, -.014), (.40, -.014), (.35, -.014), (.3, -.014), (.25, -.014), (.2, -.014), (.152, -.014), (.149, -.010), (.062, -.010), (0, -.010)]
    pen.add(vm.moved(vm.lathe(prof, 44, cap0=False, cap1=False), rot(x=-90)), vinyl)
    for z in (-.016, .016):
        pen.add(vm.moved(vm.torus(.448, .0095, 44, 5), rot(x=90)), "team", tr(0, 0, z * .6), ao=False)
        for r in (.215, .330):
            pen.add(vm.moved(vm.torus(r, .0045, 40, 4), rot(x=90)), GLOW, tr(0, 0, z), ao=False)
        for i in range(3):
            pen.add(k.bar(.050, .010, .004), "3A2416n", rot(z=-120 * i) @ tr(0, .098, z * .75), flat=True)
    # Eight bevelled teeth, so it still cuts.
    for i in range(8):
        pen.add(vm.slab([(-.060, -.014), (.050, -.014), (.092, .078), (.012, .048)], .014, .003, 1), GOLD if i % 2 else SILVER + "m", rot(z=-45 * i - 22.5) @ tr(0, .462, 0), flat=True)
    # The needle arm, from the yoke on his back to the grooves.
    t = s.on("torso")
    t.add(vm.moved(vm.cylinder(.030, .026, .050, 14, .004), rot(x=-90)), SILVER + "m", tr(.205, .735, -.330))
    t.add(vm.tube([(.150, .560, -.130), (.190, .690, -.200), (.205, .735, -.330)], .013, 6), BLACK)
    t.add(vm.tube([(.205, .735, -.385), (.225, .640, -.392), (.210, .540, -.386), (.150, .470, -.376)], .009, 6), SILVER + "m")
    t.add(k.block(.030, .056, .020, .004), GOLD, tr(.143, .452, -.372) @ rot(z=-52), flat=True)
    t.add(vm.cylinder(.022, .022, .040, 10, .004), SILVER + "m", tr(.200, .752, -.372))


def bomber(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .14, .14)
    pen = s.on("torso", weights=waist)

    def edge(y):
        return lerp(7, 46, smoothstep(.33, .52, y))
    ys = [.588, .545, .490, .430, .370, .310, .250, .190, .130, .098]
    grid = [[JACKET.around(lerp(edge(y), 360 - edge(y), i / 26), y, .006 * math.sin(i * 1.9 + y * 30))[0] for y in ys] for i in range(27)]
    out, inner = k.shell(grid, .013)
    pen.add(out, shine)
    pen.add(inner, "E8B84E" + "n")
    # A ribbed hem and a high collar, both with a gold stripe.
    pen.add(vm.band(.052, .108, .164, .132, 2.3, .022, 26), BLACK)
    pen.add(vm.band(.074, .086, .169, .137, 2.3, .010, 26), GOLD)
    rows = []
    for i in range(17):
        a = math.radians(lerp(34, 326, i / 16))
        back = (1 - math.cos(a)) / 2
        rows.append([(math.sin(a) * (.104 + .040 * u), .572 + (.062 + .055 * back) * u, math.cos(a) * (.094 + .036 * u) - .018 * u) for u in (0, .5, 1)])
    out, inner = k.shell(rows, .014)
    pen.add(out, shine)
    pen.add(inner, "E8B84E")
    pen.add(vm.tube([Vector(r[-1]) for r in rows], .0085, 5), BLACK)
    for q in (-1, 1):
        pen.add(vm.tube([JACKET.around(q * edge(y), y, .012)[0] for y in ys], .0065, 5), GOLD)
        p, n = JACKET.around(q * 52, .235, .018)
        pen.add(k.bar(.074, .010, .006), GOLD, k.place(p, n) @ rot(z=52 * q), flat=True)
    # The shirt: a small level meter in team light.
    out, _ = base.BODY.sheet([-50, -46, -26, -12], [50, 46, 26, 12], [.585, .500, .400, .330], .012, .010, 7)
    pen.add(out, BLACK)
    for i, h in enumerate((.050, .096, .070, .112, .058)):
        p, n = base.BODY.on((i - 2) * .024, .490 + h / 2 - .04, .026)
        pen.add(k.bar(.014, h, .008), "team", tr(p.x, p.y, p.z), ao=False, flat=True)
    # Team light across the shoulder blades, under the record.
    p, n = JACKET.around(180, .300, .016)
    for i in range(5):
        h = (.040, .075, .055, .085, .045)[i]
        pen.add(k.bar(.020, h, .010), "team", k.place(p, n) @ tr((i - 2) * .032, h / 2 - .06, 0), ao=False, flat=True)
    for side, q in (("l", 1), ("r", -1)):
        arm = s.on("arm_" + side)
        puff = [(.095, .040, .050, 2.1, .006 * q, 0), (.075, .078, .088, 2.2, .018 * q, 0), (.010, .098, .108, 2.2, .024 * q, 0), (-.090, .088, .094, 2.1, .012 * q, 0), (-.180, .078, .084, 2.1), (-.260, .074, .080, 2.1), (-.330, .064, .070, 2.1), (-.390, .072, .078, 2.1), (-.440, .070, .076, 2.1), (-.462, .056, .062, 2.1)]
        arm.add(vm.loft(puff, 18, cap0=.3, cap1=0), shine)
        arm.add(vm.band(-.490, -.455, .058, .064, 2.1, .016, 16), BLACK)
        arm.add(vm.band(-.478, -.468, .062, .068, 2.1, .010, 16), GOLD)
        arm.add(vm.tube([(.100 * q, -.040, z) for z in (-.040, .040)], .010, 5), "team", ao=False)
        arm.add(vm.band(-.215, -.195, .082, .088, 2.1, .010, 18), "team", ao=False)
        # The mixer on the forearm: three slots, three sliders, one knob.
        m = tr(.052 * q, -.555, 0) @ rot(y=90 * q)
        arm.add(k.block(.104, .130, .022, .006), BLACK, m, flat=True)
        for i in range(3):
            x = (i - 1) * .030
            arm.add(k.bar(.006, .088, .004), "5A5666n", m @ tr(x, .010, .013), flat=True)
            arm.add(k.block(.022, .015, .018, .003), (GOLD, CREAM, "C25CA6")[i], m @ tr(x, (.030, -.012, .014)[i] * (q if i != 1 else 1), .020), flat=True)
        arm.add(vm.moved(vm.cylinder(.010, .008, .012, 10), rot(x=90)), GLOW, m @ tr(0, -.050, .010), ao=False)
        leg = s.on("leg_" + side)
        leg.add(vm.loft([(-.040, .088, .094, 2.2), (-.160, .090, .096, 2.2), (-.300, .078, .086, 2.2), (-.400, .074, .080, 2.2), (-.470, .082, .088, 2.2), (-.530, .078, .084, 2.2), (-.545, .060, .066, 2.2)], 16, cap0=0, cap1=0), "2A2533")
        leg.add(k.block(.012, .420, .034, .003), GOLD, tr(.086 * q, -.270, 0), flat=True)


def build(b):
    s = Skin(b, __file__)
    paint = bu.repaint({"hull": CREAM, "trim": "221E2A", "paint2": BLACK, "C39A4A": GOLD, "B9A2E6": PLUM, "D9572B": PLUM, "FFFFFF": CREAM})

    def change(p):
        if p["i"] == 1:   # dark trousers up to the belt
            p["role"] = "trim+ink"
        return paint(p)
    s.body(drop=[*range(2, 22), 23, 24, 25, 32, 33, 34, 35, 36, 37, 38, 39, *range(44, 52), *range(64, 71), *range(103, 110), *range(75, 83), *range(114, 122), *range(85, 91), *range(124, 130), 53, 54, 92, 93, 56, 95, 55, 94, *range(130, 136), *range(141, 164), 72, 111, 73, 112],
           change=change)
    mirror_ball(s)
    record(s)
    bomber(s)
    sig.trim(b, most=26200)
