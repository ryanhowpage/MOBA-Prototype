"""The Kaiju ward: it is only two buildings tall. Made by Opus 5.6 (Dec 2026).

A round dark monster with amber plates down its back holds the lens in both
claws, over a row of very small towers.
"""

from npcs._flagwards import *

HIDE, DEEPH, PLATE, HOTP, TUSK, CITY, WIN = "5C5A64", "34323C", "F0A03C", "FFD670", "F4E8D0", "8A8698", "FFE08A"


def build(b):
    stand(b, HIDE, DEEPH, PLATE, "rock", "post", "beast", "claw")
    h = Head(b)
    h(vm.ellipsoid(.150, .136, .120, 14, 8), HIDE, tr(0, .006, -.030))
    for y in (-.050, .010, .066):
        q = math.sqrt(max(.01, 1 - ((y - .006) / .136) ** 2))
        h(vm.moved(vm.torus(.152 * q, .010, 14, 3), scl(1, 1, .80)), DEEPH, tr(0, y, -.030))
    for a, l, w in ((-72, .070, .036), (-46, .092, .044), (-18, .108, .050), (14, .108, .050), (44, .092, .044), (72, .070, .036)):  # plates
        m = tr(0, .010, -.050) @ rot(z=-a) @ tr(0, .120, 0)
        h.cut(vm.slab([(-w, -.010), (w, -.010), (w * .9, l * .45), (w * .36, l * .42), (0, l), (-w * .36, l * .42), (-w * .9, l * .45)], .026, .003, 1), PLATE, m, ao=False)
        h.cut(vm.slab([(-w * .5, 0), (w * .5, 0), (0, l * .66)], .034, 0, 1), HOTP, m, ao=False)
    for s in (-1, 1):
        h.cut(k.block(.050, .016, .020, .003), DEEPH, tr(.050 * s, .106, .062) @ rot(z=16 * s, x=-26))
        h(ball(.013, .009, .008, 7, 5), WIN, tr(.052 * s, .090, .074), ao=False)
        h.cut(vm.cylinder(.014, .001, .056, 6), TUSK, tr(.094 * s, .100, .020) @ rot(z=-26 * s), ao=False)
        h(vm.tube(bend(curve((.140, .000, .000), (.200, -.060, .090), (.092, -.060, .110), 6), s), .028, 6, radii=[.036, .034, .032, .030, .028, .026, .022]), HIDE)
        for i in range(3):
            h.cut(vm.cylinder(.010, .001, .040, 5), TUSK, tr(.090 * s, -.056 + i * .022, .122) @ rot(z=74 * s, x=10), ao=False)
    for x, l, z in ((-.176, .052, .080), (-.136, .080, .084), (.140, .070, .084), (.182, .094, .070), (-.040, .036, .120), (.040, .044, .120)):
        h.cut(k.bar(.032, l, .030), CITY, tr(x, -.150 + l / 2, z), ao=False)
        for i in range(max(1, int(l / .024))):
            h.cut(k.bar(.018, .008, .004), WIN, tr(x, -.134 + i * .022, z + .016), ao=False)
    h.eye(PLATE, .102, .012, .060, .014)
    h.beacon(DEEPH, .284, 0, -.050, .200)
    h.back(-.158, -.010)
