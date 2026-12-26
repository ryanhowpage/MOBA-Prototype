"""The Thing In The Walls ward: it kept the drawing. Made by Opus 5.6 (Dec 2026).

A monster made of an old suitcase, patched and stickered, its lid open on a row
of crooked teeth, with crayon-colored horns and long arms.
"""

from npcs._flagwards import *

CASEW, TRIMW, CRAYON, GREENW, TOOTHW, YELLOWW = "7A4E9A", "3E2A56", "F0643C", "6AC04A", "FFFBEA", "FFD04A"


def build(b):
    stand(b, CASEW, TRIMW, YELLOWW, "tub", "cord", "wavy", "claw")
    h = Head(b)
    h.cut(k.block(.270, .110, .170, .014), CASEW, tr(0, -.080, -.020))
    lid = tr(0, -.020, -.104) @ rot(x=-26)
    h.cut(k.block(.270, .130, .170, .014), CASEW, lid @ tr(0, .104, .086))
    h(ball(.110, .070, .050, 11, 6), "1A1026", tr(0, .010, .030))
    for m, y in ((tr(0, -.026, -.020), 0), (lid @ tr(0, .040, .086), 0)):
        h.cut(k.block(.280, .016, .180, .004), TRIMW, m)
    for i in range(6):
        x = -.106 + i * .0424
        h.cut(spike(.036, .038 + .014 * (i % 2), .014, 0), TOOTHW, tr(x, -.022, .062) @ rot(z=10 * (-1) ** i), ao=False)
        h.cut(vm.moved(spike(.036, .034 + .014 * ((i + 1) % 2), .014, 0), rot(z=180)), TOOTHW, lid @ tr(x, .036, .168) @ rot(z=8 * (-1) ** i), ao=False)
    h.eye(YELLOWW, .116, .096, .058, .013)
    for s in (-1, 1):
        for x in (.110,):
            h.cut(k.block(.034, .034, .012, .004), YELLOWW, tr(x * s, -.050, .066))
        h(horn(bend(curve((.086, .160, .010), (.130, .210, .000), (.110, .290, .010), 5), s), .024, .004, 6), CRAYON if s > 0 else GREENW)
        arm = curve((.130, -.060, -.010), (.230, -.030, .010), (.216, .080, .040), 6)
        h(vm.tube(bend(arm, s), .012, 6), TRIMW, ao=False)
        for a in (-34, 0, 34):
            h(horn([(.216 * s, .080, .040), ((.216 + .020 * math.sin(math.radians(a))) * s, .110, .044), ((.216 + .044 * math.sin(math.radians(a))) * s, .136, .064)], .010, .002, 4), TRIMW, ao=False)
    h.cut(k.bar(.060, .052, .006), GREENW, tr(-.070, -.088, .068) @ rot(z=14), ao=False)
    h.mark(starry(5, .020, .009, .008), TOOTHW, tr(-.070, -.088, .071) @ rot(z=14), ao=False)
    h(disc(.024, .006, 10), CRAYON, tr(.050, -.092, .064), ao=False)
    h.cut(k.bar(.056, .056, .006), CRAYON, lid @ tr(-.090, .150, .172) @ rot(z=-12), ao=False)
    h(vm.tube([(-.040, .214, -.090), (-.036, .240, -.096), (.036, .240, -.096), (.040, .214, -.090)], .010, 5), TRIMW, ao=False)
    h.beacon(TRIMW, .306, 0, -.050, .200)
    h.back(-.112, -.080)
