"""Longest Day (Flagship): Solstice.

1 Sunrise Priest: dawn from hem to collar, a stepped miter with the sun half
risen behind it, and a calendar of clay tiles round the waist.
2 Full Eclipse: black silk edged with the light that leaks past; the eclipse
behind the head is a card in the model script.
3 Split Sky: the cloth is the sky, noon on her right and midnight on her left
(_sky_mat, painted with where each point sits), under a wheel of both.
"""

import math

import vm
from skinkit import Skin
from skins import _silk as si
from skins._desert import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import solstice as so

LOOK = {
    1: dict(top=("FFF3DC", "FFF3DC"), sleeve=("F7A57C", "F7A57C"), helm=("FFEFD2", "FFEFD2"), deep=("E9A66A", "E9A66A"), metal="E2A93Bm", glove=("B9694E", "B9694E"),
            boot="8A4A5E", under="6B4A86", visor="5A3A2A"),
    2: dict(top=("1D1826", "1D1826"), sleeve=("1D1826", "1D1826"), helm=("241D30", "241D30"), deep=("0D0A14", "0D0A14"), metal="C79A4Em", glove=("E8D9B8", "E8D9B8"),
            boot="0D0A14", under="0D0A14", visor="C79A4E"),
    3: dict(top=("FFFFFF", "1B2258"), sleeve=("7CC4F6", "1B2258"), helm=("FFFFFF", "1B2258"), deep=("BFDDF6", "0E1238"), metal="E9B64Am", glove=("FFE3A0", "A9B6F2"),
            boot="22285E", under="151A48", visor="B9C4E6"),
}
SILVER = "C6D0ECm"
CORONA = "FFE9B8b"
DAWN = ["6F4C94", "B4608E", "EE7F74", "FDB274", "FFE2A4"]


def dress(s, c):
    ink, bare = "rgb:FFFFFF+ink", "rgb:FFFFFF"
    cols = {q: (tuple(si.rgb(x) for x in v) if isinstance(v, tuple) else si.rgb(v[:6])) for q, v in c.items()}
    metals = (si.rgb(c["metal"][:6]), si.rgb("C6D0EC") if s.form == 3 else si.rgb(c["metal"][:6]))

    def change(p):
        i = p["i"]
        n = 1 if (15 <= i <= 29 or 149 <= i <= 173 or 211 <= i <= 218 or 117 <= i <= 120 or i in (46,)) else 0

        def solid(col, role):
            p["role"], p["color"] = role, lambda co: col
        if i in (0, 15) and s.form == 3:
            p["role"], p["color"] = "var:_sky_mat", sky(n, -.9, .85)
        elif i in (0, 15):
            solid(cols["top"][n], ink)
        elif i in (121, 149):
            solid(cols["sleeve"][n], ink)
        elif i in (135, 163):
            solid(cols["glove"][n], ink)
        elif i in (133, 161, 113, 115, 117, 119, 202, 207, 208, 209, 215, 216, 217):
            solid(cols["under"], bare)
        elif i in (114, 118):
            solid(cols["boot"], ink)
        elif i in (203, 211):
            a, b = cols["deep"][n], cols["helm"][n]
            p["color"] = lambda co: si.blend(a, b, smoothstep(-.12, .04, co[1]))
        elif i in (43, 44):
            solid(metals[0], "rgb:FFFFFF+metal")
        elif p["role"].startswith("rgb:FFFFFF+metal"):
            solid(metals[n], p["role"])
    keep = [0, 15, 42, 43, 44, 113, 114, 115, 116, 117, 118, 119, 120, 121, 125, 133, 134, 135, 149, 153, 161, 162, 163]
    keep += list(range(202, 232)) + [246, 247, 265, 266] + list(range(248, 264)) + ([264, 275, 276, 277, 278] if s.form == 3 else [])
    if s.form == 2:  # the sun is the dark ball with its light behind it
        keep = [i for i in keep if not 248 <= i <= 263 and i != 246]
    s.body(keep=keep, change=change)


def sky(night, y0, y1, u0=0.0):
    """Paint for the sky cloth: where round her and how high a point is."""
    def paint(co):
        a = abs(math.atan2(co[0], co[2])) / math.pi
        u = .02 + .44 * a + (.5 if night else 0) + u0
        return (min(max(u, 0), 1), min(max((co[1] - y0) / (y1 - y0), 0.004), 1), 1.0)
    return paint


