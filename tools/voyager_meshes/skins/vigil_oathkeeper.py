"""Oathkeeper (Flagship): Vigil.

Form 1 is a squire with an iron cap, a linen tabard, a plank buckler and a plain
blade. In form 2 the oath glows across white plate, in a script of its own, with
one word on the blade. Form 3 is a winged paladin: a halo of writing, wings that
turn to light at the feathers' ends, and a sword of written light.
"""

import math

import vm
from skins import _writing as wr
from skins._court import Cloak, layered_cloak, legs, lame, sheet, slim
from skins._spirit import Put, fade, flat, ghost, repaint
from skinkit import Skin, turned
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.vigil import BODY, SHIN, THIGH

GOLD, OATH = "E2B24Cm", "FFDF8Ag"
LOOKS = {
    1: dict(plate="7A8186m", under="4E4A42", cloth="CDBE9B", shade="9C8B68", cape="66705C", lining="454C40", trim="8C7A58m", leather="6A4A31"),
    2: dict(plate="D3DAE2m", under="3A3547", cloth="EFE7D4", shade="C2B291", cape="54306C", lining="2C1A3C", trim=GOLD, leather="4A3040"),
    3: dict(plate="F6F1E4", under="5A4A3C", cloth="FFF9EA", shade="E6CF9A", cape="F7ECD0", lining="D9A948", trim="F0C25Am", leather="8A6A3A"),
}
HELM = k.Skin([(-.095, .120, .140), (-.040, .140, .163), (.040, .152, .175), (.150, .158, .178), (.225, .150, .168), (.262, .118, .132), (.280, .060, .068)], 2.3)
LEAN = rot(x=-35)


# ------------------------------------------------------------------ head

def helmet(s, form):
    look, put = LOOKS[form], Put(s, "head")
    dark = "15181C"
    put(HELM.mesh(24, cap0=.2, cap1=.2), dark if form > 1 else "2B2F33")
    for a0, a1 in ((-50, -10), (10, 50)):
        put(HELM.sheet(a0, a1, [.118, .092], .008, .010, 7)[0], "core")
    if form == 1:
        # An iron cap with a nose bar, over a coif of mail.
        cap = [(.176, .118), (.182, .128), (.170, .160), (.158, .220), (.118, .272), (.050, .302), (0, .306)]
        put(vm.moved(turned(cap, 22), scl(.96, 1, 1.08)), look["plate"])
        put(HELM.sheet(-180, 180, [.150, .126], .016, .020, 25)[0], "5C6266m")
        put(k.block(.030, .160, .018, .004), "5C6266m", tr(0, .070, .200) @ rot(x=4), flat_=True)
        for i in range(8):
            p, n = HELM.around(22 + 45 * i, .138, .020)
            put(vm.ellipsoid(.010, .010, .007, 6, 3), "A9AFB3m", k.place(p, n))
        for i, y in enumerate((.055, .022, -.011, -.044, -.077)):
            put(HELM.sheet(42, 318, [y + .015, y - .014], .012 + .004 * (i % 2), .012, 17)[0], "8B9094m" if i % 2 else "71777Bm")
        put(HELM.sheet(-44, 44, [.040, -.020, -.090], .010, .012, 9)[0], "71777Bm")
        put(vm.torus(1, .10, 24, 5), "71777Bm", tr(0, -.105, 0) @ scl(.190, .26, .185))
        s.band("head", (0, .122, 0), 1.0, (.184, .206), thick=.018)
        return
    plate = look["plate"]

    def shell(ys, lift, d0, d1, cols=18, paint=plate, beak=0.0):
        g = []
        for i in range(cols + 1):
            d = lerp(d0, d1, i / cols)
            nose = beak * max(0, math.cos(math.radians(d))) ** 5
            g.append([HELM.around(d, y, l)[0] + Vector((0, 0, nose)) for y, l in zip(ys, lift)])
        put(sheet(g, .016), paint)
    shell([.262, .210, .132], [.030, .030, .026], -180, 180, 26)
    put(vm.moved(vm.lathe([(.112, 0), (.090, .022), (.045, .040), (0, .046)], 18), scl(1.05, 1, 1.18)), plate, tr(0, .270, 0))
    shell([.140, .076], [.022, .022], 60, 300, 20)
    shell([.080, .010, -.050, -.100], [.026, .030, .022, .016], -180, 180, 26, beak=.036)
    # The brow band with the oath on it, and a cross-shaped guard over the face.
    put(HELM.sheet(-180, 180, [.182, .134], .034, .014, 27)[0], look["trim"])
    put(wr.line(wr.round_body(HELM, -100, 100, .158, .158, .040), 13, .042, 0), OATH)
    put(k.sweep([(0, .300, .080), (0, .235, .186), (0, .150, .214), (0, .060, .236), (0, -.030, .232), (0, -.095, .180)], (1, 0, 0), [[(w, -.012), (w * .5, .014), (-w * .5, .014), (-w, -.012)] for w in (.010, .016, .020, .018, .014, .008)]), look["trim"], flat_=True)
    for side in (-1, 1):
        for i in range(3):
            p, n = HELM.around(side * (24 + 13 * i), .000 - .010 * i, .034)
            put(k.bar(.010, .070 - .012 * i, .010), dark, k.place(p + Vector((0, 0, .036 * math.cos(math.radians(24 + 13 * i)) ** 5)), n), flat_=True)
        # A small wing at each temple.
        n = 3 if form == 2 else 5
        for i in range(n):
            ln = (.17 if form == 2 else .25) * (1 - .15 * i)
            m = tr(.176 * side, .130 - .030 * i, -.010 - .012 * i) @ rot(z=-side * (14 + 13 * i), x=-52 - 9 * i)
            put(vm.moved(feather(ln, .046, side), m @ scl(1, -1, 1)), look["trim"] if i % 2 else plate)
        put(vm.moved(vm.cylinder(.036, .030, .026, 12), rot(z=-90 * side)), look["trim"], tr(.170 * side, .105, -.010))
    s.band("head", (0, .200, 0), 1.0, (.186, .206), thick=.017)


