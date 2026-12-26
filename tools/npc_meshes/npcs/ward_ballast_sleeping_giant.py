"""The Sleeping Giant ward: a boulder with a village on it, one eye open. Made by Opus 5.6 (Dec 2026).

A mossy stone head with closed lids and a turf cap; two tiny lit houses, a
tree and a sheep on top. From above: a green hill with red roofs.
"""

from npcs._flagwards import *

STONE, DARKS, TURF, GRASS, WALL, ROOF, LEAF = "8E9494", "5E6668", "5C9A48", "86BE58", "F4E4C4", "C8553C", "3E7A3C"


def build(b):
    stand(b, STONE, DARKS, TURF, "rock", "trunk", "beast", "stone")
    h = Head(b)
    h(rock(.158, .140, .142, 3, 26), STONE, tr(0, -.010, 0), flat=True)
    h(dome(.166, .110, .152, .12, 1, 4, 14), TURF, tr(0, .034, -.008))
    for i, m in enumerate(spin(9)):
        h.cut(spike(.044, .040 + .012 * (i % 2), .018), TURF, m @ tr(0, .064, .146) @ rot(x=168), ao=False)
    h.eye(DARKS, .122, -.010, .058, .012)
    h.cut(k.block(.170, .036, .052, .012), STONE, tr(0, .060, .122) @ rot(x=18))
    h.cut(k.block(.070, .040, .040, .010), STONE, tr(0, -.096, .116))
    h.mark(vm.tube(curve((-.060, -.118, .116), (0, -.140, .130), (.060, -.118, .116)), .006, 4), DARKS, ao=False)
    for x, z, s, t in ((-.062, .010, 1.0, 20), (.050, -.060, .82, -30)):
        m = tr(x, .150 - z * .1, z) @ rot(y=t) @ scl(s, s, s)
        h.cut(k.block(.066, .062, .056, .004), WALL, m @ tr(0, .020, 0))
        h.cut(vm.slab([(-.046, 0), (.046, 0), (0, .050)], .070, 0, 1), ROOF, m @ tr(0, .050, 0))
        h.mark(k.bar(.018, .020, .004), "FFC04A", m @ tr(.012, .024, .029), ao=False)
        h.cut(k.bar(.012, .030, .012), DARKS, m @ tr(.022, .090, -.012))
    h(vm.cylinder(.010, .008, .060, 5), BARK, tr(.076, .110, .038))
    h.cut(rock(.042, .044, .042, 2, 12), LEAF, tr(.076, .186, .038))
    h(ball(.022, .017, .017, 7, 5), WHITE, tr(-.002, .152, .072))
    h(ball(.009, segs=5, rings=4), DARK, tr(.018, .160, .078))
    h.beacon(BARK, .290, -.004, -.050, .130)
    h.back(-.148, -.010)
