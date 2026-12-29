"""The Deep Field ward: a small brass telescope on three wooden legs that
follows whoever it sees. Made by Opus 5.6 (Dec 2026).

A stepped brass tube on a cradle, a finder on top, three gold mirrors open
like petals behind it, and a star on its stalk.
"""

from npcs._flagwards import *

OAK, WALN, BRAS, DEEPB, VIOL, MIRR = "A8703F", "6A4326", "D8A347", "8C6224", "4A3278", "F2C766"


def build(b):
    stand(b, OAK, WALN, BRAS, "cog", "post", "twin", "ball")
    h = Head(b)
    along = rot(x=90)
    # The tube, a step wider at each joint toward the lens.
    h(vm.moved(vm.cylinder(.040, .040, .120, 14), along), BRAS, tr(0, 0, -.170))
    h(vm.moved(vm.cylinder(.052, .052, .110, 14), along), WALN, tr(0, 0, -.075))
    h(vm.moved(vm.cylinder(.068, .068, .100, 16), along), BRAS, tr(0, 0, .010))
    for z, w in ((-.075, .052), (.012, .066), (.100, .072)):
        h(hoop(w + .004, .010, 16, 5), DEEPB, tr(0, 0, z))
    h(vm.moved(vm.cylinder(.026, .034, .036, 10), along), DEEPB, tr(0, 0, -.200))
    # The cradle it swings in.
    for s in (-1, 1):
        h.cut(k.block(.016, .150, .040, .004), OAK, tr(.082 * s, -.060, .010))
        h.cut(disc(.022, .012, 10), BRAS, tr(.088 * s, .004, .010) @ rot(y=90 * s), ao=False)
    h.cut(k.block(.190, .022, .060, .005), WALN, tr(0, -.128, .010))
    # Three petals of mirror behind it, two hexagons each.
    for a in (-62, 0, 62):
        m = tr(0, .020, -.085) @ rot(z=-a)
        for y, q in ((.128, .044), (.202, .036)):
            h.cut(vm.slab(ngon(6, q + .007), .010, 0, 1), VIOL, m @ tr(0, y, -.006) @ rot(x=14), ao=False)
            h.cut(vm.slab(ngon(6, q), .012, 0, 1), MIRR, m @ tr(0, y, 0) @ rot(x=14), ao=False)
    # The finder, a tenth of the size and just as serious.
    h(vm.moved(vm.cylinder(.014, .014, .100, 8), along), BRAS, tr(.044, .080, -.040))
    h(hoop(.015, .005, 10, 4), DEEPB, tr(.044, .080, .062))
    h.cut(starry(4, .040, .012, .012), "FFF2D0", tr(-.052, .100, .040) @ rot(x=-30), ao=False)
    h.eye(BRAS, .104, 0, .058, .012)
    h.beacon(BRAS, .320, 0, -.110, .040)
    h.back(-.215, -.050)
