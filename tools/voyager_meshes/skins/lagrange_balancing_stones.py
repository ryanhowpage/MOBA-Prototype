"""Balancing Stones (Deep Space): Lagrange.

There is no suit left: river stones stacked in the air with a thread of light
between them, none touching the next. Three make the body (_core), one is the
face, three more balance over it (_stack), and every shoulder carries its own
pair (_buoys: the right one is thrown). An old bonsai grows from a ledge
at the back (_tree), and seven stones ride the slow ring round the waist.
"""

import math

import vm
from skinkit import Skin
from skins import _stones as st
from skins._fur import put, rgb
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

GRAY = ("868C92", "D2D6D8")
WARM = ("A0937E", "EADFC8")
SLATE = ("626A72", "A8B0B6")
SAGE = ("84947F", "CBD6C0")
LIGHT = "CFFFA0"


def stone(s, node, seed, r, at=(0, 0, 0), turn=(0, 0, 0), tone=GRAY, band=None, moss=0.0, cols=18, rows=8, like=None, weights=None, rough=.05):
    bm, paint = st.river(seed, r, *tone, band=band, moss=moss, cols=cols, rows=rows, rough=rough)
    m = tr(*at) @ rot(*turn)
    if like is not None:
        m = s.b.mat(node).inverted() @ s.b.mat(like) @ m
    put(s, node, bm, paint, local=m, weights=weights)


def glow(s, node, a, b, r=.030, like=None):
    """The thread of light that holds two stones apart."""
    pen = s.on(node, like=like)
    mid = (Vector(a) + Vector(b)) / 2
    ln = (Vector(b) - Vector(a)).length
    pen.add(vm.lathe([(r * .5, -ln / 2), (r, -ln / 6), (r, ln / 6), (r * .5, ln / 2)], 10), LIGHT + "g", local=tr(*mid))


def ring(s, node, y, r, squash, like=None, role="team", thick=.015):
    s.on(node, like=like).add(vm.moved(vm.torus(r, thick, 30, 5), scl(1, 1, squash)), role, local=tr(0, y, 0))


def body(s):
    # From the hips up: heavy and wide at the shoulders, like a good cairn.
    stone(s, "hips", 1, (.250, .088, .205), (0, -.030, 0), (0, 10, 3), SLATE, moss=.30)
    glow(s, "torso", (0, .050, 0), (0, .130, 0), .060)
    stone(s, "_core[0]", 2, (.275, .080, .225), (.010, .170, 0), (0, 40, -4), WARM, "F0EADC", like="torso")
    glow(s, "torso", (0, .245, 0), (0, .330, 0), .060)
    stone(s, "_core[1]", 3, (.345, .098, .268), (-.012, .385, 0), (0, -20, 3), GRAY, moss=.52, like="torso")
    glow(s, "torso", (0, .475, 0), (0, .560, 0), .070)
    stone(s, "_core[2]", 4, (.410, .118, .300), (.008, .620, -.005), (0, 14, -3), SAGE, "DCE4D8", moss=.42, cols=24, rows=9, like="torso")
    # Team light: a ring in each gap, seen from every side.
    ring(s, "torso", .285, .245, .80, thick=.016)
    ring(s, "torso", .515, .300, .77, thick=.018)
    # And one on top of the shoulder stone, for the game's own view from above.
    ring(s, "torso", .728, .290, .74, thick=.020)


def head(s):
    glow(s, "head", (0, -.150, 0), (0, -.080, 0), .048)
    stone(s, "head", 11, (.225, .130, .200), (0, .020, .010), (0, 0, 3), GRAY, moss=.34, cols=22, rows=10)
    # Two half-closed eyes and a mouth like a crack in the stone.
    for q in (-1, 1):
        x = .086 * q
        z = .010 + .200 * (1 - (.086 / .225) ** 2.35) ** (1 / 2.35)
        f = tr(x, .022, z - .008) @ rot(y=20 * q)
        put(s, "head", vm.ellipsoid(.046, .036, .020, 12, 6), "2A3036", local=f, ink=False)
        s.on("head").add(vm.ellipsoid(.034, .021, .016, 12, 5), LIGHT + "g", local=f @ tr(0, -.007, .011))
        bm, paint = st.river(20 + q, (.056, .022, .028), *SLATE, cols=10, rows=5)
        put(s, "head", bm, paint, local=f @ tr(0, .026, .006) @ rot(z=-7 * q), ink=False)
    put(s, "head", vm.tube([(-.050, -.050, .200), (-.018, -.058, .211), (.020, -.055, .210), (.052, -.047, .199)], .006, 5, [.003, .006, .006, .003]), "2A3036", ink=False)
    for i, (y, r, x, tone, band, moss) in enumerate(((.225, (.150, .066, .132), -.022, WARM, "F4EEE0", 0), (.352, (.102, .048, .092), .020, SLATE, None, .45), (.452, (.062, .034, .056), -.010, GRAY, "E8ECEE", 0))):
        glow(s, "head", (x * .4, y - r[1] - .034, 0), (x * .7, y - r[1] + .006, 0), .020 - .003 * i)
        stone(s, "_stack[%d]" % i, 12 + i, r, (x, y, 0), (0, 50 * i, 5 * (-1) ** i), tone, band, moss, cols=16, rows=7, like="head")