def cloth(pen, bm, paint, is_sky):
    if is_sky:
        pen.b.add(bm, "var:_sky_mat", pen.w, at=pen.at, local=pen.place, ao=True, color=paint)
    else:
        pen.add(bm, paint)


def skirts(s, c):
    f = s.form
    metal, HEM = c["metal"], -.86
    # The robe itself, to the floor.
    base = si.Pleats([(.05, .180, .135), (-.10, .215, .180), (-.35, .285, .255), (-.62, .340, .315), (HEM, .375, .350)], 16, (.045, .035, .030)[f - 1], (0, 8, 0)[f - 1], .3)
    p = s.on("robe")
    if f < 3:
        out, lining = base.cloth(rows=8, cols=64, thick=.011)
        p.add(out, si.fade(DAWN, HEM, .05) if f == 1 else si.fade(["2A2236", "120E1A", "1D1826"], HEM, .05))
        p.add(lining, "FFE2A4" if f == 1 else "F6D9A0")
    else:
        for night, a0, a1 in ((0, -180, 0), (1, 0, 180)):
            out, lining = base.cloth(a0, a1, rows=8, cols=34, thick=.011)
            cloth(p, si.outside(out), sky(night, HEM, .05), True)
            p.add(lining, "FFE7B0" if not night else "5A5FC0")
    band, _ = base.cloth(rows=1, cols=64, t0=.925, t1=.975, lift=.008, thick=.008)
    p.add(band, "team")
    p.add(base.cord(1.0, .010, .0), {1: metal, 2: CORONA, 3: "F4E9D0m"}[f])
    if f == 1:  # the sun's path, low over the hem: rays and a row of hours
        for i in range(24):
            p.add(base.thread(15 * i, .70 if i % 2 else .62, .90, .016, .007, 4, 0, [.003, .012, .016, .016]), "FFE2A4n")
        p.add(base.cord(.905, .006, .006), metal)
    if f == 2:
        for i in range(16):
            p.add(base.thread(22.5 * i, .30 if i % 2 else .12, .92, .012, .007, 6, 0, [.002, .006, .009, .011, .012, .013]), CORONA)

    # Four panels over it, two for the day and two for the night.
    for name, a0, a1, night in (("_day_front", -88, -13, 0), ("_day_back", -174, -92, 0), ("_night_front", 13, 88, 1), ("_night_back", 92, 174, 1)):
        pen = s.on(name, like="robe")
        front = name.endswith("front")
        if f == 1:  # narrow, so that the dawn on the robe shows between them
            a0, a1 = lerp(a0, a1, .16), lerp(a0, a1, .84)
        long = (.74, .80, .78)[f - 1] if front else (.80, .86, .90)[f - 1]
        cut = {1: .05, 2: .16, 3: .10}[f]

        def at(u, t, lift=0.0):
            deg = lerp(a0, a1, u)
            a = math.radians(deg)
            tip = cut * (1 - abs(2 * u - 1)) if f != 1 else cut * math.sin(math.pi * u)
            y = .055 - (long - cut + tip) * t
            g = smoothstep(.055, -.86, y) ** .85
            r = lerp(.216, .412, g) + lift + .010 * math.cos(u * math.pi * 4) * t
            return Vector((r * math.sin(a), y, r * lerp(.77, .95, g) * math.cos(a)))
        ts, us = [0, .12, .28, .45, .62, .80, 1.0], [i / 10 for i in range(11)]
        out, lining = k.shell([[at(u, t) for t in ts] for u in us], .012)
        si.outside(out)
        si.inside(lining)
        if f == 3:
            cloth(pen, out, sky(night, -.86, .055, .015), True)
        else:
            pen.add(out, si.fade(["FFD79A", "FFF3DC", "FFFBF0"] if f == 1 else ["0D0A14", "1A1524", "2E2540"], -.80, .05))
        pen.add(lining, {1: "EE7F74", 2: "FFE0A0", 3: ("FFDF9A", "6F7BE0")[night]}[f])
        rim = [at(0, t, .003) for t in ts] + [at(u, 1, .003) for u in us[1:]] + [at(1, t, .003) for t in ts[::-1][1:]]
        pen.add(vm.tube(rim, .009 if f != 2 else .008, 5), {1: metal, 2: CORONA, 3: (metal, SILVER)[night]}[f])
        # What is sewn on them.
        m = lambda u, t, lift=.014: k.place(at(u, t, lift), Vector((at(u, t).x, .12, at(u, t).z)))
        if f == 1:
            pen.add(si.badge(so.star(12, .062, .036), .008), "F08A5An", m(.5, .72), flat=True)
            pen.add(si.badge(so.star(12, .040, .034), .013), "FFD070n", m(.5, .72), flat=True)
            for j in range(4):
                pen.add(si.badge([(-.030, -.008), (.030, -.008), (.030, .008), (-.030, .008)], .007), "F08A5An", m(.5, .20 + .10 * j), flat=True)
        elif f == 2:
            for j, r in enumerate((.022, .030, .040)):
                pen.add(si.badge([(r * math.cos(q), r * math.sin(q)) for q in (math.radians(30 * i) for i in range(12))], .007), CORONA, m(.5, .34 + .19 * j), flat=True)
                pen.add(si.badge([(r * .84 * math.cos(q) + r * .10, r * .84 * math.sin(q)) for q in (math.radians(30 * i) for i in range(12))], .010), "0D0A14n", m(.5, .34 + .19 * j), flat=True)


