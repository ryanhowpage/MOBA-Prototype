"""The Murder Of Crows ward: she has a name for this one. Made by Opus 5.6 (Dec 2026).

A big black crow with ruffled wings, a crooked gold crown and the lens for its
one good eye, over a pale beak. It has the feet for the job.
"""

from npcs._flagwards import *

BLACK, SHEEN, EDGE, BEAK, CROWN, BONE = "26262F", "42465E", "C6D2E8", "8C8478", "E6B244", "E8E0CC"


def build(b):
    stand(b, BLACK, "17171D", EDGE, "leaves", "trunk", "rod", "claw")
    h = Head(b)
    h(ball(.128, .134, .128, 11, 8), BLACK, tr(0, .010, -.010))
    h(vm.loft([(0, .064, .046, 2.0), (.070, .046, .036, 2.0, 0, .004), (.150, .010, .012, 2.0, 0, .024)], 9, 0, .4), BEAK, tr(0, -.054, .086) @ rot(x=98))
    h.mark(vm.tube([(-.048, -.064, .106), (0, -.066, .204), (.048, -.064, .106)], .004, 4), BLACK, ao=False)
    h.eye(EDGE, .108, .044, .056, .011)
    for i, m in enumerate(ring(9, .080)):
        if abs(i - 4.5) > 1:
            h.cut(spike(.040, .062, .012), SHEEN, tr(0, .044, .076) @ m @ rot(x=-20), ao=False)
    for s in (-1, 1):
        h.wing(BLACK, s, (.080, .080, -.050), 5, .190, .062, 100, 176, EDGE, 40)
        h.wing(SHEEN, s, (.090, .080, -.030), 3, .110, .056, 104, 170, None, 40)
    for i in range(4):
        h.cut(feather(.050, .150 - i * .012, .010), BLACK if i % 2 else SHEEN, tr(0, -.060, -.110) @ rot(x=-150 + i * 6) @ rot(z=-24 + i * 16), ao=False)
    crown = tr(.016, .134, -.014) @ rot(z=-10)
    h(vm.band(0, .030, .066, .066, 2, .010, 12), CROWN, crown)
    for i, m in enumerate(spin(6)):
        h.cut(spike(.040, .064, .010), CROWN, crown @ m @ tr(0, .022, .060))
        h(ball(.009, segs=6, rings=4), "D0344E" if i % 2 else BONE, crown @ m @ tr(0, .012, .068), ao=False)
    h.beacon(CROWN, .300, .030, -.014, .130)
    h.back(-.166, .020)
