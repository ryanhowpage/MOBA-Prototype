"""Rock Star (Orbit): Maser.

White and violet stage leather with long fringe, star-shaped shades over the
slit and tall swept hair on the helmet. The fork is a two-necked electric guitar
whose strings glow, and a small amplifier rides on the back.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import maser as base
from voyagers import o6kit as k

from skins import _heroes as hero
from skins import _orbits as orb
from skins import _sea_life as sea
from skins import maser_music_of_the_spheres as sky

WHITE, WHITE_D, VIOLET, VIOLET_D, PLUM = "F3F0F6", "B9B1C9", "7B4BC0", "4A2A7C", "22163A"
SILVER, SILVER_D, INK, HOT = "D5D8E2m", "868B9Cm", "18121F", "D59BFF"
BODY = base.BODY

DRESS = {"hull": "E4DFEC", "paint2": PLUM, "trim": PLUM, "accent": VIOLET, "tint": VIOLET, "A6AFB8": SILVER, 0: "2A1B47", 145: PLUM, 146: PLUM, 161: PLUM, 162: PLUM, 113: WHITE, 126: WHITE, 114: VIOLET_D, 127: VIOLET_D}
DROP = [*sky.DROP, *range(7, 17)]


def leather(co):
    n = math.sin(co[0] * 43 + 2 * math.sin(co[1] * 31)) * math.sin(co[1] * 37 + co[2] * 29)
    return sea.blend(sea.rgb(WHITE), sea.rgb(WHITE_D), .30 * smoothstep(.2, 1, n))


def fringe(pen, roots, outs, length, tones=(WHITE, VIOLET), width=.017, hem=None):
    """Strips of leather that hang from a line of points."""
    for i, (p, o) in enumerate(zip(roots, outs)):
        p, o = Vector(p), Vector(o).normalized()
        ln = length * (.86 + .14 * math.sin(i * 2.3))
        pen.add(vm.ribbon([p, p + o * .012 + Vector((0, -ln * .5, 0)), p + o * .008 + Vector((0, -ln, 0))], [o] * 3, width, .006), tones[i % len(tones)] + "n")
    if hem:
        pen.add(vm.tube([Vector(p) + Vector(o).normalized() * .003 for p, o in zip(roots, outs)], .0075, 5), hem)


def jacket(s, waist):
    p, w = s.on("torso"), s.on("torso", waist)
    ys = [.665, .625, .55, .46, .36, .28, .225]
    lift = [.008, .012, .016, .016, .015, .016, .020]
    # Open in front: a V that shows the dark suit under it.
    open_ = [46, 34, 24, 17, 13, 14, 18]
    g = [[BODY.around(lerp(o, 360 - o, u), y, l)[0] for y, l, o in zip(ys, lift, open_)] for u in np.linspace(0, 1, 31)]
    o, low = k.shell(g, .012)
    p.add(low, VIOLET_D)
    p.add(o, leather)
    for row in (g[0], g[-1]):
        p.add(vm.tube(row, .0085, 5), VIOLET)
    p.add(vm.tube([r[-1] for r in g], .0095, 5), VIOLET)
    for q in (-1, 1):
        lap = [BODY.around(q * a, y, .032)[0] for a, y in ((16, .365), (36, .655), (62, .668), (60, .585), (42, .560))]
        back = [v - (v - Vector((0, v.y, 0))).normalized() * .012 for v in lap]
        p.add(k.shard(lap + back, .004), VIOLET, flat=True)
        for a, y in ((44, .626), (37, .520)):
            p.add(hero.star(5, .017, .0075, .006, puff=.003), SILVER, k.place(*BODY.around(q * a, y, .036)))
        # Fringe across the chest and round to the back.
        spots = [BODY.around(q * a, .470, .026) for a in np.linspace(30, 84, 7)]
        fringe(p, [v for v, _ in spots], [n for _, n in spots], .135, hem=VIOLET)
    # The upturned collar, open at the throat.
    c = [[Vector((math.sin(a) * r, y + .020 * math.cos(a) * -1, math.cos(a) * r * .92)) for y, r in ((.640, .108), (.690, .128), (.735, .150))] for a in np.linspace(math.radians(50), math.radians(310), 19)]
    o, low = k.shell(c, .010)
    p.add(low, VIOLET)
    p.add(o, leather)
    p.add(vm.tube([r[-1] for r in c], .0070, 5), SILVER)
    # The belt with a star for a buckle, chains on the hip.
    w.add(vm.band(.150, .200, .164, .127, 2.4, .018, 20), PLUM)
    for a in (*range(30, 180, 25), *range(-30, -180, -25)):
        w.add(vm.ellipsoid(.010, .010, .007, 8, 4), SILVER, k.place(*BODY.around(a, .188, .034)))
    m = k.place(*BODY.around(0, .172, .034))
    w.add(hero.star(5, .058, .026, .018, puff=.008), SILVER, m)
    for d, tone in ((.075, .0050), (.045, .0050)):
        w.add(vm.tube([BODY.around(lerp(-28, -82, t), .165 - d * math.sin(math.pi * t), .036)[0] for t in np.linspace(0, 1, 9)], tone, 4), SILVER)
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.loft([(.100, .034, .038, 2), (.080, .076, .078, 2), (.026, .094, .092, 2), (-.050, .078, .078, 2), (-.200, .064, .065, 2), (-.262, .060, .061, 2)], 14, cap0=.4, cap1=None), leather)
        up.add(vm.lathe([(.100, .030), (.104, .040), (.074, .074), (.0, .090)], 16), VIOLET, tr(.004 * q, .010, 0))
        for a in (45, 90, 135):
            x, z = math.sin(math.radians(a)) * q, math.cos(math.radians(a))
            up.add(vm.lathe([(.012, 0), (.0, .028)], 7), SILVER, k.place(Vector((x * .082, .066, z * .080)), Vector((x, 1.0, z))) @ rot(x=90))
        rows = [((math.sin(a) * .070 * q, -.02 - .24 * t, math.cos(a) * .072), (math.sin(a) * q, 0, math.cos(a))) for t, a in ((t, math.radians(118 + 20 * t)) for t in np.linspace(0, 1, 9))]
        for (at, o) in rows:
            at = Vector(at) * 1.0
            end = at + Vector((.075 * q, -.095, -.060))
            up.add(vm.ribbon([at, at.lerp(end, .5) + Vector((.012 * q, .012, -.008)), end], [Vector(o)] * 3, .019, .007), (WHITE if int(at.y * 40) % 2 else VIOLET) + "n")
        fo = s.on("_fore_" + n, like="_up_" + n)
        fo.add(vm.loft([(-.325, .054, .055, 2), (-.470, .054, .055, 2), (-.545, .064, .064, 2), (-.556, .054, .054, 2)], 14, cap0=None, cap1=.1), leather)
        for y, r in ((-.500, .0600), (-.470, .0565)):
            fo.add(vm.torus(r, .0070, 14, 4), VIOLET, tr(0, y, 0))
        for i, t in enumerate(np.linspace(0, 1, 7)):
            a = math.radians(122)
            at = Vector((math.sin(a) * .058 * q, -.340 - .170 * t, math.cos(a) * .058))
            end = at + Vector((.060 * q, -.085, -.055))
            fo.add(vm.ribbon([at, at.lerp(end, .5) + Vector((.010 * q, .010, -.008)), end], [(q, 0, -.6)] * 3, .018, .007), (VIOLET if i % 2 else WHITE) + "n")
        # Flared trousers with fringe down the side, stars on the knees.
        leg = s.on("leg_" + n)
        shin = k.Skin([(-.60, .066, .069), (-.76, .068, .074), (-.86, .092, .106)], 2.2)
        thigh = k.Skin([(-.05, .082, .092), (-.18, .078, .086), (-.30, .068, .074), (-.40, .059, .064)], 2.2)
        leg.add(vm.loft([(-.625, .070, .073, 2.2), (-.70, .068, .072, 2.2), (-.78, .078, .084, 2.2), (-.865, .100, .114, 2.2)], 18, cap0=.05, cap1=.05), leather)
        leg.add(vm.torus(.107, .0085, 20, 5), VIOLET, tr(0, -.862, 0) @ scl(.95, 1, 1.08))
        leg.add(vm.tube([thigh.around(q * 90, y, .003)[0] for y in (-.06, -.17, -.28, -.39)], .0100, 5), VIOLET)
        for sk, ys_ in ((thigh, np.linspace(-.08, -.36, 7)), (shin, np.linspace(-.64, -.78, 4))):
            for i, y in enumerate(ys_):
                v, nn = sk.around(q * 90, y, .006)
                end = v + Vector((.040 * q, -.080, -.020))
                leg.add(vm.ribbon([v, v.lerp(end, .5) + Vector((.012 * q, .004, 0)), end], [Vector(nn)] * 3, .019, .007), (WHITE if i % 2 else VIOLET) + "n")
        leg.add(vm.ellipsoid(.052, .066, .028, 12, 7), PLUM, tr(0, -.470, .046))
        leg.add(hero.star(5, .034, .015, .010, puff=.005), SILVER, tr(0, -.468, .080))


def lamps(s, waist):
    """The team's light: chest, belt, shoulders, boots."""
    p, w = s.on("torso"), s.on("torso", waist)
    m = k.place(*BODY.around(0, .490, .016))
    p.add(hero.star(5, .062, .029, .016, puff=.004), SILVER, m)
    p.add(hero.star(5, .046, .021, .014, puff=.010), "team", m @ tr(0, 0, .007))
    for q in (-1, 1):
        w.add(vm.tube([BODY.around(q * a, .222, .030)[0] for a in np.linspace(30, 168, 9)], .010, 6), "team")
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.tube([Vector((math.sin(a) * .098 * q + .004 * q, .022 + .012 * math.cos(a), math.cos(a) * .096)) for a in np.linspace(.35, 2.75, 8)], .011, 6, [.004] + [.0115] * 6 + [.004]), "team")
        leg = s.on("leg_" + n)
        leg.add(vm.torus(.071, .009, 16, 5), SILVER, tr(0, -.588, 0) @ scl(1, 1, 1.04))
        leg.add(vm.torus(.068, .0065, 16, 4), "team", tr(0, -.607, 0) @ scl(1, 1, 1.04))


