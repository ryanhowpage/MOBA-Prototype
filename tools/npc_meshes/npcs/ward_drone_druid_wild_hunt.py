"""The Wild Hunt ward: the horn, then the wolves, then this. Made by Opus 5.6 (Dec 2026).

A carved stag mask with broad antlers, leaves on its brow and the lens where a
stag wears its white blaze.
"""

from npcs._flagwards import *

CARVED, GRAIN, CREAM, MOSS, PALE, ANTLER = "9A6A3E", "5E3E26", "E8D4A8", "4E8A4A", "A8F0D8", "D8C49A"


def build(b):
    stand(b, CARVED, GRAIN, MOSS, "leaves", "trunk", "root", "hoof")
    h = Head(b)
    face = [(0, -.170), (.044, -.156), (.058, -.090), (.100, .010), (.096, .090), (.050, .136), (-.050, .136), (-.096, .090), (-.100, .010), (-.058, -.090), (-.044, -.156)]
    h.cut(vm.slab(face, .070, .016, 1), CARVED, tr(0, 0, .030))
    h(ball(.090, .100, .080, 10, 7), GRAIN, tr(0, .020, -.030))
    h.cut(vm.slab([(0, -.160), (.030, -.148), (.036, -.070), (0, -.040), (-.036, -.070), (-.030, -.148)], .020, .004, 1), CREAM, tr(0, 0, .068))
    for s in (-1, 1):
        h.mark(ball(.010, .007, .006, 6, 4), PIT, tr(.016 * s, -.140, .078), ao=False)
        h.mark(vm.slab(mirrored([(.060, .000), (.088, .024), (.066, .030)], s), .008, 0, 1), PALE, tr(0, -.040, .068), ao=False)
        h.cut(feather(.052, .110, .016), CARVED, tr(.090 * s, .080, .010) @ rot(y=20 * s) @ rot(z=-78 * s))
        h.cut(feather(.028, .080, .020), CREAM, tr(.094 * s, .080, .014) @ rot(y=20 * s) @ rot(z=-78 * s))
        main = curve((.040, .120, .000), (.190, .170, -.030), (.200, .360, -.020), 7)
        h(horn(bend(main, s), .020, .006, 6), ANTLER)
        for i, t in ((2, (.080, .270, .030)), (3, (.244, .200, .020)), (4, (.130, .330, .030)), (5, (.262, .290, .000))):
            h(horn(bend(curve(main[i], tuple((p + q) / 2 + (.014 if n == 1 else 0) for n, (p, q) in enumerate(zip(main[i], t))), t, 3), s), .013, .003, 5), ANTLER)
        for i in range(3):
            h.cut(feather(.034, .070, .008), MOSS if i % 2 else PALE, tr(.020 * s + .024 * s * i, .126, .058) @ rot(x=-20) @ rot(z=(-30 - 30 * i) * s), ao=False)
    h.eye(CREAM, .084, .040, .056, .011)
    h.beacon(GRAIN, .290, 0, -.030, .110)
    h.back(-.116, .010, .070)
