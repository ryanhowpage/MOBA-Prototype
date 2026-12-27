"""Whirling Dancer (Deep Space): Gyre.

The storm learned to dance. A tall felt hat over the turning world, a cream
silk shirt with bell sleeves under a short teal jacket worked in gold, a wound
red sash, and three pleated skirts that open in a swirl, each on its own pivot
(`_skirts`). Long silks fly round her on the storm rings, and the little
storms in her hands are gold finger cymbals.
"""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from skins import _silk as si
from voyagers import gyre as gy
from voyagers import o6kit as k

CREAM, SHADE = "FBF4E4", "D9C6A4"
TEAL, DEEP, SKY = "1F93A2", "0E4A5C", "4FC2C6"
GOLD, THREAD = "E3B04Bm", "E8B850mn"
RED, WINE = "D2362F", "8E1C26"
FELT, FELT_DK = "CE8E4E", "8E5528"
WAIST = .03


def hat(s):
    """The felt hat: tall, a little crooked, with a wound band and a jewel."""
    h = s.on("_hat", like="head")
    m = tr(0, .150, -.012) @ rot(x=-5)
    prof = [(.214, .0), (.216, .030), (.204, .12), (.186, .24), (.168, .36), (.157, .425), (.136, .462), (.085, .482), (.0, .488)]
    h.add(vm.lathe(prof, 22), si.fade(["7A4420", "B8743A", "CC8A4A"], -.0, .42), m)
    # The band: three wraps of linen, crossing in front.
    for i, (y, r, tilt) in enumerate(((.022, .226, 5), (.052, .224, -4), (.080, .218, 3))):
        h.add(vm.torus(r, .021, 22, 5, 1.0), (CREAM, "F0E4CB", CREAM)[i], m @ tr(0, y, 0) @ rot(z=tilt, x=2))
    h.add(vm.torus(.218, .007, 26, 4), THREAD, m @ tr(0, .106, 0))
    # A drop of turquoise in a gold sunburst.
    j = m @ tr(0, .058, .238)
    for i in range(10):
        h.add(si.ray(.052 if i % 2 else .040, .010, .014), "F6D27Cn", j @ rot(z=36 * i) @ tr(0, .026, 0), flat=True)
    h.add(vm.ellipsoid(.030, .036, .018, 10, 6), "57E0DCb", j @ tr(0, 0, .010))
    # The loose end of the band, down her back.
    tail = s.on("_hat_tail", like="head")
    pts = [(.02, .190, -.215), (.03, .10, -.290), (.02, -.04, -.330), (.045, -.20, -.345), (.030, -.36, -.375)]
    tail.add(si.streamer(pts, (1, 0, 0), [.05, .085, .105, .115, .125]), si.fade([RED, CREAM, CREAM], -.37, -.24))
    tail.add(si.streamer([(p[0], p[1], p[2]) for p in ((.030, -.300, -.366), (.030, -.318, -.369))], (1, 0, 0), [.130, .130], .014), THREAD)


def head(s):
    """Under the storm: a chased gold bowl where the broken helmet was."""
    h = s.on("head")
    prof = [(.10, -.262), (.17, -.236), (.225, -.190), (.262, -.130), (.276, -.095)]
    h.add(vm.lathe(prof, 30, True, False), si.fade(["8A5A1E", "E3B04B", "F6D27C"], -.26, -.09))
    h.add(vm.torus(.274, .013, 30, 6), GOLD, tr(0, -.094, 0))
    for i in range(12):
        a = math.radians(30 * i + 15)
        h.add(vm.ellipsoid(.013, .013, .013, 5, 3), "57C8C6n", tr(.262 * math.sin(a), -.142, .262 * math.cos(a)))
    # Silk wound round the neck.
    t = s.on("torso")
    for i, (y, rx, rz, c, z) in enumerate(((.742, .205, .180, RED, 4), (.708, .232, .196, "E4574A", -4), (.672, .246, .200, RED, 3))):
        t.add(vm.moved(vm.torus(1, .15, 22, 6, 1.0), rot(z=z) @ vm.scl(rx, .21, rz)), c, tr(0, y, 0))


