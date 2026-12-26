"""The Best Friend ward: best dog in the northern sky. Made by Opus 5.6 (Dec 2026).

A steel-blue robot dog with one ear up, a wet black nose, a red collar with a
star tag and a gold star at every joint.
"""

from npcs._flagwards import *

FURV, LIGHTV, DARKV, STARV, COLLAR, PINKV = "5A78B8", "E8F0FC", "2A3A66", "FFE08A", "D83C44", "F49AA8"


def build(b):
    stand(b, FURV, DARKV, STARV, "ring", "post", "beast", "paw")
    h = Head(b)
    h(vm.loft([(-.130, .080, .080, 2.4), (-.060, .118, .108, 2.6), (.040, .124, .112, 2.6), (.110, .096, .088, 2.4)], 12, .2, .4), FURV)
    h(vm.loft([(0, .066, .044, 2.6), (.060, .056, .040, 2.5), (.110, .040, .032, 2.4)], 10, 0, .5), LIGHTV, tr(0, -.068, .076) @ rot(x=90))
    h(ball(.024, .017, .016, 8, 5), "16181E", tr(0, -.036, .188))
    h(vm.tube([(-.036, -.082, .176), (0, -.092, .196), (.036, -.082, .176)], .004, 4), DARKV, ao=False)
    h.cut(feather(.034, .056, .010), PINKV, tr(.012, -.096, .170) @ rot(x=-150), ao=False)
    h.eye(LIGHTV, .112, .042, .058, .013)
    for s in (-1, 1):
        h.mark(ball(.022, .012, .012, 7, 4), LIGHTV, tr(.080 * s, .104, .086) @ rot(z=-18 * s), ao=False)
    h.cut(vm.slab([(-.040, 0), (.036, 0), (.014, .110), (-.012, .120)], .030, .006, 1), FURV, tr(-.082, .110, -.020) @ rot(z=12))
    h.cut(vm.slab([(-.022, .010), (.018, .010), (.004, .086)], .036, 0, 1), PINKV, tr(-.080, .110, -.018) @ rot(z=12), ao=False)
    h.cut(vm.slab([(-.036, 0), (.040, 0), (.014, .064), (-.020, .060)], .030, .006, 1), FURV, tr(.082, .110, -.020) @ rot(z=-12))
    h.cut(vm.slab([(-.028, .010), (.026, .000), (.034, -.070), (.004, -.076)], .026, .005, 1), DARKV, tr(.074, .168, .004) @ rot(x=-24, z=-14))
    h(vm.band(-.142, -.112, .098, .098, 2.2, .016, 14), COLLAR)
    h.cut(starry(5, .034, .015, .012), STARV, tr(0, -.150, .104))
    pts = [(-.130, .020, .000), (-.100, .100, .030), (-.090, .216, -.020), (.130, .020, .000), (.108, .100, .030), (0, .128, -.060)]
    for p in pts:
        h.cut(starry(4, .026, .009, .010), STARV, tr(*p), ao=False)
    for a, c in ((0, 1), (1, 2), (3, 4), (1, 5), (4, 5)):
        h(vm.tube([pts[a], pts[c]], .0035, 4), LIGHTV, ao=False)
    h.beacon(DARKV, .300, .010, -.050, .110)
    h.back(-.124, -.010)
