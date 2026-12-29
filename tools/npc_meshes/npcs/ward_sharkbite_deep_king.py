"""The Deep King ward: he puts them on his head. Made by Opus 5.6 (Dec 2026).

A great gray shark's head with its jaws open round the lens, gold crown band and
the bows of four wrecks standing up as its points.
"""

from npcs._flagwards import *

SHARK, BELLYS, GUM, TOOTH, GILTD, WRECK = "5A7488", "DCE6EA", "8E2E3C", "FFFAEC", "E8B448", "7A5238"


def build(b):
    stand(b, SHARK, "34485A", GILTD, "rock", "chain", "beast", "disc")
    h = Head(b)
    h(vm.loft([(-.180, .070, .066, 2.2, 0, .020), (-.100, .124, .108, 2.4, 0, .020), (.000, .140, .104, 2.4, 0, .036), (.070, .122, .062, 2.4, 0, .080)], 12, .4, 0), SHARK, rot(x=90) @ scl(1, 1, -1))
    h(vm.loft([(.040, .120, .046, 2.5), (.120, .092, .036, 2.4), (.180, .050, .022, 2.2)], 11, 0, .5), SHARK, tr(0, .094, 0) @ rot(x=82))
    h(vm.loft([(-.060, .104, .036, 2.6), (.060, .110, .034, 2.6), (.136, .076, .024, 2.4)], 11, .3, .5), BELLYS, tr(0, -.094, 0) @ rot(x=96))
    h(ball(.104, .070, .040, 11, 6), GUM, tr(0, -.004, .062))
    h.eye(GILTD, .148, -.010, .056, .010)
    for i in range(7):
        t = (i - 3) / 3
        h.cut(vm.moved(spike(.030, .044 if abs(t) > .5 else .024, .012, 0), rot(z=180)), TOOTH, tr(t * .092, .062, .152 - t * t * .068), ao=False)
        if i < 6:
            u = (i - 2.5) / 2.5
            h.cut(spike(.028, .040 if abs(u) > .5 else .022, .012, 0), TOOTH, tr(u * .078, -.082, .136 - u * u * .058), ao=False)
    for s in (-1, 1):
        h(ball(.015, .013, .012, 7, 5), GILTD, tr(.112 * s, .076, .084), ao=False)
        h.mark(ball(.005, .011, .010, 5, 4), PIT, tr(.117 * s, .076, .090), ao=False)
        for i in range(3):
            h.mark(k.bar(.006, .060, .008), "34485A", tr(.136 * s, .000, -.030 - i * .022) @ rot(z=6 * s), ao=False)
        h.cut(vm.slab(mirrored([(0, .030), (.090, -.030), (.100, -.060), (0, -.030)], s), .016, .004, 1), SHARK, tr(.126 * s, -.040, -.060) @ rot(y=-24 * s))
    crown = tr(0, .136, -.010) @ rot(x=-6)
    h(vm.moved(vm.band(0, .034, .094, .094, 2, .012, 14), scl(1, 1, .9)), GILTD, crown)
    for i, m in enumerate(spin(5, 0)):
        h.cut(vm.slab([(-.028, 0), (.028, 0), (.034, .050), (0, .104), (-.034, .050)], .020, .004, 1), WRECK, crown @ m @ tr(0, .026, .080) @ rot(x=8), ao=False)
        h.mark(k.bar(.050, .006, .024), "4A3020", crown @ m @ tr(0, .056, .084) @ rot(x=8), ao=False)
    h.beacon(GILTD, .310, 0, -.010, .150)
    h.back(-.196, .010, .070)
