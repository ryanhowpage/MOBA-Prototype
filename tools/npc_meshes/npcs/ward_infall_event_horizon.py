"""The Event Horizon ward: light goes round it twice. Made by Opus 5.6 (Dec 2026).

A black ball with a thin bright rim and a wide tilted disc of gold gas, light bent
over the top of it, and a very small deck chair and parasol on a rock beside.
"""

from npcs._flagwards import *

VOID, GOLDE, HOTE, AMBERE, RUST, STONEE, PARA = "1C1A22", "E8AE4C", "FFF0C4", "C87C34", "6E5048", "8A8088", "D8745A"


def build(b):
    stand(b, STONEE, "38323C", GOLDE, "rock", "chain", "shard", "stone")
    h = Head(b)
    h(ball(.104, segs=13, rings=8), VOID, tr(0, 0, -.010))
    h(hoop(.124, .009, 20, 4), HOTE, tr(0, 0, -.016), ao=False)
    h(hoop(.146, .007, 20, 3), GOLDE, tr(0, 0, -.030), ao=False)
    tilt = tr(0, -.004, -.010) @ rot(z=-9, x=36)
    for r0, r1, y, c in ((.116, .150, .008, HOTE), (.150, .200, .006, GOLDE), (.200, .250, .004, AMBERE)):
        h(vm.lathe([(r0, -y), (r1, -y * .7), (r1, y * .7), (r0, y), (r0, -y)], 24, False, False), c, tilt, ao=False)
    for i in range(9):  # small bright clots, sheared along the way round
        a = 40 * i + 11
        h.cut(vm.slab([(-.030, -.004), (.026, -.008), (.034, .004), (-.022, .006)], .012, 0, 1), HOTE if i % 2 else RUST, tilt @ rot(y=a) @ tr(0, .004, .176 + .022 * (i % 3)) @ rot(x=-90), ao=False)
    h.cut(rock(.052, .034, .044, 8, 12), STONEE, tr(.170, .110, .010))
    h(ball(.044, .010, .036, 8, 4), "7E9A64", tr(.170, .138, .010), ao=False)
    h(vm.cylinder(.004, .004, .070, 4), HOTE, tr(.186, .140, .004), ao=False)
    for i in range(6):
        h.cut(vm.slab([(-.020, -.044), (.020, -.044), (0, 0)], .006, 0, 1), PARA if i % 2 else HOTE, tr(.186, .216, .004) @ rot(y=60 * i) @ rot(x=-62), ao=False)
    h.cut(k.block(.012, .005, .042, .001), GOLDE, tr(.150, .152, .016) @ rot(x=8), ao=False)
    h.cut(k.block(.012, .036, .005, .001), PARA, tr(.150, .168, -.006) @ rot(x=-26), ao=False)
    h.eye(HOTE, .094, .010, .060, .010)
    h(vm.lathe([(.056, -.140), (.068, -.118), (.040, -.090)], 9), GOLDE)
    h.beacon(GOLDE, .280, 0, -.030, .090)
    h.back(-.120, 0)