def halo(s):
    """A thin gold hoop with the whole oath written round it."""
    put = Put(s, "_halo")
    for r, thick in ((.215, .007), (.318, .010)):
        put(vm.moved(vm.torus(r, thick, 40, 5), rot(x=90)), "FFE9ACg" if r > .3 else "F0C25Am")
    put(wr.line(wr.wheel(.266), 32, .066, 0, .010, stroke=.15), OATH)
    for i in range(12):
        a = 30 * i
        put(vm.moved(vm.lathe([(0, 0), (.012, .016), (0, .070 if i % 3 == 0 else .036)], 4), tr() @ rot(z=-a) @ tr(0, .326, 0)), "FFE9ACg", flat_=True)


# ------------------------------------------------------------------ body

def plates(s, form):
    look, b = LOOKS[form], s.b
    put, skirt = Put(s, "torso"), Put(s, "torso", legs(b))
    if form == 1:
        # Linen over mail, darned, with a leather belt and a coil of rope.
        out = BODY.sheet(-178, 178, [.70, .60, .46, .30, .17], .014, .014, 25)[0]
        put(out, fade(look["shade"], look["cloth"], .15, .50))
        put(BODY.sheet(-26, 26, [.690, .50, .30, .17], .024, .012, 9)[0], fade("8F7F9C", "A995B8", .2, .6))
        skirt(lame(-178, 178, (.262, .194, .16), (.325, .275, -.34), .016, 36, scallop=.010), fade(look["shade"], look["cloth"], -.35, .05))
        for d, y, r in ((52, .36, .040), (-62, .58, .034), (150, .40, .045)):
            p, n = BODY.around(d, y, .026)
            put(k.block(r * 2, r * 1.7, .008, .002), "A98B5C", k.place(p, n) @ rot(z=d), flat_=True)
        for i, y in enumerate((.770, .735, .700)):
            put(vm.torus(1, .10, 26, 5), "71777Bm" if i % 2 else "8B9094m", tr(0, y, 0) @ scl(.200 + .045 * i, .20, .175 + .018 * i))
        put(vm.ribbon(*zip(*[BODY.around(lerp(-40, 62, i / 8), lerp(.72, .20, i / 8), .034) for i in range(9)]), .050, .014), look["leather"])
        put(vm.ribbon(*zip(*[BODY.around(lerp(118, 220, i / 8), lerp(.20, .72, i / 8), .034) for i in range(9)]), .050, .014), look["leather"])
        put(vm.moved(vm.torus(.070, .018, 14, 6), rot(z=80)), "B79A62", tr(.290, .080, -.02))
        put(vm.rbox(.13, .12, .07, .3, 2), look["leather"], tr(-.24, .085, -.10) @ rot(y=-60))
    else:
        plate, trim = look["plate"], look["trim"]
        put(BODY.sheet(-86, 86, [.705, .62, .50, .38, .33], .032, .022, 19)[0], plate)
        put(BODY.sheet(94, 266, [.705, .62, .50, .38, .33], .028, .022, 17)[0], plate)
        for i, (y0, y1) in enumerate(((.335, .265), (.275, .205), (.215, .150))):
            put(BODY.sheet(-178, 178, [y0, y1], .028 - .003 * i, .018, 27)[0], fade(look["under"] if form == 2 else "D9BE84", look["cloth"], y1 - .05, y0))
        put(BODY.sheet(-86, 86, [.352, .328], .038, .018, 17)[0], trim)
        put(BODY.sheet(-70, 70, [.712, .692], .038, .018, 15)[0], trim)
        # The oath runs across the breast, line under line.
        rows = ((.628, 13, 46), (.545, 15, 56), (.462, 15, 54), (.390, 11, 40))
        for j, (y, n, a) in enumerate(rows if form == 3 else rows[:3]):
            put(wr.line(wr.round_body(BODY, -a, a, y, y, .040), n, .058, (0, 3, 5, 8)[j % 4], stroke=.16), OATH)
        # Skirt plates over the cloth, each with a line along its hem.
        skirt(lame(-178, 178, (.255, .186, .14), (.345, .300, -.40 if form == 2 else -.50), .014, 34), fade(look["shade"], look["cloth"], -.45, .05))
        for d0, d1 in ((24, 82), (-82, -24), (100, 166), (-166, -100)):
            for i in range(3):
                y = .13 - .085 * i
                skirt(lame(d0, d1, (.270 + .020 * i, .200 + .025 * i, y), (.296 + .020 * i, .228 + .025 * i, y - .100), .016, 6), plate)
            skirt(lame(d0, d1, (.318, .254, -.134), (.322, .258, -.152), .022, 6), trim)
        put(vm.moved(turned([(.88, -.06), (1.10, -.06), (1.02, .06), (.88, .065)], 24), scl(.225, 1, .195)), plate, tr(0, .755, 0))
        put(vm.torus(1, .055, 26, 5), trim, tr(0, .818, 0) @ scl(.202, .18, .175))
        if form == 3:
            # A sunburst on the breast.
            p, n = BODY.on(0, .660, .044)
            for i in range(9):
                put(vm.slab([(-.010, 0), (.010, 0), (0, .085 if i % 2 == 0 else .055)], .010, 0), trim, k.place(p, n) @ rot(z=-80 + 20 * i) @ tr(0, .024, 0), flat_=True)
            put(vm.ellipsoid(.030, .030, .016, 12, 6), OATH, k.place(p, n))
    s.band("torso", (0, .600 if form == 1 else .690, 0), 1.0, (.335, .222) if form == 1 else (.318, .205), thick=.015)
    put(vm.torus(1, .085, 28, 6), look["leather"], tr(0, .135, 0) @ scl(.272, .36, .200))
    put(k.block(.085, .070, .022, .006), look["trim"], tr(0, .135, .222), flat_=True)
    s.band("torso", (0, .178, 0), 1.0, (.268, .200), thick=.012)


