"""Iron Tide (Flagship): Ferrite.

1, Harbor Statue: a rusted sea god from the harbor wall. A curled metal beard, a
sash of cast drapery, a ship's wheel on his back (_magnet), stone under his feet
and a gull on his shoulder (_gull, _gull_head).
2, Black Filings: a black tide climbs the rust. Filings stand up in spikes on his
legs, arms and shoulders (_tide_l, _tide_r), and a wave of them rises at his back
(_wave, _crest) round half a trident (_magnet).
3, Iron Sea Lord: liquid iron all through, a crown of tridents (_crown), a great
trident at his back (_magnet), and the wave behind him for a mantle.
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BLACK, SHEEN, TIP = "20253A", "7C93BE", "D2E2FA"
GOLD, GREEN = "E2AC48", "74A898"
LEGS, ARMS = list(range(83, 105)), list(range(105, 141))
RUST = hb.rust("A05E3A", "6FA294", "5A3020", 1.0, .45)


def iron(co):
    """Liquid iron: black with a cold sheen running over it in folds."""
    f = math.sin(co[1] * 16 + 2.2 * math.sin(co[0] * 9 + co[2] * 7)) * .5 + .5
    return sea.blend(sea.rgb(BLACK), sea.rgb(SHEEN), smoothstep(.45, 1.0, f) * .85)


def spike(p, n, ln, r, sides=4):
    """One spike in two pieces, (body, tip): each a cone on its own."""
    m = k.place(Vector(p), Vector(n)) @ rot(x=90)
    return (vm.moved(vm.lathe([(r, -.012), (r * .62, ln * .28), (r * .30, ln * .64)], sides, False, False), m),
            vm.moved(vm.lathe([(r * .30, ln * .64), (0, ln)], sides, False, False), m))


def spikes(pen, spots, tip=TIP):
    a, b = zip(*[spike(*q) for q in spots])
    pen.add(vm.merge(*a), BLACK + "m")
    pen.add(vm.merge(*b), tip + "m")


def coat_of(c, r, n, ln, thick, lean=(0, .5, 0), keep=None, seed=1):
    """Spikes all over an ellipsoid, longest where `lean` points."""
    out = []
    up = Vector(lean)
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996 + seed
        q = math.sqrt(1 - y * y)
        d = Vector((math.cos(a) * q, y, math.sin(a) * q))
        if keep and not keep(d):
            continue
        p = Vector(c) + Vector((d.x * r[0], d.y * r[1], d.z * r[2]))
        face = (Vector((d.x / r[0], d.y / r[1], d.z / r[2])).normalized() + up * .55).normalized()
        f = .60 + .55 * hb.noise(i, seed) + .35 * max(0.0, d.dot(up.normalized()) if up.length else 0)
        out.append((p, face, ln * f, thick * (.8 + .4 * hb.noise(i, seed + 1))))
    return out


def lit(s):
    """Team light that every form carries: the wrists and the backs of the shoulders."""
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        s.on(arm).add(vm.torus(.150, .016, 16, 5), "team", tr(.012 * q, -.585, 0))


def trident(pen, m, size, paint, edge, half=False):
    """A trident's head, points up, standing on the origin."""
    f = size
    pen.add(vm.moved(vm.lathe([(.026 * f, -.34 * f), (.026 * f, .02 * f), (.050 * f, .04 * f), (.050 * f, .075 * f), (.030 * f, .09 * f)], 8), m), edge)
    for x, top in ((0, .46), (.155, .38), (-.155, .38)):
        if half and x < 0:
            top = .20
        if x:
            pts = [(0, .09), (x * .7, .10), (x, .16), (x, top - .10)]
            pen.add(vm.tube(sea.smooth([Vector((a * f, b * f, 0)) for a, b in pts], 2), .02 * f, 6), paint, m)
        else:
            pen.add(vm.tube([Vector((0, .08 * f, 0)), Vector((0, (top - .10) * f, 0))], .021 * f, 6), paint, m)
        if half and x < 0:
            continue
        o = [(0, .105), (.040, -.030), (.014, -.012), (-.014, -.012), (-.040, -.030)]
        pen.add(k.plate([(a * f, b * f) for a, b in o][::-1], .030 * f, .007 * f), edge, m @ tr(x * f, (top - .085) * f, 0), flat=True)


