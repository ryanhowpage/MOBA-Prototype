"""Smoke And Mirrors (Flagship): Zerus.

Form 1, Stage Magician: tailcoat, bow tie, domino mask with a painted
mustache, an opera cape, a cane and a top hat. Form 2, Smoke Cape: violet
velvet and gold, a taller hat, cards circling him and a cape that has gone to
smoke. Form 3, Smoke Spirit: a grinning spirit with no legs left, under a hat
that floats. In Condensed Form every one of them fights with fans of cards.

Pivots of its own (entities/models/skins/zerus_smoke_and_mirrors.gd): `_hat`,
`_cape`, `_cane`, `_cards`, `_grin` and `_wisp`.
"""

import math

import bmesh
import vm
from skinkit import Skin, curve
from skins import _court as court
from skins import _night as night
from skins import _sky as sky
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

# Per form: suit, dark, lining, trim, accent.
LOOKS = {
    1: dict(suit="2A2634", dark="15121D", lining="7B35D8", trim="EFC667m", vest="6A2FB8"),
    2: dict(suit="5B2C9E", dark="221040", lining="B684FF", trim="FFD673m", vest="F3E8FF"),
    3: dict(suit="3A1E78", dark="150A30", lining="C08BFF", trim="FFE08Am", vest="7A3FD8"),
}
WHITE = "F7F4FA"


def card(pen, m, w=.084, h=.122, pip="7B35D8", back="5B2C9E", n=1):
    """A playing card facing +Z: white with diamonds, a lattice on its back."""
    c = .010
    out = [(w / 2, -h / 2 + c), (w / 2, h / 2 - c), (w / 2 - c, h / 2), (-w / 2 + c, h / 2), (-w / 2, h / 2 - c), (-w / 2, -h / 2 + c), (-w / 2 + c, -h / 2), (w / 2 - c, -h / 2)]
    pen.add(vm.slab(out, .006, 0), WHITE, m, flat=True)
    pen.add(vm.slab([(x * .84, y * .88) for x, y in out], .003, 0), back, m @ tr(0, 0, -.0040), flat=True)
    dia = lambda q: [(q * .72, 0), (0, q), (-q * .72, 0), (0, -q)]
    spots = {1: [(0, 0, .030)], 2: [(0, .026, .019), (0, -.026, .019)], 3: [(0, .032, .015), (0, 0, .015), (0, -.032, .015)]}[n]
    for x, y, q in spots + [(-w * .36, h * .39, .008), (w * .36, -h * .39, .008)]:
        q *= w / .084
        pen.add(vm.slab(dia(q), .003, 0), pip, m @ tr(x * w / .084, y * h / .122, .0036), flat=True)


def fan(pen, m, n, spread, long, w=.084, h=.122, team=False):
    """n cards spread out from one hand, growing along +Y."""
    for i in range(n):
        a = lerp(-spread / 2, spread / 2, i / (n - 1))
        card(pen, m @ rot(z=-a) @ tr(0, long, .004 * (i - n / 2)), w, h, "7B35D8" if i % 2 else "221040", "7B35D8", 1 + i % 3)


def body(s, look, form):
    paint = night.repaint(s, {"FFFFFF": WHITE}, {"hull": look["suit"], "trim": look["dark"], "paint2": look["vest"], "rgb:5B4030": look["dark"], "rgb:B98F4C": look["trim"], "rgb:8E8A84": look["trim"], "rgb:17131C": look["dark"], "tint": look["lining"], "core": "E8CFFFg"})

    def change(p):
        ok = paint(p)
        if ok and p["i"] == 107:  # his right glove
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: (.97, .955, .98)
        return ok
    drop = ["head", "shroud", "condensed", "scarf", 100] + list(range(2, 58)) + [58, 59, 60, 61, 78, 79, 80, 81, 94, 95, 101, 102, 108] + list(range(70, 77)) + list(range(86, 93))
    if form == 3:
        drop += list(range(66, 96)) + [0, 97, 98, 99, 104, 105, 106]
    s.body(drop=drop, change=change)