def sleeves(s, c):
    """Long open sleeves from the elbow, with a joint half way down."""
    f = s.form
    for night, name, node in ((1, "_sleeve_l", "arm_l"), (0, "_sleeve_r", "arm_r")):
        lo = s.b.bone(name + "_low")
        pen = s.on(name, vm.split(s.b.bone(name), lo, -.24, .14))
        rings = [(.05, .072, .072, .0), (-.06, .085, .098, -.015), (-.18, .098, .140, -.045), (-.30, .106, .175, -.085), (-.42, .108, .190, -.125)]

        def at(deg, i):
            y, rx, rz, cz = rings[i]
            a = math.radians(deg)
            drop = .06 * max(0, -math.cos(a)) * (i / 4) ** 2  # longer behind
            return Vector((rx * math.sin(a), y - drop, cz + rz * math.cos(a)))
        # Open in front from the wrist down, so the hand comes out.
        rows = [[at(lerp(38, 322, u / 16), i) for i in range(5)] for u in range(17)]
        out, lining = k.shell(rows, .010)
        if f == 3:
            def paint(co, night=night):
                a = (math.degrees(math.atan2(co[0], co[2] + .08)) % 360) / 360
                return (.04 + .40 * a + (.5 if night else 0), min(max((co[1] + .50) / .56, .004), 1), 1.0)
            cloth(pen, si.outside(out, (0, -.08)), paint, True)
        else:
            pen.add(si.outside(out, (0, -.08)), si.fade(["B4608E", "EE7F74", "FDB274"] if f == 1 else ["0D0A14", "1D1826", "2E2540"], -.46, .04))
        pen.add(si.inside(lining, (0, -.08)), {1: "FFF3DC", 2: "FFE0A0", 3: ("FFE7B0", "5A5FC0")[night]}[f])
        edge = {1: c["metal"], 2: CORONA, 3: (c["metal"], SILVER)[night]}[f]
        pen.add(vm.tube(rows[0] + [r[-1] for r in rows[1:-1]] + rows[-1][::-1], .008, 5), edge)
        pen.add(vm.tube([at(lerp(40, 320, u / 14), 3) * 1.0 + Vector((0, 0, -.004)) for u in range(15)], .006, 4), edge)
        arm = s.on(node)
        arm.add(vm.lathe([(.070, -.235), (.082, -.25), (.082, -.285), (.070, -.30)], 14, False, False), c["metal"] if f < 3 or not night else SILVER)