def tabard(s, form):
    look, put = LOOKS[form], Put(s, "_tabard")
    long, half = {1: (.44, .12), 2: (.56, .13), 3: (.66, .14)}[form]

    def at(u, t, off=0.0):
        return Vector((u * half * (1 + .25 * t), -long * t * (1 - (.10 * abs(u) if form > 1 else 0)), .045 + .075 * t - .04 * u * u + .008 * math.sin(u * 6) * t + off))
    g = [[at(u / 3, t / 5) for t in range(6)] for u in range(-3, 4)]
    if form == 1:
        return put(sheet(g, .012), fade("8F7F9C", "A995B8", -long, 0))
    put(sheet(g, .012), fade(look["shade"], look["cloth"], -long, -.05))
    put(vm.tube([c[-1] for c in g], .010, 5), look["trim"])
    for side in (-1, 1):
        put(vm.tube([at(side, t / 5, .003) for t in range(6)], .007, 4), look["trim"])
    for j in range(3 if form == 2 else 5):
        t = .20 + (.70 / (3 if form == 2 else 5)) * j
        put(wr.line(lambda q: tr(*at(lerp(-.78, .78, q), t, .010)) @ rot(x=-8), 6, .058, (0, 2, 3, 4, 10)[j % 5], stroke=.16), OATH)


