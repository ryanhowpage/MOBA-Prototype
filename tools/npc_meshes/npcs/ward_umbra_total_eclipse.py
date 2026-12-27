"""The Total Eclipse ward: everyone wore the glasses. Made by Opus 5.6 (Dec 2026).

A black disk with a white crown of light standing off its rim, one bead of sun
at the edge, and the paper glasses pushed up on top.
"""

from npcs._flagwards import *

BLACKU, NIGHTU, CORONA, PALEU, BEAD, CARDU = "101018", "2C2C48", "FFFFFF", "C8D0EE", "FFD870", "E8583C"


def build(b):
    stand(b, BLACKU, NIGHTU, PALEU, "ring", "post", "wavy", "ball")
    h = Head(b)
    h(ball(.134, .134, .100, 16, 10), BLACKU)
    h(hoop(.142, .009, 28, 5), CORONA, tr(0, 0, -.010), ao=False)
    for i, m in enumerate(ring(16, .146)):
        l = (.110, .046, .074, .040)[i % 4]
        h.cut(spike(.034, l, .012, 0), CORONA if i % 2 == 0 else PALEU, tr(0, 0, -.018) @ m, ao=False)
    h(ball(.022, segs=8, rings=6), BEAD, tr(.100, .100, .004), ao=False)
    h.cut(starry(4, .052, .010, .010), BEAD, tr(.100, .100, .016), ao=False)
    h(hoop(.098, .004, 22, 4), NIGHTU, tr(0, 0, .068), ao=False)
    h.eye(PALEU, .092, 0, .060)
    g = tr(0, .118, .066) @ rot(x=-46)
    h.cut(vm.slab([(-.086, -.026), (-.018, -.026), (0, -.010), (.018, -.026), (.086, -.026), (.090, .026), (-.090, .026)], .008, 0, 1), WHITE, g, ao=False)
    for s in (-1, 1):
        h.mark(k.bar(.052, .030, .012), BEAD, g @ tr(.048 * s, -.001, 0), ao=False)
        h.cut(k.bar(.006, .018, .120), CARDU, g @ tr(.088 * s, .008, -.060), ao=False)
    h.mark(k.bar(.170, .006, .012), CARDU, g @ tr(0, .021, 0), ao=False)
    for x, y in ((-.080, .050), (-.090, -.060), (.084, -.066)):
        h.mark(starry(4, .014, .005, .006), CORONA, tr(x, y, .076) @ rot(y=x * 360), ao=False)
    h.beacon(PALEU, .320, 0, -.040, .110)
    h.back(-.114, 0)
