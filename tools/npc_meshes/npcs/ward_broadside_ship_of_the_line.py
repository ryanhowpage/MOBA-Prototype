"""The Ship Of The Line ward: her stern window, all lamps lit. Made by Opus 5.6 (Dec 2026).

The gilded stern of a great wooden ship: rows of windows, three lanterns on the
rail, a gun port on each side and one square sail over it.
"""

from npcs._flagwards import *

OAKW, DARKW, GILT, SAIL, GLOW, IRONW = "8A5A3C", "46302A", "DDAA4E", "EFE4CC", "FFE0A0", "3A3A42"


def build(b):
    stand(b, OAKW, DARKW, GILT, "tub", "cord", "plank", "ball")
    h = Head(b)
    hull = [(-.110, -.150), (.110, -.150), (.168, -.060), (.176, .070), (.120, .110), (0, .124), (-.120, .110), (-.176, .070), (-.168, -.060)]
    h.cut(vm.slab(hull, .130, .012, 1), DARKW, tr(0, 0, -.040))
    h.cut(vm.slab([(x * .92, y * .92) for x, y in hull], .030, .006, 1), OAKW, tr(0, 0, .028))
    for y, w in ((.078, .290), (-.076, .270)):
        h.cut(k.block(w, .016, .024, .004), GILT, tr(0, y, .044))
    for s in (-1, 1):
        for y, x in ((.036, .104), (.036, .140), (-.030, .108), (-.030, .142)):
            h.cut(k.bar(.027, .044, .010), GILT, tr(x * s, y, .042), ao=False)
            h.cut(k.bar(.017, .032, .010), GLOW, tr(x * s, y, .045), ao=False)
        h.cut(k.block(.018, .070, .070, .004), GILT, tr(.172 * s, .010, -.050))
        h(vm.moved(vm.cylinder(.020, .025, .070, 9), rot(z=-90 * s)), IRONW, tr(.170 * s, .010, -.050))
        h(vm.tube(bend(curve((.060, -.110, .050), (.150, -.150, .060), (.150, -.070, .050), 6), s), .010, 5), GILT)
    for x, y in ((-.110, .130), (0, .144), (.110, .130)):
        h.cut(vm.cylinder(.017, .021, .040, 6), GLOW, tr(x, y, .000), ao=False)
        h.cut(vm.lathe([(.027, .040), (.001, .068)], 6), GILT, tr(x, y, .000), ao=False)
    h(vm.cylinder(.012, .010, .200, 6), DARKW, tr(0, .110, -.070))
    h(vm.tube([(-.120, .286, -.070), (.120, .286, -.070)], .008, 5), OAKW)
    h.cut(vm.ribbon([(0, .284, -.060), (0, .250, -.034), (0, .210, -.030), (0, .178, -.056)], [(0, 0, 1)] * 4, .200, .008), SAIL, ao=False)
    h.eye(GILT, .060, 0, .062, .015)
    h.beacon(DARKW, .318, 0, -.070, .290)
    h.back(-.112, -.020)
