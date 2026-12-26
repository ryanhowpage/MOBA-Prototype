"""The Thirteenth Moon ward: she works on the other one. Made by Opus 5.6 (Dec 2026).

A silver full moon with a sleeping face, a dark ring carrying the moon's phases
round behind it and one gold star out of place.
"""

from npcs._flagwards import *

SILVERM, SHADEM, NIGHTM, PALEM, GOLDM = "D4DAEA", "A2ACC8", "2C2E5C", "F6F8FF", "F0C860"


def build(b):
    stand(b, NIGHTM, "1C1E40", SILVERM, "ring", "cord", "rod", "disc")
    h = Head(b)
    h(ball(.128, .128, .118, 15, 10), SILVERM)
    for x, y, z, q in ((.090, .070, .040, .024), (-.096, -.050, .040, .020), (.070, -.080, .050, .016), (-.060, .090, -.060, .026), (.080, .010, -.090, .022)):
        n = vm.Vector((x, y, z)).normalized()
        h.mark(ball(q, q, .005, 8, 4), SHADEM, k.place((n.x * .127, n.y * .127, n.z * .118), n), ao=False)
    h.eye(NIGHTM, .102, .004, .058)
    for s in (-1, 1):
        h(vm.tube(bend([(.030, .082, .096), (.054, .074, .092), (.076, .082, .076)], s), .005, 4), NIGHTM, ao=False)
    h(vm.tube([(-.020, -.082, .096), (0, -.088, .096), (.020, -.082, .096)], .005, 4), NIGHTM, ao=False)
    back = tr(0, .020, -.090)
    h(hoop(.190, .012, 28, 4), NIGHTM, back)
    for i, m in enumerate(ring(8, .190, 22.5)):
        p = back @ m @ tr(0, 0, .006)
        a = 22.5 + 45 * i
        h(disc(.040, .014, 12), NIGHTM, p)
        flat_ = p @ rot(z=-a)
        if i == 3 or i == 4:
            h(disc(.032, .020, 12), PALEM, flat_, ao=False)
        elif i in (2, 5):
            h.cut(vm.slab([(math.cos(math.radians(t)) * .032, math.sin(math.radians(t)) * .032) for t in range(-90, 91, 30)], .024, 0, 1), PALEM, flat_ @ tr(0, 0, .010) @ rot(z=0 if i == 2 else 180), ao=False)
        else:
            h.cut(moon(.032, .028, .012, .024, 9), PALEM, flat_ @ tr(0, 0, .010) @ rot(z=180 if i < 3 else 0), ao=False)
    h.cut(starry(4, .044, .012, .014), GOLDM, tr(.120, .170, .020), ao=False)
    h.beacon(SILVERM, .316, 0, -.050, .100)
    h.back(-.128, 0, .070)
