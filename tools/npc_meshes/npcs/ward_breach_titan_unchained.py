"""The Titan Unchained ward: he took the mountain with him. Made by Opus 5.6 (Dec 2026).

A bronze helm with a slit for the lens, a snow-topped peak on each shoulder and
the ends of a broken chain hanging from both.
"""

from npcs._flagwards import *

BRONZE, DEEP, LIGHT, ROCK, SNOW, IRON = "B9783A", "6E3F20", "E8B06A", "6E6878", "FFFFFF", "4A4C58"


def build(b):
    stand(b, BRONZE, IRON, LIGHT, "rock", "chain", "beast", "disc")
    h = Head(b)
    h(vm.lathe([(.096, -.130), (.116, -.060), (.124, .030), (.110, .100), (.066, .148), (.010, .164)], 14), BRONZE)
    h.cut(k.block(.180, .044, .070, .010), LIGHT, tr(0, .076, .082) @ rot(x=8))
    for s in (-1, 1):
        h.cut(vm.slab(mirrored([(.026, -.128), (.092, -.110), (.108, .050), (.070, .056), (.060, -.050)], s), .034, .006, 1), LIGHT, tr(0, 0, .094) @ rot(y=16 * s))
    h.eye(DEEP, .112, .002, .056, .012)
    h.cut(vm.slab([(-.110, 0), (.060, 0), (.100, .070), (.040, .130), (-.060, .120), (-.120, .060)], .030, .006, 1), DEEP, tr(0, .110, -.010) @ rot(y=90))
    for s in (-1, 1):
        m = tr(.180 * s, -.060, -.030)
        h(rock(.090, .056, .090, 5 + s, 14), ROCK, m @ tr(0, -.030, 0), flat=True)
        h.cut(vm.lathe([(.084, 0), (.050, .090), (.004, .190)], 6), ROCK, m)
        h.cut(vm.lathe([(.056, 0), (.046, .034), (.004, .096)], 6), SNOW, m @ tr(0, .098, 0))
        h.cut(vm.lathe([(.044, 0), (.022, .060), (.003, .100)], 5), ROCK, m @ tr(-.044 * s, .006, .046))
        for i in range(3):
            h(vm.moved(vm.torus(.022, .008, 8, 4), scl(1, 1, 1.35)), IRON, m @ tr(.030 * s, -.080 - i * .044, .060) @ rot(y=90 * i) @ rot(x=90), ao=False)
    h.beacon(LIGHT, .300, 0, -.040, .140)
    h.back(-.128)
