"""The Oasis ward: the pool is real, the palace is a rumor. Made by Opus 5.6 (Dec 2026).

A small rose-white palace with a gold-tipped dome, the lens in its archway, one
palm each side and a blue pool at its foot.
"""

from npcs._flagwards import *

WALLO, DOMEO, SANDO, POOL, PALM, TRUNK = "FFF0DC", "F4B08A", "E8C080", "3CB8D8", "4AA050", "9A6A40"


def build(b):
    stand(b, SANDO, TRUNK, POOL, "ring", "trunk", "wavy", "paw")
    h = Head(b)
    h(vm.lathe([(.060, -.150), (.130, -.130), (.150, -.108), (.146, -.096)], 14), SANDO, tr(0, 0, .020))
    h(vm.cylinder(.134, .134, .008, 14), POOL, tr(0, -.100, .020), ao=False)
    h.cut(k.block(.190, .170, .130, .008), WALLO, tr(0, -.012, -.030))
    h.cut(k.block(.206, .016, .146, .004), DOMEO, tr(0, .076, -.030))
    h(vm.lathe([(.070, .080), (.092, .112), (.084, .156), (.044, .196), (.010, .226)], 14), DOMEO, tr(0, 0, -.030))
    h.cut(moon(.024, .020, .010, .008, 9), GOLD, tr(0, .246, -.030) @ rot(z=90), ao=False)
    h.cut(vm.slab([(-.078, -.090), (.078, -.090), (.078, .030), (.050, .066), (0, .090), (-.050, .066), (-.078, .030)], .020, .004, 1), DOMEO, tr(0, 0, .040))
    h.eye(GOLD, .060, 0, .060, .012)
    for s in (-1, 1):
        x = .112 * s
        h(vm.cylinder(.022, .018, .200, 8), WALLO, tr(x, -.090, -.070))
        h(vm.lathe([(.024, 0), (.032, .018), (.022, .044), (.002, .070)], 8), DOMEO, tr(x, .110, -.070))
        t = [(.150 * s, -.120, .040), (.170 * s, -.020, .036), (.196 * s, .080, .020)]
        h(vm.tube(t, .012, 5, radii=[.015, .012, .010]), TRUNK)
        for i in range(6):
            a = 60 * i + 12
            h.cut(feather(.030, .090, .008), PALM, tr(.196 * s, .080, .020) @ rot(y=a) @ rot(x=66 + 20 * (i % 2)), ao=False)
        h(ball(.012, segs=5, rings=4), TRUNK, tr(.190 * s, .070, .030), ao=False)
    h.beacon(GOLD, .310, 0, -.060, .180, .007)
    h.back(-.100, -.010)
