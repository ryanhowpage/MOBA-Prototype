"""Late Show (Orbit): Wiretap hosts.

The head is a rounded walnut television with rabbit ears; the ring of its test
card turns on the glass (`_reel`). A loud checked suit with a wide tie covers
the cables, a reel of the show turns on the back (`_spool`), its power cord and
plug drag behind, and the clamp is a big stage microphone whose grille opens
(`_jaw_l`, `_jaw_r`).
"""

import math

import vm
from skinkit import Skin, turned
from skins import _sea_life as sea, _signals as sig, _sky as sky
from skins._wires import disc, ringed, tick
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, wiretap as w

WALNUT, WALNUT_LT, WALNUT_DK = "8A5230", "C08048", "5E3620"
CREAM, VIOLET, VIOLET_LT, ORANGE, BRASS, CHROME, DARK = "FFF1D2", "8E3FB8", "C98BE8", "F08A2C", "E8B452", "DDE2E6", "1C141C"
SUIT, SUIT_DK, LINING = "F09A3E", "CC6E22", "6E2F86"
LENS = "var:_lens_mat"
BARS = (CREAM, "F6B84A", "D79CF0", "F08A3C", "A450CC", "F9D69A", "6E2F86")


def grain(co):
    return sky.mix(WALNUT_DK, WALNUT_LT, .45 + .30 * math.sin(co[1] * 95 + 5 * math.sin(co[0] * 11)) + .22 * smoothstep(-.1, .2, co[1]))


def glass(x, y, lift=0.0):
    """On the bulging screen."""
    a, c = min(abs(x) / .186, 1), min(abs(y) / .142, 1)
    return Vector((x, y, .072 + .030 * (1 - a ** 2) * (1 - c ** 2) + lift))


def rounded(z0, z1, rx, ry, y=0.0, n=5, inset=.012, segs=36):
    """A rounded box facing +Z."""
    rings = [(z0, rx - inset, ry - inset, n, 0, -y), (z0 + inset, rx, ry, n, 0, -y), (z1 - inset, rx, ry, n, 0, -y), (z1, rx - inset, ry - inset, n, 0, -y)]
    bm = vm.loft([(a, b, c, d, e, f) for a, b, c, d, e, f in rings], segs, cap0=0, cap1=0)
    return vm.moved(bm, rot(x=90) @ vm.scl(1, 1, 1))


def pane(x0, x1, y0, y1, nx=2, ny=7, lift=.002):
    """A patch of the screen."""
    return k.shell([[glass(lerp(x0, x1, i / nx), lerp(y1, y0, j / ny), lift) for j in range(ny + 1)] for i in range(nx + 1)], .003)[0]


