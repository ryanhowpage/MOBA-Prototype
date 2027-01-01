"""The Pegasus ward: the horse was real all along. Made by Opus 5.6 (Dec 2026).

A winged horse's head and neck in night blue-gray with a silver mane, gold wings
to both sides, and a carousel's striped pole for a mast.
"""

from npcs._flagwards import *

NIGHTW, DEEPW, SILVERW, GILT, STARW, BLANK = "5A5E78", "363A50", "E4E0F0", "ECC066", "FFF2C0", "8A6A98"


def build(b):
    stand(b, GILT, DEEPW, SILVERW, "ring", "striped", "twin", "hoof")
    h = Head(b)
    h(vm.ellipsoid(.092, .092, .080, 12, 8), NIGHTW, tr(0, -.010, -.010))
    h(vm.loft([(.040, .062, .062, 2.0), (.110, .046, .056, 2.0), (.176, .036, .048, 2.0)], 10, 0, 0), NIGHTW, tr(0, 0, -.040))
    hd = tr(0, .206, -.026) @ rot(x=34)
    h(vm.moved(vm.loft([(-.040, .034, .038, 2.0), (.030, .036, .040, 2.0), (.090, .023, .026, 2.0), (.124, .024, .024, 2.0)], 10, .5, .5), rot(x=90)), NIGHTW, hd)
    for s in (-1, 1):
        h.cut(vm.cylinder(.014, .002, .048, 5), NIGHTW, hd @ tr(.022 * s, .028, -.020) @ rot(z=-14 * s))
        h(ball(.007, segs=5, rings=4), STARW, hd @ tr(.034 * s, .012, .034), ao=False)
        h(vm.tube([hd @ vm.Vector((.030 * s, -.020, .078)), hd @ vm.Vector((.038 * s, .000, .006)), (.056 * s, .080, .024)], .005, 4), GILT, ao=False)
        h.wing(GILT, s, (.070, -.020, -.020), 6, .206, .056, 22, 108, SILVERW, 24, .012)
        h.wing(STARW, s, (.066, -.024, .004), 4, .112, .044, 32, 104, None, 24, .012)
    h(vm.torus(.028, .006, 10, 4), GILT, hd @ tr(0, -.002, .082) @ rot(x=90), ao=False)
    for i in range(5):  # the mane, blown back
        h.cut(vm.slab([(0, 0), (.070, .010), (.110, .044), (.050, .040), (0, .034)], .018, .003, 1), SILVERW, tr(0, .092 + i * .032, -.082 + i * .005) @ rot(y=90), ao=False)
    h.cut(vm.slab([(-.074, -.076), (.074, -.076), (.058, -.130), (0, -.150), (-.058, -.130)], .080, .008, 1), BLANK, tr(0, 0, -.010))
    h.cut(star4(.026, .010), STARW, tr(0, -.112, .036), ao=False)
    for x, y in ((-.046, .066), (.046, .066)):
        h.cut(star4(.018, .008), STARW, tr(x, y, .056) @ rot(x=-24), ao=False)
    h.eye(GILT, .070, -.012, .060)
    h.beacon(GILT, .306, 0, -.040, .230)
    h.back(-.108, -.020)
