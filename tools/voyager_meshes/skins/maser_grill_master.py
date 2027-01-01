"""Grill Master (Dock): Maser.

A striped apron over the suit, a tall cook's hat on the sealed helmet and a
checkered kitchen cloth for a cape. The fork is a giant barbecue fork with a
bar of ember between its prongs, and a small round grill rides on the back.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import maser as base
from voyagers import o6kit as k

from skins import _loud as loud
from skins import _orbits as orb
from skins import _sea_life as sea
from skins import maser_music_of_the_spheres as sky

CREAM, ORANGE, ORANGE_D, STEEL, STEEL_D, COAL = "F6EBD2", "DE6F28", "A84A18", "C4C8CCm", "7F848Am", "2B2724"
WOOD, WOOD_D, EMBER = "A66B3A", "6A4022", "FF8A3C"
BODY = base.BODY

DRESS = {"hull": "E7DECB", "paint2": CREAM, "trim": "3B2C22", "accent": ORANGE, "tint": ORANGE, "A6AFB8": STEEL, 0: "F4EFE2", 145: ORANGE, 146: ORANGE, 161: ORANGE, 162: ORANGE, 113: "3B332D", 126: "3B332D", 114: "1D1917", 127: "1D1917"}
DROP = [*sky.DROP, *range(7, 17)]


def stripes(co):
    """Butcher's stripes that run down the apron."""
    a = math.degrees(math.atan2(co[0], max(co[2], .001)))
    return sea.rgb(ORANGE if (int(math.floor(a / 11 + .5)) % 2) else CREAM)


def apron(s, waist):
    p, w = s.on("torso"), s.on("torso", waist)
    c = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .30))
    ys = [.590, .540, .47, .38, .29, .20, .12, .04, -.04, -.12, -.17]
    wide = [30, 38, 50, 64, 74, 78, 80, 80, 78, 74, 68]

    def at(u, j):
        y = ys[j]
        a = u * wide[j]
        v = BODY.around(a, max(y, .0), .020 + .040 * smoothstep(.12, -.17, y) + .006 * math.cos(a * .16) * smoothstep(.1, -.1, y))[0]
        return Vector((v.x, y - .03 * u * u * smoothstep(.0, -.17, y), v.z))
    us = np.linspace(-1, 1, 23)
    g = [[at(u, j) for j in range(len(ys))] for u in us]
    out, low = k.shell(g, .011)
    c.add(low, "CDBB97")
    c.add(out, stripes)
    edge = g[0] + [r[-1] for r in g[1:-1]] + list(reversed(g[-1])) + [r[0] for r in reversed(g[1:-1])]
    c.add(vm.tube(edge + edge[:1], .0085, 5), ORANGE_D)
    # The neck strap and the strings, tied in a bow behind.
    for q in (-1, 1):
        a = at(q, 0)
        p.add(vm.ribbon([a, Vector((.105 * q, .655, .080)), Vector((.112 * q, .690, .000)), Vector((.070 * q, .680, -.090)), Vector((0, .670, -.112))], [(q * .3, .3, 1), (q, .8, .6), (q, .8, 0), (q * .5, .6, -1), (0, .5, -1)], .030, .010), ORANGE_D)
        w.add(vm.ribbon([BODY.around(q * d, .205, .024)[0] for d in (76, 100, 130, 160, 180)], [BODY.around(q * d, .205)[1] for d in (76, 100, 130, 160, 180)], .026, .010), ORANGE_D)
        m = Vector((0, .205, -.150))
        loop = [m, m + Vector((.060 * q, .040, -.020)), m + Vector((.105 * q, .012, -.020)), m + Vector((.060 * q, -.018, -.018)), m]
        w.add(vm.ribbon(sea.smooth(loop, 2), [(0, .3, -1)] * len(sea.smooth(loop, 2)), .022, .008), ORANGE)
        w.add(vm.ribbon([m, m + Vector((.040 * q, -.080, -.030)), m + Vector((.062 * q, -.190, -.040))], [(0, .1, -1)] * 3, .024, .008), ORANGE)
    # The pocket: a spatula, tongs and a mustard bottle in it.
    m = k.place(Vector((0, .300, .168)), Vector((0, .06, 1)))
    c.add(k.block(.190, .100, .020, .006), CREAM, m, flat=True)
    c.add(k.block(.196, .020, .024, .005), ORANGE_D, m @ tr(0, .046, .001), flat=True)
    for t in (-1, 1):
        p.add(vm.tube([Vector((-.060 + .012 * t, .32, .170)), Vector((-.060 + .020 * t, .40, .178)), Vector((-.060 + .012 * t, .455, .180))], .006, 5), STEEL)
    p.add(vm.lathe([(.024, -.02), (.026, .060), (.022, .076), (.010, .084), (.005, .116), (.0, .118)], 12), "E6B23A", tr(.010, .335, .176))
    p.add(vm.cylinder(.008, .008, .080, 7), WOOD, tr(.066, .325, .176))
    p.add(k.block(.052, .060, .007, .004), STEEL, tr(.066, .432, .178) @ rot(x=-4), flat=True)
    for x in (-.013, 0, .013):
        p.add(k.block(.005, .040, .002, .0008), COAL + "n", tr(.066 + x, .432, .184) @ rot(x=-4), flat=True)
    # Rolled sleeves in cream, quilted mitts with a cuff.
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.loft([(.095, .040, .044, 2), (.072, .078, .080, 2), (.020, .092, .090, 2), (-.060, .080, .080, 2), (-.185, .068, .070, 2)], 14, cap0=.4, cap1=None), CREAM)
        up.add(vm.torus(.067, .015, 14, 5), ORANGE, tr(0, -.190, 0))
        fo = s.on("_fore_" + n, like="_up_" + n)
        fo.add(vm.loft([(-.440, .052, .052, 2), (-.455, .062, .062, 2), (-.540, .056, .057, 2), (-.560, .050, .050, 2)], 14, cap0=.2, cap1=.1), ORANGE)
        fo.add(vm.torus(.061, .010, 14, 5), CREAM, tr(0, -.452, 0))
        leg = s.on("leg_" + n)
        leg.add(vm.ellipsoid(.052, .066, .030, 12, 7), "3B332D", tr(0, -.470, .046))


