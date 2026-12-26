"""The Oathkeeper ward: it is one word long. Made by Opus 5.6 (Dec 2026).

A silver winged helm with a gold brow, and behind it a sword standing point up
with its one word written down the blade. A sealed oath hangs below.
"""

from npcs._flagwards import *

SILVERO, GOLDO, BLUEO, WORD, PARCH, SEAL = "D8DEEC", "EDBE54", "3A4C9A", "FFB040", "FFF2D0", "C8344A"


def build(b):
    stand(b, SILVERO, BLUEO, GOLDO, "block", "fluted", "strut", "boot")
    h = Head(b)
    h(vm.lathe([(.090, -.130), (.112, -.070), (.120, .010), (.106, .084), (.064, .136), (.010, .156)], 13), SILVERO)
    h(vm.band(.040, .070, .124, .124, 2, .014, 14), GOLDO)
    h.cut(vm.slab([(0, -.080), (.020, -.060), (.020, .100), (0, .130), (-.020, .100), (-.020, -.060)], .024, .004, 1), GOLDO, tr(0, .060, .100) @ rot(x=-10))
    h.cut(vm.slab(ngon(8, .086, 22.5), .040, .008, 1), BLUEO, tr(0, -.030, .080))
    h.eye(GOLDO, .100, -.030, .058)
    for s in (-1, 1):
        h.wing(WHITE, s, (.104, .010, -.006), 5, .220, .052, 18, 74, GOLDO, 30)
        h(disc(.026, .016, 9), GOLDO, tr(.110 * s, .016, .010) @ rot(y=70 * s))
        h.cut(vm.slab(mirrored([(.030, -.130), (.086, -.120), (.100, -.030), (.074, -.040), (.066, -.090)], s), .024, .004, 1), SILVERO, tr(0, 0, .086) @ rot(y=18 * s))
    m = tr(0, .060, -.150)
    h.cut(vm.slab([(-.022, -.080), (.022, -.080), (.022, .230), (0, .280), (-.022, .230)], .014, .004, 1), SILVERO, m)
    h.cut(k.block(.130, .024, .030, .006), GOLDO, m @ tr(0, -.084, 0))
    h(vm.cylinder(.012, .012, .070, 7), BLUEO, m @ tr(0, -.160, 0))
    h(ball(.020, segs=8, rings=5), GOLDO, m @ tr(0, -.170, 0))
    for z in (-.010, .010):
        h(vm.tube([(math.sin(i * 1.5) * .010, .060 + i * .016, z) for i in range(10)], .0045, 4), WORD, m, ao=False)
    h.cut(k.bar(.060, .080, .006), PARCH, tr(.066, -.140, .096) @ rot(z=-8), ao=False)
    h.mark(vm.tube([(-.016, 0, 0), (-.006, .012, 0), (.004, 0, 0), (.016, .010, 0)], .003, 4), BLUEO, tr(.066, -.128, .101) @ rot(z=-8), ao=False)
    h(disc(.012, .008, 8), SEAL, tr(.070, -.160, .098), ao=False)
    h.beacon(GOLDO, .306, 0, -.040, .130, .008)
    h.back(-.120, -.070)