def head(s):
    h = s.on("head")
    # Star shades: a silver rim, a dark star, a bridge and the arms.
    for q in (-1, 1):
        v, n = base.dome(23 * q, 3, .016)
        m = k.place(v, n) @ rot(z=-8 * q)
        h.add(hero.star(5, .076, .036, .014, puff=.0), "C9A6F2", m)
        h.add(hero.star(5, .059, .028, .012, puff=.006), INK, m @ tr(0, 0, .006))
        h.add(k.block(.026, .006, .004, .001), "FFFFFFb", m @ tr(-.006, .014, .015) @ rot(z=35), flat=True)
        h.add(vm.tube([base.dome(a * q, 5, .010)[0] for a in (44, 62, 80, 94)], .0075, 5), "C9A6F2")
    h.add(vm.tube([base.dome(a, 5, .018)[0] for a in (-8, 0, 8)], .0080, 5), "C9A6F2")
    for q in (-1, 1):
        e = tr(.128 * q, .140, -.008) @ rot(z=-90 * q)
        h.add(vm.cylinder(.040, .034, .022, 16, .005), SILVER_D, e)
        h.add(vm.cylinder(.026, .020, .014, 14, .004), VIOLET, e @ tr(0, .018, 0))
        h.add(vm.cylinder(.012, .012, .008, 10), "team", e @ tr(0, .030, 0))
    # The hair: rows of locks that stand up and sweep back, white at the tips.
    r = hero.rng(5)
    rows = []
    for i, t in enumerate(np.linspace(0, 1, 8)):
        pitch = lerp(48, 160, t)
        for a, ln in ((0, 1.0), (13, .86), (-13, .86), (27, .62), (-27, .62)):
            th = math.radians(pitch)
            z, y = math.cos(th) * .112, .140 + math.sin(th) * .118
            x = math.sin(math.radians(a)) * .125
            d = Vector((math.sin(math.radians(a)) * .75, .95 - .75 * t, .10 - 1.00 * t + r.uniform(-.08, .08)))
            size = ln * (.150 + .075 * math.sin(math.pi * min(1, t + .25)))
            rows.append(((x, y - .012 - abs(a) * .0006, z - .008), d, size, .040 * (.75 + .25 * ln)))
    bm, look = hero.locks(r, rows, "6A3FB0", "FFF4FF", flat=.62, segs=5, droop=.10)
    hero.bright(h, bm, look, ink=False)


