"""The Four Seasons ward: one flower, all year. Made by Opus 5.6 (Dec 2026).

Four quarters of petals round the lens: spring pink, summer green with fruit,
autumn red and winter white. Leaves for a hub and roots for legs.
"""

from npcs._flagwards import *

SPRING, SUMMER, AUTUMN, WINTER, CORE, STEM = "F6A6C8", "7CC24E", "E0662C", "DCEEFA", "F4C444", "4A8A44"


def build(b):
    stand(b, STEM, BARK, SPRING, "leaves", "trunk", "root", "ball")
    h = Head(b)
    h(ball(.092, .092, .080, 12, 8), STEM, tr(0, 0, -.010))
    for i in range(12):
        c = (SPRING, SUMMER, AUTUMN, WINTER)[i // 3]
        m = rot(z=-15 - 30 * i) @ tr(0, .072, .030)
        h.cut(feather(.094, .156, .016), c, m @ rot(x=-14))
        h.cut(feather(.080, .116, .014), c, rot(z=-30 * i) @ tr(0, .070, .052) @ rot(x=-34), ao=False)
    h(hoop(.080, .018, 16, 5), CORE, tr(0, 0, .074))
    for m in ring(12, .084):
        h(ball(.009, segs=5, rings=4), "B8741E", m @ tr(0, 0, .090), ao=False)
    h.eye(CORE, .092, 0, .058)
    for x, y in ((.180, -.020), (.150, -.090)):
        h(ball(.024, segs=8, rings=6), "E0383C", tr(x, y, .066))
        h.mark(k.bar(.004, .018, .004), STEM, tr(x, y + .028, .066), ao=False)
    for x, y in ((-.150, .090), (-.090, .160)):
        h.mark(starry(6, .022, .008, .006), "FFFFFF", tr(x, y, .076), ao=False)
    for s in (-1, 1):
        h.cut(feather(.070, .130, .012), STEM, tr(.050 * s, -.090, -.060) @ rot(y=30 * s) @ rot(z=-70 * s))
    for m in ring(5, .040):
        h.cut(feather(.050, .070, .010), STEM, tr(0, 0, -.076) @ m @ rot(x=30), ao=False)
    h(vm.tube(curve((0, .070, -.070), (0, .200, -.090), (.020, .300, -.050)), .008, 5), STEM, ao=False)
    h.cut(feather(.034, .060, .010), SPRING, tr(.008, .226, -.074) @ rot(z=60))
    h.beacon(STEM, .306, .020, -.050, .280)
    h.back(-.098, -.004, .070)