def bodice(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .12, .18))
    ys = [.675, .62, .54, .45, .37, .31]
    for q in (-1, 1):
        # A short jacket, curved away at the front.
        inner = [30, 27, 26, 31, 42, 62]
        out, lining = gy.BODY.sheet([a * q for a in inner], [181 * q] * 6, ys, .020, .016, 15)
        t.add(out, si.fade([DEEP, TEAL, "2BA6B2"], .30, .68))
        t.add(lining, DEEP)
        edge = [gy.BODY.around(a * q, y, .024)[0] for a, y in zip(inner, ys)]
        hem = [gy.BODY.around(lerp(62, 181, i / 9) * q, .31, .024)[0] for i in range(10)]
        t.add(vm.tube(si.smooth(edge + hem[1:], 2), .0095, 5), THREAD)
        # Gold thread curling over the chest.
        for y0, r0, turn in ((.565, .050, 1), (.455, .036, -1)):
            line = []
            for i in range(13):
                f = i / 12
                g = math.radians(80 + 430 * f) * turn
                r = lerp(r0, .008, f)
                line.append(gy.BODY.around((52 + math.degrees(r * math.cos(g)) * 4.2) * q, y0 + r * math.sin(g), .026)[0])
            t.add(vm.tube(line, .0058, 4), THREAD)
        for y in (.60, .545, .49):
            p, n = gy.BODY.around((22 if y > .5 else 24) * q, y, .012)
            t.add(vm.ellipsoid(.012, .012, .009, 7, 4), GOLD + "n", k.place(p, n))
    # Shirt front: soft folds, closed at the neck with one jewel.
    for i in range(5):
        d = -16 + 8 * i
        pts = [gy.BODY.around(d * (1 - .25 * j / 4), lerp(.655, .285, j / 4), .006) for j in range(5)]
        t.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .024, .012), CREAM if i % 2 else "EADBBC")


def sash(s):
    """Red silk wound five times, a knot at the left hip, two fringed ends."""
    t = s.on("torso", s.b.bone("hips"))
    for i in range(5):
        y = .135 + i * .036
        t.add(vm.moved(vm.torus(1, .085, 20, 5), rot(z=(3, -4, 2, -3, 4)[i], x=(1, -2, 2, -1, 0)[i]) @ vm.scl(.252 - .004 * i, .26, .190 - .003 * i)), (RED, "B92A2C", "E04A3E", "B92A2C", RED)[i], tr(0, y, 0))
    t.add(vm.moved(vm.torus(1, .030, 30, 5), vm.scl(.262, .30, .198)), THREAD, tr(0, .118, 0))
    t.add(vm.ellipsoid(.055, .060, .040, 10, 7), "B92A2C", tr(.215, .200, .120) @ rot(y=58))
    e = s.on("_sash", like="torso")
    for x, ln, c, w in ((.0, .46, RED, .100), (.055, .36, "B92A2C", .085)):
        a = Vector((.215 + x * .6, .185, .150 - x))
        out = Vector((.62, 0, .78))
        pts = [a + Vector((0, -ln * f, 0)) + out * (.02 + .26 * f - .10 * f * f + .012 * math.sin(f * 9)) for f in (0, .25, .5, .75, 1)]
        e.add(si.streamer(pts, (.78, 0, -.62), [w * .6, w, w * 1.1, w * 1.15, w * 1.2]), c)
        q = pts[3].lerp(pts[4], .55)
        e.add(si.streamer([q, q.lerp(pts[4], .45)], (.78, 0, -.62), [w * 1.2, w * 1.22], .012), THREAD)
        for i in range(5):
            p = pts[4] + Vector((.78, 0, -.62)) * (i - 2) * w * .24
            e.add(vm.tube([p, p + Vector((0, -.055, 0))], .009, 4), THREAD)


