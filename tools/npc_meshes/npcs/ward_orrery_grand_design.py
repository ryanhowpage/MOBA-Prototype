"""The Grand Design ward: the first one had a small error. Made by Opus 5.6 (Dec 2026).

A brass orrery: the lens for a sun in a toothed ring, four planets on arms of
different lengths and a big clock gear behind.
"""

from npcs._flagwards import *

BRASSR, DEEPR, STEELR, SUNR = "DDA94A", "7E5424", "C4CAD4", "FFE9A8"
WORLDS = (("C87848", .110, .020, 30), ("5A9ADC", .160, .028, 115), ("D05A48", .200, .023, 215), ("E4C48A", .222, .036, 300))


def build(b):
    stand(b, BRASSR, DEEPR, STEELR, "cog", "screw", "rod", "ball")
    h = Head(b)
    h(ball(.096, segs=10, rings=6), DEEPR)
    h.cut(k.gear(.150, .086, 10, .024, .018), BRASSR, tr(0, 0, .040))
    h(hoop(.088, .012, 14, 4), SUNR, tr(0, 0, .060))
    h.eye(SUNR, .092, 0, .062)
    h.cut(k.gear(.110, .040, 8, .020, .018), STEELR, tr(-.070, .060, -.086))
    h.cut(k.gear(.076, .026, 6, .020, .016), BRASSR, tr(.080, -.030, -.090))
    h(vm.cylinder(.018, .014, .130, 6), BRASSR, tr(0, .080, -.010))
    for i, (c, r, q, a) in enumerate(WORLDS):
        y = .200 - i * .022
        x, z = math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r
        h(vm.torus(.022, .008, 7, 4), STEELR if i % 2 else BRASSR, tr(0, y, -.010))
        h(vm.tube([(0, y, -.010), (x, y, z - .010), (x, y + .030, z - .010)], .005, 3), BRASSR, ao=False)
        h(ball(q, segs=7, rings=5), c, tr(x, y + .030 + q * .8, z - .010), ao=False)
        if i == 3:
            h(vm.torus(.054, .007, 11, 4, .4), SUNR, tr(x, y + .030 + q * .8, z - .010) @ rot(x=18, z=-14), ao=False)
        if i == 1:
            h(ball(.010, segs=5, rings=4), STEELR, tr(x + .040, y + .064, z), ao=False)
    h(vm.lathe([(.070, -.140), (.080, -.120), (.050, -.090)], 8), BRASSR)
    h.beacon(BRASSR, .300, 0, -.010, .200)
    h.back(-.104, -.010)