# ------------------------------------------------------------------ 1, the harbor statue

def statue(s):
    def change(p):
        if isinstance(p["role"], str) and p["role"].startswith("hull") or p["color"] is not None and p["role"] == "rgb:FFFFFF+ink" and any("rock" in b or "cut" in b or "chest" in b for b in p["by"]):
            hb.repaint(RUST)(p)
        elif p["i"] in range(114, 123) or p["i"] in range(132, 141):
            hb.repaint(RUST)(p)
    s.body(drop=[36, 37, 42] + list(range(57, 65)) + list(range(66, 83)) + [90, 91, 92, 102, 103, 104, 150] + list(range(151, 176)) + list(range(178, 182)), change=change)
    t = s.on("torso")
    bronze = hb.rust("C08A4E", "7FB8A6", "6A4428", 1.4, .45)
    # Cast drapery: one sash over the left shoulder, folds and all.
    n = 15
    path = [(-.300, .06, .16), (-.17, .20, .255), (-.02, .36, .290), (.13, .52, .275), (.25, .70, .20), (.27, .84, .02), (.20, .74, -.22), (.06, .55, -.270), (-.10, .36, -.260), (-.26, .18, -.19), (-.345, .06, -.04)]
    line = sea.smooth([Vector(p) for p in path], 2)
    g = []
    for i, c in enumerate(line):
        d = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        out = Vector((c.x * .5, 0, c.z)) + Vector((0, .5, 0)) * smoothstep(.60, .85, c.y)
        out = (out - d * out.dot(d)).normalized()
        w = d.cross(out).normalized()
        row = []
        for j in range(9):
            u = j / 8 * 2 - 1
            row.append(c + w * u * .120 + out * (.012 + .016 * math.cos(u * 11)))
        g.append(row)
    a, b = k.shell(g, .016)
    t.add(vm.merge(a, b), bronze)
    # The clasp: a shell lit in the team's color.
    t.add(vm.moved(vm.lathe([(.070, 0), (.074, .012), (.050, .026), (.0, .030)], 12), rot(x=90)), bronze, tr(.245, .700, .235) @ rot(x=-24, y=24))
    t.add(vm.torus(.050, .010, 14, 4), "team", tr(.254, .712, .258) @ rot(x=-24, y=24) @ rot(x=90))
    t.add(k.block(.034, .22, .024, .004), "team", tr(-.085, .60, -.225) @ rot(x=-6), flat=True)
    lit(s)
    beard(s, bronze)
    wheel(s)
    # Kelp and barnacles to the tide line, and a piece of the plinth under each foot.
    for leg, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(leg)
        p.add(k.block(.330, .110, .400, .014), hb.rust("8D8F8C", "6F8C74", "4E564E", 1.5, .5), tr(.010 * q, -.862, .040), flat=True)
        for i, (x, z) in enumerate(((.13, .10), (-.11, .13), (.05, -.16))):
            bm, paint = sea.barnacle(.026 - .004 * i, 1.0, 5)
            sea.put(s, leg, bm, paint, local=tr(x * q, -.700 - .02 * i, z) @ k.place(Vector((0, 0, 0)), Vector((x * q, .1, z))) @ rot(x=90), ink=False)
        for i in range(4):
            a = 1.1 + i * 1.4
            base = Vector((math.cos(a) * .165, -.60, math.sin(a) * .175))
            pts = [base, base + Vector((.01, -.09, .012)), base + Vector((-.008, -.17, .004)), base + Vector((.010, -.235, .012))]
            p.add(vm.ribbon(pts, [Vector((base.x, 0, base.z)).normalized()] * 4, .045, .006, [.030, .048, .040, .012]), hb.fade("1F5A3E", "5FA85A", -.85, -.60))
    gull(s)