def skirts(s):
    """Three circles of pleated silk, each wider and longer than the last."""
    rows = (
        # node, rings, folds, swirl, paint, hem cord, height of the trim
        ("_skirts[0]", [(.115, .215, .165), (.045, .300, .255), (-.050, .440, .405), (-.150, .565, .545), (-.225, .640, .630)], 18, 26, [SHADE, CREAM, "FFFDF6"], .012),
        ("_skirts[1]", [(.050, .240, .190), (-.120, .420, .385), (-.270, .580, .565), (-.385, .690, .680)], 20, 22, [DEEP, TEAL, SKY], .011),
        ("_skirts[2]", [(-.060, .280, .240), (-.260, .470, .445), (-.420, .620, .610), (-.540, .715, .705)], 20, 18, [SHADE, "F4E8D0", CREAM], .013))
    for n, (node, rings, folds, swirl, paint, cord) in enumerate(rows):
        p = s.on(node, like="hips")
        c = si.Pleats(rings, folds, .034, swirl, .30, .010)
        y0, y1 = rings[0][0], rings[-1][0]
        out, _ = c.cloth(rows=(6, 4, 3)[n], cols=folds * 4, thick=.010, t0=(0, .40, .46)[n])
        _, lining = c.cloth(rows=2, cols=folds * 2 + 1, thick=.012, t0=(0, .40, .46)[n], t1=.99)
        cols = [si.rgb(q) for q in paint]

        def dye(co, cols=cols, y0=y0, y1=y1):
            t = min(max((y0 - co[1]) / (y0 - y1), 0), 1)
            return si.blend(cols[0], cols[1], t * 2) if t < .5 else si.blend(cols[1], cols[2], t * 2 - 1)
        p.add(out, dye)
        p.add(lining, ("C9B48C", "0C3E4E", "B79F78")[n])
        p.add(c.cord(1.0, cord, 0), GOLD)
        if n == 0:
            # Gold thread in curved rays, long and short, on the top skirt.
            for i in range(18):
                a = 20 * i
                p.add(c.thread(a, .30 if i % 2 else .16, .93, .02, .006, 8, 0, [.004, .009, .012, .015, .017, .017, .014, .004]), THREAD)
        if n == 1:
            # The team light, all the way round the middle skirt.
            q = si.Pleats(rings, folds, .034, swirl, .30, .010)
            band, _ = q.cloth(rows=1, cols=folds * 4, t0=.865, t1=.925, lift=.008, thick=.008)
            p.add(band, "team")
            for i in range(20):
                p.add(vm.ellipsoid(.015, .015, .010, 5, 3), GOLD + "n", tr(*c.at(18 * i, .79, .008)))
        if n == 2:
            for i in range(20):
                p.add(si.badge([(-.030, 0), (0, -.036), (.030, 0), (0, .036)], .009), "D2362Fn",
                      k.place(c.at(18 * i, .84, .004), Vector((math.sin(math.radians(18 * i + 13)), .6, math.cos(math.radians(18 * i + 13))))), flat=True)


