"""Squeaky Hammer (Dock): Sapper out of the toy box.

A padded play suit in big yellow and purple patches with popper buttons, a
round toy helmet whose one slit is a wide smile, a fat striped squeaky mallet,
and party crackers where the charges were.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _powder as p
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k
from voyagers.sapper import BODY, HELM

SLIT, BLINK, FACE = "var:_glow_mat", "var:_blink_mat", "var:_hammer_head_mat"
SUN, GRAPE, CREAM, DEEP = "FFD02E", "9A48C8", "FFF6E0", "5E2A82"


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda c: c
    table = {"hull": SUN, "trim": GRAPE, "paint2": GRAPE, "A9ACAF": CREAM, "55585C": DEEP, "F2C230": SUN, "17161A": DEEP, "6A4024": GRAPE, "D9CDA8": CREAM, "C9B489": SUN, "4B2E1C": CREAM, "17191A": DEEP, "C9402C": "FF9A3A",
             "A63A22": "FF9A3A", "4A4335": SUN, "2E2A24": GRAPE, "grape": GRAPE, "sun": SUN}
    swap = {1: "grape", 87: "grape", 76: "grape", 106: "grape", 90: "sun", 92: "sun", 108: "sun", 69: "sun", 83: "sun"}
    s.body(drop=[*range(5, 8), *range(9, 25), 28, *range(35, 37), *range(40, 57), *range(58, 62), *range(63, 66), 68, *range(73, 76), *range(77, 80), 82, 88, 89, 104, 105, *range(96, 102), 113, *range(116, 144), *range(152, 177), *range(190, 203)],
           change=f.repaint(table, lambda q: swap.get(q["i"])))
    helmet(s)
    suit(s)
    crackers(s)
    mallet(s)


def cracker(pen, m, rad, long, one=GRAPE, two=SUN, segs=10):
    """A party cracker along +Y: a paper tube pinched at both ends."""
    pen.add(vm.lathe([(rad, -long * .25), (rad, long * .25)], segs, True, True), one, m)
    for q in (-1, 1):
        prof = [(rad * .98, .24), (rad * .30, .30), (rad * .34, .33), (rad * .98, .48), (rad * 1.02, .50), (rad * .80, .495), (rad * .2, .40)]
        rows = [(a, long * y) for a, y in prof]
        end = vm.lathe(rows, segs, False, False)
        pen.add(end if q > 0 else vm.moved(end, rot(z=180)), two, m)
        pen.add(vm.band(long * .19 * q - .006, long * .19 * q + .006, rad * 1.04, rad * 1.04, 2, .004, segs), CREAM, m)


def helmet(s):
    pen = s.on("head")
    # The smile: one wide slit that curves up at the ends, in a white lip.
    for lip, color, up in ((.017, CREAM, .010), (0, SLIT, .020)):
        g = []
        for i in range(19):
            a = lerp(-60 - lip * 300, 60 + lip * 300, i / 18)
            e = abs(a) / 60
            y, h = .008 + .080 * e ** 2, .030 * (1 - .75 * e ** 3) + lip
            g.append([HELM.around(a, y + h * d, up)[0] for d in (1, 0, -1)])
        pen.add(vm.merge(*k.shell(g, .010)), color)
    # Round ears, a stripe over the crown, and a big button on top.
    for q in (-1, 1):
        at, n = HELM.around(90 * q, .055, .002)
        m = k.place(at, n)
        pen.add(vm.moved(vm.lathe([(.056, 0), (.056, .022), (.044, .032), (.0, .034)], 16), rot(x=90)), GRAPE, m)
        pen.add(vm.moved(vm.lathe([(.026, 0), (.024, .012), (.0, .014)], 12), rot(x=90)), CREAM, m @ tr(0, 0, .032))
        at, n = HELM.around(58 * q, -.030, .003)
        pen.add(vm.ellipsoid(.030, .022, .010, 12, 5), "FF9A3A", k.place(at, n))
    rows = [HELM.around(0, y, .006)[0] for y in (.120, .160, .190)] + [Vector((0, .212, .03)), Vector((0, .212, -.03))] + [HELM.around(180, y, .006)[0] for y in (.190, .150, .175)][:2]
    pen.add(vm.tube(rows, .020, 7), GRAPE)
    pen.add(vm.moved(vm.lathe([(.040, 0), (.044, .012), (.034, .028), (.0, .032)], 14), tr(0, .218, 0)), "FF9A3A")


def suit(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .12, .20)
    pen = s.on("torso", weights=waist)
    skin = k.Skin([(y, rx + .014, rz + .014) for y, rx, rz in BODY.rings], 2.5)
    # Big sewn patches, each with stitches round it.
    for i, (d, y, w, h, c) in enumerate(((-32, .60, .085, .085, GRAPE), (34, .34, .080, .075, GRAPE), (-120, .40, .090, .100, GRAPE), (128, .56, .090, .080, GRAPE), (-70, .30, .050, .055, "FF9A3A"))):
        pen.add(p.patch(skin, d, y, w, h, .003, .010, 13, 0, i, .05), c)
    # Popper buttons down the front.
    for i in range(4):
        at, n = BODY.around(6, .640 - .125 * i, .024)
        m = k.place(at, n)
        pen.add(vm.moved(vm.lathe([(.026, 0), (.026, .010), (.019, .014), (.014, .008), (.0, .008)], 12), rot(x=90)), CREAM, m)
        pen.add(vm.ellipsoid(.010, .010, .007, 8, 4), DEEP, m @ tr(0, 0, .010))
    leg = k.Skin([(.060, .104, .110), (-.120, .112, .118), (-.300, .102, .108), (-.440, .092, .098), (-.520, .086, .092), (-.800, .082, .088)], 2.2)
    arm = k.Skin([(.050, .086, .090), (-.060, .094, .098), (-.200, .084, .088), (-.340, .074, .078), (-.440, .078, .082)], 2.1)
    for name, q, c in (("leg_l", 1, GRAPE), ("leg_r", -1, SUN)):
        for i, (d, y, w, h) in enumerate(((24, -.20, .062, .070), (-110, -.32, .060, .070), (160, -.60, .058, .060))):
            s.on(name).add(p.patch(leg, d * q, y, w, h, .003, .009, 12, 0, i + 9, .05), c)
        s.on(name).add(vm.torus(.098, .018, 16, 6), CREAM, tr(0, -.785, 0))
    for name, q, c in (("arm_l", 1, SUN), ("arm_r", -1, GRAPE)):
        s.on(name).add(p.patch(arm, 60 * q, -.24, .050, .056, .003, .009, 12, 0, 20 + q, .05), c)


def crackers(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .12, .20)
    pen = s.on("torso", weights=waist)
    for i, (x, y) in enumerate(((.112, .632), (.046, .523), (-.022, .420), (-.094, .318))):
        q, m = BODY.on(x, y, .070)
        one, two = ((GRAPE, SUN), ("FF9A3A", CREAM))[i % 2]
        cracker(pen, k.place(q, m) @ rot(z=57), .026, .150, one, two, 8)
        pen.add(vm.ellipsoid(.010, .010, .008, 7, 4), BLINK, k.place(q, m) @ tr(0, 0, .028))
    pen = s.on("torso")
    for i, x in enumerate((-.100, 0, .100)):
        one, two = ((GRAPE, SUN), ("FF9A3A", CREAM), (GRAPE, SUN))[i]
        cracker(pen, tr(x, .490, -.250 - .012 * (i == 1)), .046, .480, one, two, 12)
        pen.add(vm.ellipsoid(.014, .014, .014, 7, 5), BLINK, tr(x, .738, -.250))
    cracker(s.on("_toss"), rot(z=70), .030, .165, GRAPE, SUN, 10)
    s.on("_toss").add(vm.ellipsoid(.012, .012, .010, 7, 5), BLINK, tr(0, 0, .033))
    big = s.on("_big")
    cracker(big, tr(0, .600, 0) @ rot(z=90), .125, .620, GRAPE, SUN, 18)
    big.add(p.burst(8, .090, .052, .016, .008), CREAM, tr(0, .600, .128), flat=True)
    big.add(vm.ellipsoid(.036, .036, .020, 12, 6), BLINK, tr(0, .600, .142))


def mallet(s):
    pen = s.on("_hammer")
    at = tr(0, -.860, 0) @ rot(x=90)
    # Fat stripes, each a soft ring, and a bellows end at both faces.
    cuts = [-.110, -.066, -.022, .022, .066, .110]
    for i, (a, c) in enumerate(zip(cuts, cuts[1:])):
        pen.add(vm.lathe([(.088, a), (.106, a + .008), (.109, (a + c) / 2), (.106, c - .008), (.088, c)], 20), GRAPE if i % 2 == 0 else SUN, at)
    for q in (0, 180):
        m = at @ rot(x=q)
        prof = [(.070, .100), (.070, .112), (.098, .122), (.072, .132), (.098, .142), (.072, .152), (.100, .164), (.106, .180), (.098, .194), (.0, .198)]
        pen.add(vm.lathe(prof, 20, False, True), "FF9A3A", m)
        pen.add(vm.moved(vm.cylinder(.052, .052, .006, 16), tr(0, .196, 0)), FACE, m)
    pen.add(vm.cylinder(.036, .030, .060, 12, .008), CREAM, tr(0, -.745, 0))