def lamps(s, waist):
    """The team's light: the chest, the belt, the shoulders, the boots."""
    p, w = s.on("torso"), s.on("torso", waist)
    m = k.place(*BODY.around(0, .515, .030)) @ rot(x=90)
    p.add(vm.lathe([(.050, -.020), (.053, .008), (.044, .017), (.036, .011)], 18, cap1=False), STEEL, m)
    p.add(vm.lathe([(.038, .004), (.031, .015), (.015, .020), (.0, .021)], 16), "team", m)
    for q in (-1, 1):
        w.add(vm.tube([BODY.around(q * a, .150, .020)[0] for a in np.linspace(92, 168, 6)], .013, 6), "team")
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.tube([Vector((math.sin(a) * .086 * q + .004 * q, .024 + .012 * math.cos(a), math.cos(a) * .088)) for a in np.linspace(.35, 2.75, 8)], .011, 6, [.004] + [.0115] * 6 + [.004]), "team")
        leg = s.on("leg_" + n)
        leg.add(vm.torus(.071, .009, 16, 5), STEEL, tr(0, -.588, 0) @ scl(1, 1, 1.04))
        leg.add(vm.torus(.068, .0065, 16, 4), "team", tr(0, -.607, 0) @ scl(1, 1, 1.04))


def hat(s):
    h = s.on("head")
    m = tr(0, .238, -.020) @ rot(x=-9, z=3)
    h.add(vm.lathe([(.138, .0), (.146, .004), (.146, .092), (.140, .096)], 28, False, False), CREAM, m)
    h.add(vm.lathe([(.1475, .012), (.1500, .016), (.1500, .036), (.1475, .040)], 28, False, False), ORANGE, m)
    # The puffed top, gathered into the band.
    us, prof = 40, [(.138, .092), (.170, .112), (.198, .150), (.200, .190), (.170, .226), (.105, .244), (.0, .246)]

    def fold(v):
        a = math.atan2(v.z, v.x)
        d = 1 + .055 * math.cos(a * 10) * smoothstep(.255, .12, v.y)
        return Vector((v.x * d + .020 * smoothstep(.12, .24, v.y), v.y + .010 * math.sin(a * 3 + 1), v.z * d - .018 * smoothstep(.12, .24, v.y)))
    h.add(vm.deform(vm.lathe(prof, us, False), fold), lambda co: sea.blend(sea.rgb("DCCDAA"), sea.rgb("FFF9EA"), smoothstep(-.05, .06, .05 * math.cos(math.atan2(co[2], co[0]) * 10) + (co[1] - .36) * .4)), m)
    sky.helm(s, STEEL, STEEL_D)
    # A thermometer clipped to the side.
    m = tr(.152, .235, .060) @ rot(z=-16)
    h.add(k.block(.012, .085, .026, .004), CREAM, m, flat=True)
    h.add(vm.tube([Vector((.008, -.032, 0)), Vector((.008, .024, 0))], .0048, 5), EMBER + "g", m)
    h.add(vm.ellipsoid(.009, .009, .009, 8, 5), EMBER + "g", m @ tr(.007, -.032, 0))