def cape(s, form):
    look, b = LOOKS[form], s.b
    if form == 1:
        c = Cloak(top=.72, length=.72, w0=.25, w1=.30, back=.235, sweep=.10, wrap=.11, folds=3, deep=.020)
    elif form == 2:
        c = Cloak(top=.73, length=1.18, w0=.26, w1=.38, back=.245, sweep=.16, wrap=.12, folds=3, deep=.024)
    else:
        c = Cloak(top=.73, length=1.48, w0=.26, w1=.46, back=.245, sweep=.22, wrap=.12, folds=4, deep=.024, hem=lambda u: 1 - .10 * abs(u) ** 2)
    put = Put(s, "_cape", layered_cloak(b, "_cape", .43), like="torso")
    out, lining = c.cloth(22 if form < 3 else 26, 8)
    put(out, fade(look["lining"], look["cape"], -.7, .5) if form < 3 else fade("E0B35A", look["cape"], -.75, -.1))
    put(lining, look["lining"])
    # Keep the band below the wings during the sword swing.
    t0, t1 = {1: (.30, .350), 2: (.16, .195), 3: (.38, .415)}[form]
    put(c.strip(t0, t1), "team")
    put(vm.tube([(-.24, .705, -.17), (-.13, .755, -.215), (.13, .755, -.215), (.24, .705, -.17)], .028, 7), look["cape"])
    if form > 1:
        put(vm.tube(c.edge(1, 24), .011, 5), look["trim"])

        def lay(t):
            def at(q):
                u = lerp(.80, -.80, q)
                p, r = c.at(u, t, .018, True), c.at(u - .02, t, .018, True)
                x = (r - p).normalized()
                z = x.cross(Vector((0, 1, 0))).normalized()
                y = z.cross(x)
                return tr(*p) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
            return at
        for j, t in enumerate((.84, .92) if form == 2 else (.64, .73, .82, .91)):
            put(wr.line(lay(t), 18 if form == 2 else 20, .066, (0, 4, 8, 0)[j % 4], stroke=.16), OATH if form == 2 else "C47F1Cn")