def beard(s, paint):
    """A sea god's beard, cast in curls, and a moustache over it."""
    p = s.on("_jaw")
    for i, (x, y, z, ln, bend) in enumerate(((0, -.09, .150, .30, .02), (.060, -.08, .140, .27, .05), (-.060, -.08, .140, .27, -.05), (.115, -.05, .105, .23, .06), (-.115, -.05, .105, .23, -.06), (.030, -.07, .165, .20, -.03), (-.030, -.07, .165, .20, .03))):
        pts = [(x, y, z), (x + bend * .5, y - ln * .35, z + .045), (x + bend * .2, y - ln * .70, z + .050), (x + bend, y - ln, z + .025), (x + bend * 1.5, y - ln * .93, z + .050)]
        line = sea.smooth([Vector(q) for q in pts], 2)
        p.add(vm.tube(line, .03, 6, [lerp(.040, .012, (j / (len(line) - 1)) ** 1.3) for j in range(len(line))]), paint)
    h = s.on("head")
    for q in (-1, 1):
        pts = [(.010 * q, .030, .205), (.070 * q, .012, .200), (.120 * q, -.020, .165), (.150 * q, .005, .130)]
        line = sea.smooth([Vector(v) for v in pts], 2)
        h.add(vm.tube(line, .02, 6, [.016, .026, .030, .028, .022, .014, .006]), paint)
    # A band of cast laurel, shells where the leaves would be.
    for i in range(11):
        a = math.radians(-125 + 25 * i)
        m = tr(math.sin(a) * .185, .185, math.cos(a) * .150 + .015) @ rot(y=math.degrees(a)) @ rot(x=-22)
        h.add(k.plate([(-.026, 0), (.026, 0), (.034, .042), (0, .072), (-.034, .042)], .020, .006), paint, m, flat=True)
    h.add(vm.moved(vm.torus(.183, .012, 20, 5), vm.scl(1, 1, .84)), "team", tr(0, .180, .014))


def wheel(s):
    """A ship's wheel off the harbor wall, where the magnet was."""
    p = s.on("_magnet")
    wood = hb.rust("8A5A34", "B08048", "4A2E1C", 1.5, .4)
    m = tr(0, .02, -.02) @ rot(x=90)
    p.add(vm.torus(.215, .026, 24, 6), wood, m)
    p.add(vm.torus(.215, .010, 24, 4), GOLD + "m", m @ tr(0, -.024, 0))
    p.add(vm.moved(vm.lathe([(.062, -.034), (.066, -.028), (.066, .028), (.0, .034)], 12), m), GOLD + "m")
    p.add(vm.torus(.044, .010, 14, 4), "team", m @ tr(0, -.036, 0))
    for i in range(8):
        a = rot(z=45 * i)
        p.add(vm.lathe([(.015, .05), (.020, .11), (.014, .19), (.016, .235), (.024, .275), (.021, .315), (.0, .330)], 6), wood, tr(0, .02, -.02) @ a)


def gull(s):
    g = s.on("_gull")
    white, grey = "FBFAF4", "9FB0BE"
    for q in (-1, 1):
        g.add(vm.tube([Vector((.022 * q, .055, .0)), Vector((.022 * q, .002, .006))], .006, 4), "F2A03A")
        g.add(k.plate([(-.016, 0), (.016, 0), (.020, .034), (-.020, .034)][::1], .008, .001), "F2A03A", tr(.022 * q, .004, .0) @ rot(x=90), flat=True)
        g.add(vm.ellipsoid(.016, .038, .092, 9, 6), grey, tr(.046 * q, .098, -.020) @ rot(x=-14, y=6 * q))
        g.add(vm.ellipsoid(.009, .014, .042, 6, 4), "2A3038", tr(.034 * q, .088, -.112) @ rot(x=-10))
    g.add(vm.ellipsoid(.052, .050, .092, 12, 8), white, tr(0, .095, .0) @ rot(x=-16))
    g.add(vm.tube([Vector((0, .105, .055)), Vector((0, .150, .075))], .030, 8, [.036, .028]), white)
    h = s.on("_gull_head")
    h.add(vm.ellipsoid(.034, .033, .038, 10, 7), white, tr(0, .010, .004))
    h.add(vm.tube([Vector((0, .008, .034)), Vector((0, .006, .070)), Vector((0, -.006, .088))], .01, 5, [.014, .010, .003]), "F2A03A")
    for q in (-1, 1):
        h.add(vm.ellipsoid(.004, .007, .007, 5, 4), "14161E", tr(.031 * q, .017, .016))


