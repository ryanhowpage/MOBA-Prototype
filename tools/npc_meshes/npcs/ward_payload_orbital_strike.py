"""The Orbital Strike ward: something up there is pointing too. Made by Opus 5.6 (Dec 2026).

A gun satellite: olive body, a heavy barrel round the lens, two blue panels, a
red and white aiming ring and a spotter's flag.
"""

from npcs._flagwards import *

OLIVE, GUN, ORANGEP, PANELP, WHITEO, REDO = "7C8456", "34383E", "F08A34", "2C58B0", "F0EEE6", "D83C34"


def build(b):
    stand(b, OLIVE, GUN, ORANGEP, "drum", "truss", "twin", "pad")
    h = Head(b)
    h(vm.moved(prism([(-.130, .080), (-.110, .108), (.030, .108), (.050, .090)], 8, .006), rot(x=90)), OLIVE, flat=True)
    h(vm.moved(vm.lathe([(.082, .040), (.082, .090), (.092, .092), (.092, .114), (.070, .116)], 14), rot(x=90)), GUN)
    h.eye(ORANGEP, .112, 0, .060, .012)
    for i, m in enumerate(ring(8, .134)):
        h.cut(k.bar(.070, .014, .014), REDO if i % 2 else WHITEO, tr(0, 0, .060) @ m, ao=False)
    for m in ring(4, .134):
        h.cut(k.bar(.010, .050, .016), GUN, tr(0, 0, .060) @ m @ tr(0, .012, 0), ao=False)
    for s in (-1, 1):
        h(vm.tube([(.090 * s, 0, -.050), (.140 * s, 0, -.050)], .010, 5), GUN)
        p = tr(.200 * s, .020, -.060) @ rot(x=-30)
        h.cut(k.block(.120, .190, .012, .003), PANELP, p)
        h.cut(k.bar(.126, .008, .016), WHITEO, p)
        for x in (-.030, .030):
            h.mark(k.bar(.004, .190, .016), "8AB0F0", p @ tr(x, 0, 0), ao=False)
        h(vm.moved(vm.cylinder(.018, .018, .120, 7), rot(x=90)), GUN, tr(.052 * s, -.110, -.040))
    h.cut(k.block(.090, .040, .090, .008), GUN, tr(0, .110, -.050))
    h(vm.cylinder(.006, .006, .150, 5), WHITEO, tr(.060, .110, -.080), ao=False)
    h.cut(vm.slab([(0, 0), (.080, 0), (.080, .060), (0, .060)], .010, 0, 1), ORANGEP, tr(.062, .196, -.080), ao=False)
    h.mark(vm.slab([(0, 0), (.080, .060), (0, .060)], .014, 0, 1), WHITEO, tr(.062, .196, -.080), ao=False)
    h.beacon(GUN, .300, -.030, -.050, .120)
    h.back(-.140, 0)
