"""The Forge God ward: she made the hammer first. Made by Opus 5.6 (Dec 2026).

A black iron anvil with the lens set in its face like hot metal in a mold, gold
running down it and a hammer laid across the top.
"""

from npcs._flagwards import *

IRON, SOOT, EDGE, POUR, HOT, HAFT = "3A3A46", "24242C", "7C8090", "F2A62C", "FFE08A", "8A5630"


def build(b):
    stand(b, IRON, SOOT, POUR, "rock", "chain", "strut", "stone")
    h = Head(b)
    h.cut(k.block(.220, .080, .190, .012, (.62, .66)), IRON, tr(0, -.104, -.010))
    h.cut(k.block(.140, .110, .130, .010, (1.3, 1.1)), IRON, tr(0, -.014, -.010))
    h.cut(k.block(.240, .070, .180, .010), IRON, tr(0, .070, -.010))
    h.cut(k.block(.246, .016, .186, .004), EDGE, tr(0, .110, -.010))
    h(vm.moved(vm.loft([(0, .036, .080, 3.0), (.070, .026, .056, 2.6), (.130, .006, .012, 2.0, 0, 0)], 8, 0, .3), rot(z=-90)), IRON, tr(.118, .078, -.010))
    h.cut(k.block(.050, .056, .120, .008, (1, .8)), IRON, tr(-.140, .078, -.010))
    h(disc(.080, .050, 14), SOOT, tr(0, -.006, .050))
    h.eye(POUR, .104, -.006, .060, .014)
    for x, l in ((-.090, .070), (-.056, .036), (.066, .050), (.100, .090)):
        h(ball(.016, .014, .012, 7, 5), POUR, tr(x, .108, .084), ao=False)
        h(vm.cylinder(.012, .010, l, 6), POUR, tr(x, .108 - l, .086), ao=False)
        h(ball(.015, .019, .014, 7, 5), HOT, tr(x, .106 - l, .088), ao=False)
    ham = tr(-.010, .170, -.010) @ rot(y=24) @ rot(z=-4)
    h(vm.moved(vm.cylinder(.014, .016, .330, 7), tr(-.170, 0, 0) @ rot(z=-90)), HAFT, ham)
    h.cut(k.block(.090, .086, .150, .014), EDGE, ham @ tr(.086, .010, 0))
    for z in (-.056, .056):
        h.cut(k.block(.098, .094, .018, .005), POUR, ham @ tr(.086, .010, z))
    h.beacon(IRON, .300, -.060, -.060, .110)
    h.back(-.110, .070)