def cloth(s):
    """The kitchen cloth: big checks, a hem, hung from the shoulders."""
    b = s.b
    torso, hang = b.bone("torso"), b.bone("_cape")

    def rule(co):
        t = smoothstep(.50, .42, co[1])
        return {i: v for i, v in ((torso, 1 - t), (hang, t)) if v > .001}
    pen = s.on("torso", rule)

    def at(u, t):
        x = u * 2 - 1
        half = lerp(.125, .235, t ** .75)
        return Vector((x * half, .565 - .66 * t - .045 * t * (1 - abs(x)) + .015 * math.sin(x * 9) * t, -.120 - .150 * smoothstep(.02, .22, t) - .060 * t + .060 * x * x * (1 - .4 * t) - .018 * math.cos(x * math.pi * 3) * t))
    bm, look = loud.checks(at, 8, 10, "E07A30", CREAM, .012, sub=2)
    pen.add(bm, look, flat=True)
    us, ts = np.linspace(0, 1, 15), np.linspace(0, 1, 9)
    pen.add(vm.tube([at(0, t) for t in ts] + [at(u, 1) for u in us[1:-1]] + [at(1, t) for t in reversed(ts)], .010, 5), CREAM)
    pen.add(vm.ribbon([at(u, .88) + Vector((0, 0, -.014)) for u in np.linspace(.06, .94, 13)], [(0, .15, -1)] * 13, .026, .010), "team")
    for q in (0, 1):
        pen.add(vm.ellipsoid(.030, .026, .022, 10, 6), CREAM, tr(*at(q, 0)))


def grill(s):
    p = s.on("torso")
    at = tr(0, .625, -.262)
    r = .122
    bowl = [(r * math.sin(a), -r * .92 * math.cos(a)) for a in np.linspace(.25, math.pi / 2, 7)]
    p.add(vm.lathe([(0, -r * .91)] + bowl, 26, False, False), COAL, at)
    p.add(vm.lathe([(r * .985, -.012), (r * 1.02, -.006), (r * 1.02, .010), (r * .985, .014)], 26, False, False), EMBER + "g", at)
    lid = [(r * 1.06 * math.sin(a), .020 + r * .84 * math.cos(a)) for a in np.linspace(math.pi / 2, .20, 7)]
    p.add(vm.lathe([(r * 1.0, .010)] + lid + [(0, .020 + r * .845)], 26, False, False), ORANGE, at)
    p.add(vm.torus(r * 1.055, .0075, 26, 5), STEEL, at @ tr(0, .020, 0))
    for q in (-1, 1):
        p.add(vm.tube([Vector((.022 * q, .118, 0)), Vector((.034 * q, .142, 0)), Vector((0, .150, 0))], .006, 5), STEEL, at)
    p.add(vm.cylinder(.011, .011, .070, 8, .003), WOOD, at @ tr(-.035, .150, 0) @ rot(z=-90))
    # A vent in the lid, three short legs, the bracket to the back.
    for a in (150, 210):
        v = Vector((math.sin(math.radians(a)) * r * .80, .085, math.cos(math.radians(a)) * r * .80))
        p.add(vm.lathe([(.022, .0), (.020, .008), (.0, .010)], 12), STEEL, at @ k.place(v, Vector((v.x, .085, v.z))) @ rot(x=90))
        p.add(vm.lathe([(.009, .009), (.0, .013)], 8), EMBER + "g", at @ k.place(v, Vector((v.x, .085, v.z))) @ rot(x=90))
    for a in (60, 180, 300):
        x, z = math.sin(math.radians(a)), math.cos(math.radians(a))
        p.add(vm.tube([Vector((x * .070, -.085, z * .070)), Vector((x * .100, -.165, z * .100))], .0085, 6), STEEL_D, at)
        p.add(vm.ellipsoid(.013, .010, .013, 8, 5), COAL, at @ tr(x * .100, -.168, z * .100))
    p.add(k.block(.120, .050, .080, .010), STEEL_D, tr(0, .600, -.135), flat=True)
    p.add(vm.tube([Vector((math.sin(a) * r * 1.0, -.045, math.cos(a) * r * 1.0)) for a in np.linspace(math.radians(110), math.radians(250), 9)], .010, 6, [.004] + [.011] * 7 + [.004]), "team", at)