def sleeve(s, name, q):
    """A bell sleeve that opens at the wrist."""
    a = s.on(name)
    prof = [(.0, .108, .112, 2.2), (-.10, .118, .124, 2.2), (-.22, .112, .116, 2.2), (-.32, .118, .122, 2.2), (-.40, .146, .154, 2.2), (-.465, .176, .190, 2.2)]
    a.add(si.outside(vm.loft([(.055, .092, .096, 2.2)] + prof, 16, cap0=.4, cap1=None)), si.fade(["E9D9B8", "FFFBF0", CREAM], -.46, .05))
    a.add(si.inside(vm.loft([(-.462, .170, .184, 2.2), (-.40, .138, .146, 2.2), (-.36, .100, .106, 2.2)], 16, cap0=None, cap1=None)), "C9A86A")
    a.add(vm.moved(vm.torus(1, .060, 16, 4), vm.scl(.174, .16, .188)), THREAD, tr(0, -.462, 0))
    a.add(vm.band(-.425, -.402, .160, .170, 2.2, .010, 20), "2BA6B2n")
    # A teal cap at the shoulder, edged in gold.
    a.add(si.outside(vm.loft([(.075, .098, .102, 2.2), (.01, .122, .126, 2.2), (-.075, .130, .136, 2.2)], 16, cap0=.45, cap1=None)), si.fade([DEEP, TEAL], -.08, .06))
    a.add(vm.moved(vm.torus(1, .075, 16, 4), vm.scl(.130, .12, .136)), THREAD, tr(0, -.076, 0))


def silks(s):
    """What flies round her: three long silks and their gold hoops."""
    for i, (r, c, a0, span, w) in enumerate(((.55, [RED, "F2705C"], 20, 215, .085), (.61, ["F6D27C", CREAM], 150, 190, .075), (.67, [TEAL, SKY], 280, 205, .085))):
        p = s.on("_ring_parts[%d]" % i)
        n = 9
        pts, wd = [], []
        for j in range(n):
            f = j / (n - 1)
            a = math.radians(a0 + span * f)
            pts.append((r * math.sin(a), .05 * math.sin(f * 7 + i * 2) + .10 * (f - .5) * (1, -1, 1)[i], r * math.cos(a)))
            wd.append(w * (.18 + 1.0 * math.sin(math.pi * min(1, f * 1.15 + .02)) ** .6) if f < .86 else w * .7)
        lo, hi = si.rgb(c[0]), si.rgb(c[1])
        p.add(si.streamer(pts, (0, 1, .25), wd, .008), lambda co, lo=lo, hi=hi, a0=a0, span=span: si.blend(lo, hi, ((math.degrees(math.atan2(co[0], co[2])) - a0) % 360) / span if ((math.degrees(math.atan2(co[0], co[2])) - a0) % 360) <= span else 0))
        end = pts[0]
        p.add(vm.torus(.030, .007, 12, 5), GOLD, tr(*end) @ rot(x=90, y=a0))


def cymbals(s):
    for i in range(2):
        v = s.on("_vortex[%d]" % i)
        for y, q in ((-.040, 1), (-.085, -1)):
            v.add(vm.moved(vm.lathe([(.062, 0), (.056, .008), (.030, .012), (.022, .026), (.0, .030)], 12), vm.scl(1, q, 1)), GOLD, tr(0, y, .010))
        v.add(vm.tube([(0, .02, .01), (0, -.03, .01)], .006, 4), "B92A2Cn")


def build(b):
    s = Skin(b, __file__)
    shirt, trousers, boot = (si.rgb(c) for c in (CREAM, "1A5D70", "9A3B2C"))

    def change(p):
        i, fn = p["i"], p["by"]
        if "leg" in fn:
            if 0 <= (i - 64) % 18 < 1:
                p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: trousers
            elif (i - 64) % 18 == 10:
                p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: boot
        elif i in (0, 1):
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: shirt
    keep_team = {18, 161, 162}
    drop = [i for i in range(2, 64) if i not in keep_team] + ["mantle", "rings", "funnel", "@_plume"]
    drop += [136, 141] + [i for i in range(147, 161)]
    for j in (0, 18):
        drop += [n + j for n in (65, 66, 67, 68, 69, 70, 71, 72, 73, 78, 80)]
    drop += [100, 101, 102, 103, 104, 106, 107, 109, 110, 111, 112, 113, 115, 116]
    s.body(drop=drop, change=change)
    hat(s)
    head(s)
    bodice(s)
    sash(s)
    skirts(s)
    sleeve(s, "arm_l", 1)
    sleeve(s, "arm_r", -1)
    silks(s)
    cymbals(s)
