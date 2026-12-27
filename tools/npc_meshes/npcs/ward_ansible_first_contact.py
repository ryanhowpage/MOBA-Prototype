"""The First Contact ward: a listening dish that got an answer. Made by Opus 5.6 (Dec 2026).

A white dish with the lens at its focus, and a ring of round alien letters in
violet and mint standing behind it.
"""

from npcs._flagwards import *

DISH, RIB, METAL, MINT, VIOLET, NIGHT = "EDF1F5", "A9B6C6", "5A6678", "8CF0D0", "A98CF0", "262C48"


def build(b):
    stand(b, DISH, METAL, MINT, "drum", "truss", "twin", "disc")
    h = Head(b)
    h(vm.moved(vm.lathe([(.034, -.080), (.100, -.052), (.150, -.004), (.176, .050), (.168, .054), (.140, .006), (.092, -.034), (.026, -.056)], 16), rot(x=90)), DISH)
    h(hoop(.173, .010, 18, 4), RIB, tr(0, 0, .052))
    for m in ring(6, 0, 30):
        h(vm.tube([(0, .060, -.040), (0, .118, -.006), (0, .160, .048)], .005, 4), RIB, m, ao=False)
    for m in ring(3, 0, 60):
        h(vm.tube([(0, .160, .050), (0, .066, .112)], .007, 4), METAL, m)
    h(disc(.056, .110, 12, .040), NIGHT, tr(0, 0, -.030))
    h.eye(MINT, .104, 0, .056)
    h(ball(.070, .070, .050, 10, 6), METAL, tr(0, -.010, -.090))
    h.cut(k.block(.060, .130, .060, .008), METAL, tr(0, -.085, -.080))
    # The reply: round letters, each one different.
    back = tr(0, .030, -.110)
    h(hoop(.206, .007, 22, 4), VIOLET, back, ao=False)
    for i, m in enumerate(ring(9, .206)):
        c = MINT if i % 2 else VIOLET
        p = back @ m
        h(hoop(.026, .008, 8, 4), c, p, ao=False)
        if i % 3 == 0:
            h(ball(.011, segs=6, rings=4), c, p, ao=False)
        elif i % 3 == 1:
            h(vm.tube([(-.024, 0, 0), (.024, 0, 0)], .005, 4), c, p @ rot(z=40 * i), ao=False)
        else:
            h(ball(.009, segs=6, rings=4), c, p @ tr(.036, .020, 0), ao=False)
    h.beacon(METAL, .310, 0, -.100, .240)
    h.back(-.150)
