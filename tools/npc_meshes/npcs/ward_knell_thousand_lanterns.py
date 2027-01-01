"""The Thousand Lanterns ward: it waits up. Made by Opus 5.6 (Dec 2026).

A big paper lantern with the lens in its belly under a small tiled roof, six
little ones on cords round it and a bronze bell on the back.
"""

from npcs._flagwards import *

PAPER, WARM, CAP, WOODL, BRONZE, DEEPL = "F8D48A", "F0A858", "5A3040", "6E4438", "B8894A", "3A2632"


def build(b):
    stand(b, WOODL, DEEPL, BRONZE, "tub", "bamboo", "plank", "pad")
    h = Head(b)
    h(vm.lathe([(.060, -.112), (.106, -.084), (.128, -.020), (.126, .030), (.100, .084), (.060, .104)], 14), PAPER, tr(0, 0, -.010), ao=False)
    for y, r in ((-.084, .107), (-.050, .121), (-.014, .129), (.022, .128), (.056, .116), (.086, .099)):
        h(vm.torus(r, .005, 16, 3), WARM, tr(0, y, -.010), ao=False)
    for y in (-.116, .110):
        h.cut(vm.cylinder(.064, .064, .018, 12), CAP, tr(0, y - .009, -.010))
    roof = [(-.216, .030), (-.196, .000), (-.110, -.004), (.110, -.004), (.196, .000), (.216, .030), (.100, .042), (.030, .084), (-.030, .084), (-.100, .042)]
    h.cut(vm.slab(roof, .190, .008, 1), CAP, tr(0, .140, -.020))
    h.cut(k.block(.070, .018, .210, .004), BRONZE, tr(0, .230, -.020))
    def lamp(m, s):
        h(vm.lathe([(.016 * s, -.026 * s), (.032 * s, 0), (.016 * s, .026 * s)], 8), WARM, m, ao=False)
        for y in (-.030, .024):
            h.cut(vm.cylinder(.017 * s, .017 * s, .007, 7), CAP, m @ tr(0, y * s, 0), ao=False)
    for s in (-1, 1):
        for x, z, l, q in ((.200, .056, .070, 1.0), (.204, -.070, .100, .9), (.152, .070, .034, .72)):
            h(vm.tube([(x * s, .150, z), (x * s, .150 - l, z)], .003, 3), DEEPL, ao=False)
            lamp(tr(x * s, .122 - l, z), q)
    h(vm.lathe([(.040, -.050), (.032, -.030), (.028, .010), (.012, .030)], 10), BRONZE, tr(0, .070, -.176))
    h(vm.tube([(0, .150, -.100), (0, .150, -.176), (0, .096, -.176)], .006, 4), WOODL)
    h.eye(BRONZE, .110, -.002, .060)
    h.beacon(BRONZE, .306, 0, -.020, .234)
    h.back(-.142, -.040)
