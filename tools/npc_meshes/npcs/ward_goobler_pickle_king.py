"""The Pickle King ward: nine years in brine. Made by Opus 5.6 (Dec 2026).

A jar of green brine with a gold lid and a small print crown, one pickle inside
looking out over the lens, on a cart's wheels.
"""

from npcs._flagwards import *

BRINE, PICKLE, WART, LID, LABEL, ROYAL = "9CCB52", "4E8A34", "7FB84E", "E8B448", "FFF4DC", "A82C46"


def build(b):
    stand(b, WOOD, ROYAL, LID, "tub", "striped", "plank", "wheel")
    h = Head(b)
    h(vm.lathe([(.090, -.140), (.124, -.120), (.132, -.060), (.132, .070), (.112, .104), (.096, .112)], 16), BRINE)
    h.eye(LID, .122, -.034, .058, .013)
    # The pickle, against the glass.
    h(ball(.050, .076, .030, 10, 8), PICKLE, tr(0, .052, .106))
    for x, y in ((-.024, .096), (.028, .084), (-.032, .046), (.034, .040)):
        h(ball(.008, segs=5, rings=4), WART, tr(x, y, .130), ao=False)
    for s in (-1, 1):
        h(ball(.014, .016, .010, 7, 5), WHITE, tr(.018 * s, .072, .134), ao=False)
        h.mark(ball(.006, segs=5, rings=4), PIT, tr(.018 * s, .070, .144), ao=False)
        h.cut(k.block(.050, .070, .010, .004), LABEL, tr(.112 * s, -.030, .074) @ rot(y=58 * s))
        for i in range(3):
            h.mark(k.bar(.034, .005, .006), ROYAL, tr(.112 * s, -.014 - i * .018, .074) @ rot(y=58 * s) @ tr(0, 0, .006), ao=False)
    for a in (100, 150, 210, 260):  # dill
        h(vm.tube([(0, -.110, .132), (.010, -.030, .138), (-.008, .050, .136)], .005, 4), PICKLE, rot(y=a), ao=False)
        for y in (-.060, -.010, .036):
            h.mark(ball(.014, .007, .005, 5, 3), PICKLE, rot(y=a + (6 if y < 0 else -6)) @ tr(0, y, .136), ao=False)
    h(vm.cylinder(.116, .112, .040, 18, .006), LID, tr(0, .108, 0))
    for m in spin(7):
        h.mark(k.bar(.006, .028, .006), "A87420", m @ tr(0, .128, .115), ao=False)
    h(vm.band(.148, .174, .078, .078, 2, .010, 14), LID)
    for i, m in enumerate(spin(7)):
        h.cut(vm.slab([(-.034, 0), (.034, 0), (0, .084)], .010, 0, 1), LID, m @ tr(0, .168, .072))
        h(ball(.011, segs=6, rings=4), ROYAL if i % 2 else WART, m @ tr(0, .162, .080), ao=False)
    h(ball(.066, .046, .066, 10, 6), ROYAL, tr(0, .164, 0))
    h.beacon(LID, .300, 0, 0, .200)
    h.back(-.142, -.010)
