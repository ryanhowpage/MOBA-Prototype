"""The Falling Star ward: something else landed with it. Made by Opus 5.6 (Dec 2026).

A scorched black drop pod folded open into six plated wings, the lens in its
hatch and a crown of embers trailing back.
"""

from npcs._flagwards import *

CHAR, PLATE, EDGE, EMBER, GLOW, ASH = "2A262E", "4A424E", "8E8494", "E8622C", "FFB84A", "B0A8B0"


def build(b):
    stand(b, CHAR, "18161C", EMBER, "ring", "post", "strut", "claw")
    h = Head(b)
    h(vm.lathe([(.060, -.140), (.112, -.080), (.128, .000), (.104, .090), (.052, .150), (.010, .164)], 8), CHAR, flat=True)
    h(vm.torus(.120, .013, 16, 5), EMBER, tr(0, -.076, 0))
    h.cut(vm.slab(ngon(8, .094, 22.5), .040, .010, 1), PLATE, tr(0, 0, .096))
    h.eye(EMBER, .112, 0, .058)
    for s in (-1, 1):
        for i, (a, l) in enumerate(((22, .230), (56, .240), (92, .200))):
            m = tr(.070 * s, .020 - i * .036, -.050) @ rot(y=22 * s) @ rot(z=-a * s)
            blade = [(-.034, 0), (.034, 0), (.050, l * .5), (.016, l), (-.030, l * .7)]
            h.cut(vm.slab(mirrored(blade, s), .016, .003, 1), CHAR if i % 2 else PLATE, m @ tr(0, 0, -.012 * i))
            h.cut(vm.slab(mirrored([(.014, l * .30), (.038, l * .52), (.010, l * .90), (.000, l * .6)], s), .022, 0, 1), EMBER, m @ tr(0, 0, -.012 * i), ao=False)
            for y in (.05, .10):
                h.mark(ball(.006, segs=5, rings=3), EDGE, m @ tr(0, y, .010 - .012 * i), ao=False)
    for i, (x, y, z, l) in enumerate(((0, .150, -.020, .120), (-.044, .130, -.040, .100), (.044, .130, -.040, .100), (-.030, .120, -.090, .120), (.030, .120, -.090, .110))):
        h(horn(curve((x, y - .02, z), (x * 1.3, y + l * .6, z - .010), (x * 1.6, y + l, z - .070), 4), .022, .002, 5), GLOW if i % 2 else EMBER, ao=False)
    for x, y in ((-.050, .098), (.060, .084)):
        h.mark(k.bar(.040, .006, .006), ASH, tr(x, y, .078) @ rot(x=-40, z=20), ao=False)
    h.beacon(EDGE, .316, 0, -.010, .150, .008)
    h.back(-.140, -.010)
