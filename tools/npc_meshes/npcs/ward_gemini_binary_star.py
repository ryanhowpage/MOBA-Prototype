"""The Binary Star ward: two suns that never let go. Made by Opus 5.6 (Dec 2026).

A gold sun and a pale violet one stand on either side of the lens, joined by a
tilted ring of orbits and a thread of light.
"""

from npcs._flagwards import *

GOLDS, PALE, NIGHT, BRASSS, CREAMS, VIOLET = "F2B84A", "CDBCE8", "3A3450", "C89A50", "FFF0C8", "8A72B4"


def build(b):
    stand(b, NIGHT, "26223A", BRASSS, "drum", "screw", "twin", "disc")
    h = Head(b)
    h(ball(.092, segs=10, rings=6), NIGHT)
    h(hoop(.084, .014, 14, 4), BRASSS, tr(0, 0, .058))
    for s, c, d, r in ((-1, GOLDS, BRASSS, .074), (1, PALE, VIOLET, .060)):
        m = tr(.180 * s, .060 * -s, -.010)
        h(ball(r, segs=10, rings=6), c, m, ao=False)
        for i in range(7):  # a crown of small loops
            h(vm.torus(.019, .005, 6, 3), c, m @ rot(z=51.4 * i) @ tr(0, r + .008, 0) @ rot(x=90), ao=False)
        for x, y in ((-.020, .022), (.026, -.008), (-.006, -.034)):
            h.mark(ball(.012, .009, .005, 6, 4), d, m @ tr(x, y, math.sqrt(max(0, r * r - x * x - y * y)) - .001), ao=False)
    for i, (r, a, c) in enumerate(((.262, 16, BRASSS), (.236, 24, VIOLET))):
        h(vm.moved(vm.torus(r, .007, 20, 3), scl(1, 1, .56)), c, tr(0, 0, -.012) @ rot(z=-a, x=20 + 8 * i), ao=False)
    h(vm.tube(curve((-.130, .044, .050), (0, .150, .050), (.140, -.030, .040), 9), .008, 4), CREAMS, ao=False)
    h.cut(star4(.040, .012), CREAMS, tr(-.004, .098, .060), ao=False)
    h.eye(CREAMS, .080, 0, .058)
    h(vm.lathe([(.064, -.140), (.076, -.116), (.046, -.080)], 10), BRASSS)
    h.beacon(BRASSS, .280, 0, -.040, .070)
    h.back(-.096, -.010)