# ------------------------------------------------------------------ 2, the black filings

def tide_line(co):
    """How far the tide has come up his body: black below, rust above."""
    edge = .33 + .10 * math.sin(co[0] * 13 + 1) + .06 * math.sin(co[2] * 21 + co[0] * 31)
    return sea.blend(iron(co), RUST(co), smoothstep(edge - .03, edge + .03, co[1]))


def rising_tide(s):
    dark = set(LEGS) | {0, 1, 2} | set(range(105, 141))

    def change(p):
        if p["color"] is None and not str(p["role"]).startswith("hull"):
            return
        if p["i"] in dark and p["role"].startswith("rgb:FFFFFF"):
            hb.repaint(iron)(p)
        elif p["node"] == "torso" and (str(p["role"]).startswith("hull") or any("rock" in b for b in p["by"])):
            hb.repaint(tide_line)(p)
        elif any("rock" in b or "cut" in b or "chest" in b for b in p["by"]) and p["role"] == "rgb:FFFFFF+ink":
            hb.repaint(RUST)(p)
    s.body(drop=[42] + list(range(57, 65)) + list(range(66, 83)) + [90, 91, 92, 102, 103, 104] + list(range(151, 182)), change=change)
    lit(s)
    for leg, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(leg)
        spikes(p, coat_of((.01 * q, -.68, 0), (.165, .175, .175), 36, .105, .026, (0, .9, 0), lambda d: d.y > -.75, 3 + q)
               + coat_of((-.005 * q, -.26, 0), (.150, .170, .140), 26, .080, .022, (0, .9, 0), lambda d: d.x * q > -.3, 8 + q))
        p.add(vm.lathe([(.225, -.905), (.215, -.880), (.165, -.830), (.150, -.780)], 14), iron)
        spikes(p, [(Vector((math.cos(a) * .185, -.880, math.sin(a) * .190)), Vector((math.cos(a), .75, math.sin(a))), .085 + .03 * hb.noise(i, 5), .028) for i, a in enumerate([2 * math.pi * i / 11 for i in range(11)])])
        p.add(vm.torus(.168, .012, 16, 4), "team", tr(.012 * q, -.545, 0))
    for arm, hand, q in (("arm_l", "hand_l", 1), ("arm_r", "hand_r", -1)):
        spikes(s.on(arm), coat_of((.012 * q, -.45, 0), (.150, .125, .160), 38, .105, .025, (.5 * q, .8, 0), None, 12 + q))
        spikes(s.on(hand), [((.105 * q + 0, -.02 - .05 * i, -.06 + .05 * j), (q, .5, 0), .075, .020) for i in range(2) for j in range(3)])
    # Rags of it standing on both shoulders.
    for node, q in (("_tide_l", 1), ("_tide_r", -1)):
        spikes(s.on(node), coat_of((0, -.04, -.01), (.205, .165, .190), 54, .150, .034, (.35 * q, 1.0, 0), lambda d: d.y > .02 and d.x * q > -.55, 20 + q))
    spikes(s.on("torso"), [((x, .30 + .05 * math.sin(x * 13 + 1), .185 - .22 * abs(x) ** 1.5), (x * 1.5, 1.1, 1), .085 + .035 * hb.noise(i, 9), .024) for i, x in enumerate([lerp(-.27, .27, i / 10) for i in range(11)])])
    s.on("torso").add(k.block(.26, .024, .020, .003), "team", tr(0, .64, -.250), flat=True)
    wave(s, 2)
    # Half a trident has grown at his back.
    trident(s.on("_magnet"), tr(0, .06, -.03), .98, iron, SHEEN + "m", True)
    spikes(s.on("_magnet"), [((-.155 + .02 * j, .20 + .02 * j, -.03), (-.25 + .25 * j, 1, 0), .13, .022) for j in range(-1, 2)] + [((0, -.10 - .05 * i, -.03), (math.cos(i * 2.1), .7, math.sin(i * 2.1)), .10, .022) for i in range(5)])