def television(s):
    pen = s.on("_dial")
    pen.add(rounded(-.150, .066, .232, .196, -.022), grain)
    pen.add(rounded(-.196, -.140, .176, .146, -.022), WALNUT_DK)
    for y in (-.080, -.045, -.010, .025, .060):
        pen.add(k.bar(.200, .013, .006), DARK + "n", tr(0, y, -.198))
    # Brass trim and team light run round the cabinet.
    for z, c, r in ((.052, BRASS + "m", .0075), (-.060, "team", .0105)):
        pts = []
        for i in range(49):
            g = 2 * math.pi * i / 48
            sn, cs = math.sin(g), math.cos(g)
            q = (abs(sn / .234) ** 5 + abs(cs / .198) ** 5) ** (-1 / 5)
            pts.append(Vector((sn * q, cs * q - .022, z)))
        pen.add(vm.tube(pts, r, 5), c)
    # The mask, the bars of a test picture, and a row of blocks under them.
    pen.add(rounded(.050, .076, .198, .154, 0, 4, .006), DARK, ao=False)
    n = len(BARS)
    for i, c in enumerate(BARS):
        x0, x1 = lerp(-.172, .172, i / n), lerp(-.172, .172, (i + 1) / n)
        cut = .020 if i in (0, n - 1) else 0
        pen.add(pane(x0, x1, -.072, .128 - cut), c + "bn", ao=False)
        pen.add(pane(x0, x1, -.126 + cut, -.080, 2, 2), (BARS[(i * 3 + 4) % n] if i % 2 == 0 else "3A1A48") + "bn", ao=False)
    for y in (.104, .080, .056, .032, .008, -.016, -.040, -.064):
        pen.add(vm.tube([glass(lerp(-.166, .166, i / 10), y, .0045) for i in range(11)], .0017, 3), "4A2230n", ao=False)
    # The eye behind the test card's ring.
    pen.add(vm.moved(vm.ellipsoid(.028, .014, .028, 18, 8), tr(0, 0, .112) @ rot(x=90)), LENS)
    r = s.on("_reel")
    r.add(disc(.072, .098, .106, 30), "2A1432", ao=False)
    r.add(ringed(.076, .106, .0072, 34, 5), CREAM + "bn", ao=False)
    r.add(ringed(.046, .108, .0048, 26, 4), LENS)
    for i in range(12):
        bm, m = tick(.060, 30 * i, .017 if i % 3 else .024, .0065, .109, .005)
        r.add(bm, (ORANGE if i % 3 == 0 else CREAM) + "bn", m, ao=False)
    # The chin: a grille and two knobs.
    for i in range(7):
        pen.add(k.bar(.006, .030, .008), BRASS + "mn", tr(-.150 + .017 * i, -.184, .066))
    for x in (.060, .128):
        pen.add(vm.moved(turned([(0, 0), (.025, 0), (.025, .012), (.018, .026), (0, .028)], 16), tr(x, -.184, .058) @ rot(x=90)), CREAM)
        pen.add(k.bar(.006, .030, .006), ORANGE + "n", tr(x, -.184, .087) @ rot(z=-30))
    # Rabbit ears.
    pen.add(vm.ellipsoid(.052, .034, .046, 16, 7), DARK, tr(0, .172, -.050))
    for q in (-1, 1):
        a, e = Vector((.018 * q, .185, -.050)), Vector((.200 * q, .385, -.075))
        pen.add(vm.tube([a, a.lerp(e, .5)], .0085, 6), CHROME + "m")
        pen.add(vm.tube([a.lerp(e, .48), e], .0060, 6), CHROME + "m")
        pen.add(vm.ellipsoid(.018, .018, .018, 10, 7), ORANGE, tr(*e))


def checks(pen, at, rows, cols, r=.0055, ao=True):
    """Crossed lines on a surface at(u, v): a check nobody can miss."""
    for i, v in enumerate(rows):
        pen.add(vm.tube([at(j / 26, v) for j in range(27)], r, 3), (CREAM if i % 2 else VIOLET) + "n", ao=ao)
    for i, u in enumerate(cols):
        pen.add(vm.tube([at(u, j / 7) for j in range(8)], r, 3), (CREAM if i % 2 else VIOLET) + "n", ao=ao)


