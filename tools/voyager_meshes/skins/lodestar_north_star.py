"""North Star (Flagship): Lodestar.

Form 1, Lamp Keeper: her head is a six-sided street lamp with her star
burning in it, over a keeper's green cape, a knitted scarf and a ladder. Form
2, Lantern Saint: a stained glass lantern under a ring of eight candles, a
gold halo, a veil and a long cream robe. Form 3, Star Child: a small glowing
face, a night-blue body full of stars, and eight long rays behind her.

Pivots of its own (entities/models/skins/lodestar_north_star.gd): `_cape`,
`_crown` with `_wicks`, `_rays` with one `_ray` each, `_cape_low` and `_scarf_end`. The star itself is `_star`.
"""

import math

import vm
from skinkit import Skin
from skins import _court as court
from skins import _night as night
from skins import _sky as sky
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

HEAD = tr(0, .02, 0)
STAR = "var:_star_mat"


def lantern(s, r0, r1, y0, y1, n, frame, glass, post=.011):
    """A cage of n posts leaning out from r0 to r1, with glass between them."""
    pen = s.on("head")
    turn = 360 / n
    panes = glass if isinstance(glass, (list, tuple)) else [glass]
    for i in range(n):
        a, c = math.radians(turn * (i + .5)), math.radians(turn * (i + 1.5))
        p, q = (Vector((math.sin(a) * r, y, math.cos(a) * r)) for r, y in ((r0, y0), (r1, y1)))
        u, v = (Vector((math.sin(c) * r, y, math.cos(c) * r)) for r, y in ((r0, y0), (r1, y1)))
        pen.add(vm.tube([p, q], post, 5), frame)
        pane = k.shard([w * .97 + Vector((0, w.y * .03, 0)) + d for w in (p, q, u, v) for d in (Vector(), Vector((0, 0, .003)))], 0)
        pen.add(pane, panes[i % len(panes)], flat=True)
    return pen


def star(s, size, metal=None, waist=.030):
    """The star in the lantern: four long needles and four short ones."""
    pen = s.on("_star")
    for i in range(8):
        long = size if i % 2 == 0 else size * .55
        pen.add(night.ray(long, waist * (1 if i % 2 == 0 else .7), waist * .8), STAR, rot(z=45 * i), flat=True, ao=False)
    pen.add(vm.ellipsoid(size * .30, size * .30, size * .30, 12, 8), "FFF4C8g", ao=False)


# ------------------------------------------------------------------ 1: Lamp Keeper