def guitar(s):
    f = s.on("_fork")
    # The body: a slab with two horns, violet that fades to white at the middle.
    # (The lower hand holds it in the bay under the front horn.)
    pts = sea.smooth([Vector((y, z, 0)) for y, z in ((.075, .060), (.150, .120), (.200, .080), (.165, -.040), (.160, -.130), (.215, -.250), (.200, -.380), (.110, -.440), (.030, -.415), (-.060, -.455), (-.175, -.420), (-.215, -.300), (-.150, -.190), (-.075, -.140), (-.075, -.040), (-.130, .010), (-.150, .080), (-.105, .105), (-.060, .050))], 2)
    out = [(p.x, p.y) for p in pts]
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(out, out[1:] + out[:1])) < 0:
        out = out[::-1]
    face = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    burst = lambda co: sea.ramp((WHITE, "D9C2F4", VIOLET, VIOLET_D), smoothstep(.05, .25, math.hypot(co[1] * .95, co[2] + .20)))
    f.add(k.plate(out, .052, .010), burst, face, flat=True)
    small = [(x * .60 + .004, (z + .19) * .56 - .20) for x, z in out]
    for q in (-1, 1):
        f.add(k.plate(small, .006, .002), PLUM, tr(.027 * q, 0, 0) @ face, flat=True)
        for z in (-.120, -.210):
            f.add(k.block(.012, .200, .034, .004), SILVER, tr(.031 * q, 0, z), flat=True)
        f.add(k.block(.016, .215, .022, .004), SILVER_D, tr(.032 * q, 0, -.300), flat=True)
        for y, z in ((.150, -.290), (.150, -.345), (-.160, -.345)):
            f.add(vm.cylinder(.014, .012, .014, 10, .003), SILVER, tr(.026 * q, y, z) @ rot(z=-90 * q))
        f.add(vm.tube([Vector((.030 * q, y, z)) for y, z in ((.172, .030), (.142, -.050), (.138, -.130), (.170, -.220))], .009, 6, [.004, .010, .010, .004]), "team")
        f.add(vm.tube([Vector((.030 * q, y, z)) for y, z in ((-.180, -.300), (-.165, -.385), (-.080, -.420))], .009, 6, [.004, .010, .004]), "team")
    f.add(vm.tube([Vector((.034, .02, -.300)), Vector((.062, .05, -.250)), Vector((.066, .075, -.130))], .0050, 5), SILVER)
    # Two necks, frets, headstocks with their pegs, three glowing strings a side.
    for side in (-1, 1):
        y = .104 * side
        f.add(vm.loft([(-.02, .017, .024, 3), (.40, .016, .021, 3), (1.010, .014, .018, 3)], 10, cap0=.1, cap1=.1), WHITE_D if side < 0 else WHITE, tr(0, y, 0) @ rot(x=90))
        for q in (-1, 1):
            f.add(k.block(.005, .036, 1.000, .0015), PLUM, tr(.0165 * q, y, .500) @ rot(y=.2 * q), flat=True)
            for i in range(9):
                f.add(k.block(.004, .037, .006, .001), SILVER + "n", tr(.0190 * q, y, .12 + .87 * (1 - .84 ** (i + 1)) * 1.14), flat=True)
            for j in (-1, 0, 1):
                f.add(vm.tube([Vector((.034 * q, y * .75 + j * .011, -.300)), Vector((.0245 * q, y + j * .0105, .10)), Vector((.0225 * q, y + j * .0095, 1.020))], .0042, 4), "var:_rod_mat")
        head_ = [(-.022, .0), (.022, .0), (.036, .050), (.026, .120), (.006, .150), (-.030, .110), (-.030, .040)]
        head_ = [(a * side, b) for a, b in head_]
        if side < 0:
            head_ = head_[::-1]
        f.add(k.plate(head_, .024, .005), VIOLET, tr(0, y, 1.000) @ face, flat=True)
        for i in range(3):
            f.add(vm.tube([Vector((0, y + .024 * side, 1.030 + .030 * i)), Vector((0, y + .052 * side, 1.034 + .030 * i))], .0050, 5), SILVER)
            f.add(vm.ellipsoid(.006, .011, .009, 8, 5), SILVER, tr(0, y + .056 * side, 1.034 + .030 * i))
    # The strings sing across the gap too: a bright bridge where the necks part.
    f.add(vm.tube([Vector((0, -.080, .10)), Vector((0, -.030, .125)), Vector((0, .030, .125)), Vector((0, .080, .10))], .015, 7), SILVER)
    sky.grips(f, PLUM, SILVER)
    for i in range(3):
        c = s.on("_collars[%d]" % i)
        for side in (-1, 1):
            c.add(k.block(.046, .050, .018, .005), SILVER_D, tr(0, .104 * side, 0), flat=True)
            c.add(k.block(.020, .026, .012, .004), VIOLET, tr(.0, .137 * side, 0), flat=True)


