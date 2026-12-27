"""The Star Press ward: put a star in, get a diamond out. Made by Opus 5.6 (Dec 2026).

A dark press with gold corner posts and a wide hopper full of small stars; the
lens sits between its jaws and a cut diamond waits on the tray.
"""

from npcs._flagwards import *

GUNM, DEEPP, GILT, STARP, DIAM, FACET = "57526A", "2E2A3C", "E0AE50", "FFE48A", "E8E4F8", "B8A8DC"


def build(b):
    stand(b, GUNM, DEEPP, GILT, "drum", "post", "strut", "pad")
    h = Head(b)
    h.cut(k.block(.300, .046, .150, .008), GUNM, tr(0, -.120, -.010))
    h.cut(k.block(.300, .044, .150, .008), GUNM, tr(0, .116, -.010))
    h.cut(k.block(.240, .210, .040, .006), DEEPP, tr(0, 0, -.060))
    for s in (-1, 1):
        for z in (.050, -.056):
            h(vm.cylinder(.017, .017, .210, 8), GILT, tr(.132 * s, -.106, z))
        h.cut(disc(.026, .012, 10), GILT, tr(.112 * s, .116, .064), ao=False)
        h.cut(k.bar(.005, .020, .006), DEEPP, tr(.112 * s, .120, .078) @ rot(z=-34 * s), ao=False)
        for i in range(3):  # jaws, teeth like cut stones
            h.cut(gem(.034, .020, 4), DIAM if i % 2 else FACET, tr((.074 + .0 * i) * s, .074, .030 - .034 * i) @ rot(x=90), ao=False)
            h.cut(gem(.034, .020, 4), FACET if i % 2 else DIAM, tr(.074 * s, -.084, .030 - .034 * i) @ rot(x=-90), ao=False)
    h.cut(vm.lathe([(.086, .134), (.158, .206), (.170, .206), (.170, .220), (.146, .220), (.070, .150)], 4), DEEPP, tr(0, 0, -.010) @ rot(y=45))
    h.cut(vm.lathe([(.171, .204), (.176, .204), (.176, .222), (.171, .222)], 4), GILT, tr(0, 0, -.010) @ rot(y=45), ao=False)
    for x, z, a in ((-.056, .020, 12), (.052, .028, -20), (.004, -.046, 40), (-.066, -.054, 70), (.070, -.040, 8)):
        h.cut(starry(5, .044, .022, .016), STARP, tr(x, .222, z) @ rot(x=-58, z=a), ao=False)
    dm = tr(.104, -.070, .098)
    h.cut(k.block(.130, .012, .070, .003), GILT, tr(.104, -.108, .098))
    h.cut(vm.lathe([(.001, -.034), (.036, .006), (.036, .012), (.022, .026)], 8), DIAM, dm, ao=False)
    h.eye(GILT, .040, -.004, .062, .015)
    h.beacon(GILT, .300, 0, -.060, .130)
    h.back(-.088, -.030)
