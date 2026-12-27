"""The Queen Of Dreams ward: it watches you sleep, kindly. Made by Opus 5.6 (Dec 2026).

Moth wings with a small dream in every pane: a moon, a lit door, stars and a
cloud; feathered feelers, a furry collar and a crescent under the lens.
"""

from npcs._flagwards import *

PLUMQ, NIGHTQ, PEARL, LILAC, GOLDQ, ROSEQ, DUSKQ = "6E5890", "2E2848", "EFE6F4", "B69AD0", "ECCB84", "D89AB4", "4A5884"


def build(b):
    stand(b, PLUMQ, NIGHTQ, GOLDQ, "leaves", "cord", "wavy", "ball")
    h = Head(b)
    up = [(0, 0), (.080, -.020), (.196, .026), (.232, .110), (.190, .176), (.110, .160), (.030, .070)]
    low = [(0, 0), (.026, -.070), (.090, -.128), (.164, -.110), (.176, -.048), (.090, -.008)]
    for s in (-1, 1):
        for pts, c, z in ((up, DUSKQ if s < 0 else PLUMQ, -.030), (low, PLUMQ if s < 0 else ROSEQ, -.044)):
            m = tr(.036 * s, .000, z) @ rot(y=14 * s)
            cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
            h.cut(vm.slab(mirrored(pts, s), .014, .003, 1), GOLDQ, m)
            h.cut(vm.slab(mirrored([(cx + (x - cx) * .87, cy + (y - cy) * .87) for x, y in pts], s), .020, .002, 1), c, m)
        h(vm.tube(bend(curve((.016, .090, .020), (.060, .190, .030), (.130, .220, .020), 6), s), .006, 4), GOLDQ, ao=False)
        for i in range(3):
            h.cut(k.bar(.005, .034, .005), GOLDQ, tr((.056 + i * .019) * s, .160 + i * .015, .026) @ rot(z=20 * s), ao=False)
    h.cut(disc(.028, .008, 12), PEARL, tr(.178, .110, .022) @ rot(y=14), ao=False)
    for i in range(3):  # a stair up to it
        h.cut(k.bar(.028, .008, .008), PEARL, tr(.100 + i * .022, .056 + i * .017, .004) @ rot(y=14), ao=False)
    for x, y in ((-.120, .070), (-.196, .100), (-.160, .140), (-.206, .060)):
        h.cut(star4(.018, .006), PEARL, tr(x, y, .016 + (abs(x) - .12) * .2), ao=False)
    h.cut(vm.slab([(-.016, 0), (.016, 0), (.016, .036), (0, .050), (-.016, .036)], .010, 0, 1), "FFF0B0", tr(.142, -.098, .004) @ rot(y=14), ao=False)
    for x, y, r in ((-.150, -.082, .020), (-.128, -.078, .016), (-.172, -.080, .014)):
        h(ball(r, r * .7, .008, 7, 4), PEARL, tr(x, y, .004), ao=False)
    h(vm.ellipsoid(.060, .108, .060, 10, 7), LILAC, tr(0, -.010, .006))
    for i in range(8):
        h(ball(.030, .022, .022, 6, 5), PEARL, rot(z=45 * i) @ tr(0, .076, .046), ao=False)
    h.cut(moon(.034, .030, .016, .010), GOLDQ, tr(0, .110, .060) @ rot(z=90), ao=False)
    h.eye(GOLDQ, .070, 0, .060)
    h.beacon(GOLDQ, .270, 0, -.010, .080)
    h.back(-.076, -.010)