def suit(s):
    pen = s.on("torso")
    body = w.BODY
    # Shirt front and the wide tie.
    pen.add(body.sheet([-24, -20, -12, -7], [24, 20, 12, 7], [.632, .55, .43, .30], .010, .008, 9)[0], CREAM)

    def lie(lift):
        def f(co):
            p, n = body.on(co.x, co.y, lift)
            return p + n * co.z
        return f
    tie = [(-.022, .585), (.022, .585), (.062, .345), (0, .285), (-.062, .345)]
    pen.add(vm.deform(k.plate(tie, .012, .003), lie(.032)), VIOLET)
    for y, wd in ((.530, .030), (.470, .044), (.410, .058), (.350, .066)):
        pen.add(vm.deform(k.plate([(-wd * .85, y - .020), (wd * .85, y + .004), (wd * .88, y + .022), (-wd * .82, y - .002)], .006, .001), lie(.041)), ORANGE + "n")
    pen.add(vm.ellipsoid(.034, .028, .022, 12, 7), VIOLET_LT, k.place(*body.on(0, .603, .024)))
    for q in (-1, 1):
        pen.add(k.plate([(0, 0), (.080 * q, .034), (.086 * q, .080), (.004 * q, .046)][::q], .012, .003), CREAM, tr(.006 * q, .590, .150) @ rot(x=-24, y=16 * q), flat=True)
    # The check on the jacket, from one front edge round the back to the other.
    at = lambda u, v: body.around(lerp(26 + 10 * (1 - v), 334 - 10 * (1 - v), u), lerp(.13, .60, v), .004)[0]
    checks(pen, at, (.06, .28, .50, .72, .93), [(i + .5) / 14 for i in range(14)])
    # One big button, and a flower in the lapel.
    p, n = body.on(.004, .185, .018)
    pen.add(vm.ellipsoid(.024, .024, .012, 14, 6), VIOLET, k.place(p, n))
    p, n = body.on(.122, .505, .040)
    m = k.place(p, n)
    for i in range(6):
        pen.add(vm.ellipsoid(.018, .018, .008, 8, 4), VIOLET_LT, m @ rot(z=60 * i) @ tr(0, .021, 0))
    pen.add(vm.ellipsoid(.014, .014, .012, 8, 5), "FFC24D", m @ tr(0, 0, .006))
    # The skirt of the jacket, cut away in front.
    thighs = (s.b.bone("leg_l", "thigh"), s.b.bone("leg_r", "thigh"))
    skirt = s.on("hips", w.coat_rule(s.b, thighs))
    cut = lambda u: .34 * (1 - smoothstep(0, .16, min(u, 1 - u)))
    f = sky.hang(14, 346, .130, -.270, (.182, .146), (.262, .240), 5, .010, cut, 1.0)
    sky.cloth(skirt, f, 30, 7, lambda co: sky.mix(SUIT_DK, SUIT, smoothstep(-.30, .0, co[1])), LINING, VIOLET, bead=.0075, sides=True)
    checks(skirt, lambda u, v: f(lerp(.02, .98, u), lerp(.04, .96, v), .004), (.18, .48, .76), [(i + .5) / 14 for i in range(14)])
    skirt.add(sky.strip(f, .03, .97, .870, .930, 28, .006, .008), "team", ao=False)
    for q in (-1, 1):
        m = sky.pin(f, .5 - .32 * q, .32, .010)
        skirt.add(k.plate(k.chamfered(.112, .042, .006), .012, .003), CREAM, m, flat=True)
    # Trousers and sleeves in the same check.
    for q, n in ((1, "l"), (-1, "r")):
        thigh, shin = s.b.leg("leg_" + n, -.45, -.84)
        pen = s.on("leg_" + n, vm.split(thigh, shin, -.45, .10))
        rings = [(.03, .070, .074), (-.10, .086, .088), (-.30, .078, .080), (-.45, .074, .076), (-.65, .074, .078), (-.800, .080, .086), (-.812, .072, .078)]
        pen.add(vm.loft([(a, b, c, 2.2) for a, b, c in rings], 18, cap0=.2, cap1=0), lambda co: sky.mix(SUIT_DK, SUIT, smoothstep(-.85, -.1, co[1])))
        tube = k.Skin(rings, 2.2)
        ln = lambda u, v, tube=tube: tube.around(360 * u, lerp(-.79, .0, v), .003)[0]
        checks(pen, ln, (.05, .23, .41, .59, .77, .95), [i / 6 for i in range(6)], .0048)
        arm = s.on("arm_" + n, vm.split(s.b.bone("arm_" + n), s.b.bone("_fore_" + n), -.30, .15))
        tube = k.Skin([(.05, .040, .046), (.01, .072, .078), (-.06, .0735, .078), (-.20, .069, .073), (-.30, .068, .072), (-.40, .066, .069), (-.52, .072, .075)], 2.1)
        ln = lambda u, v, tube=tube: tube.around(360 * u, lerp(-.42, .0, v), .003)[0]
        checks(arm, ln, (.06, .28, .50, .72, .94), [i / 6 for i in range(6)], .0048)