def helmet(s, look, form):
    h = s.on("head")
    h.add(vm.ellipsoid(.128, .150, .132, 24, 16), look["dark"] + "m", tr(0, 0, -.005))
    h.add(vm.cylinder(.066, .074, .09, 14), look["dark"], tr(0, -.165, -.005))
    # A smooth faceplate, sealed all round.
    g = []
    for i in range(17):
        a = math.radians(lerp(-66, 66, i / 16))
        g.append([(math.sin(a) * .134 * math.cos(e), .004 + math.sin(e) * .150, math.cos(a) * .142 * math.cos(e)) for e in [math.radians(lerp(-52, 46, j / 8)) for j in range(9)]])
    out, _ = k.shell(g, .008)
    h.add(out, "F4EEF8" if form == 1 else "EBDCFF")
    face = lambda a, e, q=.004: Vector((math.sin(math.radians(a)) * (.134 + q) * math.cos(math.radians(e)), .004 + math.sin(math.radians(e)) * (.150 + q), math.cos(math.radians(a)) * (.142 + q) * math.cos(math.radians(e))))
    # The domino, with two lights for eyes.
    m = []
    for i in range(21):
        u = i / 20 * 2 - 1
        a = u * 60
        tall = 14 * (1 - .32 * math.exp(-(u / .12) ** 2)) + 7 * abs(u) ** 2
        mid = 6 + 8 * abs(u) ** 2
        m.append([face(a, mid + tall * (1 - j / 2), .007) for j in range(5)])
    out, _ = k.shell(m, .009)
    h.add(out, look["dark"] if form == 1 else look["suit"])
    rim = [c[0] for c in m] + [c[-1] for c in reversed(m)]
    h.add(vm.tube(rim + rim[:1], .0045, 4), look["trim"])
    for side in (1, -1):
        p = face(24 * side, 8, .012)
        h.add(night.almond(.056, .030, .008, 8), "E2C4FFg", k.place(p, (.40 * side, .10, 1)) @ rot(z=12 * side), flat=True, ao=False)
        # The mustache is painted on, and very good.
        pts = curve([face(a * side, e, .005) for a, e in ((2, -21), (12, -25), (24, -24), (34, -15), (31, -8))], 3)
        n = len(pts) - 1
        h.add(vm.tube(pts, .01, 6, [lerp(.0135, .003, (i / n) ** 1.3) for i in range(n + 1)]), look["dark"])
        h.add(vm.moved(vm.cylinder(.040, .036, .026, 14), tr(.128 * side, -.010, -.010) @ rot(z=-90 * side)), look["trim"])
    if form == 1:
        h.add(vm.lathe([(.0, -.045), (.012, -.030), (.0, .0)], 6), look["dark"], tr(*face(0, -38, .006)))


def hat(s, look, form):
    pen = s.on("_hat")
    tall = {1: .245, 2: .315, 3: .345}[form]
    r = {1: .134, 2: .138, 3: .150}[form]
    lean = tr(0, -.030 if form < 3 else .0, 0) @ rot(z=-7 if form < 3 else 0, x=-5)
    cloth = look["dark"] if form != 2 else look["suit"]
    brim = r + .092
    pen.add(vm.deform(vm.lathe([(.0, .0), (r, -.002), (brim - .012, .0), (brim, .008), (brim - .010, .018), (r, .016), (r * .97, .030), (r * .96, tall * .5), (r * 1.10, tall - .008), (r * 1.06, tall), (.0, tall - .004)], 32),
                          lambda c: Vector((c.x, c.y + .30 * c.x * abs(c.x) * (1 if c.x > 0 else -1) * (1 if math.hypot(c.x, c.z) > r * 1.12 and c.y < .04 else 0), c.z))), cloth, lean)
    pen.add(vm.deform(vm.torus(brim, .0095, 40, 5), lambda c: Vector((c.x, c.y + .30 * c.x * c.x, c.z))), look["trim"], lean @ tr(0, .008, 0))
    # The band is his team's light, all the way round.
    pen.add(vm.moved(vm.band(.026, .072, r * 1.03, r * 1.03, 2, .012, 30), tr()), "team", lean, ao=False)
    for y in (.022, .076):
        pen.add(vm.moved(vm.torus(r * 1.025, .006, 30, 5), tr(0, y, 0)), look["trim"], lean)
    card(pen, lean @ tr(-r * .74, .125, r * .86) @ rot(y=-38, z=14, x=-4), .076, .112, "7B35D8", "221040", 1)
    if form > 1:
        card(pen, lean @ tr(-r * .98, .118, r * .60) @ rot(y=-52, z=30, x=-4), .076, .112, "221040", "7B35D8", 2)
        pen.add(vm.moved(vm.torus(r * 1.075, .009, 30, 5), tr(0, tall - .012, 0)), look["trim"], lean)
        # A long plume, curling off the side.
        pts = curve([Vector(p) for p in ((r * .95, .045, -.02), (r * 1.35, .16, -.06), (r * 1.30, .30, -.13), (r * .80, .36, -.20))], 4)
        pen.add(vm.ribbon(pts, [(.8, .1, .6)] * len(pts), .10, .010, [lerp(.030, .085, math.sin(math.pi * min(1, i / 10))) * (1 - .55 * (i / (len(pts) - 1)) ** 4) for i in range(len(pts))]), "F1E4FF" if form == 2 else "C08BFF", lean)
        pen.add(vm.tube(pts, .0055, 4), look["trim"], lean)