def limbs(s, form):
    look = LOOKS[form]
    plate, trim = look["plate"], look["trim"]
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        put = Put(s, name)
        if form == 1:
            for y in (-.60, -.68, -.76):
                put(SHIN.sheet(-178, 178, [y + .022, y - .022], .012, .014, 15)[0], "8A7450")
            put(vm.sphere_patch(.090, -75, 75, -50, 50, 8, 6, center=(0, -.48, .040)), plate)
        else:
            put(THIGH.sheet(-100, 100, [-.12, -.26, -.40], .014, .020, 9)[0], plate)
            put(SHIN.sheet(-178, 178, [-.56, -.70, -.88], .014, .018, 14)[0], plate)
            put(vm.sphere_patch(.104, -80, 80, -55, 55, 8, 6, center=(0, -.48, .040)), trim if form == 3 else plate)
            for y in (-.57, -.86):
                put(SHIN.sheet(-178, 178, [y, y - .022], .022, .018, 14)[0], trim)
            for j in range(2):
                put(wr.line(wr.round_body(SHIN, -44, 44, -.67 - .09 * j, -.67 - .09 * j, .022), 5, .052, 2 + j, stroke=.16), OATH)
            fan = [(0, -.05), (.06, -.04), (.10, .02), (.12, .10), (.05, .06), (0, .05)]
            put(k.plate(fan if side > 0 else [(-x, y) for x, y in fan][::-1], .014, .003), trim, tr(.095 * side, -.48, .0) @ rot(y=80 * side), flat_=True)
    # Left arm: one round shoulder piece and a bracer; the right one is whole again.
    left, right = Put(s, "arm_l"), Put(s, "arm_r")
    right(vm.loft([(.06, .070, .075, 2.2), (-.06, .084, .088, 2.2), (-.20, .076, .080, 2.2), (-.32, .064, .068, 2.2), (-.44, .064, .068, 2.2), (-.58, .056, .060, 2.2)], 14, cap0=.5, cap1=0), look["cloth"] if form == 1 else look["under"])
    cuff = k.Skin([(-.36, .080, .084), (-.55, .066, .070)], 2.2)
    for put, side in ((left, 1), (right, -1)):
        if form == 1:
            put(cuff.sheet(-178, 178, [-.38, -.46, -.55], .012, .016, 14)[0], look["leather"])
            for y in (-.395, -.465, -.535):
                put(cuff.sheet(-178, 178, [y + .008, y - .008], .018, .014, 14)[0], "3E2A1B")
        else:
            put(cuff.sheet(-178, 178, [-.33, -.37, -.55], .016, .018, 14)[0], plate)
            put(cuff.sheet(-178, 178, [-.335, -.358], .025, .018, 14)[0], trim)
            put(wr.line(wr.round_body(cuff, side * 90 - 60, side * 90 + 60, -.45, -.45, .022), 5, .056, 2, stroke=.16), OATH)
        n = {1: 1, 2: 3, 3: 4}[form]
        tilt = tr(.030 * side, .060, 0) @ rot(z=-12 * side)
        for i in range(n):
            r = .165 + .012 * i
            put(vm.moved(turned([(0, .085 - .036 * i), (r * .6, .072 - .036 * i), (r * .92, .030 - .040 * i), (r * 1.06, -.040 - .042 * i), (r * .98, -.040 - .042 * i), (r * .80, .020 - .040 * i), (0, .060 - .036 * i)], 20), scl(.80, 1, 1.02)), (trim if form == 3 and i % 2 else plate) if form > 1 or side < 0 else look["leather"], tilt)
        low = -.052 - .042 * (n - 1)
        r = (.165 + .012 * (n - 1)) * 1.06
        put(vm.torus(1, .06, 24, 5), "team", tilt @ tr(0, low, 0) @ scl(.80 * r, .16, 1.02 * r))
        if form > 1:
            put(vm.torus(1, .05, 24, 5), trim, tilt @ tr(0, low + .026, 0) @ scl(.81 * r, .18, 1.03 * r))
    # The right hand, a glove closed round the hilt.
    hand = Put(s, "hand_r")
    hand(vm.moved(k.fist(1, .026), scl(1.30, 1.22, 1.22)), look["leather"] if form == 1 else look["under"], tr(0, -.010, 0) @ rot(x=55))
    hand(vm.loft([(.105, .074, .078, 2.2), (.045, .064, .068, 2.2), (.020, .056, .060, 2.2)], 12, cap0=0, cap1=0), plate)


# ------------------------------------------------------------------ sword and shield

