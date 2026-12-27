"""The Last Trumpet ward: this one is not for lunch. Made by Opus 5.6 (Dec 2026).

The bell of a gold trumpet with the lens deep in it, small brass horns fanned
round the back and a white wing on each side.
"""

from npcs._flagwards import *

BRASSK, DEEPK, PALEK, WINGK, SASH = "F0BC4C", "9A6420", "FFE8A8", "FFFFFF", "C8344A"


def build(b):
    stand(b, WINGK, DEEPK, BRASSK, "ring", "fluted", "rod", "disc")
    h = Head(b)
    h(vm.moved(vm.lathe([(.030, -.190), (.034, -.080), (.058, -.010), (.106, .050), (.150, .080), (.146, .088), (.096, .060), (.050, .010)], 16), rot(x=90)), BRASSK)
    h(hoop(.148, .010, 18, 4), PALEK, tr(0, 0, .084))
    h(disc(.066, .030, 12), DEEPK, tr(0, 0, .024))
    h.eye(PALEK, .074, 0, .058)
    for i in range(6):
        a = -75 + 30 * i
        m = tr(0, 0, -.076) @ rot(z=a) @ rot(x=-16)
        h(vm.lathe([(.010, .040), (.012, .130), (.018, .170), (.036, .200), (.020, .198)], 8), BRASSK if i % 2 else PALEK, m, ao=False)
    for s in (-1, 1):
        h.wing(WINGK, s, (.070, -.030, -.060), 5, .210, .056, 62, 128, PALEK, 24)
    h.cut(k.block(.050, .050, .080, .010), DEEPK, tr(0, -.100, -.040))
    for i in (-1, 0, 1):
        h(vm.cylinder(.011, .011, .060, 7), PALEK, tr(0, .020, -.110 + i * .030), ao=False)
        h(ball(.013, segs=6, rings=4), SASH, tr(0, .084, -.110 + i * .030), ao=False)
    h.cut(vm.slab([(-.052, 0), (.052, 0), (.052, -.070), (0, -.052), (-.052, -.070)], .010, 0, 1), SASH, tr(0, -.104, .066) @ rot(x=-12))
    h.mark(starry(5, .018, .008, .014), PALEK, tr(0, -.130, .070) @ rot(x=-12), ao=False)
    h.beacon(BRASSK, .306, 0, -.040, .060)
    h.back(-.200, 0, .060)