def keeper(s):
    b = s.b
    iron, green, deep, brass, cream = "2A3338m", "2F7A5C", "174233", "E0AC4Cm", "F3E6C8"
    change = night.repaint(s, {"ECEAE2": "2C6E54", "39434E": "2A3338", "22384F": "7A4A2C", "FFC04E": green, "8A5E26": deep, "172A44": "174233", "FFE6A6": "FFE6A6b", "A9D3DF": "FFE9B0", "2F5C86": "B8743A"},
                           {"rgb:FFC352": brass})
    s.body(drop=["@_star", "tabard", 105, 108, 111, 114, 314, 315, 316, 317, 339, 340, 341, 342] + list(range(22, 42)) + list(range(71, 100)) + list(range(377, 404)), change=change)
    pen = lantern(s, .112, .172, -.045, .235, 6, iron, "FFDE94c", .013)
    six = lambda pts: vm.moved(vm.lathe(pts, 6), rot(y=0))
    pen.add(six([(.05, -.10), (.075, -.085), (.125, -.068), (.130, -.045), (.112, -.036), (.0, -.036)]), iron, flat=True)
    pen.add(six([(.0, .232), (.196, .230), (.216, .246), (.205, .262), (.120, .322), (.088, .336), (.0, .336)]), iron, flat=True)
    pen.add(six([(.0, .330), (.066, .332), (.060, .372), (.092, .376), (.085, .392), (.030, .436), (.0, .440)]), "3A464Cm", flat=True)
    pen.add(vm.moved(vm.torus(.030, .0085, 14, 6), rot(x=90)), brass, tr(0, .458, 0))
    for y, r in ((.246, .214), (-.056, .131)):
        pen.add(vm.moved(vm.torus(r, .008, 6, 5), tr(0, y, 0)), brass, flat=True)
    # Brass curls at the six corners of the roof.
    for i in range(6):
        a = 60 * i + 30
        pts = [(0, 0, .200), (0, .012, .224), (0, .036, .232), (0, .046, .216), (0, .034, .210)]
        pen.add(vm.tube([Vector(p) + Vector((0, .246, 0)) for p in pts], .0075, 5), brass, rot(y=a))
    s.band("head", (0, .312, 0), .142, thick=.013)
    star(s, .115)
    # Neck pipe down into the scarf.
    pen.add(vm.cylinder(.052, .058, .12, 12), iron, tr(0, -.150, 0))

    # Two capes, one over the other, as coachmen and lamplighters wore.
    wool = sky.fade(deep, green, .42, .72)
    night.capelet(s, .775, .400, (.150, .140), (.372, .275), wool, "C98B4A", brass, folds=7, deep=.016, team=.86, curve=.60)
    night.capelet(s, .800, .575, (.130, .125), (.318, .232), sky.fade("256650", "3F9470", .58, .76), "C98B4A", brass, folds=7, deep=.012, curve=.60)
    # Coat tails, open in front, with a brass edge.
    night.skirt(s, .16, -.62, (.175, .140), (.290, .260), sky.fade(deep, green, -.60, -.05), "C98B4A", brass, a0=26, a1=334, folds=6, deep=.018)
    s.light("hips", (0, -.42, -.272), .22, (0, 0, 0))
    # The scarf: thick knit in two colors, one end hanging in front.
    knit = lambda co: sky.mix("F6E8C6", "D9653B", 1.0 if math.sin(math.atan2(co[0], co[2]) * 7) > .55 else 0.0)
    t = s.on("torso")
    for y, r in ((.795, .150), (.838, .132)):
        t.add(vm.moved(vm.deform(vm.torus(r, .040, 32, 8), lambda c: Vector((c.x, c.y + .010 * math.sin(math.atan2(c.x, c.z) * 3), c.z * .92))), tr(0, y, .0)), knit)
    end = s.on("_scarf_end")
    stripes = lambda co: sky.mix("F6E8C6", "D9653B", 1.0 if math.sin(co[1] * 75) > .45 else 0.0)
    pts = [(0, .08, -.02), (.02, .02, .055), (.025, -.10, .105), (.020, -.24, .125), (.025, -.36, .130)]
    end.add(vm.ribbon(sky_curve(pts), [(0, .4, 1)] * 13, .100, .026), stripes)
    for i in range(6):
        end.add(vm.tube([(-.018 + .017 * i, -.355, .130), (-.020 + .018 * i, -.410, .132)], .0065, 4), cream)
    # Buttons down the coat and a lamplighter's badge on the chest.
    for y in (.50, .42, .34):
        t.add(night.dome(.018, .6, 10, 2), brass, tr(0, y, .165))
    ladder(s, brass)
    # An oil can at her hip.
    h = s.on("hips")
    h.add(vm.lathe([(.0, -.05), (.052, -.048), (.055, .010), (.018, .055), (.012, .085), (.0, .086)], 14), "D9653Bm", tr(-.225, -.08, .05))
    h.add(vm.tube([(-.24, -.03, .06), (-.30, .035, .08), (-.315, .06, .085)], .008, 5, [.011, .008, .005]), brass)


def sky_curve(pts, per=3):
    from skinkit import curve
    return curve([Vector(p) for p in pts], per)


