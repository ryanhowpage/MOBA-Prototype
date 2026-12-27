"""The Icarus ward: the wax was the first draft. Made by Opus 5.6 (Dec 2026).

A white-gold sun mask with the lens at its heart between two wide wings that
start as feathers and end as flame, with a little wax still dripping.
"""

from npcs._flagwards import *

GOLDI, WHITEI, WAXI, FLAMEI, HOTI, DEEPI = "F2C050", "FFF6E0", "F4E4B4", "F47A2C", "FFB83C", "9A6424"


def build(b):
    stand(b, WHITEI, DEEPI, GOLDI, "ring", "fluted", "rod", "claw")
    h = Head(b)
    h(ball(.106, .110, .086, 10, 7), GOLDI)
    for i, m in enumerate(ring(10, .092)):
        h.cut(spike(.036, .070 if i % 2 else .046, .014), WHITEI if i % 2 else GOLDI, tr(0, 0, .010) @ m, ao=False)
    h.eye(WHITEI, .090, 0, .060)
    for s in (-1, 1):
        m = (.070, .010, -.040)
        h.wing(FLAMEI, s, m, 5, .240, .066, 18, 128, HOTI, 16)
        h.wing(WHITEI, s, (.072, .010, -.022), 4, .140, .058, 24, 122, None, 16)
        h(horn(bend(curve((.060, -.030, -.010), (.130, .010, -.010), (.150, .100, -.020), 5), s), .020, .008, 6), DEEPI, ao=False)
        for x, l in ((.100, .060), (.140, .040)):
            h(vm.lathe([(.004, 0), (.007, -l * .6), (.011, -l), (.002, -l - .012)], 6), WAXI, tr(x * s, -.050, .010), ao=False)
    h.cut(starry(8, .052, .030, .016), HOTI, tr(0, .126, -.020))
    h(ball(.070, .080, .040, 6, 4), DEEPI, tr(0, 0, -.070))
    h.beacon(GOLDI, .306, 0, -.030, .120)
    h.back(-.114, 0, .070)