def sword(s, form):
    look, put = LOOKS[form], Put(s, "_sword")
    put.pen.place = LEAN
    grip = {1: "5A3D28", 2: "3B2550", 3: "FFF4D6"}[form]
    put(vm.lathe([(.022, -.130), (.026, -.02), (.022, .110)], 10), grip)
    for i in range(6):
        put(vm.torus(.026, .006, 9, 4), "3A281A" if form == 1 else look["trim"], tr(0, -.105 + .040 * i, 0))
    metal = "8A9195m" if form == 1 else look["trim"]
    if form == 1:
        put(vm.ellipsoid(.034, .030, .034, 10, 6), metal, tr(0, .135, 0))
        put(k.block(.250, .034, .038, .008), metal, tr(0, -.150, 0), flat_=True)
        edge = [(-.036, -.16), (-.030, -.92), (0, -1.04), (.030, -.92), (.036, -.16)]
        put(vm.slab(edge, .022, .009, 1), "B4BABFm", flat_=True)
        for z in (-1, 1):
            put(k.block(.014, .60, .005, .001), "7A8186m", tr(0, -.48, .012 * z), flat_=True)
        return
    put(vm.moved(vm.cylinder(.046, .046, .030, 14, .006), rot(x=90)), metal, tr(0, .140, -.015))
    put(vm.ellipsoid(.024, .024, .026, 10, 6), OATH, tr(0, .140, 0))
    # A guard of two short wings.
    for side in (-1, 1):
        for i in range(3):
            put(vm.moved(feather(.20 - .035 * i, .050, side, .012), tr(.020 * side, -.140 - .014 * i, 0) @ rot(z=side * (98 - 13 * i))), metal if i % 2 == 0 else (look["plate"]))
    put(k.block(.080, .070, .054, .012), metal, tr(0, -.145, 0), flat_=True)
    if form == 2:
        edge = [(-.050, -.17), (-.058, -.30), (-.046, -.98), (0, -1.14), (.046, -.98), (.058, -.30), (.050, -.17)]
        put(vm.slab(edge, .026, .011, 1), "EEF2F6m", flat_=True)
        for z in (-1, 1):
            put(k.block(.050, .66, .005, .001), "C9B27A", tr(0, -.55, .012 * z), flat_=True)
            for i in range(5):  # the word
                put(wr.letter("STAND"[i], .100, stroke=.13), OATH, tr(0, -.285 - .130 * i, .0165 * z) @ rot(y=0 if z > 0 else 180))
        return
    # Written light: a blade you can see through, made of its own letters.
    edge = [(-.050, -.17), (-.074, -.32), (-.058, -1.00), (0, -1.20), (.058, -1.00), (.074, -.32), (.050, -.17)]
    put.spirit(vm.slab(edge, .024, .010, 1), ghost(1, .25))
    rim = [Vector((x, y, 0)) for x, y in edge]
    put(vm.tube(rim, .0085, 5), "FFF1C4g")
    put(k.block(.016, .86, .016, .004), "FFF7DEg", tr(0, -.60, 0), flat_=True)
    for side in (-1, 1):
        for z in (-1, 1):
            put(wr.line(lambda t: tr(side * lerp(.036, .030, t), lerp(-.22, -1.03, t), .013 * z) @ rot(y=0 if z > 0 else 180), 10, .062, 0 if side > 0 else 4, stroke=.16), OATH)


