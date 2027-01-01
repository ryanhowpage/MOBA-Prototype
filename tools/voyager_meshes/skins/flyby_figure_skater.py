"""Figure Skater (Orbit): Flyby in a short frosted skating dress over the sealed
suit, violet and silver, steel blades under her boots, long ribbons for the
wings, a smooth helmet with a hair bun for a fin, and rings of ice crystals.
"""

import math

import vm
from skinkit import Skin
from skins import _silk as sk
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import flyby as fb, o6kit as k

VIOLET, VIOLET_D, LILAC = "8E5CCB", "4A2C7E", "C9A6EE"
FROST, SILVER, STEEL = "F6F0FF", "D9D6E8m", "C4C8D6m"
ICE = "EFE6FF"


def gem(pen, at, r, tall=1.0, color="F6EEFFbn", m=None):
    """A small cut crystal."""
    pts = [(0, r * tall, 0), (0, -r * tall, 0)] + [(r * .62 * math.cos(a), 0, r * .62 * math.sin(a)) for a in (math.pi / 2 * i for i in range(4))]
    pen.add(vm.moved(k.shard([Vector(p) for p in pts], .001), tr(*at) @ (m or rot())), color)


def flake(pen, at, n, r, color=SILVER):
    """A snow crystal lying on a surface."""
    m = k.place(at, n)
    for i in range(3):
        pen.add(k.bar(r * 2, .0065, .006), color + "n", m @ rot(z=60 * i))
    for i in range(6):
        for g in (38, -38):
            pen.add(k.bar(r * .36, .0050, .005), color + "n", m @ rot(z=60 * i) @ tr(r * .58, 0, 0) @ rot(z=g) @ tr(r * .16, 0, 0))


def dress(s):
    t = s.on("torso")
    at = lambda a, y, h=.010: Vector(fb.BODY.around(a, y, h)[0])
    # The bodice, frosted from the neckline down.
    ys = [.190, .240, .300, .360, .420, .480, .540]
    neck = lambda a: .50 + .10 * abs(math.sin(math.radians(a / 2)))        # a V in front
    g = [[at(a, lerp(.190, neck(a), j / 6), .011) for j in range(7)] for a in range(0, 361, 12)]
    c = [Vector(k.srgb(x)) for x in (VIOLET_D, VIOLET, FROST)]

    def paint(co):
        q = smoothstep(.20, .50, co[1])
        col = c[0].lerp(c[1], q)
        return tuple(col.lerp(c[2], .75 * smoothstep(.44, .60, co[1])))
    t.add(k.shell(g, .010)[0], paint)
    t.add(vm.tube([at(a, neck(a), .016) for a in range(0, 361, 12)], .0085, 5), SILVER)
    # Silver lines that sweep over it like tracks in the ice.
    for x in (1, -1):
        for y0, y1, w0, w1 in ((.215, .520, 12, 128), (.205, .420, 40, 150), (.330, .560, 6, 70)):
            pts = [at(x * lerp(w0, w1, i / 9), y0 + (y1 - y0) * math.sin(i / 9 * math.pi / 2), .021) for i in range(10)]
            t.add(vm.tube(pts, .006, 4, [.002 + .005 * math.sin(math.pi * (i + .5) / 10) for i in range(10)]), FROST + "bn")
    for a, y, r in ((0, .415, .020), (26, .470, .014), (-26, .470, .014), (18, .345, .012), (-18, .345, .012), (44, .390, .012), (-44, .390, .012), (0, .285, .014)):
        p = at(a, y, .024)
        gem(t, p, r, 1.2)
    # Two short skirts, the under one longer and paler.
    hip = [(.205, .150, .124), (.140, .176, .152), (.060, .252, .230), (-.010, .330, .310)]
    under = [(.180, .146, .120), (.110, .186, .164), (.010, .270, .250), (-.085, .352, .334)]
    low, top = sk.Pleats(under, 15, .10, 10, .30, .010), sk.Pleats(hip, 13, .11, -8, .30, .012)
    for pl, stops, col in ((low, ["9A7AD0", "E6D8FA", FROST], ICE), (top, [VIOLET_D, VIOLET, LILAC, FROST], None)):
        ys = pl.rings
        for bm in pl.cloth(cols=46, rows=4, thick=.008):
            t.add(bm, sk.fade(stops, ys[0][0], ys[-1][0] + .01))
    t.add(low.cloth(t0=.900, t1=.945, cols=60, rows=1, lift=.007, thick=.006)[0], "team")
    t.add(top.cord(1.0, .0065, .002, sides=4), SILVER + "n")
    for i in range(13):
        p = top.at(360 / 13 * i, .66, .012)
        gem(t, p, .013 if i % 2 else .009, 1.3)
    # A girdle with a snow crystal.
    t.add(vm.moved(vm.torus(.150, .012, 26, 6), tr(0, .205, 0) @ scl(1, 1.2, .82)), SILVER)
    flake(t, (0, .245, .146), (0, .1, 1), .052)
    # Frost at the shoulders, long gloves with silver points.
    for name, x in (("arm_l", 1), ("arm_r", -1)):
        up, fore = s.b.arm(name, -.290)
        p = s.on(name, up)
        # A small puffed sleeve, gathered in silver.
        puff = [(-.052, .064), (-.046, .086), (-.015, .101), (.025, .098), (.060, .072), (.082, .030)]
        g = [[Vector((math.sin(math.radians(a)) * r * (1 + .05 * math.cos(math.radians(a * 9))) + .010 * x, y, math.cos(math.radians(a)) * r * (1 + .05 * math.cos(math.radians(a * 9))))) for y, r in puff] for a in range(0, 361, 10)]
        p.add(k.shell(g, .008)[0], k.fade(LILAC, FROST, -.05, .06, 1))
        p.add(vm.moved(vm.torus(.066, .008, 18, 5), tr(.010 * x, -.050, 0)), SILVER)
        s.band(name, (0, -.120, 0), .061, thick=.008)
        f = s.on(name, fore)
        for i in range(5):
            a = math.radians(72 * i)
            gem(f, (math.sin(a) * .063, -.345, math.cos(a) * .063), .030, 1.25, FROST + "b")
        f.add(vm.moved(vm.torus(.060, .012, 18, 6), tr(0, -.365, 0)), SILVER)


