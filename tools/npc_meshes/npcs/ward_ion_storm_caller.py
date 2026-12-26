"""The Storm Caller ward: the storm kept the kite. Made by Opus 5.6 (Dec 2026).

A dark cloud round the lens with two bolts under it, a red and gold kite flying
off the top and the old brass key still on its string.
"""

from npcs._flagwards import *

CLOUDD, CLOUDL, BOLT, RED, YELLOW, KEY = "4C5878", "8A98BC", "FFF0A0", "D8443C", "F6C04A", "C8923A"


def build(b):
    stand(b, CLOUDL, CLOUDD, YELLOW, "cloud", "cord", "rod", "ball")
    h = Head(b)
    h(ball(.108, .096, .096, 9, 7), CLOUDD)
    for x, y, z, r, c in ((-.110, -.030, .010, .066, CLOUDL), (.112, -.026, .010, .068, CLOUDL), (-.074, .070, .010, .070, CLOUDL), (.070, .076, .000, .074, CLOUDL), (0, .104, -.020, .070, CLOUDD), (-.070, -.080, .020, .054, CLOUDD),
                          (.070, -.080, .020, .054, CLOUDD), (-.090, .010, -.080, .066, CLOUDD), (.090, .010, -.080, .066, CLOUDD), (0, .030, -.110, .070, CLOUDL)):
        h(ball(r, r * .86, r * .9, 8, 6), c, tr(x, y, z))
    h.eye(BOLT, .100, 0, .060, .012)
    bolt = [(0, 0), (-.018, -.070), (.006, -.066), (-.012, -.140), (.040, -.050), (.016, -.052), (.034, 0)]
    for s in (-1, 1):
        h.cut(vm.slab(mirrored(bolt, s), .014, 0, 1), BOLT, tr(.090 * s, -.076, .050) @ rot(z=14 * s), ao=False)
    kite = tr(.110, .286, -.010) @ rot(y=-16) @ rot(z=-28)
    for i, (p, c) in enumerate((([(0, 0), (0, .100), (-.064, 0)], RED), ([(0, 0), (.064, 0), (0, .100)], YELLOW), ([(0, 0), (-.064, 0), (0, -.112)], YELLOW), ([(0, 0), (0, -.112), (.064, 0)], RED))):
        h.cut(vm.slab(p, .012, 0, 1), c, kite, ao=False)
    h(vm.tube([(0, -.108, 0), (0, .098, 0)], .005, 4), WOOD, kite @ tr(0, 0, .008), ao=False)
    h(vm.tube([(-.062, 0, 0), (.062, 0, 0)], .005, 4), WOOD, kite @ tr(0, 0, .008), ao=False)
    h(vm.tube(curve((.110, .280, -.010), (.010, .240, .060), (-.120, .120, .070), 5) + [(-.160, .040, .070)], .004, 4), WHITE, ao=False)
    key = tr(-.164, -.010, .070)
    h(hoop(.020, .007, 9, 4), KEY, key, ao=False)
    h.cut(k.bar(.010, .070, .010), KEY, key @ tr(0, -.054, 0), ao=False)
    for y in (-.070, -.086):
        h.cut(k.bar(.024, .008, .010), KEY, key @ tr(.012, y, 0), ao=False)
    h.beacon(CLOUDL, .290, -.040, -.040, .140)
    h.back(-.172, .020, .070)
