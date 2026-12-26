"""The Last Winter ward: nobody told him about the dragon. Made by Opus 5.6 (Dec 2026).

A dragon's skull of ice biting down round the lens, tall ice horns and two
webbed ice wings, with frost for a stand.
"""

from npcs._flagwards import *

ICER, PALER, DEEPR, SHADOWR = "BCDDE4", "F2FBFD", "6D93A0", "2C424C"


def build(b):
    stand(b, ICER, DEEPR, PALER, "ice", "crystal", "shard", "claw")
    h = Head(b)
    h.cut(k.shard([(-.110, .070, -.060), (.110, .070, -.060), (-.120, .020, .040), (.120, .020, .040), (-.080, .130, -.040), (.080, .130, -.040), (-.060, .110, .080), (.060, .110, .080), (-.070, -.060, -.080), (.070, -.060, -.080), (0, .150, -.020)], .008), ICER)
    h.cut(k.shard([(-.070, .100, .060), (.070, .100, .060), (-.080, .056, .070), (.080, .056, .070), (-.046, .092, .126), (.046, .092, .126), (-.050, .072, .130), (.050, .072, .130)], .006), PALER)
    h.cut(k.shard([(-.084, -.050, -.050), (.084, -.050, -.050), (-.076, -.080, .060), (.076, -.080, .060), (-.046, -.088, .134), (.046, -.088, .134), (-.040, -.114, .126), (.040, -.114, .126), (-.050, -.120, -.020), (.050, -.120, -.020)], .006), ICER)
    h(ball(.080, .070, .040, 10, 6), SHADOWR, tr(0, -.006, .060))
    h.eye(PALER, .138, -.006, .058, .010)
    for s in (-1, 1):
        for x, z in ((.080, .084), (.064, .118)):
            h.cut(vm.moved(spike(.020, .040, .012, 0), rot(z=180)), PALER, tr(x * s, .072, z), ao=False)
            h.cut(spike(.018, .032, .012, 0), PALER, tr(x * s, -.084, z - .014), ao=False)
        h.mark(vm.slab(mirrored([(-.022, -.010), (.026, .004), (.020, .020), (-.016, .008)], s), .010, 0, 1), SHADOWR, tr(.082 * s, .096, .066) @ rot(x=-20, y=34 * s), ao=False)
        h.mark(ball(.008, segs=5, rings=4), PALER, tr(.084 * s, .100, .074), ao=False)
        c = curve((.070, .110, -.050), (.120, .200, -.070), (.110, .330, -.120), 5)
        h(horn(bend(c, s), .030, .004, 5), PALER, flat=True)
        h(horn(bend(curve((.110, .040, -.040), (.170, .060, -.080), (.180, .130, -.120), 4), s), .020, .003, 5), ICER, flat=True)
        w = tr(.070 * s, -.050, -.090) @ rot(y=24 * s)
        web = [(0, 0), (.070, .110), (.200, .210), (.180, .110), (.214, .050), (.140, .030), (.116, -.040), (.056, -.020)]
        h.cut(vm.slab(mirrored(web, s), .010, 0, 1), DEEPR, w, ao=False)
        for x, y in ((.206, .218), (.216, .050), (.118, -.044)):
            h(vm.tube([(.066 * s, .106, 0), (x * s, y, 0)], .009, 4, radii=[.012, .004]), PALER, w, ao=False)
        h(vm.tube([(0, 0, 0), (.066 * s, .106, 0)], .012, 5), PALER, w, ao=False)
    h.beacon(PALER, .306, 0, -.050, .140)
    h.back(-.090, .020, .070)