def skates(s):
    for name in ("leg_l", "leg_r"):
        th, sh = s.b.leg(name, -.465, -.860)
        p = s.on(name, sh)
        # The blade: a long steel runner on two posts, picks at the toe.
        edge = [(-.135, -.946), (.150, -.946), (.186, -.936), (.200, -.918), (.180, -.905), (-.120, -.905), (-.142, -.925)]
        p.add(k.shard([Vector((x, y, z)) for z, y in edge for x in (-.0075, .0075)], .002), STEEL)
        for z, ln in ((-.060, .060), (.105, .074)):
            p.add(k.block(.030, .034, ln, .006), STEEL, tr(0, -.893, z))
        for z in (-.060, .105):
            p.add(vm.ellipsoid(.052, .010, .056, 12, 5), STEEL, tr(0, -.877, z))
        # Laces and a frosted cuff.
        for i in range(5):
            y = -.640 - .040 * i
            z = .092 + .007 * i
            for g in (28, -28):
                p.add(k.bar(.072, .0085, .008), FROST + "bn", tr(0, y, z) @ rot(z=g))
        p.add(vm.moved(vm.torus(.074, .024, 18, 7), tr(0, -.575, .010) @ scl(1, .9, 1.08)), k.fade(LILAC, FROST, -.60, -.56, 1))
        for x in (1, -1):
            gem(p, (x * .078, -.690, .020), .020, 1.4)
        s.band(name, (0, -.330, 0), .083, thick=.007)


def helmet(s):
    h = s.on("head")
    # The bun: a smooth coil at the back, a ribbon and a net of silver round it.
    c = Vector((0, .095, -.205))
    h.add(vm.ellipsoid(.082, .078, .070, 18, 12), k.fade(VIOLET_D, VIOLET, .03, .17, 1), tr(*c))
    coil = [c + Vector((math.cos(q) * (.080 - .0095 * q / 2), math.sin(q) * (.076 - .0095 * q / 2), -.012 - .0085 * q)) for q in [i * .52 for i in range(25)]]
    h.add(vm.tube(coil, .014, 5, [.012 + .004 * math.sin(math.pi * i / 24) for i in range(25)]), k.fade(VIOLET, LILAC, .02, .17, 1))
    h.add(vm.moved(vm.torus(.066, .012, 20, 6), tr(0, .082, -.150) @ rot(x=78)), SILVER)
    for x in (1, -1):        # two short ribbon ends
        pts = [Vector((x * .02, .02, -.180)), Vector((x * .05, -.05, -.215)), Vector((x * .045, -.12, -.200)), Vector((x * .075, -.19, -.225))]
        h.add(sk.streamer(pts, (1, 0, -.3 * x), [.022, .040, .042, .030], .006), k.fade(FROST, VIOLET, -.18, .02, 1))
    # Smoothed waves over the crown, and a small crown of ice.
    for x in (1, -1):
        for a, w in ((20, .012), (48, .011)):
            pts = [Vector((x * math.sin(math.radians(a)) * .124 * math.cos(q) ** .5 if q < 1.5 else 0, .035 + .132 * math.sin(q), .125 * math.cos(q) - .02)) for q in (.55, .8, 1.05, 1.3)]
            pts += [Vector((x * .055, .155, -.10)), Vector((x * .04, .125, -.15))]
            h.add(vm.tube(sk.smooth(pts, 2), w, 5, None), LILAC + "n")
    for i in range(7):
        a = math.radians(-54 + 18 * i)
        r = .034 if i == 3 else .026 if i in (1, 5) else .019
        gem(h, (math.sin(a) * .128, .150 + r * .8 - .018 * abs(i - 3) * .6, math.cos(a) * .110), r, 1.5)
    h.add(vm.tube([Vector((math.sin(math.radians(a)) * .129, .145 - .0006 * abs(a), math.cos(math.radians(a)) * .110)) for a in range(-66, 67, 11)], .0085, 5), SILVER)


