"""The Faster Than Light ward: that was yesterday. Made by Opus 5.6 (Dec 2026).

A swept racing helmet that has left two of itself behind: white in front, then
violet on one side and amber on the other, with speed fins.
"""

from npcs._flagwards import *

WHITER, AMBERR, VIOLETR, VISOR, SILVERR = "F4F6FC", "F0A028", "8030A8", "1C2036", "C0C8D8"


def build(b):
    stand(b, WHITER, VISOR, AMBERR, "drum", "post", "strut", "boot")
    h = Head(b)
    def lid(m, c, segs):
        h(vm.loft([(-.120, .066, .078, 2.2, 0, .010), (-.060, .104, .118, 2.2, 0, .000), (.020, .118, .132, 2.2, 0, -.010), (.090, .092, .108, 2.1, 0, -.026), (.130, .044, .064, 2.0, 0, -.044)], segs, .2, .5), c, m)
    for s, c in ((-1, AMBERR), (1, VIOLETR)):
        lid(tr(.074 * s, .000, -.056) @ rot(y=-7 * s), c, 10)
        for i in range(3):
            y = .070 - i * .064
            h.cut(vm.slab(mirrored([(0, -.012), (.110, -.004), (0, .014)], s), .012, 0, 1), c, tr(.150 * s, y, -.090) @ rot(y=50 * s), ao=False)
    lid(tr(0, 0, .010), WHITER, 13)
    h(ball(.096, .062, .070, 12, 7), VISOR, tr(0, .006, .076))
    h.eye(SILVERR, .134, .004, .058, .010)
    h.cut(vm.slab([(-.140, 0), (.060, 0), (.020, .040), (-.150, .084)], .018, .004, 1), AMBERR, tr(0, .124, -.050) @ rot(y=-90))
    h.cut(k.bar(.026, .014, .120), VIOLETR, tr(0, .132, .010) @ rot(x=-10), ao=False)
    for s, c in ((-1, AMBERR), (1, VIOLETR)):
        h.cut(vm.slab(mirrored([(.030, -.090), (.090, -.060), (.096, -.040), (.030, -.066)], s), .020, 0, 1), c, tr(0, -.004, .120) @ rot(y=20 * s))
    h.beacon(SILVERR, .300, .030, -.030, .110)
    h.back(-.190, .010, .070)
