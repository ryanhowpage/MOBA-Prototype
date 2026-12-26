"""The Unbroken Line ward: until relieved. Made by Opus 5.6 (Dec 2026).

A wooden shield with the lens for its boss, a pale steel shield locked to each
side of it and a great helm with a plume looking over the top.
"""

from npcs._flagwards import *

OAK, IRON, GHOST, PALE, DEEP, PLUME = "B07A48", "C2CBD8", "8C98A6", "DDE3EA", "3A424E", "F0F4F8"


def build(b):
    stand(b, IRON, DEEP, GHOST, "drum", "post", "strut", "pad")
    h = Head(b)
    def shield(k_):
        return [(-.092 * k_, .110 * k_), (-.092 * k_, -.030 * k_), (-.060 * k_, -.110 * k_), (0, -.156 * k_), (.060 * k_, -.110 * k_), (.092 * k_, -.030 * k_), (.092 * k_, .110 * k_)]
    for s in (-1, 1):
        m = tr(.156 * s, -.010, -.010) @ rot(y=34 * s)
        h.cut(vm.slab(shield(.96), .022, .006, 1), PALE, m)
        h.cut(vm.slab(shield(.80), .012, 0, 1), GHOST, m @ tr(0, 0, .010))
        h.cut(k.bar(.018, .180, .008), PALE, m @ tr(0, -.010, .018))
        h.cut(k.bar(.130, .018, .008), PALE, m @ tr(0, .030, .018))
    h.cut(vm.slab(shield(1.12), .036, .008, 1), IRON, tr(0, 0, .046))
    h.cut(vm.slab(shield(.96), .016, 0, 1), OAK, tr(0, 0, .062))
    for x in (-.032, .032):
        h.mark(k.bar(.004, .200, .004), BARK, tr(x, -.010, .072), ao=False)
    for x, y, t in ((-.060, .070, 40), (.056, -.060, -30), (.062, .066, 60)):
        h.mark(k.bar(.005, .042, .006), BARK, tr(x, y, .072) @ rot(z=t), ao=False)
    h.eye(IRON, .080, .000, .058, .014)
    # The one who gave the order.
    h(vm.lathe([(.076, .040), (.082, .140), (.078, .210), (.050, .244), (.006, .252)], 12), GHOST, tr(0, 0, -.060))
    h.cut(k.bar(.020, .120, .016), PALE, tr(0, .180, .020))
    h.cut(k.bar(.130, .018, .016), PALE, tr(0, .186, .016))
    for s in (-1, 1):
        h.mark(k.bar(.048, .014, .010), DEEP, tr(.036 * s, .162, .020), ao=False)
    for i in range(5):
        h.cut(feather(.040, .110, .012), PLUME, tr(0, .236, -.050) @ rot(x=-24 - 26 * i) @ rot(y=90), ao=False)
    h(ball(.076, .100, .060, 10, 7), DEEP, tr(0, -.040, -.050))
    h.beacon(IRON, .330, 0, -.030, .240, .008)
    h.back(-.140, .080, .070)