def suit(s, look, form):
    """Shirt front, vest, bow tie and the tailcoat."""
    b = s.b
    t = s.on("torso")
    chest = k.Skin([(.72, .150, .100), (.64, .182, .116), (.50, .180, .120), (.36, .160, .110), (.22, .148, .104)], 2.4)
    g, _ = chest.sheet([-24, -22, -15, -6], [24, 22, 15, 6], [.700, .600, .480, .360], .010, .010, 9)
    t.add(g, WHITE if form != 3 else "E6D4FF")
    g, _ = chest.sheet([-30, -32, -34, -30], [30, 32, 34, 30], [.440, .370, .290, .205], .016, .010, 9)
    t.add(g, look["vest"])
    for y in (.405, .335, .265):
        t.add(night.dome(.0135, .6, 10, 2), look["trim"], k.place(*chest.around(0, y, .024)))
    for y in (.655, .580, .505):
        t.add(night.dome(.0095, .6, 8, 2), look["dark"], k.place(*chest.around(0, y, .018)))
    for side in (1, -1):  # lapels
        pts = [chest.around(a * side, y, .020)[0] for a, y in ((26, .715), (38, .625), (30, .520), (22, .430))]
        n = [chest.around(a * side, y, .020)[1] for a, y in ((26, .715), (38, .625), (30, .520), (22, .430))]
        t.add(vm.ribbon(pts, n, .07, .014, [.050, .088, .070, .018]), look["lining"] if form == 1 else look["trim"])
        # The bow.
        t.add(k.shard([(side * x, y, z) for x, y in ((.008, .014), (.008, -.014), (.082, .038), (.088, 0), (.082, -.038)) for z in (-.012, .012)], .004), "8E48F0" if form == 1 else look["trim"], tr(0, .708, .134) @ rot(x=-14), flat=True)
    t.add(k.block(.030, .034, .032, .007), look["trim"] if form == 1 else WHITE, tr(0, .708, .138) @ rot(x=-14), flat=True)
    t.add(vm.moved(vm.torus(.095, .020, 24, 6), tr(0, .735, -.004) @ scl(1, 1, .92)), WHITE)
    # A rose for the audience, and a team light belt.
    if form == 1:
        for i in range(3):
            t.add(vm.moved(vm.torus(.024 - .007 * i, .0085, 10, 5), rot(x=90)), "C08BFF", k.place(*chest.around(46, .600, .030)) @ tr(0, 0, .006 * i))
    s.band("torso", (0, .185, 0), .160, (1, .72), thick=.020)
    if form < 3:
        # The tails: short in front, long and split behind.
        hem = lambda u: .62 * (1 - smoothstep(.10, .34, u) * smoothstep(.90, .66, u)) + .16 * math.exp(-((u - .5) / .035) ** 2)
        at, pen = night.skirt(s, .16, -.72, (.166, .124), (.255, .270), sky.fade(look["dark"], look["suit"], -.70, .05), look["lining"], look["trim"], a0=30, a1=330, folds=5, deep=.010, hem=hem, nv=9)
        if form == 2:  # brocade down the tails
            for i in range(10):
                u, v = (.30, .70)[i % 2] + .06 * math.sin(i * 2.1), .14 + .075 * i
                pen.add(sky.star(.026, .36, 4, .006, 1.3), "FFD673b", sky.pin(at, u, v), flat=True)
    # Epaulets for the second act; a high collar for all three.
    if form > 1:
        for arm, side in (("arm_l", 1), ("arm_r", -1)):
            a = s.on(arm)
            a.add(vm.deform(vm.ellipsoid(.112, .066, .108, 18, 10), lambda c: c), look["suit"], tr(.012 * side, .034, 0))
            for i in range(9):
                w = math.radians(lerp(-20, 200, i / 8))
                a.add(vm.lathe([(.0, 0), (.013, -.012), (.010, -.060), (.0, -.066)], 6), look["trim"], tr(math.sin(w) * .098 * side + .012 * side, .018, math.cos(w) * .098))
    for arm in ("arm_l", "arm_r"):  # shirt cuffs and links
        w = night.bones(b, arm)
        a = s.on(arm, weights=w[1])
        a.add(vm.lathe([(.056, -.470), (.070, -.478), (.074, -.540), (.066, -.548), (.050, -.540)], 18), WHITE)
        a.add(vm.moved(vm.torus(.066, .009, 18, 5), tr(0, -.468, 0)), look["trim"])
        s.band(arm, (0, -.300, 0), .064, thick=.011)


