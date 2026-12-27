"""Three-Legged Race (Dock): Gemini.

Two track suits on one pair of legs, orange with the number 1 and violet with
the number 2, sweatbands on the helmets and a knotted scarf round the legs that
run together. The blade is a relay baton with an edge, the launcher a starting
pistol.
"""

import math

import vm
from skinkit import Skin
from skins._court import blend, sheet
from skins._duo import Put, SIDES, bend, bulb, hull, others, patch, stocking
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import gemini as gm, o6kit as k

ORANGE, VIOLET, WHITE, INK = "F07F1F", "7E4BC4", "FBF7EE", "2B2733"
SUIT = {-1: ORANGE, 1: VIOLET}
DEEP = {-1: "A94F12", 1: "4C2A80"}
SCARF, GOLD = "F4C63A", "EDB53Fm"


def number(put, m, one):
    """A race number on its bib: 1 or 2, made of bars."""
    z = .010
    if one:
        bars = [(.036, .140, .010, 0, 0), (.036, .052, -.014, .050, 38), (.096, .028, .010, -.070, 0)]
    else:
        bars = [(.080, .030, 0, .058, 0), (.032, .052, .034, .028, 0), (.034, .096, -.002, -.022, -42), (.100, .030, 0, -.066, 0), (.030, .030, -.036, .044, 0)]
    for w, h, x, y, a in bars:
        put(k.bar(w, h, .010), INK, m @ tr(x, y, z) @ rot(z=a))


def suits(s):
    put = Put(s, "torso")
    for side, q in SIDES:
        c, dark = SUIT[side], DEEP[side]
        o = tr(gm.LOBE * side, 0, 0)
        hull(s, side, c, 20)
        # White piping down the front and the outside, a zip, a rib at the waist.
        for d in (104, 118):
            g = [[gm.HULL.around((d + e) * side, y, .006)[0] for y in (.690, .580, .460, .340, .230)] for e in (-4, 4)]
            put(sheet(g, .008), WHITE, o)
        put(vm.loft([(.690, .160, .152, 2.4), (.735, .142, .136, 2.2), (.775, .128, .126, 2.0)], 16, cap0=None, cap1=None), dark, o)
        # The number, front and back.
        for deg in (4, 180):
            g = [[gm.HULL.around(deg * side + e, y, .016)[0] for y in (.345, .420, .490, .560)] for e in (-32, -21, -10, 0, 10, 21, 32)]
            put(sheet(g, .012), WHITE, o)
            for e in (-28, 28):
                for y in (.365, .540):
                    put(vm.ellipsoid(.009, .009, .009, 6, 4), "8D919Cm", o @ tr(*gm.HULL.around(deg * side + e, y, .020)[0]))
            p, n = gm.HULL.around(deg * side, .455, .016)
            number(put, o @ k.place(p, n), side < 0)
        # A stripe of light under each number.
        g = [[gm.HULL.around(a * side, y, .010)[0] for y in (.300, .322)] for a in range(-46, 151, 14)]
        put(sheet(g, .008), "var:_stripe_mat", o)
        # Terry sweatband round the helmet, with a white edge.
        head = Put(s, "_helm_" + q)
        bulb(s, q, WHITE, INK)
        for p0, r, paint in ((44, .021, c), (36.5, .0085, "FFFFFF"), (51.5, .0085, "FFFFFF")):
            ring = [gm.ball(y, p0 - 12 * smoothstep(40, 180, abs(y)), .007)[0] for y in range(-180, 180, 18)]
            head(vm.tube(ring + ring[:1], r, 6), paint)
        for e in (-1, 1):
            p, n = gm.ball(90 * e, 0, -.006)
            head(vm.moved(vm.cylinder(.042, .034, .024, 12, .005), rot(x=90)), dark, k.place(p, n))
        tail = [gm.ball(172, 30, .012)[0], gm.ball(176, 14, .050)[0], gm.ball(182, 0, .070)[0]]
        head(vm.tube(tail, .012, 5, [.008, .014, .016]), c)
        # Sleeves with three stripes and a wristband.
        arm = bend(s, "arm_" + q)
        arm(vm.loft([(.125, .040, .040, 2), (.105, .098, .098, 2.1), (.040, .124, .126, 2.2), (-.080, .108, .112, 2.2), (-.200, .098, .102, 2.2), (-.290, .088, .092, 2.2), (-.400, .096, .100, 2.2), (-.480, .084, .088, 2.2)], 16, cap0=.5, cap1=.4), c)
        for e in (-.030, 0, .030):
            rows = [(.060, .126), (-.080, .115), (-.200, .105), (-.290, .096), (-.400, .103), (-.470, .092)]
            g = [[Vector((side * r * math.cos((e + d) / .11), y, r * math.sin((e + d) / .11))) for y, r in rows] for d in (-.0075, .0075)]
            arm(sheet(g, .006), WHITE)
        arm(vm.band(-.520, -.462, .094, .098, 2.1, .022, 16), WHITE)
        arm(vm.band(-.498, -.484, .099, .103, 2.1, .018, 16), "var:_stripe_mat")
        # Trousers, stripes, and white running shoes.
        stocking(s, q, c, c, 16)
        leg = bend(s, "leg_" + q)
        for e in (-.028, .028):
            rows = [(-.02, .104), (-.180, .108), (-.330, .100), (-.440, .092), (-.580, .108), (-.700, .096), (-.780, .090)]
            g = [[Vector((side * r * math.cos((e + d) / .11), y, r * 1.06 * math.sin((e + d) / .11))) for y, r in rows] for d in (-.009, .009)]
            leg(sheet(g, .006), WHITE)
        leg(vm.band(-.800, -.765, .098, .106, 2.2, .020, 16), dark)
        for i in range(3):
            leg(k.bar(.080, .010, .012), c, tr(0, -.835 + .016 * i, .118 - .022 * i) @ rot(x=-40))
        leg(k.bar(.010, .040, .110), c, tr(side * .092, -.865, .030) @ rot(x=16))
    # The seam between the two, laced shut like a shoe.
    for i in range(6):
        y = .660 - .078 * i
        d = .150 + .040 * smoothstep(.70, .50, y) - .016 * smoothstep(.40, .20, y)
        put(vm.tube([(-.050, y - .014, d), (0, y, d + .006), (.050, y + .014, d)], .0095, 5), WHITE)
    put(vm.tube([(-.004, .690, -.120), (0, .600, -.165), (0, .420, -.180), (0, .240, -.160)], .016, 5), INK)