def amplifier(s):
    p = s.on("torso")
    at = tr(0, .560, -.225)
    p.add(k.block(.285, .240, .120, .014), PLUM, at, flat=True)
    for x in (-1, 1):
        for y in (-1, 1):
            p.add(k.block(.030, .030, .126, .006), SILVER, at @ tr(.132 * x, .110 * y, 0), flat=True)
    # The grille cloth, two speakers, the panel of knobs over them.
    p.add(k.block(.252, .150, .010, .003), WHITE_D, at @ tr(0, -.030, -.060), flat=True)
    for q in (-1, 1):
        m = at @ tr(.063 * q, -.030, -.066) @ rot(x=-90)
        p.add(vm.lathe([(.056, .0), (.060, .008), (.052, .012), (.046, .004)], 20, False, False), SILVER, m)
        p.add(vm.lathe([(.047, .006), (.020, -.004), (.018, .002), (.0, .008)], 18, False), INK, m)
        p.add(vm.torus(.034, .0040, 18, 4), HOT + "g", m @ tr(0, .004, 0))
    p.add(k.block(.252, .036, .012, .003), SILVER, at @ tr(0, .078, -.060), flat=True)
    for x in (-.090, -.055, -.020):
        p.add(vm.cylinder(.010, .008, .012, 8, .002), PLUM, at @ tr(x, .078, -.065) @ rot(x=-90))
    p.add(vm.ellipsoid(.010, .010, .007, 8, 5), HOT + "g", at @ tr(.020, .078, -.068))
    p.add(k.block(.070, .016, .010, .003), "team", at @ tr(.075, .078, -.066), flat=True)
    p.add(vm.tube([Vector((q * .127, -.106, -.066)) for q in (-1, -.5, 0, .5, 1)], .0085, 5), "team", at)
    p.add(vm.tube([Vector((-.070, .118, 0)), Vector((-.050, .146, 0)), Vector((.050, .146, 0)), Vector((.070, .118, 0))], .010, 6), INK, at)
    # The curled lead that runs down to the guitar's side of the belt.
    lead = [Vector((.120 + .016 * math.cos(i * 1.25), .440 - .0105 * i, -.170 + .016 * math.sin(i * 1.25) + .002 * i)) for i in range(24)]
    p.add(vm.tube(lead, .0060, 4), VIOLET)