def cape(s, look, form):
    pen = s.on("_cape", weights=sky.follow(s.b, "_cape", "torso", -.95, -.2, .30), like="torso")
    # A tall collar round the back of the head, in every act.
    t = s.on("torso")
    g = []
    for i in range(17):
        a = math.radians(lerp(62, 298, i / 16))
        up = .5 - .5 * math.cos(math.radians(lerp(0, 360, i / 16)))
        g.append([(math.sin(a) * lerp(.135, .215, j / 4), .690 + (.150 + .055 * (1 - up)) * j / 4, math.cos(a) * lerp(.120, .185, j / 4) - .012) for j in range(5)])
    out, lining = k.shell(g, .012)
    t.add(out, look["dark"] if form == 1 else look["suit"])
    t.add(lining, look["lining"])
    t.add(vm.tube([Vector(c[-1]) for c in g], .0085, 5), look["trim"])
    if form == 1:
        at = sky.hang(100, 260, .705, -.62, (.200, .150), (.430, .400), 6, .024, lambda u: .05 * abs(math.sin(u * math.pi * 6)), .8)
        sky.cloth(pen, at, 44, 10, sky.fade(look["dark"], look["suit"], -.6, .5), look["lining"], look["trim"], sides=True)
        pen.add(sky.strip(at, .04, .96, .80, .830, 32), "team", ao=False)
        for i in range(9):
            pen.add(sky.star(.026 + .010 * (i % 2), .30, 4, .006), "B684FFb", sky.pin(at, .12 + .095 * i, .56 + .10 * math.sin(i * 2.2)), flat=True)
        return
    # Shoulders of cloth that fray, and below them only smoke.
    rag = lambda u: .40 * abs(math.sin(u * math.pi * 7)) + .18 * abs(math.sin(u * math.pi * 12 + 1))
    at = sky.hang(98, 262, .705, -.10 if form == 2 else .02, (.200, .150), (.360, .300), 6, .022, rag, .8)
    sky.cloth(pen, at, 60, 7, sky.fade("B684FF", look["suit"], -.10, .45), look["lining"], None)
    pen.add(sky.strip(at, .04, .96, .30, .335, 32), "team", ao=False)
    wisps = sky.hang(106, 254, .30, -.78 if form == 2 else -.60, (.280, .240), (.470, .450), 5, .030, None, .8)
    for i in range(6):  # see-through streamers inside the smoke
        u = (i + .5) / 6
        pts = [wisps(u + .035 * math.sin(j * 1.1 + i * 2), j / 9) for j in range(10)]
        n = [Vector((p.x, 0, p.z)).normalized() for p in pts]
        pen.add(vm.ribbon(pts, n, .1, .006, [.115 * (1 - (j / 9) ** 1.6) + .006 for j in range(10)]), "A565FFa", ao=False)


def cane(s, look, form):
    """Held by its knob, as a cane is."""
    pen = s.on("_cane")
    pen.add(vm.moved(vm.cylinder(.0125, .0125, .72, 10), tr(0, -.735, 0)), look["dark"] if form == 1 else "2A1250")
    pen.add(vm.moved(vm.cylinder(.0145, .0145, .070, 10), tr(0, -.740, 0)), WHITE)
    pen.add(vm.moved(vm.cylinder(.0155, .0155, .060, 10), tr(0, -.075, 0)), look["trim"])
    pen.add(vm.moved(vm.torus(.024, .007, 14, 5), tr(0, -.030, 0)), look["trim"])
    pen.add(vm.ellipsoid(.033, .033, .033, 14, 9), "D9B0FFg", ao=False)
    s.on("hand_l").add(vm.moved(k.fist(-1, .030), tr(0, -.040, .020) @ scl(.92, .92, .92)), WHITE)


def cards(s, form):
    pen = s.on("_cards")
    n = 7 if form == 2 else 10
    for i in range(n):
        a = 360 * i / n
        r, y = .44 if form == 2 else .46, .055 * math.sin(i * 2.4)
        card(pen, rot(y=a) @ tr(0, y, r) @ rot(z=20 * math.sin(i * 1.7), x=-10, y=16), .092, .134, "7B35D8" if i % 2 else "221040", "7B35D8", 1 + i % 3)