def scarf(s):
    """Round the shins of both, the knot between them."""
    for side, q in SIDES:
        leg = bend(s, "leg_" + q)
        for y, r in ((-.545, .118), (-.590, .122)):
            leg(vm.moved(vm.torus(r, .024, 18, 6), scl(1, 1, 1.05)), SCARF, tr(0, y, 0) @ rot(z=5 * side))
        for a in range(0, 360, 60):
            leg(k.bar(.012, .080, .008), WHITE, rot(y=a + 20) @ tr(0, -.567, .147))
    knot = bend(s, "leg_l")
    knot(vm.ellipsoid(.044, .040, .040, 10, 7), SCARF, tr(-.095, -.560, .100))
    for yaw, ln in ((-24, .22), (14, .18)):
        g = [[Vector((-.095 + w * u + math.sin(math.radians(yaw)) * ln * t, -.570 - ln * t * .92, .120 + .050 * t + .010 * math.sin(5 * t))) for t, w in ((0, .014), (.35, .030), (.7, .036), (1, .030))] for u in (-1, 0, 1)]
        knot(sheet(g, .010), SCARF)


def baton(s):
    put = Put(s, "_blade")
    fwd = rot(x=90)
    put(vm.lathe([(.030, -.260), (.036, -.252), (.036, .740), (.030, .750)], 14), WHITE, fwd)
    for z, w, c in ((-.200, .10, ORANGE), (.180, .06, ORANGE), (.420, .06, VIOLET), (.660, .06, ORANGE)):
        put(vm.lathe([(.0385, z - w / 2), (.0385, z + w / 2)], 14, False, False), c, fwd)
    lay = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for e in (-1, 1):  # the edge: a fin of steel on both sides, lit along its rim
        put(vm.slab([(e * .030, .150), (e * .062, .200), (e * .070, .640), (e * .030, .740)][::e], .014, .003, 1), "DDE2EAm", lay, flat_=True)
        put(vm.slab([(e * .058, .180), (e * .080, .230), (e * .084, .640), (0, .880), (0, .800), (e * .066, .640)][::e], .010, .002, 1), "var:_blade_mat", lay, flat_=True)
    put(vm.moved(vm.torus(.052, .013, 14, 5), fwd), GOLD, tr(0, 0, .128))