def tails(s):
    """Long fringe where the cape was: it swings with it."""
    pen = s.on("_cape")
    for row, (z, y, ln, wide, n) in enumerate(((-.030, .015, .56, .175, 11), (-.050, .020, .40, .150, 9))):
        roots = [((lerp(-1, 1, i / (n - 1))) * wide, y, z + .035 * (lerp(-1, 1, i / (n - 1))) ** 2) for i in range(n)]
        for i, v in enumerate(roots):
            v = Vector(v)
            l_ = ln * (1 - .22 * abs(i / (n - 1) * 2 - 1)) * (.94 + .06 * math.sin(i * 2.7 + row))
            mid = v + Vector((v.x * .10, -l_ * .5, -.030))
            pen.add(vm.ribbon([v, mid, v + Vector((v.x * .28, -l_, -.040))], [(v.x * .6, .1, -1)] * 3, .031, .009), (WHITE, VIOLET, WHITE, "B79CF0")[(i + row) % 4] + "n")
    pen.add(vm.tube([Vector((x * .178, .018, -.036 + .035 * x * x)) for x in np.linspace(-1, 1, 9)], .014, 6), VIOLET_D)
    pen.add(vm.ribbon([Vector((x * .160, -.012, -.066 + .035 * x * x)) for x in np.linspace(-1, 1, 9)], [(0, 0, -1)] * 9, .020, .010), "team")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=DROP, change=orb.dress(DRESS))
    waist = vm.split(b.bone("torso"), b.bone("hips"), .15, .15)
    jacket(s, waist)
    lamps(s, waist)
    head(s)
    guitar(s)
    amplifier(s)
    tails(s)
