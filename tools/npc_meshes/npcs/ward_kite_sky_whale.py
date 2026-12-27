"""The Sky Whale ward: she bought more string. Made by Opus 5.6 (Dec 2026).

A round slate gray whale with patches on its back, floating a little nose-up, with
two silk kites tied to its tail and the lens on its forehead.
"""

from npcs._flagwards import *

BLUEW, DEEPW, BELLYW, CORAL, AMBER, TEALW, STRING = "7E95A4", "4C6070", "EAF4FF", "F07A64", "F6C04A", "48C0A8", "FFFFFF"


def build(b):
    stand(b, BLUEW, DEEPW, CORAL, "cloud", "cord", "wavy", "ball")
    h = Head(b, rot(x=-18))
    h(ball(.148, .122, .160, 14, 9), BLUEW, tr(0, .010, -.010))
    h(ball(.128, .090, .150, 12, 7), BELLYW, tr(0, -.040, .004))
    for x in (-.070, -.036, 0, .036, .070):
        h(vm.tube([(x, -.118 + abs(x) * .4, .060), (x * .9, -.070 + abs(x) * .2, .132)], .004, 4), "A8C0DC", ao=False)
    h.eye(BELLYW, .136, .024, .056)
    for s in (-1, 1):
        h(ball(.015, .017, .010, 7, 5), PIT, tr(.122 * s, -.004, .092) @ rot(y=56 * s), ao=False)
        h(ball(.005, segs=5, rings=3), WHITE, tr(.128 * s, .003, .098), ao=False)
        h.cut(feather(.072, .120, .018), DEEPW, tr(.120 * s, -.050, .000) @ rot(y=-20 * s) @ rot(z=-124 * s))
        h.cut(feather(.076, .130, .018), DEEPW, tr(.006 * s, .116, -.216) @ rot(x=-20) @ rot(z=-58 * s))
    h(vm.tube(curve((0, .010, -.120), (0, .010, -.200), (0, .120, -.214), 4), .03, 7, radii=[.070, .050, .034, .026, .022]), BLUEW)
    for x, y, z, c, t in ((-.070, .096, .030, AMBER, 20), (.060, .108, -.020, CORAL, -14), (-.030, .118, -.070, TEALW, 40)):
        n = vm.Vector((x / .148 ** 2, (y - .01) / .122 ** 2, z / .160 ** 2)).normalized()
        h.cut(k.bar(.052, .046, .012), c, k.place((x, y, z), n) @ rot(z=t), ao=False)
    for s, y, c, d in ((-1, .240, CORAL, AMBER), (1, .280, TEALW, AMBER)):
        m = tr(.172 * s, y, -.090) @ rot(y=12 * s) @ rot(z=-24 * s)
        h.cut(vm.slab([(-.044, 0), (0, -.076), (0, .062)], .010, 0, 1), c, m, ao=False)
        h.cut(vm.slab([(.044, 0), (0, .062), (0, -.076)], .010, 0, 1), d, m, ao=False)
        h(vm.tube(curve((.172 * s, y, -.090), (.100 * s, y - .030, -.150), (0, .100, -.206), 4), .0035, 4), STRING, ao=False)
        for i in range(2):
            h.cut(k.bar(.022, .010, .008), c, m @ tr(.004 * i, -.090 - i * .022, 0) @ rot(z=30), ao=False)
    h.beacon(BLUEW, .290, 0, .010, .110)
    h.back(-.166, -.030, .070)
