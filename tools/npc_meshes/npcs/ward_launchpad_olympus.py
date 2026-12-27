"""The Olympus ward: the smallest temple on the hill. Made by Opus 5.6 (Dec 2026).

White steps and four fluted columns round the lens, a gold sun in the gable, a
cloud under the floor and a stack of clean plates beside it.
"""

from npcs._flagwards import *

MARBLE, SHADE, GILT, SKYL, ROSE, DEEPM = "F0EEF0", "B8B4C4", "E6B850", "A8B8CC", "C8849A", "6A6880"


def build(b):
    stand(b, MARBLE, DEEPM, GILT, "cloud", "fluted", "strut", "disc")
    h = Head(b)
    for x, y, z, r in ((-.150, -.150, -.010, .062), (.150, -.152, -.010, .058), (-.070, -.168, .040, .056), (.076, -.168, .040, .052), (0, -.160, -.080, .070)):
        h(ball(r, r * .66, r, 8, 5), MARBLE, tr(x, y, z), ao=False)
    for i, (w, q) in enumerate(((.350, .190), (.310, .160))):
        h.cut(k.block(w, .018, q, .004), SHADE if i == 0 else MARBLE, tr(0, -.126 + i * .018, -.010))
    h.cut(k.block(.230, .186, .050, .006), SKYL, tr(0, -.008, -.050))
    for s in (-1, 1):
        for x, z in ((.090, .034), (.140, .010)):
            h.cut(vm.cylinder(.020, .017, .176, 8), MARBLE, tr(x * s, -.098, z))
            for y in (-.096, .070):
                h.cut(k.block(.048, .014, .048, .003), GILT, tr(x * s, y, z))
        h.cut(k.block(.012, .020, .030, .003), GILT, tr(.178 * s, .100, -.010))
    h.cut(k.block(.350, .024, .160, .005), MARBLE, tr(0, .088, -.010))
    h.cut(vm.slab([(-.186, 0), (.186, 0), (0, .108)], .150, .006, 1), SHADE, tr(0, .102, -.010))
    h.cut(vm.slab([(-.134, .012), (.134, .012), (0, .088)], .012, .002, 1), ROSE, tr(0, .102, .066), ao=False)
    h.cut(starry(10, .034, .020, .012), GILT, tr(0, .140, .076), ao=False)
    h(ball(.013, segs=7, rings=5), MARBLE, tr(0, .140, .084), ao=False)
    for i in range(4):
        h(vm.cylinder(.028, .034, .007, 8), MARBLE if i % 2 else SKYL, tr(-.140, -.088 + i * .010, .064), ao=False)
    h.eye(GILT, .040, -.006, .062, .014)
    h.beacon(GILT, .300, 0, -.010, .200)
    h.back(-.086, -.010)