def mantle(s, c):
    f, t = s.form, s.on("torso")
    metal = c["metal"]
    if f == 1:
        # A broad collar of clay tiles, row under row.
        for n, (y, r, z, count, w, col) in enumerate(((.735, .150, .130, 14, .058, "FFE2A4"), (.690, .215, .170, 18, .066, "F08A5A"), (.632, .262, .200, 20, .072, "FFF3DC"))):
            for i in range(count):
                a = 2 * math.pi * (i + .5 * (n % 2)) / count
                p = Vector((r * math.sin(a), y, r * z / .16 * .78 * math.cos(a)))
                out = Vector((math.sin(a) * .8, 1.0 - .22 * n, math.cos(a) * .9))
                t.add(k.block(w, .058, .020, .005), col, k.place(p, out), flat=True)
        t.add(vm.torus(.300, .012, 30, 5), metal, tr(0, .598, 0) @ vm.scl(1, 1, .78))
        t.add(vm.lathe([(.105, .735), (.118, .79), (.112, .80), (.098, .74)], 20, False, False), metal)
        t.add(vm.moved(vm.cylinder(.066, .066, .022, 20, .005), rot(x=72)), metal, tr(0, .575, .205))
        t.add(vm.moved(vm.cylinder(.044, .044, .012, 16, .003), rot(x=72)), "F08A5A", tr(0, .583, .222))
    elif f == 2:
        # Black blades that sweep up from the shoulders, lit along the edge.
        for q in (-1, 1):
            for n, (ln, turn, z) in enumerate(((.30, 62, .00), (.25, 40, -.07), (.21, 84, .05))):
                m = tr(.155 * q, .69, z) @ rot(z=-turn * q)
                t.add(si.ray(ln, .062 - .008 * n, .030, .004, .8), "1D1826", m, flat=True)
                t.add(vm.tube([(-.05 * q, .02, .0), (-.058 * q, ln * .34, 0), (0, ln + .004, 0)], .006, 4), CORONA, m)
        out = si.Pleats([(.755, .115, .105), (.70, .205, .155), (.62, .258, .185), (.55, .268, .195)], 12, .02, 0, .3, .02)
        o, ln = out.cloth(rows=4, cols=48, thick=.012)
        t.add(o, si.fade(["0D0A14", "2E2540"], .55, .75))
        t.add(out.cord(1.0, .008, .002), CORONA)
        t.add(vm.lathe([(.110, .74), (.150, .83), (.156, .83), (.120, .73)], 22, False, False), "0D0A14")
        t.add(vm.torus(.153, .006, 24, 4), CORONA, tr(0, .83, 0))
        t.add(vm.torus(.045, .008, 20, 5), CORONA, tr(0, .50, .180) @ rot(x=80))
        t.add(vm.moved(vm.cylinder(.042, .042, .016, 18, .004), rot(x=80)), "0D0A14", tr(0, .50, .172))
    else:
        for night in (0, 1):
            q = 1 if night else -1
            a = si.Pleats([(.755, .118, .108), (.70, .215, .160), (.61, .275, .200), (.52, .292, .212)], 12, .015, 0, .3, .012)
            o, ln = a.cloth(0 if night else -180, 180 if night else 0, rows=4, cols=26, thick=.012)
            t.add(o, si.fade(["DCEBFA", "FFFFFF"] if not night else ["2A327A", "151A48"], .52, .75))
            t.add(a.cord(1.0, .009, .002, 0 if night else -180, 180 if night else 0), SILVER if night else c["metal"])
            if not night:  # rays over the day shoulder
                for i in range(7):
                    g = -140 + 14 * i
                    p = a.at(g, .55, .004)
                    way = Vector((math.sin(math.radians(g)), .55, math.cos(math.radians(g)))).normalized()
                    t.add(si.ray(.20 - .018 * abs(i - 3), .026, .016, .003), c["metal"], tr(*p) @ Vector((0, 1, 0)).rotation_difference(way).to_matrix().to_4x4(), flat=True)
            else:  # a crescent standing on the night shoulder
                m = tr(.275, .70, 0) @ rot(z=-24)
                pts = [(math.cos(math.radians(d)), math.sin(math.radians(d))) for d in range(-140, 141, 20)]
                t.add(vm.tube([(.115 * x - .02, .115 * y + .06, 0) for x, y in pts], .03, 6, [.004 + .026 * math.sin(math.pi * i / 14) for i in range(15)]), SILVER, m)
                for x, y, r in ((-.02, .07, .034), (-.05, .15, .018)):
                    t.add(si.badge(so.star(4, r, r * .34), .014), "E9EEFFb", m @ tr(x, y, -.007), flat=True)
        t.add(vm.lathe([(.108, .74), (.128, .81), (.122, .82), (.100, .75)], 20, False, False), c["metal"])


