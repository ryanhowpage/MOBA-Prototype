"""The Still Point ward: everything else has somewhere to be. Made by Opus 5.6 (Dec 2026).

A pale sun of a head with its eye open, sitting on a lotus, and five colored
planets stopped on one thin ring round it.
"""

from npcs._flagwards import *

SUN, ROBE, PETAL, RINGL = "F8EDCF", "4A5A9A", "F4B8D0", "E0D8F4"
WORLDS = ("E0705A", "5A9AE0", "6AC088", "E8B84C", "A87AD8")


def build(b):
    stand(b, SUN, ROBE, PETAL, "leaves", "striped", "wavy", "ball")
    h = Head(b)
    h(ball(.126, .128, .122, 14, 9), SUN)
    h(vm.lathe([(.040, .100), (.052, .124), (.030, .150), (.004, .158)], 10), ROBE)
    h.eye(ROBE, .106, 0, .060)
    for s in (-1, 1):
        h(vm.tube(bend(curve((.036, .076, .098), (.064, .092, .080), (.090, .066, .076), 3), s), .006, 4), ROBE, ao=False)
        h(ball(.020, .030, .016, 7, 5), SUN, tr(.126 * s, -.010, 0))
    for i, m in enumerate(spin(9, 20)):
        h.cut(feather(.080, .110, .014), PETAL if i % 2 else WINTER, m @ tr(0, -.136, .050) @ rot(x=58 if i % 2 else 40), ao=False)
    tilt = rot(x=16, z=8)
    h(vm.torus(.222, .005, 32, 4), RINGL, tilt, ao=False)
    h(vm.torus(.178, .004, 26, 4), RINGL, tilt, ao=False)
    for i, c in enumerate(WORLDS):
        a = math.radians(60 + 60 * i)
        r = .222
        q = (.034, .027, .038, .024, .031)[i]
        p = tilt @ tr(math.sin(a) * r, 0, math.cos(a) * r)
        h(ball(q, segs=9, rings=6), c, p, ao=False)
        if i == 2:
            h(vm.torus(.052, .006, 14, 4, .4), "D8F0DC", p @ rot(x=20), ao=False)
    h.beacon(ROBE, .300, 0, 0, .150)
    h.back(-.128, -.010, .070)


WINTER = "FDE4EE"
