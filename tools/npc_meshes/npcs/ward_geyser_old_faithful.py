"""The Old Faithful ward: every ninety-one minutes. Made by Opus 5.6 (Dec 2026).

A carved stone basin with a calm river face, water arching out of the top on
every side and the lens held in the fall.
"""

from npcs._flagwards import *

STONE, SHADE, WATER, FOAM, MOSS = "B4B0A6", "7C7A78", "54B4E4", "E4F8FF", "6A9A54"


def build(b):
    stand(b, STONE, SHADE, WATER, "rock", "fluted", "strut", "stone")
    h = Head(b)
    h(vm.lathe([(.050, -.140), (.080, -.110), (.140, -.050), (.166, .010), (.158, .024), (.130, .014)], 12), STONE)
    h(vm.torus(.160, .014, 18, 5), SHADE, tr(0, .010, 0))
    h(vm.cylinder(.138, .138, .010, 14), WATER, tr(0, .010, 0))
    h(ball(.100, .104, .096, 11, 7), STONE, tr(0, .030, .052))
    for s in (-1, 1):
        h(vm.tube(bend(curve((.040, .110, .130), (.066, .096, .132), (.086, .072, .102), 3), s), .008, 4), SHADE, ao=False)
        h(horn(bend(curve((.030, -.030, .156), (.080, -.060, .170), (.090, -.140, .120), 5), s), .020, .006, 6), WATER, ao=False)
    h(horn(curve((0, -.034, .160), (0, -.080, .186), (0, -.150, .134), 5), .024, .008, 6), WATER, ao=False)
    h.eye(FOAM, .154, .040, .058, .013)
    h(vm.lathe([(.034, .110), (.022, .180), (.030, .250), (.010, .276)], 9), WATER, tr(0, 0, -.010), ao=False)
    for i, m in enumerate(rot(y=a) for a in (52, 92, 132, 180, 228, 268, 308)):
        l = .200 if i % 2 else .150
        h(horn(curve((0, .180, .010), (0, .300 if i % 2 else .250, l * .60), (0, .040, l), 6), .017, .009, 5), WATER if i % 2 else FOAM, tr(0, 0, -.010) @ m, ao=False)
        h(ball(.020, .012, .020, 6, 4), FOAM, tr(0, 0, -.010) @ m @ tr(0, .030, l), ao=False)
    for a in (70, 150, 250):
        h(ball(.030, .012, .016, 7, 4), MOSS, rot(y=a) @ tr(0, -.030, .150))
    h.beacon(FOAM, .306, 0, -.010, .270)
    h.back(-.172, -.030, .070)
