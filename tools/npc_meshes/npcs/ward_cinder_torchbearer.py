"""The Torchbearer ward: lit since the first race. Made by Opus 5.6 (Dec 2026).

A gold bowl of white-hot flame with a laurel wreath round the lens, on a
fluted column. Its feet have small wings at the heel.
"""

from npcs._flagwards import *

GILT, DEEP, MARBLE, LAUREL, FLAME, HOT = "E8B448", "8A5424", "F4EFE4", "C89A2E", "FF8A2C", "FFE28A"


def build(b):
    stand(b, MARBLE, DEEP, GILT, "ring", "fluted", "strut", "boot")
    for g in (Leg(b, "Leg%d" % i) for i in range(3)):
        for s in (-1, 1):
            for i in range(2):
                g(feather(.036, .080 - i * .018, .008), MARBLE, FOOT @ tr(.034 * s, .024, -.020) @ rot(y=70 * s) @ rot(z=(34 + 34 * i) * s), flat=True)
    h = Head(b)
    h(vm.lathe([(.034, -.140), (.050, -.100), (.112, -.040), (.146, .040), (.156, .076), (.140, .080), (.110, .050)], 13, cap1=False), GILT)
    h(vm.torus(.150, .014, 14, 4), DEEP, tr(0, .060, 0))
    h(ball(.128, .040, .128, 10, 5), HOT, tr(0, .068, 0), ao=False)
    flame = vm.lathe
    for i, m in enumerate(spin(7, 10)):
        l = .150 if i % 2 else .200
        h(vm.moved(flame([(.006, 0), (.036, .040), (.026, .100), (.002, .160)], 6), scl(1, l / .16, 1)), FLAME, m @ tr(0, .066, .078) @ rot(x=-6), ao=False)
    h(flame([(.010, 0), (.060, .060), (.040, .150), (.002, .230)], 8), HOT, tr(0, .070, 0), ao=False)
    h.eye(GILT, .140, -.008, .056, .012)
    for s in (-1, 1):
        c = [(math.sin(math.radians(a)) * .096, -.008 - math.cos(math.radians(a)) * .096, .138) for a in range(10, 151, 28)]
        h(vm.tube(bend(c, s), .006, 4), LAUREL, ao=False)
        for i, p in enumerate(c[:-1]):
            a = 10 + 28 * i
            for t in (-34, 34):
                h.cut(feather(.032, .058, .008), LAUREL if t > 0 else GILT, tr(p[0] * s, p[1], p[2]) @ rot(z=(a - 90 + t) * s), ao=False)
    h.beacon(DEEP, .320, 0, -.010, .280, .006)
    h.back(-.166, .040)