def fork(s):
    f = s.on("_fork")
    grain = sky.grain("8A5529", "C08A50", 2, 90)
    secs = [(-.400, .034, .046), (-.375, .052, .066), (-.24, .050, .058), (-.10, .046, .054), (.06, .048, .056), (.17, .040, .048)]
    f.add(k.sweep([(0, 0, z) for z, _, _ in secs], (1, 0, 0), [k.chamfered(x, y, .014) for _, x, y in secs]), grain, flat=True)
    # A leather loop to hang it by, steel rivets, a ferrule and the shaft.
    f.add(vm.tube([Vector((0, .012, -.385)), Vector((0, .040, -.440)), Vector((0, 0, -.470)), Vector((0, -.040, -.440)), Vector((0, -.012, -.385))], .007, 5), WOOD_D)
    for z in (-.30, -.02, .11):
        for q in (-1, 1):
            f.add(vm.ellipsoid(.006, .011, .011, 9, 5), STEEL, tr(.0245 * q, 0, z))
    f.add(vm.lathe([(.030, .150), (.034, .160), (.032, .200), (.022, .222), (.018, .230), (.018, .330)], 14, True, False), STEEL, rot(x=90) @ scl(1, 1, 1.15))
    f.add(vm.tube([Vector((0, 0, .32)), Vector((0, 0, .36))], .022, 8), STEEL)
    sky.prongs(f, [(.335, .006), (.375, .062), (.430, .100), (.60, .107), (.86, .105), (1.02, .105), (1.140, .100)], [.021, .023, .022, .020, .018, .015, .003], STEEL)
    # The bar of ember, held by two bridges.
    f.add(vm.tube([Vector((0, .004 * math.sin(i * 2.1), z)) for i, z in enumerate(np.linspace(.385, 1.030, 9))], .019, 8, [.010] + [.020, .017, .021, .018, .021, .017, .020] + [.008]), "var:_rod_mat")
    for z in (.450, .960):
        f.add(vm.tube([Vector((0, -.106, z)), Vector((0, 0, z)), Vector((0, .106, z))], .008, 6), STEEL_D)
        f.add(vm.torus(.0235, .0065, 14, 5), STEEL_D, tr(0, 0, z) @ rot(x=90))
    for side in (-1, 1):
        f.add(vm.tube([Vector((.026 * side, 0, z)) for z in np.linspace(-.20, .06, 6)], .011, 6, [.004] + [.0125] * 4 + [.004]), "team")
    sky.grips(f, WOOD_D, STEEL)
    sky.collars(s, ORANGE_D, .0265)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=DROP, change=orb.dress(DRESS))
    waist = vm.split(b.bone("torso"), b.bone("hips"), .15, .15)
    apron(s, waist)
    lamps(s, waist)
    hat(s)
    cloth(s)
    grill(s)
    fork(s)
