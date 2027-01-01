"""The Cathedral ward: Sunday service, all week. Made by Opus 5.6 (Dec 2026).

A rose window of colored glass round the lens in a stone gable, two pointed
towers beside it and a row of gold pipes behind.
"""

from npcs._flagwards import *

STONE, SHADE, PIPE, LEAD = "E4DCD0", "9C92A0", "E6B750", "3A3448"
GLASS = ("D8405A", "3E7AD8", "F0B83C", "3EA86A", "9A58D0", "E87A3C")


def build(b):
    stand(b, STONE, LEAD, PIPE, "block", "fluted", "strut", "pad")
    h = Head(b)
    h.cut(vm.slab([(-.136, -.130), (.136, -.130), (.136, .070), (0, .230), (-.136, .070)], .100, .008, 1), STONE, tr(0, 0, -.030))
    h(disc(.122, .012, 24), LEAD, tr(0, .000, .018))
    for i in range(12):
        a = math.radians(30 * i)
        p = [(.070, a - .19), (.114, a - .22), (.118, a), (.114, a + .22), (.070, a + .19)]
        h.cut(vm.slab([(math.cos(q) * r, math.sin(q) * r) for r, q in p], .012, 0, 1), GLASS[i % 6], tr(0, 0, .034), ao=False)
    h(hoop(.124, .012, 24, 5), STONE, tr(0, 0, .032))
    h.eye(PIPE, .056, 0, .056, .011)
    for s in (-1, 1):
        h.cut(k.block(.056, .260, .070, .006), STONE, tr(.166 * s, -.010, -.030))
        h.cut(vm.lathe([(.046, 0), (.002, .130)], 4), SHADE, tr(.166 * s, .120, -.030) @ rot(y=45))
        h.mark(vm.slab([(-.010, -.040), (.010, -.040), (.010, .020), (0, .040), (-.010, .020)], .006, 0, 1), GLASS[1 if s > 0 else 0], tr(.166 * s, .040, .008), ao=False)
        h.cut(vm.slab(mirrored([(-.006, .222), (.150, .046), (.158, .070), (.004, .252)], s), .116, 0, 1), SHADE, tr(0, 0, -.030))
    for i in range(7):
        h(vm.cylinder(.016, .016, .250 - .022 * abs(i - 3), 7), PIPE, tr((i - 3) * .036, -.090, -.104), ao=False)
    h.cut(starry(4, .036, .012, .014), PIPE, tr(0, .150, .028))
    h.beacon(PIPE, .326, 0, -.030, .230)
    h.back(-.128)
