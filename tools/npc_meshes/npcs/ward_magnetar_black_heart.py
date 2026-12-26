"""The Black Heart ward: the cage is its problem now. Made by Opus 5.6 (Dec 2026).

A crushed white star behind iron bars that have all bent in toward it, with two
thin rings of bent light and a snapped hoop on top.
"""

from npcs._flagwards import *

IRONM, DULL, CORE_M, LIGHT_M, REDM = "3A3844", "6A6676", "F4F6FF", "B8A8FF", "C04050"


def build(b):
    stand(b, IRONM, "24222C", LIGHT_M, "rock", "chain", "strut", "disc")
    h = Head(b)
    h(ball(.082, segs=12, rings=8), CORE_M, ao=False)
    for i in range(8):  # bars, pinched at the middle
        a = 22.5 + 45 * i
        if i in (0, 7):
            c = [(0, -.140, .090), (.010, -.090, .124), (.024, -.066, .100)]
        else:
            c = [(0, -.140, .090), (0, -.080, .140), (0, 0, .096), (0, .080, .140), (0, .140, .090)]
        h(vm.tube(c, .013, 6), IRONM if i % 2 else DULL, rot(y=a))
    for y, r in ((-.140, .094), (.140, .094)):
        h(vm.torus(r, .018, 16, 5), IRONM, tr(0, y, 0))
    h(vm.lathe([(.090, .146), (.050, .176), (.018, .190), (.018, .206)], 10), IRONM)
    h(vm.lathe([(.036, -.164), (.090, -.150), (.090, -.140)], 10), IRONM)
    h(vm.moved(vm.torus(.034, .009, 12, 4), rot(x=90)), DULL, tr(0, .236, 0))
    h.eye(IRONM, .112, 0, .060, .014)
    h(vm.torus(.196, .007, 30, 4), CORE_M, tr(0, .050, 0) @ rot(z=12) @ rot(x=-34), ao=False)
    h(vm.torus(.226, .005, 32, 4), LIGHT_M, rot(z=-16) @ rot(x=28), ao=False)
    for i, (x, y, z) in enumerate(((.200, .060, .040), (-.180, .100, .030), (-.170, -.080, .060), (.120, .180, -.060))):
        h.cut(k.shard([(.024, 0, 0), (-.018, .012, 0), (-.012, -.016, .010), (0, 0, -.016)], 0), REDM if i == 1 else DULL, tr(x, y, z) @ rot(40 * i, 30, 70 * i), ao=False)
    h.beacon(DULL, .316, 0, -.030, .190, .008)
    h.back(-.162, 0, .070)