def wave(s, form):
    """A wave at his back, its top curling over: a black sheet full of spikes."""
    b = s.b
    fold = .46
    w = vm.blend((vm.rigid(b.bone("_wave")), lambda co: 1 - smoothstep(fold - .07, fold + .07, co.y)), (vm.rigid(b.bone("_crest")), lambda co: smoothstep(fold - .07, fold + .07, co.y)))
    p = s.on("_wave", w)
    tall = 1.0 if form == 2 else 1.10
    wide = .30 if form == 2 else .36
    line = sea.smooth([Vector(v) for v in ((0, -.16, -.02), (0, .06, -.115), (0, .28, -.180), (0, .50, -.200), (0, .68, -.165), (0, .78, -.085), (0, .765, -.005))], 1)
    n = 12

    def at(u, t, lift=0.0):
        f = t * (len(line) - 1)
        i = min(int(f), len(line) - 2)
        c = line[i].lerp(line[i + 1], f - i)
        side = wide * (1 - .22 * t) * (1 + .10 * math.sin(t * 9))
        top = 1 - .17 * abs(u) ** 1.6 * t
        return Vector((u * side, c.y * tall * top, c.z + .085 * u * u * (1 - .4 * t) - lift + .010 * math.sin(u * 14 + t * 7)))
    g = [[at(i / n * 2 - 1, j / 9) for j in range(10)] for i in range(n + 1)]
    out, inside = k.shell(g, .022)
    p.add(vm.merge(out, inside), iron)
    rows = []
    for j in range(6):
        for i in range(8 if j % 2 else 7):
            u = (i + (.5 if j % 2 == 0 else 0)) / 7 * 1.8 - .9
            t = .10 + .135 * j
            c = at(u, t, .012)
            up = (at(u, min(t + .05, 1)) - at(u, t - .05)).normalized()
            back = Vector((u * .5, .1, -1)).normalized()
            rows.append((c, (back * .7 + up).normalized(), (.095 + .05 * hb.noise(i, j)) * (1.15 if form == 3 else 1), .024))
    # The crest breaks into its longest spikes.
    for i in range(11):
        u = i / 10 * 1.9 - .95
        c = at(u, .97)
        rows.append((c, Vector((u * .35, .30 + .35 * hb.noise(i, 7), 1)), .115 + .07 * hb.noise(i, 8), .028))
    spikes(p, rows)
    row = [at(i / 12 * 1.8 - .9, .50, .030) for i in range(13)]
    p.add(vm.tube(row, .011, 4), "team")


# ------------------------------------------------------------------ 3, the iron sea lord