def ladder(s, brass):
    """A short folding ladder slung across her back."""
    pen = s.on("torso")
    m = tr(.0, .36, -.300) @ rot(x=-6) @ rot(z=24)
    for x in (-.085, .085):
        pen.add(k.block(.028, .98, .026, .006), "B8743A", m @ tr(x, .02, 0), flat=True)
        for y in (-.47, .51):
            pen.add(k.block(.036, .045, .034, .006), brass, m @ tr(x, y, 0), flat=True)
    for i in range(6):
        pen.add(vm.moved(vm.cylinder(.012, .012, .165, 7), rot(z=90)), "E0A462", m @ tr(.0825, -.36 + .15 * i, 0))


# ------------------------------------------------------------------ 2: Lantern Saint

def saint(s):
    gold, pale, cream, rose = "EDBE58m", "FFE9B0", "FBF3DF", "C8574A"
    change = night.repaint(s, {"ECEAE2": cream, "39434E": "8C6A3C", "22384F": "C99A45m", "FFC04E": cream, "8A5E26": "E3C88E", "172A44": "8E3B46", "FFE6A6": "FFE6A6b", "A9D3DF": "FFE9B0", "2F5C86": "8E3B46"},
                           {"rgb:FFC352": gold})
    s.body(drop=["@_star", "tabard", 105, 108, 111, 114, 281, 298] + list(range(22, 42)) + list(range(71, 100)) + list(range(377, 404)), change=change)
    # A taller lantern of eight stained panes, coming to a point.
    glass = ["FFB04Ag", "FFE08Ag", "F0647Ag", "FFE08Ag"]
    pen = lantern(s, .118, .150, -.050, .150, 8, gold, glass, .009)
    pen.add(vm.lathe([(.05, -.12), (.085, -.10), (.132, -.075), (.138, -.052), (.112, -.044), (.0, -.044)], 16), gold)
    # Arches over the panes.
    for i in range(8):
        m = rot(y=45 * i)
        pen.add(vm.tube([Vector((.056 * math.cos(math.pi * j / 8), .150 + .050 * math.sin(math.pi * j / 8), .146 - .004 * j * (8 - j) / 16)) for j in range(9)], .0065, 4), gold, m)
        pen.add(vm.tube([(0, -.045, .110), (0, .195, .142)], .004, 4), gold, m)
    ribs = 8
    pen.add(vm.lathe([(.0, .150), (.158, .152), (.166, .168), (.150, .186), (.124, .226), (.080, .268), (.040, .300), (.016, .345), (.0, .350)], 24), lambda co: sky.mix("F4CE74", "B97F2E", .5 + .5 * math.cos(math.atan2(co[0], co[2]) * ribs)))
    pen.add(sky.star(.040, .30, 4, .012, 1.4), "FFF4C8g", tr(0, .400, 0), flat=True)
    star(s, .105)
    # The crown of candles: a gold ring on four arms, a dish and a candle at every wick.
    c = s.on("_crown")
    c.add(vm.torus(.205, .013, 40, 6), gold, tr(0, .015, 0))
    c.add(vm.torus(.205, .009, 40, 5), "team", tr(0, .038, 0))
    for i in range(4):
        c.add(vm.tube([(0, .035, .10), (0, .005, .16), (0, .015, .205)], .008, 5), gold, rot(y=90 * i + 45))
    for i in range(8):
        m = rot(y=45 * i) @ tr(0, 0, .205)
        c.add(vm.lathe([(.0, .012), (.022, .018), (.036, .040), (.031, .042), (.0, .030)], 12), gold, m)
        tall = .128
        c.add(vm.lathe([(.0, .034), (.0195, .034), (.0185, tall - .010), (.021, tall - .004), (.013, tall), (.0, tall - .004)], 10), sky.fade("F3DDB0", "FFFBEF", .04, .12), m)
        c.add(vm.tube([(.012, tall - .006, .016), (.015, tall - .030, .021), (.014, tall - .050, .020)], .006, 5, [.004, .006, .008]), "FFF6E0", m @ rot(y=70 * i))
        w = s.on("_wicks[%d]" % i)
        w.add(vm.moved(vm.lathe([(.0, -.018), (.0125, -.004), (.0135, .010), (.008, .030), (.0, .056)], 8), tr()), "FFC45Eg", ao=False)
        w.add(vm.tube([(0, -.020, 0), (0, -.004, 0)], .003, 4), "3A2418")
    # The halo: a thin gold plate with a cut rim, see-through inside, on her shoulders.
    t = s.on("torso")
    m = tr(0, 1.02, -.215) @ rot(x=-4)
    t.add(vm.moved(vm.torus(.330, .012, 48, 6), rot(x=90)), gold, m)
    t.add(vm.moved(vm.torus(.250, .006, 40, 5), rot(x=90)), gold, m)
    for i in range(24):
        t.add(night.ray(.088 if i % 3 == 0 else .058, .013, .006), gold if i % 3 else "FFE6A0b", m @ rot(z=15 * i) @ tr(0, .254, 0), flat=True)
    t.add(vm.moved(vm.torus(.330, .006, 48, 4), rot(x=90)), "team", m @ tr(0, 0, -.012))
    # The veil falls from under the crown behind her, sheer at the edge.
    veil = s.on("_cape", weights=night.hangs(s.b, "_cape", "_cape_low", "torso", -.95, -.2, .35), like="torso")
    at = sky.hang(108, 252, 1.00, -.72, (.150, .150), (.400, .360), 6, .022, lambda u: .05 * math.cos(u * 6 * math.pi), .55)
    sky.cloth(veil, at, 36, 10, sky.fade("F2D9A2", "FFFDF5", -.70, .30), "F0D8A0", gold, sides=True)
    veil.add(sky.strip(at, .06, .94, .60, .625, 30), "team", ao=False)
    for i in range(9):
        u = .10 + .1 * i
        veil.add(sky.star(.034 if i % 2 else .024, .30, 4, .008, 1.2), "F2C04Eb", sky.pin(at, u, .78 + .07 * (i % 2)), flat=True)
    # Robe, stole and sleeves.
    cloth = sky.fade("F0D9A8", "FFFAEC", -.80, -.35)
    skirt, pen2 = night.skirt(s, .15, -.86, (.172, .138), (.335, .300), cloth, "D8B878", gold, folds=11, deep=.020, nv=9)
    pen2.add(sky.strip(skirt, 0, 1, .87, .895, 44), "EDBE58b", ao=False)
    for side in (1, -1):
        u = .5 + side * .055
        pen2.add(sky.strip(skirt, u - .036, u + .036, .02, .80, 4, .010, .010), rose, flat=True)
        for j, tt in enumerate((.18, .36, .54, .72)):
            pen2.add(sky.star(.030, .34, 4 if j % 2 else 8, .008), "FFD873b", sky.pin(skirt, u, tt, .024), flat=True)
        pen2.add(sky.strip(skirt, u - .040, u + .040, .80, .835, 4, .012, .010), "EDBE58b", flat=True)
        t.add(vm.ribbon(sky_curve([(.085 * side, .80, -.10), (.125 * side, .815, .0), (.120 * side, .74, .135), (.090 * side, .56, .175), (.066 * side, .36, .160), (.060 * side, .22, .150)]), [(0, .5, -1)] * 2 + [(0, 1, 0)] * 3 + [(0, .5, 1)] * 4 + [(0, 0, 1)] * 7, .072, .014), rose)
        arm = "arm_l" if side > 0 else "arm_r"
        night.cuff(s, arm, -.34, -.60, .068, .135, sky.fade("F0D9A8", "FFFAEC", -.60, -.42), rose, gold)
    night.capelet(s, .800, .600, (.128, .120), (.325, .225), sky.fade("F3DDB0", "FFFDF5", .60, .74), "E3C88E", gold, folds=8, deep=.010, curve=.6, team=.74)
    s.band("hips", (0, .150, 0), .176, (1, .82), thick=.015)
    t.add(vm.moved(vm.torus(.128, .022, 28, 7), tr(0, .805, 0)), rose)
    t.add(night.dome(.040, .5, 16, 3), "FFE6A0g", tr(0, .690, .200) @ rot(x=-24), ao=False)
    t.add(vm.moved(vm.torus(.042, .009, 18, 5), rot(x=90)), gold, tr(0, .690, .198) @ rot(x=-24))