def pistol(s):
    put = Put(s, "_launcher")
    m, fwd = tr(0, .172, 0), rot(x=90)
    put(k.block(.058, .190, .070, .014), "8A5A34", tr(0, .020, -.010) @ rot(x=-8), flat_=True)
    put(k.block(.076, .100, .300, .016), "3A3F4Bm", m @ tr(0, -.004, -.060), flat_=True)
    # The cylinder, the hammer, a short fat barrel with a blast cone.
    put(vm.lathe([(.050, -.060), (.064, -.050), (.064, .060), (.050, .070)], 14), "8D94A3m", m @ tr(0, 0, .050) @ fwd)
    for i in range(6):
        put(vm.moved(k.bar(.016, .012, .100), rot(z=60 * i) @ tr(0, .063, 0)), "3A3F4Bm", m @ tr(0, 0, .055))
    put(k.block(.026, .060, .040, .006), GOLD, m @ tr(0, .066, -.200) @ rot(x=-32), flat_=True)
    put(vm.lathe([(.040, .180), (.040, .270), (.056, .285), (.076, .400), (.078, .412), (.058, .412), (.046, .330)], 16, False, False), "F07F1F", m @ fwd)
    for a in (0, 180):
        put(k.block(.014, .014, .130, .003), "3A3F4Bm", m @ rot(z=a) @ tr(0, .052, .215), flat_=True)
    for z in (.160, .205, .250):
        put(vm.moved(vm.torus(.046, .008, 12, 4), fwd), "var:_barrel_mat" if z == .205 else "8D94A3m", m @ tr(0, 0, z))
    put(vm.moved(vm.torus(.068, .012, 16, 5), fwd), "var:_barrel_mat", m @ tr(0, 0, .412))
    put(vm.moved(vm.torus(.036, .009, 12, 5), rot(y=90)), "3A3F4Bm", tr(0, .072, .066))
    # A little flag on the barrel: the race is on.
    put(vm.cylinder(.006, .006, .150, 6), WHITE, m @ tr(0, .050, .120))
    put(vm.slab([(0, 0), (.0, .070), (.110, .062), (.092, .034), (.110, .004)], .008, 0), "FFD23A", m @ tr(0, .125, .120) @ rot(y=90), flat_=True)


def build(b):
    s = Skin(b, __file__)
    keep = {13, 14, 16, 33, 34, 36, 51, 52, 56, 91, 92, 98, 104, 118, 130, 131, 137, 143, 157, 159, 176}
    s.body(drop=others(keep), change=repaint({
        13: DEEP[-1], 33: DEEP[1], 14: INK, 34: INK, 16: GOLD, 36: GOLD, 51: INK, 56: DEEP[1], 91: WHITE, 130: WHITE, 92: VIOLET, 131: ORANGE, 104: WHITE, 143: WHITE, 159: WHITE, 176: WHITE}))
    suits(s)
    scarf(s)
    # The team's light on the back of each shoulder, over the numbers.
    for side, _ in SIDES:
        p, n = gm.HULL.around(180, .612, .012)
        s.on("torso").add(k.block(.150, .030, .014, .004), "team", tr(gm.LOBE * side, 0, 0) @ k.place(p, n), flat=True)
    baton(s)
    pistol(s)
