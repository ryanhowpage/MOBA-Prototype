"""The Last Aria ward: a mask in front of the pipes. Made by Opus 5.6 (Dec 2026).

An opera mask, white on one side and black and cracked on the other, held in
front of a fan of gold organ pipes, with a rose and a black swan's plume.
"""

from npcs._flagwards import *

WHITE_M, BLACK_M, PIPE, SHADOW, ROSE, SILK = "FBF8F2", "2A2632", "E6B750", "8A5F22", "D0344E", "8E1E3A"


def build(b):
    stand(b, WHITE_M, SILK, PIPE, "ring", "fluted", "wavy", "hoof")
    h = Head(b)
    h(ball(.110, .110, .080, 9, 6), SILK, tr(0, -.010, -.030))
    for i in range(9):
        t = i - 4
        l = .330 - .026 * abs(t)
        m = tr(t * .044, -.110, -.080) @ rot(z=-t * 4)
        h(vm.cylinder(.020, .020, l, 6), PIPE, m, ao=False)
        h.mark(k.bar(.018, .034, .006), SHADOW, m @ tr(0, l - .070, .020), ao=False)
    h.cut(k.block(.400, .034, .060, .006), SHADOW, tr(0, -.106, -.080))
    side = [(0, .056), (.050, .080), (.130, .110), (.170, .070), (.150, -.010), (.090, -.070), (.030, -.056), (0, -.020)]
    for s, c in ((-1, WHITE_M), (1, BLACK_M)):
        h.cut(vm.slab(mirrored(side, s), .026, .008, 1), c, tr(0, .010, .056) @ rot(y=14 * s))
        h.mark(ball(.030, .016, .010, 9, 5), BLACK_M if s < 0 else ROSE, tr(.112 * s, .036, .048) @ rot(y=14 * s, z=16 * s), ao=False)
    for x, y, t in ((.090, -.010, 30), (.108, -.030, -30), (.070, .076, 50)):
        h.mark(k.bar(.005, .044, .008), "E8E0F0", tr(x, y, .050) @ rot(y=14, z=t), ao=False)
    h.eye(PIPE, .092, .004, .056)
    for i in range(4):
        h.cut(feather(.034, .130 - i * .014, .008), BLACK_M, tr(.140, .080, .030) @ rot(y=20) @ rot(z=-20 - i * 22), ao=False)
    h(ball(.030, .028, .028, 9, 6), ROSE, tr(-.130, -.060, .070))
    h(vm.torus(.018, .010, 8, 4), SILK, tr(-.130, -.050, .092) @ rot(x=60), ao=False)
    h.cut(feather(.030, .056, .008), "3E7A3C", tr(-.120, -.080, .070) @ rot(z=130))
    h.beacon(PIPE, .310, 0, -.080, .200)
    h.back(-.112)
