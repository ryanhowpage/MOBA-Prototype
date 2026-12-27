"""The World Anchor ward: it holds the stars in place. Made by Opus 5.6 (Dec 2026).

A dark iron ship's anchor with the lens at its crossing, white stars set along
its arms and a run of iron chain wound through the ring.
"""

from npcs._flagwards import *

BLUEA, DEEPA, IRONC, STARW, ROPE = "4A5262", "2A2F3E", "A2A9B4", "F4F8FF", "D8B47A"


def build(b):
    stand(b, BLUEA, DEEPA, IRONC, "drum", "chain", "strut", "disc")
    h = Head(b)
    h(ball(.076, .076, .070, 10, 7), DEEPA, tr(0, -.010, -.010))
    h.cut(k.block(.052, .330, .040, .010, (.8, 1)), BLUEA, tr(0, .040, -.020))
    h.cut(k.block(.250, .040, .044, .010), BLUEA, tr(0, .120, -.020))
    for s in (-1, 1):
        h(ball(.026, segs=8, rings=6), IRONC, tr(.128 * s, .120, -.020))
        c = curve((0, -.140, -.020), (.170, -.130, -.020), (.206, .020, -.020), 7)
        h(vm.tube(bend(c, s), .026, 7, radii=[.030, .030, .028, .026, .024, .022, .020, .018]), BLUEA)
        h.cut(vm.slab(mirrored([(-.056, -.010), (.050, -.030), (.012, .070)], s), .034, .006, 1), BLUEA, tr(.206 * s, .010, -.020))
        for p in (c[2], c[4], c[6]):
            h.mark(starry(4, .022, .007, .008), STARW, tr(p[0] * s, p[1], .010), ao=False)
        h.mark(starry(4, .018, .006, .008), STARW, tr(.080 * s, .120, .006), ao=False)
    h(vm.moved(vm.torus(.044, .012, 14, 6), rot(x=90)), IRONC, tr(0, .240, -.020))
    h.eye(STARW, .066, -.010, .060, .013)
    for i in range(9):  # the chain runs off round the back
        t = i / 8
        a = math.radians(-20 + 300 * t)
        p = (math.sin(a) * .120, .230 - .260 * t, -.070 + math.cos(a) * .040 - .02)
        h(vm.moved(vm.torus(.021, .007, 8, 4), scl(1, 1, 1.4)), IRONC, tr(*p) @ rot(z=50 + 20 * i, y=90 * (i % 2)) @ rot(x=90), ao=False)
    h.beacon(IRONC, .312, 0, -.020, .270, .008)
    h.back(-.086, .050, .060)