def ribbon(pen, pts, wide, front, back, x, turns=1.0, phase=0.0, taper=.55):
    """A silk ribbon that turns over as it runs, violet on one face and frosted
    on the other, its end cut on a slant."""
    p = sk.smooth(pts, 4)
    n = len(p) - 1
    run = [0.0]
    for a, b in zip(p, p[1:]):
        run.append(run[-1] + (b - a).length)
    nr, w = [], []
    for i in range(n + 1):
        t = run[i] / run[-1]
        d = (p[min(i + 1, n)] - p[max(i - 1, 0)]).normalized()
        flat = (Vector((0, 0, 1)) - d * d.z).normalized()
        g = phase + turns * 2 * math.pi * (t + .10 * math.sin(4 * math.pi * t))
        nr.append(flat * math.cos(g) + d.cross(flat) * math.sin(g))
        w.append(wide * smoothstep(-.12, .12, t) * lerp(1, taper, t) * (1 if i < n else .25))
    for lift, paint in ((.0045, front), (-.0005, back)):
        pen.add(vm.moved(vm.ribbon([q + m * lift for q, m in zip(p, nr)], nr, .1, .004, w), scl(x, 1, 1)), paint)
    return p


def wings(s):
    v = Vector
    dark, pale = k.fade(VIOLET, "7A48BE", -.6, .35, 1), k.fade("FFFFFF", "E4D4FA", -.6, .35, 1)
    for i, x in ((0, -1), (1, 1)):
        p = s.on("_wings[%d]" % i)
        # The great ribbon sweeps up and out, throws one loop and falls away.
        a = ribbon(p, [v((0, 0, 0)), v((.14, .20, -.02)), v((.33, .33, -.06)), v((.53, .29, -.10)), v((.60, .13, -.13)), v((.51, .03, -.10)), v((.42, .11, -.06)), v((.49, .20, -.03)), v((.62, .10, -.04)), v((.67, -.10, -.09)), v((.60, -.28, -.13)), v((.66, -.46, -.16))], .135, dark, pale, x, 1.0, .2)
        b = ribbon(p, [v((0, -.02, -.01)), v((.15, .08, -.05)), v((.31, .05, -.09)), v((.35, -.12, -.11)), v((.26, -.22, -.09)), v((.19, -.13, -.07)), v((.27, -.07, -.05)), v((.38, -.20, -.08)), v((.36, -.40, -.13)), v((.44, -.60, -.16))], .110, pale, dark, x, 1.0, 1.2)
        # Team light along the first sweep of the upper two.
        for path, n0, n1, h in ((a, 2, 17, .030), (b, 2, 12, .026)):
            q = [path[j] + v((0, 0, h)) for j in range(n0, n1)]
            p.add(vm.moved(vm.tube(q, .0085, 5), scl(x, 1, 1)), "team")
        # A bow at the root.
        for y, g in ((.05, 35), (-.05, -35)):
            p.add(vm.ellipsoid(.052, .028, .018, 10, 6), k.fade(VIOLET, FROST, -.03, .03, 0), tr(.030 * x, y * .8, .012) @ rot(z=g * x))
        gem(p, (.008 * x, 0, .034), .030, 1.2, FROST + "bn")


def rings(s):
    for i in (0, 1):
        p = s.on("_rings[%d]" % i)
        p.add(vm.torus(.236, .0075, 40, 5), SILVER)
        n = 20
        for j in range(n):
            a = 360 / n * (j + .5 * i)
            big = (.058, .034, .046, .030)[j % 4]
            m = rot(y=a) @ tr(0, 0, .240) @ rot(x=(16, -22, -8, 24)[j % 4]) @ rot(z=(12, -14, 6, -8)[j % 4])
            p.add(vm.moved(k.shard([Vector(q) for q in ((0, big * 1.3, 0), (0, -big * .9, 0), (big * .5, 0, 0), (-big * .5, 0, 0), (0, 0, big * .5), (0, 0, -big * .5))], .001), m), ("FFFFFFbn", "D6BCF8bn", "F0E6FFbn", "B892ECbn")[j % 4])


def build(b):
    s = Skin(b, __file__)

    def change(p):
        if p["i"] in (65, 87):          # the boot stands higher, on its blade
            vm.moved(p["bm"], tr(0, .046, 0))
    s.body(drop=["wing", "ring", 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 16, 17, 66, 67, 68, 69, 70, 71, 73, 88, 89, 90, 91, 92, 93, 95, 63, 64, 85, 86, 111, 117, 120, 121], change=change)
    dress(s)
    skates(s)
    helmet(s)
    wings(s)
    rings(s)
