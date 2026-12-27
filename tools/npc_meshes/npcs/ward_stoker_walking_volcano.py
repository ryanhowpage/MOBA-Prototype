"""The Walking Volcano ward: a small island that keeps an eye open. Made by Opus 5.6 (Dec 2026).

A black rock cone with the lens in its side, glowing cracks, a hot rim round the
crater, and the palm and the village still on its shoulders.
"""

from npcs._flagwards import *

ROCK, DEEP, HOT, EMBER, LEAF, SAND, ROOF = "5E5660", "332E38", "FFB04A", "F07830", "6E9A54", "E8D4A4", "D0704A"


def build(b):
    stand(b, ROCK, DEEP, EMBER, "rock", "trunk", "root", "stone")
    h = Head(b)
    h.cut(vm.lathe([(.150, -.140), (.176, -.090), (.150, -.010), (.112, .080), (.078, .170), (.060, .172), (.040, .140)], 11), ROCK, tr(0, 0, -.040) @ rot(y=11))
    h(vm.torus(.068, .013, 12, 5), HOT, tr(0, .172, -.040), ao=False)
    h(vm.lathe([(.056, .150), (.050, .160), (.001, .166)], 10), EMBER, tr(0, 0, -.040), ao=False)
    for s in (-1, 1):
        h.cut(rock(.074, .058, .070, 5 + s, 12), DEEP, tr(.168 * s, .010, -.020))
        for d in ([(.050, .150, .030), (.074, .096, .064), (.056, .050, .090)], [(.076, -.040, .110), (.106, -.074, .096), (.096, -.118, .104)]):
            h(vm.tube(bend(d, s), .009, 4), HOT if d[0][1] > 0 else EMBER, ao=False)
        h(ball(.064, .022, .058, 8, 5), LEAF, tr(.172 * s, .058, -.020), ao=False)
    h(vm.tube([(-.176, .060, -.020), (-.190, .112, -.020), (-.182, .160, -.020)], .008, 5), WOOD, ao=False)
    for i in range(6):
        h.cut(feather(.026, .076, .008), LEAF, tr(-.182, .160, -.020) @ rot(y=60 * i) @ rot(x=112), ao=False)
    for x, z, q in ((.150, 0, 1.0), (.190, -.010, .86), (.176, -.056, .8)):
        h.cut(k.block(.032 * q, .030, .032 * q, .003), SAND, tr(x, .086, z), ao=False)
        h.cut(vm.lathe([(.030 * q, .100), (.001, .130)], 4), ROOF, tr(x, 0, z) @ rot(y=45), ao=False)
    h.eye(EMBER, .108, -.010, .062, .014)
    h.beacon(DEEP, .270, 0, -.040, .160)
    h.back(-.196, -.040)
