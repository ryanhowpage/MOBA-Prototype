"""The Ghost Fleet ward: all hands, still aboard. Made by Opus 5.6 (Dec 2026).

The bow of a dark ship coming straight on, the lens under its bowsprit, with
three masts of pale green sail and ragged edges.
"""

from npcs._flagwards import *

HULL, PLANK, GHOST, SAIL, GILT, MIST = "2E4446", "1C2C30", "7CE0B8", "D8FFF0", "C8A85A", "9AD8C4"


def build(b):
    stand(b, HULL, PLANK, GHOST, "tub", "cord", "plank", "ball")
    h = Head(b)
    h(vm.loft([(-.150, .024, .060, 2.0, 0, .020), (-.090, .080, .120, 1.7, 0, .010), (-.010, .124, .150, 1.7, 0, .000), (.060, .132, .166, 1.8, 0, .000)], 12, 0, 0), HULL)
    h(vm.moved(vm.torus(.134, .012, 18, 4), scl(1, 1, 1.24)), GILT, tr(0, .060, 0))
    h.cut(k.block(.180, .010, .220, .003), WOOD, tr(0, .064, -.010))
    for y in (-.050, .010):
        w = .110 if y < 0 else .130
        for s in (-1, 1):
            h.mark(ball(.012, .014, .012, 6, 4), GHOST, tr(w * s * .98, y + .010, -.030), ao=False)
            h.mark(ball(.012, .014, .012, 6, 4), GHOST, tr(w * s * .86, y + .010, -.090), ao=False)
    h.cut(k.block(.034, .150, .040, .008), PLANK, tr(0, -.040, .142) @ rot(x=-14))
    h.eye(GILT, .150, -.006, .056, .012)
    h(vm.cylinder(.012, .006, .150, 6), WOOD, tr(0, .064, .130) @ rot(x=58))
    for z, x, t, w in ((-.010, 0, .380, .200), (-.090, -.056, .300, .120), (-.090, .056, .300, .120)):
        h(vm.cylinder(.008, .006, t - .060, 5), WOOD, tr(x, .060, z), ao=False)
        for i, (y, q) in enumerate(((.130, 1.0), (.230, .74)) if x == 0 else ((.130, 1.0), (.206, .7))):
            v = w * q
            hh = .088 if x == 0 else .064
            rows = [[(u * v / 2, dy, .030 * (1 - u * u) * (1 if 0 < j < 2 else .5)) for u in (-1, -.5, 0, .5, 1)] for j, dy in enumerate((hh, hh * .5, 0))]
            out, lining = k.shell(rows, .006)
            m = tr(x, y - .020, z + .008)
            h(out, SAIL if i else MIST, m, ao=False)
            h(lining, GHOST, m, ao=False)
            h(vm.tube([(-v * .55, hh, 0), (v * .55, hh, 0)], .005, 4), WOOD, m, ao=False)
    h.cut(vm.slab([(0, -.020), (.030, -.010), (.066, -.024), (.056, 0), (.066, .020), (.030, .024), (0, .020)], .008, 0, 1), GHOST, tr(.004, .392, -.010), ao=False)
    h.beacon(WOOD, .330, -.056, -.090, .290, .006)
    h.back(-.178, .030)
