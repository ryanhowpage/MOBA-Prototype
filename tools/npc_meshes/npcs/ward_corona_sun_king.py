"""The Sun Eater ward: a small eclipse on a gold stand. Made by Opus 5.6 (Dec 2026).

A black sun sits in a crown of gold rays, a tilted ring of falling light round
its middle, on a white and gold post like the lantern Sun Eater carries. From
above: a black ball in a gold sunburst.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import Kit, spin
from npcs._wards import FOOT, UP, knuckle, legs, lens, ring, spike

IVORY, GOLD, DEEP, NIGHT, FIRE = "F6E8C8", "E8AE3C", "A8691E", "1B1220", "F2803A"


def build(b):
    r = Kit(b)
    r(vm.lathe([(.050, .285), (.094, .300), (.112, .330), (.112, .384), (.084, .410), (.050, .420)], 14), IVORY)
    r(vm.band(.345, .372, .120, .120, 2, .016, 14), GOLD)
    r(vm.lathe([(.056, .405), (.040, .470), (.034, .560), (.046, .640), (.074, .690), (.074, .706), (.040, .730), (.036, .800)], 12), IVORY)
    r(vm.band(.545, .580, .050, .050, 2, .020, 12), GOLD)
    r.lit(vm.band(.690, .706, .082, .082, 2, .012, 14), "Tip")
    for m in spin(6, 30):  # flame petals holding the sun up
        r(spike(.050, .120, .012), GOLD, m @ tr(0, .705, .050) @ rot(x=34), flat=True)
    for g in legs(b):
        knuckle(g, DEEP)
        g(k.block(.046, .300, .034, .008, (1.25, 1.1)), IVORY, tr(0, -.190, 0), flat=True)
        g(k.block(.056, .034, .046, .007), GOLD, tr(0, -.110, 0), flat=True)
        g(k.block(.056, .034, .046, .007), GOLD, tr(0, -.290, 0), flat=True)
        g(vm.lathe([(.030, -.022), (.062, -.012), (.056, .012), (.026, .030)], 8), DEEP, FOOT)
        g(spike(.050, .080, .016), GOLD, FOOT @ tr(0, .004, .040) @ rot(x=78), flat=True)

    h = Kit(b, "Head")
    h(vm.ellipsoid(.132, .132, .132, 16, 9), NIGHT, UP)
    lens(h, GOLD, .060, (0, 0, .106), .011, .006)
    # The crown: long and short rays on a hoop leaning back, so it shows from above.
    back = UP @ tr(0, .010, -.030) @ rot(x=-24)
    h(vm.moved(vm.torus(.156, .014, 22, 5), back @ rot(x=90)), GOLD)
    for i, m in enumerate(ring(12, .164)):
        h(spike(.048 if i % 2 == 0 else .036, .100 if i % 2 == 0 else .058, .015), GOLD if i % 2 == 0 else FIRE, back @ m, flat=True)
    # Falling light, dipping under the lens: two thin tilted rings, a hot one inside a gold one.
    tilt = UP @ rot(z=-9) @ rot(x=34)
    h(vm.moved(vm.torus(.206, .010, 24, 4, .5), tilt), "FFD98A", ao=False)
    h(vm.moved(vm.torus(.182, .008, 22, 4, .5), tilt), FIRE, ao=False)
    h.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tilt @ tr(-.206, 0, 0))
    h.lit(k.bar(.090, .018, .012), "Tip", UP @ tr(0, 0, -.140), flat=True)