def shield(s, form):
    look, put = LOOKS[form], Put(s, "_shield")
    put.pen.place = tr(.110, .030, .045) @ rot(y=68)
    r = {1: .235, 2: .285, 3: .300}[form]
    dish = lambda q: .050 * (1 - (q / r) ** 2)
    disc = vm.moved(turned([(0, dish(0)), (r * .5, dish(r * .5)), (r * .97, dish(r * .97)), (r * .97, -.016), (r * .5, dish(r * .5) - .020), (0, dish(0) - .020)], 26), rot(x=90))
    if form == 1:
        def plank(co):
            i = math.floor((co.x + .4) / .078)
            return flat(("9A7347", "86623B", "A67F52", "7D5A36")[i % 4])(co)
        put(disc, plank)
        put(vm.moved(vm.torus(r, .016, 28, 6), rot(x=90)), look["plate"])
        put(vm.moved(turned([(.085, .040), (.080, .052), (.056, .080), (.030, .094), (0, .098)], 14), rot(x=90)), look["plate"])
        for i in range(8):
            a = math.pi * i / 4
            put(vm.ellipsoid(.010, .010, .008, 6, 3), "A9AFB3m", tr(.195 * math.cos(a), .195 * math.sin(a), .020))
        put(vm.moved(vm.torus(.140, .010, 26, 5), rot(x=90)), "team", tr(0, 0, .036))
        put(k.block(.300, .040, .024, .006), look["leather"], tr(0, .09, -.030), flat_=True)
        return
    put(disc, look["plate"])
    put(vm.moved(vm.torus(r, .017, 32, 6), rot(x=90)), look["trim"])
    put(vm.moved(vm.torus(r * .56, .009, 28, 5), rot(x=90)), look["trim"], tr(0, 0, .038))
    put(wr.line(wr.wheel(r * .78, z=.030), 20, .066, 0, stroke=.16), OATH)
    put(vm.moved(vm.torus(r * .46, .010, 28, 5), rot(x=90)), "team", tr(0, 0, .044))
    for i in range(8):
        big = .125 if i % 2 == 0 else .085
        put(vm.slab([(-.020, 0), (.020, 0), (0, big)], .014, .003, 1), look["trim"], rot(z=45 * i) @ tr(0, .020, .056), flat_=True)
    put(vm.ellipsoid(.040, .040, .020, 12, 6), OATH, tr(0, 0, .058))
    put(k.block(.300, .040, .024, .006), look["leather"], tr(0, .09, -.030), flat_=True)
    if form == 3:
        for i in range(8):
            put(vm.moved(vm.lathe([(0, 0), (.016, .014), (0, .085)], 4), rot(z=45 * i) @ tr(0, r + .010, 0)), "FFE9ACg", flat_=True)


# ------------------------------------------------------------------ wings and loose lines

def feather(long, wide, side=1, thick=.008, rows=5, bend=.10):
    """One feather down -Y from the origin, leaning to `side`."""
    g = []
    for u in (-1, 0, 1):
        col = []
        for j in range(rows + 1):
            t = j / rows
            w = wide * (.35 + .65 * smoothstep(0, .35, t)) * math.sqrt(max(0.0, 1 - max(0.0, (t - .62) / .40) ** 2))
            col.append(Vector((u * w / 2 + side * bend * long * t * t, -long * t, -.10 * long * t * t + .012 * (1 - abs(u)))))
        g.append(col)
    return sheet(g, thick)