def limbs(s):
    for name, hand, buoy, q in (("arm_l", "hand_l", "_buoys[0]", 1), ("arm_r", "hand_r", "_buoys[1]", -1)):
        stone(s, name, 31 + q, (.128, .112, .130), (.030 * q, -.030, 0), (0, 30 * q, 8 * q), SLATE, cols=16, moss=.25)
        glow(s, name, (.015 * q, -.150, 0), (.008 * q, -.200, 0), .034)
        stone(s, name, 33 + q, (.105, .135, .110), (0, -.355, 0), (0, 60, 0), WARM if q > 0 else GRAY, "F0EADC", cols=16)
        s.on(name).add(vm.torus(.104, .016, 20, 5), "team", local=tr(0, -.352, 0))
        put(s, name, vm.torus(.100, .024, 20, 5), "3A4148", local=tr(0, -.352, 0), ink=False)
        glow(s, name, (0, -.498, 0), (0, -.535, 0), .034)
        # A fist of pebbles: the palm, four knuckles and a thumb.
        stone(s, hand, 35 + q, (.092, .080, .098), (0, -.010, 0), (0, 0, 0), GRAY, cols=14, rows=7, moss=.2)
        for i in range(4):
            stone(s, hand, 40 + i, (.034, .038, .030), (-.020 * q, -.078 + .004 * abs(i - 1.5), .066 - .044 * i), (0, 20 * i, 0), (SLATE, WARM)[i % 2], cols=9, rows=5)
        stone(s, hand, 45, (.030, .046, .032), (-.062 * q, -.045, .072), (20, 0, 10 * q), WARM, cols=9, rows=5)
        # What rides the shoulder: a flat stone and a small one on top.
        stone(s, buoy, 51 + q, (.165, .062, .150), (.040 * q, .030, 0), (0, 25 * q, 7 * q), SAGE if q > 0 else WARM, None if q > 0 else "F4EEE0", .50 if q > 0 else 0, cols=16, rows=7)
        glow(s, buoy, (.036 * q, .086, 0), (.034 * q, .122, 0), .020)
        s.on(buoy).add(vm.torus(.106, .014, 20, 5), "team", local=tr(.036 * q, .096, 0))
        stone(s, buoy, 53 + q, (.092, .046, .084), (.030 * q, .160, 0), (0, 70, -6 * q), SLATE if q > 0 else GRAY, cols=14, rows=6, moss=0 if q > 0 else .4)
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        stone(s, name, 61 + q, (.128, .140, .138), (0, -.210, 0), (0, 40 * q, 4 * q), GRAY, cols=16, moss=.18)
        glow(s, name, (0, -.355, 0), (0, -.405, 0), .038)
        stone(s, name, 63 + q, (.108, .036, .112), (0, -.425, .006), (0, 0, 0), WARM, cols=14, rows=5)
        stone(s, name, 65 + q, (.120, .118, .128), (0, -.590, .004), (0, 20 * q, 0), SLATE, "AEB8C0", cols=16)
        glow(s, name, (0, -.700, 0), (0, -.735, 0), .038)
        stone(s, name, 67 + q, (.138, .066, .195), (0, -.792, .040), (0, -8 * q, 0), GRAY, cols=16, rows=7, moss=.45)
        for i in range(3):
            stone(s, name, 70 + i, (.036, .028, .036), ((-.070 + .070 * i), -.822, .212 - .014 * abs(i - 1)), (0, 0, 0), WARM, cols=8, rows=5)


def garden(s):
    # The ledge the bonsai stands on, held off his back by the same light.
    stone(s, "_tree", 81, (.205, .060, .140), (0, 0, 0), (0, -12, -4), SLATE, moss=.62, cols=18, rows=7)
    trunk = [(.02, .045, .0), (.075, .130, .010), (.035, .225, -.010), (-.050, .300, .0), (-.030, .400, .010), (.040, .465, .0)]
    st.bonsai(s, "_tree", [((.205, .235, .020), (.128, .058, .110)), ((-.170, .330, .010), (.145, .062, .120)), ((.120, .395, -.030), (.115, .054, .100)), ((.030, .520, .0), (.150, .078, .125))], trunk, seed=4, blossom="FFD9E4")
    for i, q in enumerate((1, -1)):
        # Two tall slates fold on his back and open for the jump.
        node = "_fins[%d]" % i
        stone(s, node, 83 + i, (.040, .260, .135), (0, .080, -.075), (0, 0, 0), SLATE if i else SAGE, "C8D2CC", cols=14, rows=9, rough=.03)
    # Seven stones on the ring.
    for i in range(7):
        a = 2 * math.pi * i / 7 + .2
        r = (.088, .062, .076, .056, .092, .066, .074)[i]
        stone(s, "_gyro", 90 + i, (r * 1.25, r * .66, r), (math.sin(a) * .64, .03 * (-1) ** i, math.cos(a) * .64), (0, math.degrees(a), 8 * (-1) ** i), (GRAY, WARM, SLATE, SAGE)[i % 4], "F0EADC" if i % 3 == 0 else None, .5 if i % 3 == 1 else 0, cols=12, rows=6)


def build(b):
    s = Skin(b, __file__)
    s.body(keep=[209, 210])
    body(s)
    head(s)
    limbs(s)
    garden(s)