def sea_lord(s):
    s.body(drop=list(range(0, 5)) + list(range(11, 29)) + list(range(36, 45)) + [45, 47, 48, 49, 50, 51, 53, 54, 55, 56] + list(range(57, 83)) + list(range(83, 141)) + list(range(141, 182)))
    h = s.on("hips")
    h.add(vm.loft([(.07, .270, .195, 2.3), (.0, .285, .205, 2.3), (-.10, .255, .190, 2.2), (-.20, .150, .130, 2.0)], 18), iron)
    h.add(vm.moved(vm.torus(.292, .022, 26, 6), vm.scl(1, 1, .74)), GOLD + "m", tr(0, .064, 0))
    h.add(vm.moved(vm.torus(.292, .018, 26, 6), vm.scl(1, 1, .74)), GOLD + "m", tr(0, -.006, 0))
    # A skirt of spikes hanging like weed.
    drip = [((math.sin(a) * .262, -.03, math.cos(a) * .185), (math.sin(a) * .5, -1, math.cos(a) * .5), .21 + .06 * hb.noise(i, 2), .036) for i, a in enumerate([2 * math.pi * i / 16 for i in range(16)])]
    spikes(h, drip)
    t = s.on("torso")
    t.add(vm.loft([(.02, .230, .165, 2.2), (.14, .262, .185, 2.3), (.30, .315, .210, 2.4), (.46, .350, .225, 2.5), (.60, .345, .215, 2.4), (.72, .260, .180, 2.2), (.80, .150, .130, 2.0)], 26), iron)
    # Plates of muscle that have only just set, and gold between them.
    for q in (-1, 1):
        t.add(vm.ellipsoid(.150, .105, .070, 14, 8), iron, tr(.150 * q, .560, .170) @ rot(z=-8 * q))
        for j in range(3):
            t.add(vm.ellipsoid(.088, .052, .045, 10, 6), iron, tr(.082 * q, .290 - .095 * j, .170 - .016 * j))
        t.add(vm.tube(sea.smooth([Vector((.02 * q, .70, .195)), Vector((.17 * q, .70, .215)), Vector((.31 * q, .58, .170)), Vector((.33 * q, .43, .150))], 2), .012, 5), GOLD + "m")
    t.add(vm.torus(.128, .016, 22, 5), GOLD + "m", tr(0, .430, .212) @ rot(x=86))
    t.add(vm.torus(.150, .009, 22, 4), "team", tr(0, .430, .206) @ rot(x=86))
    t.add(k.block(.030, .30, .022, .004), "team", tr(0, .40, -.236), flat=True)
    lit(s)
    limbs(s)
    face(s)
    wave(s, 3)
    trident(s.on("_magnet"), tr(0, .06, -.04), 1.12, GOLD + "m", "FFE2A0m")
    s.on("_magnet").add(vm.torus(.052, .012, 12, 4), "team", tr(0, .120, -.04))


def limbs(s):
    for leg, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(leg)
        p.add(vm.loft([(-.02, .120, .115, 2.1), (-.12, .160, .150, 2.2), (-.28, .145, .138, 2.2), (-.42, .100, .100, 2.0), (-.52, .125, .125, 2.1), (-.66, .165, .165, 2.1), (-.80, .135, .150, 2.1, 0, .010), (-.880, .165, .205, 2.2, 0, .030), (-.910, .175, .215, 2.2, 0, .035)], 18), iron)
        spikes(p, coat_of((.0, -.66, 0), (.150, .150, .150), 34, .115, .028, (.3 * q, .9, -.3), lambda d: d.z < .55, 31 + q) + [((math.sin(a) * .165, -.890, .035 + math.cos(a) * .200), (math.sin(a), .55, math.cos(a)), .090, .028) for a in [2 * math.pi * i / 9 for i in range(9)]])
        p.add(vm.torus(.112, .017, 16, 5), GOLD + "m", tr(0, -.455, 0))
        p.add(vm.torus(.126, .010, 16, 4), "team", tr(0, -.500, 0))
    for arm, hand, q in (("arm_l", "hand_l", 1), ("arm_r", "hand_r", -1)):
        p = s.on(arm)
        p.add(vm.loft([(.06, .070, .080, 2.0), (-.04, .125, .130, 2.1), (-.16, .122, .125, 2.1), (-.29, .088, .090, 2.0), (-.40, .135, .140, 2.1), (-.50, .140, .148, 2.1), (-.60, .100, .105, 2.0)], 16), iron)
        p.add(vm.lathe([(.108, -.545), (.156, -.555), (.156, -.625), (.110, -.635)], 16), GOLD + "m")
        spikes(p, coat_of((.0, -.44, 0), (.130, .110, .135), 26, .125, .027, (.7 * q, .8, -.3), lambda d: d.x * q > -.35, 41 + q))
        n = s.on(hand)
        n.add(vm.ellipsoid(.105, .090, .120, 14, 9), iron, tr(0, -.065, 0))
        for i in range(4):
            z = .085 - .055 * i
            x = -.045 * q
            n.add(vm.tube([Vector((.060 * q, -.090, z)), Vector((.050 * q, -.165, z)), Vector((x, -.185, z)), Vector((x - .035 * q, -.130, z))], .03, 7, [.034, .036, .034, .024]), iron)
        n.add(vm.tube([Vector((-.040 * q, -.020, .085)), Vector((-.075 * q, -.070, .140)), Vector((-.045 * q, -.120, .150))], .03, 7, [.036, .034, .022]), iron)
        d = s.on("_tide_l" if q > 0 else "_tide_r")
        d.add(vm.ellipsoid(.190, .165, .185, 18, 10), iron, tr(-.010 * q, -.045, 0))
        d.add(vm.moved(vm.torus(.186, .015, 22, 5), rot(z=-16 * q)), GOLD + "m", tr(.0, -.085, 0))
        spikes(d, coat_of((0, -.04, 0), (.180, .155, .175), 52, .165, .036, (.45 * q, 1.0, 0), lambda e: e.y > .05 and e.x * q > -.55, 51 + q))