def wing(s, side):
    """At rest she carries them half folded: up from the shoulder blade to the
    wrist, the long feathers falling behind her arms."""
    root = Put(s, "_wing_l" if side > 0 else "_wing_r")
    tip = Put(s, "_wing_tip_l" if side > 0 else "_wing_tip_r")
    wrist = Vector((.30, .36, -.10))
    white, gold = "FFFBF0", "F0C25Am"
    flip = lambda p: Vector((p[0] * side, p[1], p[2]))
    arm = [flip(p) for p in ((0, 0, 0), (.10, .15, -.050), (.20, .29, -.085), wrist)]
    root(vm.tube(arm, .03, 8, [.034, .036, .032, .030]), gold)

    def bone(t):
        q = t * 3
        i = min(int(q), 2)
        return arm[i].lerp(arm[i + 1], q - i)
    # Long feathers of the inner wing, white at the root and light at the end.
    for i in range(7):
        t = .16 + .80 * i / 6
        ln = lerp(.40, .74, t)
        m = tr(*(bone(t) + Vector((0, 0, -.022 - .004 * (i % 2))))) @ rot(z=side * lerp(4, 15, t), x=6)
        root.spirit(feather(ln, .105, side), ghost(1, .55, -ln * 1.05, -ln * .55), m)
        root(feather(ln * .52, .095, side, .010, 4), fade("FFE3A0", white, -ln * .5, -ln * .2), m @ tr(0, 0, .010))
    for i in range(7):
        t = .08 + .88 * i / 6
        root(feather(.20, .085, side, .010, 3), white if i % 2 else "F6E6C0", tr(*(bone(t) + Vector((0, .018, .014)))) @ rot(z=side * lerp(0, 16, t), x=8))
    # The hand: long primaries fanned out from the wrist.
    tip(vm.tube([flip(p) for p in ((0, 0, 0), (.075, .035, -.02), (.155, .010, -.045), (.205, -.050, -.06))], .02, 7, [.030, .028, .022, .010]), gold)
    for i in range(8):
        t = i / 7
        at = flip((lerp(.0, .20, t), lerp(.0, -.045, t) + .030 * math.sin(math.pi * t), lerp(0, -.055, t) - .020))
        ln = lerp(.80, .52, abs(t - .35) / .65)
        m = tr(*at) @ rot(z=side * lerp(17, 54, t), x=8)
        tip.spirit(feather(ln, .100, side), ghost(1, .65, -ln * 1.05, -ln * .55), m)
        tip(feather(ln * .50, .090, side, .010, 4), fade("FFE3A0", white, -ln * .5, -ln * .2), m @ tr(0, 0, .010))
    for i in range(5):
        t = i / 4
        tip(feather(.17, .080, side, .010, 3), white if i % 2 else "F6E6C0", tr(*flip((lerp(.01, .17, t), lerp(.02, .0, t) + .02 * math.sin(math.pi * t), -.005))) @ rot(z=side * lerp(17, 50, t), x=10))
    # A strip of team light along the front of the wing.
    root(vm.tube([p + Vector((0, .012, .030)) for p in arm], .010, 5), "team")


def loose(s, form):
    """Lines of the oath that never quite settle: short bands that turn round her."""
    for name, r, y, spans, tilt in (("_lines_a", .47, .30, ((-20, 70), (160, 250)), 9), ("_lines_b", .52, .02, ((60, 140), (240, 320)), -8)):
        put = Put(s, name)
        for i, (a, c) in enumerate(spans):
            put(wr.line(lambda t, a=a, c=c: rot(x=tilt) @ wr.ring(r, a, c, 0)(t), 10, .072, (0, 2, 6, 8)[i % 4], .008, stroke=.15), OATH)
            if form == 3:
                put(vm.tube([rot(x=tilt) @ wr.ring(r, a, c, -.042)(q / 8) @ Vector((0, 0, 0)) for q in range(9)], .0045, 4), "FFE9ACg")


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    keep = {0, 1, 63, 124, 134, 135, 137, 139, 149, 150, 152, 154, 157, 167, 169, 203, 204, 205, 207}
    s.body(drop=[i for i in range(268) if i not in keep], change=repaint({
        (0, 1): "7C756A" if form == 1 else look["under"], 63: look["leather"], (124, 124): "6D6253" if form == 1 else look["under"], 139: "6D6253" if form == 1 else look["under"],
        134: look["leather"] if form == 1 else look["plate"], 149: look["leather"] if form == 1 else look["plate"], (135, 135): "2A211A", 150: "2A211A",
        137: "3E2A1B" if form == 1 else look["trim"], 152: "3E2A1B" if form == 1 else look["trim"],
        154: look["cloth"] if form == 1 else look["under"], 157: look["leather"], (167, 169): look["leather"] if form == 1 else look["under"],
        203: "2A211A", (204, 205): "7A8186m", 207: look["cloth"] if form == 1 else look["under"]}))
    helmet(s, form)
    plates(s, form)
    tabard(s, form)
    cape(s, form)
    limbs(s, form)
    sword(s, form)
    shield(s, form)
    if form > 1:
        loose(s, form)
    if form == 3:
        halo(s)
        wing(s, 1)
        wing(s, -1)
        slim(b, .74, 160, ("var:", "glow", "team"))