def crown(s, c):
    f = s.form
    h, d = s.on("head"), s.on("_disc")
    metal = c["metal"]
    if f == 1:
        # The miter: four steps up to a small flame of gold.
        for i, (y, r, tall) in enumerate(((.105, .152, .060), (.165, .130, .060), (.225, .104, .058), (.283, .074, .056))):
            h.add(vm.lathe([(r * 1.04, y), (r * 1.02, y + tall), (r * .5, y + tall)], 8, False, False), ("F08A5A", "FDB274", "FFE2A4", "FFFBF0")[i], rot(y=22.5) @ tr(0, 0, -.02), flat=True)
            h.add(vm.torus(r * 1.04, .008, 24, 4), metal, tr(0, y + .004, -.02))
        h.add(si.ray(.085, .026, .030, .003), metal, tr(0, .335, -.02), flat=True)
        for i in range(7):  # hours round the brow
            p, n = so.on(-54 + 18 * i, 32, .030)
            h.add(vm.ellipsoid(.013, .013, .010, 7, 4), "FFD070b", k.place(p, n))
        # The sun, half risen: a disc cut off by the horizon.
        half = [(.31 * math.cos(math.radians(15 * i)), .31 * math.sin(math.radians(15 * i))) for i in range(13)]
        d.add(vm.slab(half, .024, .006, 1), "F08A5A", tr(0, -.02, -.02), flat=True)
        half2 = [(.235 * math.cos(math.radians(15 * i)), .235 * math.sin(math.radians(15 * i))) for i in range(13)]
        d.add(vm.slab(half2, .036, .006, 1), "FFC45Ab", tr(0, -.02, -.02), flat=True)
        d.add(vm.tube([(.31 * math.cos(math.radians(11.25 * i)), .31 * math.sin(math.radians(11.25 * i)), 0) for i in range(17)], .012, 5), metal, tr(0, -.02, -.02))
        for i in range(13):
            m = tr(0, -.02, -.02) @ rot(z=90 - 15 * i) @ tr(0, .325, 0)
            d.add(si.ray(.150 if i % 2 == 0 else .095, .030, .016, .003), metal if i % 2 == 0 else "FFB86A", m, flat=True)
        d.add(k.block(.80, .034, .040, .006), metal, tr(0, -.035, -.02), flat=True)
        for q in (-1, 1):
            d.add(vm.ellipsoid(.026, .026, .026, 9, 6), "F08A5A", tr(.41 * q, -.035, -.02))
    elif f == 2:
        # A close black hood with one line of light, and six thin spikes.
        h.add(vm.torus(.158, .010, 28, 5), CORONA, tr(0, .085, -.015) @ rot(x=-10))
        for i in range(7):
            a = -66 + 22 * i
            h.add(si.ray(.23 - .10 * abs(i - 3) / 3, .020, .016, .002), "1D1826", rot(z=-a) @ tr(0, .150, -.05) @ rot(x=-10), flat=True)
            h.add(vm.ellipsoid(.010, .010, .010, 6, 4), CORONA, rot(z=-a) @ tr(0, .150, -.05) @ rot(x=-10) @ tr(0, .23 - .10 * abs(i - 3) / 3, 0))
        # The veil down her back, black with a bright hem.
        v = s.on("_veil", like="head")
        rows = []
        for i in range(13):
            a = math.radians(100 + 160 * i / 12)
            rows.append([Vector((lerp(.150, .215, t) * math.sin(a) * (1 + .06 * t * math.cos(i * 1.7)), .10 - .60 * t, -.02 + lerp(.155, .20, t) * math.cos(a) - .07 * t)) for t in (0, .2, .4, .6, .8, 1)])
        o, ln = k.shell(rows, .010)
        v.add(si.outside(o), si.fade(["2E2540", "120E1A"], -.5, .1))
        v.add(si.inside(ln), "FFE0A0")
        v.add(vm.tube(rows[0] + [r[-1] for r in rows[1:-1]] + rows[-1][::-1], .007, 4), CORONA)
    else:
        # The wheel: twelve golden rays by day, moons and stars by night.
        for night in (0, 1):
            q = 1 if night else -1
            arc = [(q * .335 * math.sin(math.radians(11.25 * i)), .335 * math.cos(math.radians(11.25 * i)), 0) for i in range(17)]
            d.add(vm.tube(arc, .014, 6), SILVER if night else metal)
            d.add(vm.tube([Vector(p) * .80 for p in arc], .007, 4), "8FA0FFb" if night else "FFD98Ab")
            for i in range(7):
                m = rot(z=-q * (12 + 26 * i)) @ tr(0, .350, 0)
                if not night:
                    d.add(si.ray(.170 if i % 2 == 0 else .105, .034, .018, .003), metal, m, flat=True)
                elif i % 2 == 0:
                    pts = [(math.cos(math.radians(g)), math.sin(math.radians(g))) for g in range(-130, 131, 26)]
                    d.add(vm.tube([(.046 * x, .046 * y + .062, 0) for x, y in pts], .012, 5, [.002 + .012 * math.sin(math.pi * j / 10) for j in range(11)]), SILVER, m)
                else:
                    d.add(si.badge(so.star(4, .058, .018), .014), "E9EEFFb", m @ tr(0, .055, -.007), flat=True)
        h.add(vm.torus(.156, .011, 26, 5), metal, tr(0, .088, -.015) @ rot(x=-10))
        h.add(vm.ellipsoid(.022, .028, .016, 9, 6), "FFF6DAg", tr(0, .112, .143))