def show_reel(s):
    back = rot(y=180)
    b = s.on("_spool")
    b.add(disc(.206, -.006, .008, 34), CREAM, back, ao=False)
    b.add(vm.moved(vm.cylinder(.172, .172, .046, 28), back @ tr(0, 0, .008) @ rot(x=90)), "3A1A48", flat=True)
    b.add(disc(.206, .054, .068, 34), CREAM, back, ao=False)
    for i in range(5):
        m = back @ rot(z=72 * i) @ tr(0, .126, 0)
        b.add(disc(.046, .066, .070, 18), LINING, m, ao=False)
        b.add(ringed(.046, .069, .006, 18, 4), ORANGE, m)
    b.add(ringed(.196, .068, .0068, 34, 5), "team", back)
    b.add(vm.moved(turned([(0, 0), (.044, 0), (.044, .016), (.030, .028), (0, .030)], 16), back @ tr(0, 0, .066) @ rot(x=90)), ORANGE)
    # The power cord with its plug, and a shorter aerial lead.
    for i, (x, ln, c) in enumerate(((-.05, .66, DARK), (.07, .50, CREAM))):
        u, e = s.b.bone(f"_tails[{i}]"), s.b.bone(f"_tips[{i}]")
        pen = s.on(f"_tails[{i}]", lambda co, u=u, e=e: {u: 1 - smoothstep(-.22, -.42, co[1]), e: smoothstep(-.22, -.42, co[1])})
        line = sea.smooth([Vector(p) for p in ((0, .06, .02), (x * .3, -.12, -.06), (x, -.30, -.12), (x * .7, -ln, -.22))], 5)
        pen.add(vm.tube(line, .0115, 6), c)
        m = tr(*line[-1])
        pen.add(k.block(.050, .056, .030, .006, (.6, .8)), ORANGE, m, flat=True)
        for q in (-1, 1):
            pen.add(k.bar(.007, .036, .014), BRASS + "mn", m @ tr(.013 * q, -.044, 0))


def microphone(s):
    """A stage microphone; the grille opens down the middle."""
    c = s.on("_clamp")
    c.add(vm.moved(vm.lathe([(0, -.120), (.020, -.120), (.026, -.110), (.027, .040), (.040, .078), (.044, .092), (0, .092)], 18), rot(x=90)), DARK)
    c.add(vm.moved(vm.lathe([(.043, .084), (.055, .090), (.055, .108), (.043, .114)], 20, False, False), rot(x=90)), CHROME + "m")
    c.add(ringed(.056, .099, .0055, 22, 5), LENS)
    c.add(k.block(.020, .010, .036, .003), ORANGE, tr(0, .028, -.010))
    c.add(vm.ellipsoid(.034, .034, .040, 12, 8), VIOLET, tr(0, 0, .165))
    for q, n in ((1, "_jaw_l"), (-1, "_jaw_r")):
        pen = s.on(n)
        half = vm.moved(vm.lathe([(.046, -.008), (.064, .016), (.070, .046), (.066, .078), (.050, .104), (.026, .118), (0, .122)], 20), rot(x=90))
        ribs = [vm.moved(vm.torus(r, .0048, 22, 4), tr(0, 0, z) @ rot(x=90)) for r, z in ((.063, .012), (.071, .034), (.071, .056), (.066, .078), (.053, .100))]
        for bm, col in [(half, "8E969E")] + [(x, CHROME + "mn") for x in ribs]:
            vm.moved(bm, tr(-.012 * q, 0, 0))
            for v in bm.verts:
                x = v.co.x + .012 * q
                v.co.x = (max(x, .0015) if q > 0 else min(x, -.0015)) - .012 * q
            pen.add(bm, col)
        pen.add(k.bar(.008, .012, .110), CHROME + "mn", tr(-.012 * q + .070 * q, 0, .046))


def two_tone(p):
    if p["i"] in (12, 30):
        p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: sig.rgb(CREAM)
    if p["i"] in (177, 191):
        p["color"] = lambda co: sig.rgb(CREAM)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["skirt", "collar", 57, 65, 70, 74, 75, 76, 77, 78] + list(range(58, 64)) + list(range(0, 11)) + list(range(18, 29)) + list(range(90, 130)) + list(range(136, 164)) + list(range(192, 206)), change=two_tone)
    television(s)
    suit(s)
    show_reel(s)
    microphone(s)
    sig.trim(b)
