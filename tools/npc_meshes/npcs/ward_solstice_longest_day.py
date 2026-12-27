"""The Longest Day ward: she wrote both down. Made by Opus 5.6 (Dec 2026).

A round face cut down the middle: a gold sun with straight rays on one side, a
silver moon among stars on the other, over an open almanac.
"""

from npcs._flagwards import *

SUNS, RAYS, SKYS, NIGHTS, MOONS, PAGE = "F6BE3C", "FFE08A", "8AD0F4", "26306E", "E4EAFA", "FFF6E0"


def build(b):
    stand(b, SUNS, NIGHTS, MOONS, "block", "striped", "strut", "ball")
    h = Head(b)
    for s, c in ((-1, SUNS), (1, NIGHTS)):
        half = vm.deform(ball(.132, .132, .122, 14, 9), lambda v, s=s: vm.Vector((v.x if v.x * s > 0 else 0, v.y, v.z)))
        h(half, c, ao=False)
    h(disc(.142, .016, 22), PAGE, tr(0, 0, -.030))
    for i in range(7):
        a = 12 + 26 * i
        h.cut(spike(.044, .096 if i % 2 == 0 else .066, .016), RAYS if i % 2 else SUNS, tr(0, 0, -.022) @ rot(z=a) @ tr(0, .134, 0))
        m = tr(0, 0, -.022) @ rot(z=-a) @ tr(0, .150 + .040 * (i % 2 == 0), 0)
        if i % 2:
            h.cut(starry(4, .026, .009, .012), MOONS, m, ao=False)
        else:
            h(disc(.022, .012, 9), MOONS if i % 4 else SKYS, m, ao=False)
            h(vm.tube([(0, -.050, .006), (0, -.018, .006)], .005, 4), MOONS, m, ao=False)
    h.cut(moon(.066, .054, .030, .012, 10), MOONS, tr(.082, .052, .084) @ rot(x=-24, y=38) @ rot(z=20) @ scl(.7, .7, 1), ao=False)
    h.mark(starry(4, .018, .006, .010), MOONS, tr(.096, -.056, .078) @ rot(y=46), ao=False)
    h.mark(starry(8, .034, .018, .010), PAGE, tr(-.080, .070, .078) @ rot(x=-26, y=-38), ao=False)
    h.eye(PAGE, .104, 0, .060)
    for s, c in ((-1, SUNS), (1, NIGHTS)):
        p = tr(.004 * s, -.126, .096) @ rot(x=52) @ rot(y=-14 * s)
        h.cut(k.bar(.106, .100, .014), c, p @ tr(.054 * s, 0, -.008))
        h.cut(k.bar(.096, .090, .016), PAGE, p @ tr(.050 * s, 0, 0), ao=False)
        for i in range(3):
            h.mark(k.bar(.060, .004, .004), NIGHTS, p @ tr(.052 * s, .024 - i * .022, .009), ao=False)
    h.beacon(MOONS, .310, 0, -.030, .120)
    h.back(-.128, 0)
