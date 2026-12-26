"""The Night Express Mail ward: a mailbox that flies. Made by Opus 5.6 (Dec 2026).

A dark red letterbox with the lens where the slot door was, its flag up, letters in
its lid and a folded paper wing on each side.
"""

from npcs._flagwards import *

RED, DEEP, CREAM, NAVY, PAPER, FOLD = "7C3038", "4C2028", "FFF4DC", "2C3F78", "F8FBFF", "BFD0EC"


def build(b):
    stand(b, RED, NAVY, GOLD, "tub", "post", "rod", "disc")
    h = Head(b)
    out = [(-.112, -.120), (.112, -.120), (.112, .030)] + [(.112 * math.cos(math.radians(a)), .030 + .112 * math.sin(math.radians(a))) for a in range(20, 180, 20)] + [(-.112, .030)]
    h.cut(vm.slab(out, .230, .010, 1), RED, tr(0, 0, -.020))
    h.cut(vm.slab([(x * 1.08, y * 1.06) for x, y in out], .020, .005, 1), DEEP, tr(0, 0, .090))
    h.cut(vm.slab([(x * 1.08, y * 1.06) for x, y in out], .020, .005, 1), DEEP, tr(0, 0, -.130))
    h.eye(GOLD, .100, .012, .062)
    h.mark(k.bar(.120, .012, .008), CREAM, tr(0, -.092, .104), ao=False)
    h.mark(starry(4, .022, .009, .008), GOLD, tr(0, .112, .104), ao=False)
    h.cut(k.bar(.014, .130, .014), GOLD, tr(.128, .090, .030))
    h.cut(k.bar(.012, .044, .070), GOLD, tr(.128, .140, .064))
    for x, z, t in ((-.050, .020, 14), (.006, -.020, -6), (.052, -.070, -18)):
        m = tr(x, .160, z) @ rot(y=18, z=t)
        h.cut(k.bar(.090, .078, .008), PAPER, m)
        h.mark(vm.slab([(-.043, .036), (0, -.002), (.043, .036)], .012, 0, 1), FOLD, m, ao=False)
        h.mark(ball(.010, .010, .008, 6, 4), RED, m, ao=False)
    for s in (-1, 1):
        m = tr(.104 * s, .010, -.050) @ rot(y=24 * s)
        for i, w in enumerate(([(0, -.030), (.160, .110), (.020, .080)], [(0, -.050), (.176, .020), (.160, .110)], [(0, -.070), (.120, -.064), (.176, .020), (0, -.050)])):
            h.cut(vm.slab(mirrored(w, s), .010, 0, 1), FOLD if i == 1 else PAPER, m @ tr(0, 0, -.004 * i))
    h.beacon(GOLD, .290, -.080, -.070, .080)
    h.back(-.148)
