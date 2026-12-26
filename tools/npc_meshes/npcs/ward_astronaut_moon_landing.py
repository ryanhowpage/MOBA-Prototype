"""The Moon Landing ward: the school play suit, on duty. Made by Opus 5.6 (Dec 2026).

A round white helmet with a gold foil visor ring, a paper star on a spring, a
patched pack and a little orange flag with a crescent moon.
"""

from npcs._flagwards import *

SUIT, FOIL, SEAM, RED, PAPER, GRAY = "F4F4F0", "E8B84A", "B9BEC8", "D8483E", "FFE08A", "8C94A2"
ORANGE = "F08A2C"


def build(b):
    stand(b, SUIT, GRAY, RED, "drum", "post", "strut", "boot")
    h = Head(b)
    h(ball(.152, .148, .146, 16, 10), SUIT)
    h(hoop(.104, .022, 18, 6), FOIL, tr(0, .004, .102))
    h(ball(.094, .094, .050, 14, 7), "2A3560", tr(0, .004, .086))
    h.eye(FOIL, .128, .004, .058, .010)
    for s in (-1, 1):
        h(vm.moved(vm.cylinder(.044, .038, .034, 10), rot(z=-90 * s)), GRAY, tr(.138 * s, 0, 0))
        h(vm.moved(vm.cylinder(.024, .020, .016, 8), rot(z=-90 * s)), RED, tr(.170 * s, 0, 0))
    h.cut(k.block(.190, .160, .070, .014), SUIT, tr(0, -.030, -.150))
    for x in (-.050, .050):
        h(vm.cylinder(.028, .028, .150, 8, .006), GRAY, tr(x, -.090, -.196))
    h.cut(k.bar(.050, .044, .006), "6FA8DC", tr(-.090, .096, .086) @ rot(x=-32, y=-38) @ rot(z=12))
    h.mark(k.bar(.034, .006, .008), RED, tr(-.092, .097, .090) @ rot(x=-32, y=-38) @ rot(z=12), ao=False)
    h(vm.torus(.120, .014, 16, 5), SEAM, tr(0, -.118, 0))
    # Star on a spring, flag on a stick.
    h(vm.tube([(math.sin(i * 1.3) * .012 - .064, .130 + i * .008, math.cos(i * 1.3) * .012) for i in range(14)], .005, 4), GRAY, ao=False)
    h.cut(starry(5, .054, .024, .016), PAPER, tr(-.064, .286, 0))
    h(vm.cylinder(.007, .007, .290, 5), GRAY, tr(.110, .090, -.100), ao=False)
    h.cut(vm.slab([(0, -.044), (.060, -.036), (.120, -.046), (.120, .040), (.060, .050), (0, .040)], .010, 0, 1), ORANGE, tr(.114, .326, -.100) @ rot(y=8))
    turns = [math.radians(a) for a in range(-130, 131, 26)]
    moon = [(-math.cos(a) * .030, math.sin(a) * .030) for a in reversed(turns)] + [(.010 - math.cos(a) * .023, math.sin(a) * .023) for a in turns[1:-1]]
    h.mark(vm.slab(moon, .018, 0, 1), SUIT, tr(.172, .328, -.108) @ rot(y=8), ao=False)
    h.beacon(GRAY, .280, .030, -.050, .120)
    h.back(-.228, .070, .070)
