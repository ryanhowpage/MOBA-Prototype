"""The Never Forgets ward: she knows who put it there. Made by Opus 5.6 (Dec 2026).

An ivory elephant's brow with gold in its cracks, wide ears like lit paper, gilded
tusks round the lens, and an oil lamp on her head.
"""

from npcs._flagwards import *

IVORY, SHADEI, GILT, EARL, CLAYI, DEEPI = "F0E4D0", "B09A88", "E0AE50", "F4C880", "A8603C", "54404A"


def build(b):
    stand(b, IVORY, DEEPI, GILT, "drum", "fluted", "beast", "hoof")
    h = Head(b)
    h(vm.ellipsoid(.108, .124, .094, 13, 9), IVORY, tr(0, .040, -.030))
    ear = [(0, .070), (.070, .124), (.160, .110), (.196, .030), (.176, -.070), (.110, -.124), (.050, -.070), (.010, -.020)]
    for s in (-1, 1):
        m = tr(.074 * s, .036, -.040) @ rot(y=18 * s)
        h.cut(vm.slab(mirrored(ear, s), .014, .003, 1), GILT, m)
        h.cut(vm.slab(mirrored([(.100 + (x - .100) * .88, y * .88) for x, y in ear], s), .022, .002, 1), EARL, m, ao=False)
        for x, y, r in ((.086, .050, .012), (.134, .040, .011)):  # two people and a line of ground
            h(ball(r * .8, segs=6, rings=4), CLAYI, m @ tr(x * s, y + .022, .014), ao=False)
            h.cut(vm.slab([(-r, 0), (r, 0), (r * .6, .022), (-r * .6, .022)], .008, 0, 1), CLAYI, m @ tr(x * s, y - .010, .014), ao=False)
        h.cut(k.bar(.106, .006, .006), CLAYI, m @ tr(.110 * s, .034, .014), ao=False)
        for i in range(3):
            h(ball(.008, segs=5, rings=3), CLAYI, m @ tr((.080 + i * .030) * s, -.016 - i % 2 * .010, .014), ao=False)
        h(vm.tube(bend(curve((.066, -.050, .050), (.130, -.140, .110), (.060, -.150, .170), 7), s), .018, 7, radii=[.022, .021, .019, .017, .014, .011, .008, .004]), GILT)
        h(ball(.010, .007, .006, 6, 4), DEEPI, tr(.062 * s, .078, .046), ao=False)
    for pts in ([(-.010, .158, .010), (.010, .126, .036), (-.012, .098, .052)], [(.070, .130, .000), (.048, .106, .034), (.060, .086, .036)], [(-.076, .120, .000), (-.058, .104, .028)]):
        h(vm.tube(pts, .006, 4), GILT, ao=False)
    h(vm.tube([(0, -.060, .040), (0, -.110, .072), (.004, -.150, .090), (.020, -.166, .120)], .030, 9, radii=[.040, .032, .024, .017]), IVORY)
    for y, z, r in ((-.092, .060, .034), (-.126, .080, .029)):
        h(vm.torus(r, .005, 10, 4), SHADEI, tr(.002, y, z) @ rot(x=32), ao=False)
    h.cut(vm.slab([(-.050, 0), (.050, 0), (0, -.040)], .010, .002, 1), GILT, tr(0, .150, .036) @ rot(x=-34), ao=False)
    h(vm.lathe([(.026, .160), (.056, .184), (.060, .194), (.030, .190)], 12), GILT, tr(0, 0, -.030))
    h.eye(GILT, .080, .012, .058)
    h.beacon(CLAYI, .250, 0, -.030, .186)
    h.back(-.124, .020)
