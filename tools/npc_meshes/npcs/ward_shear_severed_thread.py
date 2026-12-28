"""The Severed Thread ward: measured once. Made by Opus 5.6 (Dec 2026).

A big spool of violet thread lying on its side with the lens in its end, silver
shears standing open behind it and one gold thread, cut.
"""

from npcs._flagwards import *

SPOOL, THREADV, THREADL, SILVERH, GOLDH = "C89A64", "6A4AC0", "A88AF0", "D4DCE8", "F4CC5A"


def build(b):
    stand(b, SPOOL, THREADV, SILVERH, "tub", "cord", "rod", "disc")
    h = Head(b)
    h(vm.moved(vm.cylinder(.100, .100, .150, 11), tr(0, 0, -.090) @ rot(x=90)), THREADV)
    for i in range(6):
        h(hoop(.102, .009, 12, 4), THREADL if i % 2 else THREADV, tr(0, 0, -.074 + i * .023) @ rot(y=4), ao=False)
    for z in (-.110, .060):
        h(disc(.130, .026, 14), SPOOL, tr(0, 0, z))
    h.eye(GOLDH, .090, 0, .062)
    for m in ring(6, .108):
        h.mark(ball(.008, segs=5, rings=3), GOLDH, tr(0, 0, .088) @ m, ao=False)
    for s in (-1, 1):  # blades up, bows down
        m = tr(0, .060, -.140 - .010 * s) @ rot(z=-24 * s)
        h.cut(vm.slab(mirrored([(-.020, -.030), (.016, -.030), (.022, .110), (-.006, .280), (-.018, .120)], s), .012, .003, 1), SILVERH, m)
        h(vm.tube([(0, -.020, 0), (-.010 * s, -.090, 0)], .012, 6), GOLDH, m)
        h(vm.moved(vm.torus(.038, .012, 11, 4), scl(1, 1, 1.25)), GOLDH, m @ tr(-.016 * s, -.132, 0) @ rot(x=90))
    h(disc(.018, .040, 9), GOLDH, tr(0, .060, -.160))
    h(vm.tube(curve((.100, -.040, .000), (.220, -.080, .040), (.200, .060, .010), 6) + [(.150, .150, -.040), (.090, .230, -.100)], .006, 5), GOLDH, ao=False)
    h(vm.tube(curve((-.040, .270, -.100), (-.150, .260, -.060), (-.200, .150, -.020), 5), .006, 5), GOLDH, ao=False)
    for x, y, z in ((.200, .060, .020), (-.200, .150, -.020), (-.140, .240, -.060)):
        h.cut(starry(4, .024, .008, .010), THREADL, tr(x, y, z), ao=False)
    h.beacon(SILVERH, .310, 0, -.060, .090)
    h.back(-.178, -.010, .050)
