"""The Long Winter ward: after the ninetieth, she ran it. Made by Opus 5.6 (Dec 2026).

A fur-lined hood with frost on it, a tall crown of icicles, more icicles for a
beard and a belt of small frozen comets.
"""

from npcs._flagwards import *

FURO, HOOD, ICEO, DEEPO, PALEO, LEATHERO = "F0ECE4", "66717F", "A8E0FA", "6FB4CC", "F0FCFF", "7A5A48"


def build(b):
    stand(b, HOOD, LEATHERO, PALEO, "ice", "trunk", "beast", "paw")
    h = Head(b)
    h(ball(.140, .142, .130, 11, 7), HOOD, tr(0, 0, -.020))
    for i, m in enumerate(ring(12, .118)):
        h(ball(.034 + .006 * (i % 2), .032, .034, 6, 3), FURO, m @ tr(0, 0, .058))
    h(ball(.098, .098, .060, 9, 5), DEEPO, tr(0, 0, .040))
    h.eye(PALEO, .100, .006, .060)
    for i, (a, l) in enumerate(((-64, .110), (-40, .160), (-18, .200), (4, .240), (26, .190), (48, .150), (70, .100))):
        h.cut(gem(l, .026, 4), ICEO if i % 2 else PALEO, tr(math.sin(math.radians(a)) * .116, .070 + math.cos(math.radians(a)) * .050, -.010) @ rot(z=-a * .55) @ rot(x=-94), ao=False)
    for i, a in enumerate((100, 140, 180, 220, 260)):
        h.cut(gem(.110, .022, 4), DEEPO if i % 2 else ICEO, rot(y=a) @ tr(0, .090, .104) @ rot(x=-78), ao=False)
    for i, x in enumerate((-.080, -.050, -.018, .016, .048, .080)):
        h.cut(vm.lathe([(.001, -.080 + abs(x) * .5), (.014, 0)], 4), ICEO if i % 2 else PALEO, tr(x, -.104 + abs(x) * .4, .092), ao=False)
    for i in range(4):
        a = math.radians(80 + 66 * i)
        p = tr(math.sin(a) * .200, -.050 + .030 * math.sin(a * 2), math.cos(a) * .186)
        h(rock(.024, .022, .024, i + 3, 8), ICEO, p, flat=True, ao=False)
        h(horn([(0, 0, 0), (.040, .004, 0), (.084, .010, 0)], .016, .002, 4), PALEO, p @ rot(y=-math.degrees(a)) @ scl(-1, 1, 1), ao=False)
    h.beacon(ICEO, .330, -.070, -.060, .120)
    h.back(-.156, -.020)
