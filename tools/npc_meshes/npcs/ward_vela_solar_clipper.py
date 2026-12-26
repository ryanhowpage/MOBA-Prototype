"""The Solar Clipper ward: the sunrise was not in use. Made by Opus 5.6 (Dec 2026).

A small gold and plum ship with the lens in its bow, and for a sail a whole
rising sun, fanned out in ribs of gold, coral and rose.
"""

from npcs._flagwards import *

HULLV, GILTV, SAILV, CORALV, ROSEV, DECK = "6A2E50", "F0C04C", "FFE49A", "F69A5A", "EC6A78", "D8A468"


def build(b):
    stand(b, HULLV, "42203A", GILTV, "ring", "cord", "wavy", "disc")
    h = Head(b)
    h(vm.loft([(-.150, .020, .080, 2.0, 0, .000), (-.100, .070, .130, 1.8, 0, .000), (-.040, .110, .160, 1.8, 0, .000), (.020, .124, .180, 1.8, 0, .000)], 13, 0, 0), HULLV)
    h(vm.moved(vm.torus(.124, .011, 20, 4), scl(1, 1, 1.42)), GILTV, tr(0, .020, 0))
    h.cut(k.block(.170, .008, .250, .002), DECK, tr(0, .026, -.010))
    h.eye(GILTV, .158, -.034, .056, .012)
    for i in range(9):  # the fan, rib by rib
        a = -72 + 18 * i
        m = tr(0, .036, -.040) @ rot(z=-a)
        l = .270 - .050 * abs(a / 72) ** 2
        c = (GILTV, CORALV, ROSEV)[i % 3]
        h.cut(vm.slab([(-.010, .040), (.010, .040), (.050 * l / .27, l * .92), (0, l), (-.050 * l / .27, l * .92)], .010, 0, 1), c, m @ tr(0, 0, -.004 * (i % 2)), ao=False)
        h(vm.tube([(0, .040, .008), (0, l, .008)], .004, 4), SAILV, m, ao=False)
    h(disc(.066, .022, 14), SAILV, tr(0, .044, -.046), ao=False)
    h(vm.cylinder(.008, .004, .130, 5), GILTV, tr(0, .020, .150) @ rot(x=64), ao=False)
    h.cut(k.block(.120, .060, .060, .006), HULLV, tr(0, .046, -.150))
    for x in (-.036, 0, .036):
        h.mark(k.bar(.020, .024, .004), SAILV, tr(x, .046, -.181), ao=False)
    h(vm.tube(curve((0, .306, -.040), (.060, .330, -.040), (.110, .290, -.050), 4), .006, 4, radii=[.008, .008, .006, .004, .002]), ROSEV, ao=False)
    h.beacon(GILTV, .326, 0, -.050, .280, .006)
    h.back(-.186, -.030, .070)