# ------------------------------------------------------------------ 3: Star Child

def child(s):
    deep, blue, gold = "141A56", "3D55D8", "FFD66Em"
    # A night sky in her body: darkest at the feet, violet at the shoulders.
    sky_paint = lambda y0, y1: sky.fade("0F1448", "4A5CE8", y0, y1)
    change = night.repaint(s, {"ECEAE2": sky_paint(-.75, .62), "39434E": deep, "22384F": "2536A8", "FFC04E": blue, "8A5E26": deep, "172A44": deep, "FFE6A6": "FFF1BEb", "A9D3DF": "FFF1BE", "2F5C86": "7E8CFF"},
                           {"rgb:FFC352": gold})
    s.body(drop=["@_star", "tabard", 105, 108, 111, 114, "hip_plates", 7, 8, 9, 15, 16, 281, 298] + list(range(22, 45)) + list(range(71, 100)) + list(range(377, 404)), change=change)
    # Her face: a round, glowing globe with two calm eyes and a curl on top.
    h = s.on("head")
    c = tr(0, .075, 0)
    h.add(vm.ellipsoid(.182, .172, .172, 28, 18), "FFE7A0b", c, ao=False)
    glow = s.on("_star")
    glow.add(vm.moved(vm.torus(.176, .004, 28, 4), rot(x=90)), STAR, ao=False)
    for side in (1, -1):
        m = c @ rot(y=22 * side) @ rot(x=2) @ tr(0, 0, .168)
        h.add(vm.moved(vm.ellipsoid(.024, .040, .013, 14, 9), tr()), "1A2060", m)
        h.add(vm.ellipsoid(.009, .012, .006, 8, 6), "FFFFFFbn", m @ tr(-.007, .015, .011))
        h.add(vm.ellipsoid(.022, .012, .005, 10, 6), "FFB48A", c @ rot(y=37 * side) @ rot(x=14) @ tr(0, 0, .170))
    h.add(vm.tube([Vector((math.sin(a) * .171, -.040 - .012 * math.cos(a * 9), math.cos(a) * .166)) for a in [math.radians(d) for d in range(-9, 10, 3)]], .0052, 5), "1A2060", c)
    # The curl: a flick of light like a candle's tip.
    pts = sky_curve([(0, .150, -.01), (.0, .205, -.03), (.022, .262, -.036), (.062, .290, -.02), (.078, .268, .0), (.060, .252, .006)])
    n = len(pts) - 1
    h.add(vm.tube(pts, .03, 8, [lerp(.060, .010, (i / n) ** .7) for i in range(n + 1)]), "FFE08Ab", c)
    # A small circlet with one star over the brow.
    h.add(vm.moved(vm.torus(.171, .0095, 36, 5), rot(x=-12)), gold, c @ tr(0, .075, 0) @ scl(.965, 1, .93))
    h.add(sky.star(.058, .32, 8, .016), "FFFFFFg", c @ tr(0, .115, .160) @ rot(x=-28), flat=True)
    # A collar of eight gold points round her neck, team light under it.
    t = s.on("torso")
    t.add(vm.lathe([(.060, .90), (.075, .87), (.090, .82), (.150, .775), (.0, .760)], 20), "2536A8")
    for ring, (r, y, long, tilt) in enumerate(((.105, .800, .200, 112), (.095, .826, .135, 100))):
        for i in range(8):
            a = 45 * i + (22.5 if ring else 0)
            w = math.radians(a)
            p = night.ray(long * (1.12 if abs(math.sin(w)) > .9 and not ring else 1), .046 if not ring else .034, .014)
            t.add(p, gold if not ring else "FFF3C4b", tr(math.sin(w) * r, y, math.cos(w) * r) @ rot(y=a) @ rot(x=tilt), flat=True)
    s.band("torso", (0, .772, 0), .165, (1, .86), thick=.016)
    # Stars scattered over chest, arms and legs.
    chest = k.Skin([(.74, .208, .136), (.60, .215, .153), (.50, .190, .143), (.41, .163, .126), (.34, .146, .114)], 2.35)
    for i, (a, y, r) in enumerate(((-38, .62, .022), (32, .57, .017), (-24, .43, .015), (150, .62, .02), (205, .55, .026), (172, .44, .016), (75, .50, .016), (-80, .48, .018), (28, .40, .02))):
        q, n_ = chest.around(a, y, .006)
        t.add(sky.star(r, .30, 4, .007), "FFF3C4g", k.place(q, n_), flat=True)
    # A skirt like a five-petaled star, light running along its hem.
    petal = lambda u: .30 * (.5 - .5 * math.cos(u * 2 * math.pi * 8)) ** .8
    skirt, pen = night.skirt(s, .20, -.62, (.150, .120), (.400, .340), sky.fade("5C74FF", "161B5E", -.55, .10), "FFE08A", "FFE9A6g", folds=8, deep=.030, hem=petal, nu=64, nv=7, curve=.85)
    for i in range(16):
        u, tt = (i * .618) % 1, .30 + .42 * ((i * .37) % 1)
        pen.add(sky.star(.014 + .010 * (i % 3), .28, 4, .006), "FFF3C4g", sky.pin(skirt, u, tt), flat=True)
    s.band("hips", (0, .185, 0), .160, (1, .82), thick=.016)
    # The train: two long see-through tails of night.
    tail = s.on("_cape", weights=night.hangs(s.b, "_cape", "_cape_low", "torso", -.9, -.2, .3), like="torso")
    at = sky.hang(128, 232, .740, -.70, (.165, .150), (.400, .420), 4, .020, lambda u: .32 * (1 - abs(2 * u - 1)) ** 1.0, .6)
    sky.cloth(tail, at, 30, 9, sky.fade("7C90FF", "1A2070", -.65, .50), "FFDE8A", "FFE9A6g", sides=True)
    tail.add(sky.strip(at, .05, .95, .36, .385, 26), "team", ao=False)
    ursa = [(.16, .46), (.27, .42), (.36, .47), (.47, .50), (.52, .63), (.68, .60), (.66, .46), (.80, .22)]
    sky.constellation(tail, at, ursa, [(i, i + 1) for i in range(6)] + [(6, 3)], .024)
    # Eight long rays behind her, thin and see-through, a fine ring between them.
    r = s.on("_rays")
    for i in range(8):
        long = .60 if i % 2 == 0 else .47
        m = tr()
        e = s.on("_ray[%d]" % i)
        e.add(night.ray(long, .040, .010), "FFD772a", m @ tr(0, .115, 0), flat=True, ao=False)
        e.add(night.ray(long * .90, .011, .008), "FFF6D0g", m @ tr(0, .125, .010), flat=True, ao=False)
    r.add(vm.moved(vm.torus(.300, .006, 48, 5), rot(x=90)), gold)
    for i in range(8):
        r.add(sky.star(.024, .34, 4, .008), "FFFFFFg", rot(z=45 * i + 22.5) @ tr(0, .300, .004), flat=True)
    # Cuffs and ankle rings of points.
    for side, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        for i in range(6):
            w = math.radians(60 * i)
            a.add(night.ray(.105, .024, .010), gold, tr(math.sin(w) * .058, -.40, math.cos(w) * .058) @ rot(y=60 * i) @ rot(x=28), flat=True)
    # Her hands hold starlight.


def build(b, form):
    s = Skin(b, __file__, form)
    {1: keeper, 2: saint, 3: child}[form](s)
    if form == 2:
        court.slim(b, .72, 150)
