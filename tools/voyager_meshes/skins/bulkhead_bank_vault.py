"""Bank Vault (Deep Space): Bulkhead, a safe that walks.

A round steel door with a gold wheel and eight locking bars (on the slats'
hinge, so it slams and swings as they do), an empty safe behind it, the pilot
behind a teller's grille, combination dials, deposit boxes down the sides,
two money sacks on the back and the takings stacked on the roof.
"""

import math

import vm
from skinkit import Skin
from skins._clockwork import FRONT, digits, framed, rivets
from vm import rot, tr
from voyagers import o6kit as k

STEEL, PALE, IRON, INK = "AEB6C4m", "E2E7EFm", "4A5160m", "1A1D26"
GOLD, RICH, BRASS = "E0AC45m", "FFC93Cm", "A97A2Am"
CANVAS = "C9B48A"
MID = .565  # the door's middle, up from the frame's foot


def spin(p, profile, m, color, n=40):
    p.add(vm.lathe(profile, n), color, m @ FRONT)


def wall(s):
    """The front plate with its round hole, the gold rim, the safe inside."""
    p = s.on("_frame")
    square = lambda a: min(.385 / max(abs(math.cos(a)), 1e-6), .385 / max(abs(math.sin(a)), 1e-6), .485)
    p.add(framed(square, .372, .185, .232), STEEL, tr(0, MID, 0), flat=True)
    rim = [(.446, 0), (.446, .030), (.428, .048), (.404, .048), (.392, .030), (.392, 0)]
    p.add(k.sweep([(math.cos(a) * .419, math.sin(a) * .419, .026) for a in [2 * math.pi * i / 44 for i in range(44)]], (0, 0, 1),
                  [(y - .026, r - .419) for r, y in rim], close=True), GOLD, tr(0, MID, .226), flat=True)
    p.add(rivets([((math.cos(a) * .417, MID + math.sin(a) * .417, .273), (0, 0, 1)) for a in [math.pi / 8 * (i + .5) for i in range(16)]], .0135), PALE)
    # Shelves, and not a coin on them.
    for y in (-.13, .10):
        p.add(k.bar(.66, .014, .10), IRON, tr(0, MID + y, .10))
    # Hinges on his left.
    for y in (.40, .73):
        p.add(k.block(.075, .105, .085, .010), GOLD, tr(.405, y, .262), flat=True)
        p.add(vm.cylinder(.021, .021, .130, 10, .004), PALE, tr(.420, y - .065, .305))


def door(s):
    p = s.on("_slats")
    m = tr(0, .285, 0)
    # The plug that fills the hole, its flange, and the steps of its face.
    spin(p, [(.300, -.115), (.330, -.100), (.350, .010), (.386, .012), (.386, .040), (.376, .050), (.345, .052), (.338, .044), (.250, .044), (.240, .062), (.120, .066), (.112, .056), (0, .056)], m,
         lambda co: tuple(k.srgb("8D96A6") + (k.srgb("C6CDD9") - k.srgb("8D96A6")) * (.5 + .5 * math.cos(6 * math.atan2(co[0], co[2])))), 48)
    p.add(vm.torus(.362, .0085, 44, 5), "team", m @ tr(0, 0, .053) @ FRONT)
    p.add(vm.torus(.243, .010, 36, 5), GOLD, m @ tr(0, 0, .062) @ FRONT)
    for i in range(8):  # the bolts' ends, seen when it stands open
        p.add(vm.cylinder(.024, .024, .05, 8, .004), PALE, m @ rot(z=45 * i + 22.5) @ tr(0, .318, -.055))
    p.add(k.block(.10, .30, .05, .010), GOLD, m @ tr(.395, .0, .030), flat=True)
    p = s.on("_bolts")
    for i in range(8):
        a = rot(z=45 * i)
        p.add(vm.cylinder(.026, .026, .130, 10, .006), PALE, a @ tr(0, .222, .020))
        p.add(k.block(.082, .046, .052, .008), IRON, a @ tr(0, .285, .012), flat=True)
    p = s.on("_wheel")
    spin(p, [(.052, -.040), (.052, .020), (.074, .024), (.074, .046), (.050, .066), (.022, .074), (0, .074)], tr(), GOLD, 20)
    p.add(vm.torus(.158, .0165, 32, 7), GOLD, tr(0, 0, .034) @ FRONT)
    for i in range(6):
        a = rot(z=60 * i)
        p.add(vm.tube([(0, .05, .034), (0, .15, .034), (0, .225, .036)], .012, 7, [.017, .0125, .0105]), GOLD, a)
        p.add(vm.ellipsoid(.0265, .031, .0265, 10, 7), RICH, a @ tr(0, .238, .036))