def face(s):
    """A mask of still iron, two lit eyes, a beard of filings pulled to a point."""
    h = s.on("head")
    h.add(vm.loft([(-.02, .095, .100, 2.2, 0, .03), (.04, .150, .140, 2.3, 0, .02), (.12, .168, .155, 2.3, 0, .012), (.20, .150, .140, 2.2, 0, .005), (.27, .085, .085, 2.0)], 20), iron)
    for q in (-1, 1):
        h.add(k.plate([(-.050, .0), (.046, .016), (.052, .044), (-.044, .026)][::1], .050, .008), iron, tr(.074 * q, .125, .150) @ vm.scl(q, 1, 1) if q > 0 else tr(-.074, .125, .150) @ rot(z=0) @ rot(y=180), flat=True)
        h.add(k.plate([(-.036, -.010), (.030, .004), (.034, .018), (-.034, .010)] if q > 0 else [(-.030, .004), (.036, -.010), (.034, .010), (-.034, .018)], .030, .003), "FFC060g", tr(.068 * q, .098, .158) @ rot(y=14 * q), flat=True)
    h.add(k.plate([(-.016, .070), (.016, .070), (.030, -.010), (0, -.022), (-.030, -.010)][::-1], .050, .010), iron, tr(0, .060, .165) @ rot(x=-8), flat=True)
    j = s.on("_jaw")
    rows = []
    for i in range(30):
        u = hb.noise(i, 1) * 2 - 1
        d = hb.noise(i, 2)
        rows.append(((u * .125, -.02 - .05 * d + .03 * abs(u), .155 - .09 * u * u - .03 * d), (u * .45, -1, .42 - .2 * d), .15 + .08 * (1 - abs(u)), .027))
    spikes(j, rows)
    c = s.on("_crown")
    c.add(vm.moved(vm.lathe([(.168, .045), (.184, .052), (.186, .100), (.172, .108)], 22), vm.scl(1, 1, .94)), GOLD + "m", tr(0, 0, .010))
    c.add(vm.moved(vm.torus(.187, .010, 22, 4), vm.scl(1, 1, .94)), "team", tr(0, .077, .010))
    for i, (a, f) in enumerate(((0, .52), (58, .38), (-58, .38), (122, .32), (-122, .32))):
        r = math.radians(a)
        trident(c, tr(math.sin(r) * .178, .100, .010 + math.cos(r) * .166) @ rot(y=a) @ rot(x=12) @ tr(0, -.02, 0), f, GOLD + "m", "FFE2A0m")
    c.add(vm.ellipsoid(.026, .030, .016, 10, 6), "FFC060g", tr(0, .080, .190))


def build(b, form=1):
    s = Skin(b, __file__, form)
    (statue, rising_tide, sea_lord)[form - 1](s)