def condensed(s, look, form):
    """What shows only in Condensed Form: card armor and fans for blades."""
    t = s.on("_c_roots[1]")
    for side in (1, -1):
        card(t, tr(.090 * side, .545, .160) @ rot(y=20 * side, z=-10 * side, x=-8), .125, .180, "7B35D8" if side > 0 else "221040", "7B35D8", 1)
    fan(t, tr(0, .330, -.215) @ rot(y=180), 5, 110, .200, .125, .182)
    for i, side in ((3, 1), (4, -1)):
        a = s.on("_c_roots[%d]" % i)
        for j in range(3):
            card(a, tr((.078 + .016 * j) * side, .045 - .058 * j, 0) @ rot(z=-(24 + 12 * j) * side) @ rot(y=90 * side) @ rot(z=90), .105, .160, "7B35D8" if j % 2 else "221040", "7B35D8", 1 + j)
    for node, side in (("_blade_l", 1), ("_blade_r", -1)):
        pen = s.on(node)
        # Seven long cards spread along the forearm, a gold edge on each.
        for j in range(7):
            u = j / 6
            m = tr(.036 * side, .040 - .012 * j, -.004) @ rot(x=lerp(14, -40, u)) @ tr(0, -.360, 0) @ rot(y=90 * side) @ rot(y=(j - 3) * 3)
            card(pen, m @ tr(0, 0, .0045 * (j - 3)), .082, .220, "7B35D8" if j % 2 else "221040", "7B35D8", 1 + j % 3)
            pen.add(k.block(.084, .010, .010, .002), "E8CFFFg", m @ tr(0, -.112, .0045 * (j - 3)), flat=True, ao=False)
        pen.add(vm.moved(vm.cylinder(.026, .026, .030, 12), tr(.036 * side + .015, .030, 0) @ rot(z=90)), look["trim"])


def dove(pen, m, q=1.0):
    pen.add(vm.ellipsoid(.034, .034, .056, 12, 8), "FFFFFF", m @ scl(q, q, q))
    pen.add(vm.ellipsoid(.021, .021, .022, 10, 7), "FFFFFF", m @ scl(q, q, q) @ tr(0, .034, .046))
    pen.add(vm.lathe([(.007, 0), (.0, .020)], 5), "FFC45E", m @ scl(q, q, q) @ tr(0, .032, .064) @ rot(x=95))
    pen.add(sky.leaf(.080, .050, .006), "EDE4F8", m @ scl(q, q, q) @ tr(0, .0, -.042) @ rot(x=-100), flat=True)
    for side in (1, -1):
        pen.add(sky.leaf(.100, .044, .010), "EDE4F8", m @ scl(q, q, q) @ tr(.030 * side, .010, .030) @ rot(x=-102, y=-6 * side), flat=True)
        pen.add(vm.ellipsoid(.004, .004, .004, 6, 4), "15121D", m @ scl(q, q, q) @ tr(.016 * side, .040, .056))