def window(s):
    """Dials either side of a barred teller's window."""
    p = s.on("_frame")
    for i in range(5):
        x = -.18 + .09 * i
        p.add(vm.tube([(x, 1.015, .238), (x, 1.352, .238)], .0085, 6), GOLD)
        p.add(vm.ellipsoid(.014, .010, .014, 6, 4), GOLD, tr(x, 1.19, .238))
    p.add(k.block(.52, .024, .075, .006), GOLD, tr(0, 1.012, .245), flat=True)
    for i, e in ((0, -1), (1, 1)):
        spin(p, [(.098, 0), (.098, .014), (.088, .022), (.076, .022), (.070, .010), (0, .010)], tr(.33 * e, 1.36, .240), GOLD, 26)
        d = s.on("_dials[%d]" % i)
        spin(d, [(.068, -.012), (.068, .012), (.058, .018), (.034, .018), (.031, .044), (.025, .048), (0, .048)], tr(), INK, 22)
        for j in range(12):
            d.add(k.bar(.005 if j % 3 else .008, .012 if j % 3 else .020, .004), "F4F1E6n", rot(z=30 * j) @ tr(0, .050, .0185))
        d.add(k.bar(.009, .026, .006), "FFD23Ag", tr(0, .016, .049))


def boxes(s):
    """Safe deposit boxes down both sides."""
    p = s.on("_frame")
    for e in (-1, 1):
        p.add(k.block(.030, .50, .335, .006), IRON, tr(.432 * e, .46, -.018), flat=True)
        for i in range(2):
            for j in range(3):
                m = tr(.452 * e, .30 + .16 * j, -.098 + .16 * i)
                p.add(k.block(.022, .140, .140, .007), STEEL if (i + j) % 2 else "98A2B2m", m, flat=True)
                p.add(vm.ellipsoid(.010, .015, .015, 7, 4), GOLD, m @ tr(.013 * e, .018, 0))
                p.add(k.bar(.004, .024, .044), INK + "n", m @ tr(.011 * e, -.036, 0))


def gold(s):
    p = s.on("_sensor")
    p.add(vm.cylinder(.030, .030, .54, 10), PALE, tr(0, -.53, 0))
    p.add(k.block(.70, .026, .20, .008), IRON, tr(0, .008, -.055), flat=True)
    p.add(k.block(.72, .016, .035, .005), GOLD, tr(0, .026, .042), flat=True)
    p.add(k.block(.50, .014, .012, .004), "team", tr(0, .010, .050), flat=True)
    a, b = k.srgb("D8921F"), k.srgb("FFD45A")
    for i in range(6):
        g = s.on("_gold[%d]" % i)
        m = rot(y=(3, -4, 5, -3, 4, -7)[i])
        g.add(k.block(.202, .074, .128, .009, top=(.86, .74)), lambda co: tuple(a + (b - a) * vm.smoothstep(-.03, .035, co[1])), m, flat=True)
        for z in (-1, 1):
            g.add(k.bar(.070, .020, .004), "B97A1An", m @ tr(0, 0, .0565 * z) @ rot(x=-24 * z))


def sack(s, i, e):
    p = s.on("_sacks[%d]" % i)
    rings = [(-.395, .070, .060, 2.2), (-.375, .108, .092, 2.3), (-.300, .132, .110, 2.3), (-.200, .124, .102, 2.2), (-.110, .086, .072, 2.0), (-.055, .042, .036, 2.0),
             (-.030, .034, .030, 2.0), (.010, .060, .048, 2.0), (.032, .068, .055, 2.0)]
    m = tr(0, 0, -.045)
    p.add(vm.loft(rings, 14, cap0=.2, cap1=0.0), k.fade("8F7A54", "D9C69C", -.38, -.05, 1), m)
    p.add(vm.torus(.036, .010, 12, 5), GOLD, m @ tr(0, -.034, 0))
    coin = m @ tr(0, -.235, -.106) @ rot(x=6) @ rot(y=180)
    spin(p, [(.062, 0), (.062, .008), (.054, .012), (.046, .008), (0, .008)], coin, RICH, 20)
    p.add(k.bar(.012, .050, .004), "9A6A18n", coin @ tr(0, 0, .010))
    p.add(k.bar(.036, .010, .004), "9A6A18n", coin @ tr(0, .014, .010))
    p.add(k.bar(.036, .010, .004), "9A6A18n", coin @ tr(0, -.014, .010))
    s.on("_frame").add(k.block(.07, .022, .10, .006), IRON, tr(.29 * e, .655, -.245), flat=True)


def keys(s):
    p = s.on("_tags")
    m = tr(-.015, -.045, 0) @ rot(z=90)
    p.add(vm.torus(.046, .0075, 18, 5), GOLD, m)
    for i, a in enumerate((-24, 0, 22)):
        q = tr(-.015, -.085, 0) @ rot(x=a) @ rot(y=90)
        p.add(vm.torus(.019, .0065, 10, 4), RICH if i == 1 else PALE, q @ tr(0, -.018, 0) @ FRONT)
        p.add(k.bar(.010, .095, .008), RICH if i == 1 else PALE, q @ tr(0, -.080, 0))
        for y in (-.105, -.122):
            p.add(k.bar(.026, .009, .008), RICH if i == 1 else PALE, q @ tr(.014, y, 0))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["stripes", *range(53, 63), *range(74, 92), *range(94, 105), *range(131, 135), *range(139, 143), *range(168, 178), *range(190, 193), *range(194, 197)])
    wall(s)
    door(s)
    window(s)
    boxes(s)
    gold(s)
    sack(s, 0, -1)
    sack(s, 1, 1)
    keys(s)
