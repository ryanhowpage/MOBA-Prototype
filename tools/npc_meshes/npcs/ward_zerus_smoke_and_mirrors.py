"""The Smoke And Mirrors ward: nothing up his sleeve. Made by Opus 5.6 (Dec 2026).

A grin made of violet smoke pouring up out of nowhere, the lens for its one eye,
a top hat floating over it and three cards in the air.
"""

from npcs._flagwards import *

SMOKE, DEEPZ, PALEZ, HATZ, REDZ, GOLDZ = "8E4AE0", "4E2290", "D8A8FF", "1C1826", "D0344A", "EDBE54"


def build(b):
    stand(b, HATZ, DEEPZ, GOLDZ, "drum", "striped", "wavy", "ball")
    h = Head(b)
    h(ball(.124, .110, .110, 11, 8), SMOKE, tr(0, -.010, 0), ao=False)
    for x, y, z, r, c in ((-.106, -.050, .000, .054, DEEPZ), (.108, -.044, .000, .056, DEEPZ), (-.090, .050, -.030, .058, SMOKE), (.092, .046, -.030, .056, SMOKE), (0, -.100, -.020, .064, DEEPZ), (0, .020, -.090, .080, DEEPZ), (-.060, -.080, .050, .040, SMOKE), (.060, -.080, .050, .040, SMOKE)):
        h(ball(r, segs=8, rings=6), c, tr(x, y, z), ao=False)
    h.eye(GOLDZ, .104, .034, .054)
    grin = [(-.084, -.034), (-.050, -.052), (0, -.060), (.050, -.052), (.084, -.034), (.060, -.084), (0, -.104), (-.060, -.084)]
    h.cut(vm.slab(grin[::-1], .030, 0, 1), HATZ, tr(0, .000, .094), ao=False)
    for i in range(5):
        x = -.052 + i * .026
        h.cut(k.bar(.021, .024, .010), WHITE, tr(x, -.069 + abs(x) * .16, .110), ao=False)
    for s in (-1, 1):
        h(horn(bend(curve((.120, .000, -.020), (.220, .000, -.020), (.200, .110, -.010), 6) + [(.166, .120, -.010), (.166, .092, -.006)], s), .026, .005, 6), PALEZ if s > 0 else SMOKE, ao=False)
    hat = tr(.020, .164, -.010) @ rot(z=-10) @ rot(x=-6)
    h(vm.lathe([(.040, 0), (.116, .002), (.118, .012), (.066, .016)], 16), HATZ, hat)
    h(vm.lathe([(.064, .012), (.062, .060), (.070, .124), (.060, .128)], 13), HATZ, hat)
    h(vm.band(.016, .040, .068, .068, 2, .008, 13), REDZ, hat)
    for i, (x, y, z, t) in enumerate(((-.170, .160, .020, 24), (-.206, .080, .030, 50), (.196, .170, .010, -30))):
        m = tr(x, y, z) @ rot(y=-10) @ rot(z=t)
        h.cut(k.bar(.050, .072, .006), WHITE, m, ao=False)
        h.mark(vm.slab([(0, -.018), (.013, 0), (0, .018), (-.013, 0)], .010, 0, 1), REDZ if i % 2 == 0 else HATZ, m, ao=False)
    h.beacon(GOLDZ, .320, -.030, -.040, .100, .007)
    h.back(-.172, .020, .070)