def spirit(s, look):
    """The third form: a grin in the dark, and no legs to speak of."""
    b = s.b
    h = s.on("head")
    h.add(vm.ellipsoid(.150, .165, .148, 26, 18), sky.fade("241050", "7A3FD8", -.14, .17), tr(0, .010, -.005))
    h.add(vm.cylinder(.060, .070, .09, 14), look["dark"], tr(0, -.165, -.005))
    c, r = (0, .010, -.127), (.150, .165, .148)
    on = lambda x, y, q=.004: Vector((x, y, c[2] + r[2] * math.sqrt(max(0, 1 - (x / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2)) + q))
    grin = s.on("_grin")
    n = 18

    def lip(u, v):
        """The grin: wide, crooked, higher on one side."""
        return on(u * .134, -.052 + .088 * abs(u) ** 1.9 + .010 * u + lerp(-1, 1, v) * (.044 * (1 - abs(u) ** 2.4) + .0015), .006)
    bm = bmesh.new()
    g = [[bm.verts.new(lip(i / n * 2 - 1, j / 4)) for j in range(5)] for i in range(n + 1)]
    for a, q in zip(g, g[1:]):
        for j in range(4):
            bm.faces.new((a[j], q[j], q[j + 1], a[j + 1]))
    grin.add(bm, "FBEFFFg", ao=False)
    for i in range(1, 8):
        u = i / 4 - 1
        grin.add(vm.tube([lip(u, v / 3) + Vector((0, 0, .003)) for v in range(4)], .0036, 4), "241050n")
    grin.add(vm.tube([lip(i / n * 2 - 1, .5) + Vector((0, 0, .003)) for i in range(n + 1)], .0036, 4), "241050n")
    for side in (1, -1):
        p = on(.056 * side, .048, .004)
        grin.add(night.almond(.072, .040, .010, 8), "FBEFFFg", k.place(p, (.38 * side, .20, 1)) @ rot(z=24 * side), flat=True, ao=False)
        grin.add(night.almond(.012, .034, .008, 5), "241050", k.place(p + Vector((0, 0, .008)), (.38 * side, .20, 1)), flat=True)
        pts = curve([on(x * side, y, .008) for x, y in ((.006, -.008), (.040, -.014), (.082, .004), (.112, .030), (.098, .048))], 3)
        q = len(pts) - 1
        grin.add(vm.tube(pts, .01, 6, [lerp(.0125, .003, (i / q) ** 1.3) for i in range(q + 1)]), look["trim"])
        # A lick of itself on each side of the head.
        ear = curve([Vector(p) for p in ((.138 * side, .02, -.02), (.190 * side, .070, -.04), (.205 * side, .140, -.07), (.170 * side, .185, -.09))], 3)
        q = len(ear) - 1
        h.add(vm.tube(ear, .03, 8, [lerp(.044, .003, (i / q) ** .8) for i in range(q + 1)]), sky.fade("5A2CB0", "C08BFF", .02, .17))
    # The tail: three thin, see-through shells, twisted, with stars going down.
    w = s.on("_wisp")
    for j, (q, col) in enumerate(((1.0, "8A4BF0a"), (.72, "C08BFFa"))):
        rings = []
        for i in range(12):
            v = i / 11
            rad = q * lerp(.165, .0, v ** 1.25) * (1 + .55 * math.sin(math.pi * min(v * 1.6, 1)) * .5) + .003
            rings.append((.150 - .98 * v, rad, rad * .86, 2.0, .075 * math.sin(v * 5.2 + j) * v, -.13 * v * v + .05 * math.sin(v * 4.4) * v))
        w.add(vm.loft(rings, 22, cap0=0, cap1=0), col, ao=False)
    for i in range(14):
        v = i / 14
        a = i * 1.35
        rad = lerp(.190, .040, v)
        w.add(sky.star(.024 - .010 * v, .30, 4, .007), "FBEFFFg", tr(math.sin(a) * rad + .075 * math.sin(v * 5.2) * v, .080 - .84 * v, math.cos(a) * rad * .86 - .13 * v * v) @ rot(y=math.degrees(a)), flat=True, ao=False)
    # A gold chain and a sash where the coat gives out.
    s.band("hips", (0, .125, 0), .168, (1, .76), thick=.018)
    s.on("hips").add(vm.torus(.172, .010, 30, 5), look["trim"], tr(0, .098, 0) @ scl(1, 1, .78))
    rag = lambda u: .46 * abs(math.sin(u * math.pi * 6)) + .14 * abs(math.sin(u * math.pi * 11))
    at = sky.hang(-180, 180, .12, -.42, (.160, .122), (.290, .250), 8, .018, rag, 1.0)
    sky.cloth(s.on("_wisp"), at, 56, 6, sky.fade("B684FF", look["suit"], -.40, .06), look["lining"], None)
    for arm in ("arm_l", "arm_r"):
        w2 = night.bones(b, arm)
        at = sky.hang(-180, 180, -.10, -.500, (.066, .066), (.115, .115), 6, .010, lambda u: .30 * abs(math.sin(u * math.pi * 4)), 1.3)
        sky.cloth(s.on(arm, weights=vm.split(w2[0], w2[1], -.29, .05)), at, 26, 5, sky.fade("B684FF", look["suit"], -.50, -.16), look["lining"], None, thick=.009)


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    body(s, look, form)
    if form < 3:
        helmet(s, look, form)
    else:
        spirit(s, look)
    suit(s, look, form)
    cape(s, look, form)
    hat(s, look, form)
    cane(s, look, form)
    if form > 1:
        cards(s, form)
        dove(s.on("arm_l"), tr(.030, .130, .010) @ rot(y=-20), 1.25)
    if form == 3:
        dove(s.on("arm_r"), tr(-.030, .130, .010) @ rot(y=30), 1.1)
    condensed(s, look, form)
