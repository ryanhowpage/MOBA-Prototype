"""The Heavyweight ward: gloves up. Made by Opus 5.6 (Dec 2026).

A champion's gold belt plate round the lens with a red boxing glove raised on
each side, on a copper-wound ring post.
"""

from npcs._flagwards import *

RED, DEEP, CUFF, GILT, LEATHER, COPPER = "D83A34", "8E1E24", "F6F0E4", "E8B448", "2C2630", "D8854A"


def build(b):
    stand(b, COPPER, LEATHER, GILT, "drum", "cord", "rod", "boot")
    h = Head(b)
    h(ball(.092, .104, .080, 8, 6), LEATHER, tr(0, -.020, -.040))
    h.cut(vm.slab(ngon(8, .134, 22.5, 1, .92), .040, .010, 1), GILT, tr(0, -.006, .030))
    h.cut(vm.slab(ngon(8, .104, 22.5, 1, .92), .012, 0, 1), LEATHER, tr(0, -.006, .054))
    for m in ring(8, .116):
        h(ball(.010, segs=6, rings=4), CUFF, tr(0, -.006, .052) @ scl(1, .92, 1) @ m, ao=False)
    h.eye(GILT, .072, -.006, .060)
    h.cut(starry(5, .034, .015, .016), GILT, tr(0, .134, .040))
    h.cut(vm.slab([(-.226, -.040), (.226, -.040), (.226, .020), (-.226, .020)], .018, .004, 1), LEATHER, tr(0, -.010, -.030))
    for s in (-1, 1):
        m = tr(.172 * s, .110, -.020) @ rot(z=-10 * s) @ rot(x=-10)
        h(vm.loft([(-.090, .046, .044, 2.2), (-.040, .050, .050, 2.2), (.020, .078, .072, 2.3, 0, .006), (.080, .080, .072, 2.3, 0, .012), (.112, .056, .054, 2.2, 0, .012)], 9, 0, .5), RED, m)
        h(vm.band(-.092, -.040, .056, .056, 2, .012, 10), CUFF, m)
        h.mark(vm.band(-.072, -.060, .058, .058, 2, .004, 10), DEEP, m, ao=False)
        h(ball(.030, .052, .034, 8, 6), RED, m @ tr(-.060 * s, .020, .046) @ rot(z=16 * s))
        h.mark(k.bar(.060, .006, .006), DEEP, m @ tr(0, .058, .080), ao=False)
        h.cut(k.block(.050, .044, .010, .004), GILT, tr(.190 * s, -.010, -.014))
    h.beacon(COPPER, .300, 0, -.050, .060)
    h.back(-.128)
