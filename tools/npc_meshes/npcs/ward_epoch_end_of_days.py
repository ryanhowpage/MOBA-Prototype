"""The End Of Days ward: one minute left. Made by Opus 5.6 (Dec 2026).

A dark clock face in a gold rim, both hands almost at twelve, the lens at its
center, with a sundial's rays standing up behind.
"""

from npcs._flagwards import *

DIAL, NIGHT, GILT, IVORY, DAWN = "2A2A52", "191932", "E8B95A", "FFF4DC", "F0A07A"


def build(b):
    stand(b, NIGHT, DIAL, GILT, "cog", "cord", "rod", "ball")
    h = Head(b)
    h(disc(.166, .060, 20), NIGHT, tr(0, .010, -.030))
    h(disc(.152, .010, 20), DIAL, tr(0, .010, .030))
    h(hoop(.162, .015, 20, 5), GILT, tr(0, .010, .032))
    for i, m in enumerate(ring(12, .128)):
        h.cut(k.bar(.012 if i % 3 else .018, .030 if i % 3 else .042, .008), IVORY if i % 3 else GILT, tr(0, .010, .042) @ m, ao=False)
    h.cut(vm.slab([(-.010, 0), (.010, 0), (.007, .080), (.018, .080), (0, .118), (-.018, .080), (-.007, .080)], .008, 0, 1), GILT, tr(0, .010, .052))
    h.cut(vm.slab([(-.007, 0), (.007, 0), (.004, .130), (0, .142), (-.004, .130)], .008, 0, 1), IVORY, tr(0, .010, .062) @ rot(z=9))
    h.eye(GILT, .064, .010, .056)
    for i in range(9):
        a = -80 + 20 * i
        h.cut(spike(.036, .086 if i % 2 == 0 else .058, .014), DAWN if i % 2 else GILT, tr(0, .010, -.012) @ rot(z=a) @ tr(0, .166, 0))
    h(vm.lathe([(.030, -.160), (.060, -.130), (.050, -.100)], 10), GILT, tr(0, 0, -.004))
    h.cut(k.gear(.090, .040, 8, .016), GILT, tr(0, .010, -.046))
    h.cut(k.gear(.050, .020, 6, .016), DAWN, tr(.070, -.060, -.050))
    h.beacon(GILT, .310, 0, -.040, .160)
    h.back(-.064, .010, .070)