def calendar(s, c):
    """Twelve tiles round the waist, one for each month."""
    f = s.form
    w = s.on("_wheel")
    ring = {1: c["metal"], 2: "C79A4Em", 3: "F4E9D0m"}[f]
    w.add(vm.torus(.400, .008, 48, 4), ring, tr(0, .012, 0))
    for i in range(12):
        p = s.on("_tiles[%d]" % i)
        night = 1 <= i <= 5
        face = {1: ("FFF3DC", "FDB274")[i % 2], 2: "15101E", 3: "202868" if night else "EAF5FF"}[f]
        rim = {1: c["metal"], 2: CORONA, 3: SILVER if night else c["metal"]}[f]
        p.add(vm.torus(.012, .005, 8, 3), ring, tr(0, .004, 0) @ rot(x=90, y=90))
        p.add(k.block(.105, .125, .016, .005), rim, tr(0, -.075, 0), flat=True)
        p.add(k.block(.086, .106, .020, .004), face, tr(0, -.075, .002), flat=True)
        m = tr(0, -.068, .013)
        if f == 3 and night:
            p.add(si.badge(so.phase(.030, (0, .14, .28, .5, .75, 1)[i], 6), .005), "DDE4FFb", m, flat=True)
        elif f == 2:
            p.add(vm.torus(.026, .005, 14, 4), CORONA, m @ rot(x=90))
        else:
            size = .020 + .014 * (.5 + .5 * math.cos(math.pi * (i - 6) / 6))  # the sun is biggest in June
            p.add(si.badge(so.star(8, size, size * .6), .005), "E8703Ab" if f == 1 else "FFB52Ab", m, flat=True)
        for j in range(3):  # and a day count under it
            p.add(si.badge([(-.006, -.004), (.006, -.004), (.006, .004), (-.006, .004)], .004), rim, tr(-.022 + .022 * j, -.117, .012), flat=True)


def orbs(s, c):
    if s.form == 2:
        sun, moon = s.on("_sun"), s.on("_moon")
        sun.add(vm.ellipsoid(.120, .120, .120, 16, 10), "0D0A14n")
        sun.add(vm.torus(.128, .007, 28, 5), "FFF3D0g", rot(x=90))
        moon.add(vm.torus(.150, .007, 28, 5), CORONA, rot(x=90))


def build(b, form):
    s = Skin(b, __file__, form)
    c = LOOK[form]
    dress(s, c)
    skirts(s, c)
    sleeves(s, c)
    mantle(s, c)
    crown(s, c)
    calendar(s, c)
    orbs(s, c)
    b.keep_part(b.path("_disc") + "/0")
    b.keep_part(b.path("_disc") + "/1")
    slim(b, 24600)
