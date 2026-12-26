"""The Dragon Gate ward: a small red gate, always watched. Made by Opus 5.6 (Dec 2026).

Dark red lacquer doors with gold studs stand open round the lens under a swept green
roof, with a gold dragon's horned brow over the lintel.
"""

from npcs._flagwards import *

RED, DEEP, JADE, TILE, GILT, CLOUD = "7E3430", "47201F", "2E8A6A", "1E5E4C", "E8B448", "FFF0C8"


def build(b):
    stand(b, RED, DEEP, GILT, "block", "fluted", "strut", "claw")
    h = Head(b)
    h.cut(k.block(.200, .220, .110, .008), DEEP, tr(0, -.030, -.040))
    h.cut(k.block(.150, .190, .040, .006), CLOUD, tr(0, -.030, .004))
    for s in (-1, 1):
        h(vm.cylinder(.022, .022, .250, 9), RED, tr(.112 * s, -.140, .030))
        for y in (-.136, .076):
            h(vm.torus(.025, .008, 7, 4), GILT, tr(.112 * s, y, .030))
        door = tr(.104 * s, -.030, .050) @ rot(y=62 * s)
        h.cut(k.block(.096, .190, .020, .005), RED, door @ tr(.050 * s, 0, 0))
        for i in range(6):
            h(ball(.011, segs=5, rings=3), GILT, door @ tr((.030 + .040 * (i % 2)) * s, -.060 + .060 * (i // 2), .012), ao=False)
    h.eye(GILT, .056, -.030, .062, .013)
    h.cut(k.block(.270, .034, .080, .006), RED, tr(0, .100, .020))
    for z0, w, y in ((0, .270, .118), (0, .180, .178)):  # two roofs, corners turned up
        for s in (-1, 1):
            h.cut(vm.slab(mirrored([(0, .000), (w * .7, -.010), (w, .034), (w * .97, .046), (w * .62, .022), (0, .056)], s), .240 * w / .27, .006, 1), JADE if w > .2 else TILE, tr(0, y, -.030))
            h(ball(.014, segs=6, rings=4), GILT, tr(w * s, y + .044, -.030 + .115 * w / .27))
            h(ball(.014, segs=6, rings=4), GILT, tr(w * s, y + .044, -.030 - .115 * w / .27))
    h.cut(k.block(.030, .026, .176, .006), GILT, tr(0, .236, -.030))
    h.cut(k.block(.030, .020, .256, .006), GILT, tr(0, .176, -.030))
    h(ball(.040, .032, .034, 9, 6), GILT, tr(0, .110, .084))
    h.cut(k.block(.044, .022, .040, .006), GILT, tr(0, .096, .112))
    for s in (-1, 1):
        h(horn(bend(curve((.018, .134, .086), (.056, .160, .080), (.060, .204, .064), 4), s), .011, .003, 5), CLOUD, ao=False)
        h(ball(.008, segs=6, rings=4), DEEP, tr(.020 * s, .118, .116), ao=False)
    h.beacon(GILT, .310, 0, -.030, .240)
    h.back(-.100, -.030)
