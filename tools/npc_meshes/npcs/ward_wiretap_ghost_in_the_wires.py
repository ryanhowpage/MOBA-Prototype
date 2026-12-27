"""The Ghost In The Wires ward: the line is dead, and it is still ringing. Made by Opus 5.6 (Dec 2026).

An old telephone: the lens is the middle of its brass dial, the handset hangs in
the air a little off its hook, and a telegraph arm with green glass knobs carries
two cut wires behind it.
"""

from npcs._flagwards import *

BAKE, DEEPB, GILT, IVORYG, GLASSG, AMBERG, COATG = "5A5262", "34303C", "D8A850", "F2E8D4", "7EB8A8", "FFD27A", "8A6E98"


def build(b):
    stand(b, WOOD, DEEPB, GILT, "block", "post", "strut", "pad")
    h = Head(b)
    body = [(-.130, -.130), (.130, -.130), (.140, -.100), (.086, -.010), (.066, .078), (-.066, .078), (-.086, -.010), (-.140, -.100)]
    h.cut(vm.slab(body, .120, .012, 1), BAKE, tr(0, 0, -.020))
    h.cut(k.block(.290, .024, .150, .006), DEEPB, tr(0, -.136, -.020))
    h.cut(k.block(.296, .008, .156, .003), GILT, tr(0, -.122, -.020))
    h.cut(disc(.100, .016, 22), GILT, tr(0, -.018, .040))
    h.cut(disc(.090, .010, 22), IVORYG, tr(0, -.018, .050), ao=False)
    for i in range(10):
        h.cut(disc(.0095, .006, 7), DEEPB, tr(0, -.018, .058) @ rot(z=-120 + 28 * i) @ tr(0, .078, 0), ao=False)
    for s in (-1, 1):
        h.cut(k.block(.020, .044, .050, .004), GILT, tr(.052 * s, .096, -.020))
        m = tr(.006, .176, -.010) @ rot(z=-9)
        h(vm.moved(vm.lathe([(.040, 0), (.046, .018), (.030, .044)], 12), rot(x=0)), BAKE, m @ tr(.124 * s, -.046, 0))
        h(vm.torus(.040, .006, 12, 4), GILT, m @ tr(.124 * s, -.046, 0), ao=False)
        # The ring of it, both sides.
        for i, c in enumerate((AMBERG, COATG)):
            h(vm.tube(bend([((.206 + i * .032) * math.cos(a), .040 + (.206 + i * .032) * math.sin(a), .010) for a in (math.radians(d) for d in (-24, -8, 8, 24))], s), .007 - i * .001, 4), c, ao=False)
    h(vm.tube([(-.124, -.012, 0), (-.090, .022, 0), (0, .034, 0), (.090, .022, 0), (.124, -.012, 0)], .022, 8), BAKE, tr(.006, .176, -.010) @ rot(z=-9))
    h(vm.tube([(-.120, .140, -.010), (-.160, .070, .000), (-.130, .020, .020), (-.168, -.050, .010), (-.120, -.110, .010)], .006, 4), COATG, ao=False)
    h.cut(k.block(.034, .300, .026, .004), WOOD, tr(0, .080, -.104))
    h.cut(k.block(.300, .024, .024, .004), WOOD, tr(0, .150, -.104))
    for s in (-1, 1):
        for x in (.060, .134):
            h(vm.lathe([(.013, 0), (.017, .010), (.012, .026), (.004, .034)], 7), GLASSG, tr(x * s, .162, -.104), ao=False)
        h(vm.tube(bend(curve((.134, .180, -.104), (.200, .160, -.110), (.214, .050, -.100), 6), s), .004, 3), DEEPB, ao=False)
        h(ball(.010, segs=6, rings=4), AMBERG, tr(.214 * s, .046, -.100), ao=False)
    h.eye(GILT, .066, -.018, .058, .011)
    h.beacon(WOOD, .296, 0, -.104, .220)
    h.back(-.126, -.030)
