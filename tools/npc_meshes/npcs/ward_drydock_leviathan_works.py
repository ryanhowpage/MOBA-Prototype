"""The Leviathan Works ward: a whale of plates and rivets. Made by Opus 5.6 (Dec 2026).

A steel whale curled over its cradle, tail in the air, with a belly of ribs and
the lens in its brow. A little water comes off the back.
"""

from npcs._flagwards import *

STEEL_B, PLATE, BELLY, RUST, SEA, YELLOW = "4E6E88", "36506A", "C8D4DC", "C8663A", "5AB4D8", "F0B83C"


def build(b):
    stand(b, STEEL_B, PLATE, YELLOW, "drum", "truss", "twin", "pad")
    h = Head(b)
    h(vm.loft([(-.210, .026, .024, 2.0, 0, .110), (-.150, .060, .056, 2.2, 0, .050), (-.060, .118, .100, 2.4, 0, .010), (.040, .138, .116, 2.5, 0, .000), (.110, .118, .096, 2.6, 0, -.006), (.146, .076, .060, 2.4, 0, -.010)], 14), STEEL_B, rot(x=90) @ scl(1, 1, -1))
    h(vm.loft([(-.060, .096, .050, 2.4), (.040, .118, .060, 2.4), (.130, .092, .044, 2.4)], 12, .3, .4), BELLY, tr(0, -.076, 0) @ rot(x=90))
    for x in (-.060, -.030, 0, .030, .060):
        h.mark(k.bar(.005, .006, .150), PLATE, tr(x, -.134 + abs(x) * .2, .040), ao=False)
    for z in (-.070, .020):
        w = .128 if z < 0 else .142
        for a in range(-80, 81, 20):
            h.mark(ball(.007, segs=5, rings=3), YELLOW, tr(math.sin(math.radians(a)) * w, math.cos(math.radians(a)) * (.108 if z < 0 else .120), z), ao=False)
    h.eye(YELLOW, .146, .014, .056)
    for s in (-1, 1):
        h(ball(.013, segs=7, rings=5), WHITE, tr(.112 * s, .000, .090))
        h.mark(ball(.007, segs=5, rings=4), PIT, tr(.119 * s, .000, .098), ao=False)
        h.cut(vm.slab(mirrored([(0, .020), (.070, -.010), (.116, -.070), (.060, -.060), (0, -.034)], s), .016, .004, 1), PLATE, tr(.110 * s, -.050, .010) @ rot(y=-20 * s))
        h.cut(vm.slab(mirrored([(0, 0), (.050, .050), (.120, .066), (.090, .010), (.030, -.024), (0, -.020)], s), .018, .004, 1), PLATE, tr(0, .150, -.226) @ rot(x=10))
    h(vm.tube(curve((0, .040, -.150), (0, .040, -.230), (0, .150, -.226), 5), .026, 7, radii=[.044, .036, .030, .024, .022, .020]), STEEL_B)
    h.cut(k.bar(.060, .050, .006), RUST, tr(-.076, .092, .044) @ rot(x=-60, y=-30))
    for s in (-1, 0, 1):
        h(horn(curve((0, .120, .020), (.020 * s, .220, .020), (.076 * s, .226 - abs(s) * .030, .020), 4), .011, .006, 5), SEA, ao=False)
        h(ball(.014, .018, .014, 6, 5), SEA, tr(.084 * s, .212 - abs(s) * .034, .020), ao=False)
    h.beacon(YELLOW, .300, .060, -.060, .090)
    h.back(-.146, -.050, .070)
