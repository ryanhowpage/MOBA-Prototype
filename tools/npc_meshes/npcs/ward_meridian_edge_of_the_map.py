"""The Edge Of The Map ward: they went to check. Made by Opus 5.6 (Dec 2026).

A rolled sea chart standing open behind a brass compass, the lens where the
needle turns, and an ink-blue sea serpent looping over the top.
"""

from npcs._flagwards import *

PAPERM, EDGE_M, BRASSM, INKM, REDM, LANDM = "F0DCB0", "C49A62", "D8A648", "2C4A8E", "C8463C", "8AB06A"


def build(b):
    stand(b, BRASSM, INKM, PAPERM, "tub", "trunk", "plank", "disc")
    h = Head(b)
    rows = [[(x, y, -.060 - .030 * math.cos(x * 9)) for x in (-.190, -.120, -.050, .020, .090, .150, .190)] for y in (.180, .040, -.110)]
    out, lining = k.shell(rows, .010)
    h(out, PAPERM, flat=True, ao=False)
    h(lining, EDGE_M, ao=False)
    for s in (-1, 1):
        h(vm.cylinder(.024, .024, .310, 9), PAPERM, tr(.200 * s, -.120, -.060))
        for y in (-.126, .186):
            h(ball(.026, .014, .026, 8, 4), BRASSM, tr(.200 * s, y, -.060))
    for x, y, c, q in ((-.130, .120, LANDM, .034), (.126, -.060, LANDM, .030), (.140, .120, INKM, .014)):
        h.mark(ball(q, q * .7, .010, 7, 4), c, tr(x, y, -.074 + .012), ao=False)
    h(disc(.122, .080, 18), BRASSM, tr(0, 0, -.030))
    h(disc(.106, .008, 18), WHITE, tr(0, 0, .048), ao=False)
    h.cut(starry(4, .108, .026, .010), REDM, tr(0, 0, .058), ao=False)
    h.cut(starry(4, .084, .026, .010), INKM, tr(0, 0, .055) @ rot(z=45), ao=False)
    h.eye(BRASSM, .078, 0, .056)
    # The serpent.
    for x, r in ((-.110, .040), (-.024, .046)):
        h(vm.tube([(x + math.cos(math.radians(a)) * r, .178 + math.sin(math.radians(a)) * r * 1.2, -.040) for a in range(180, -1, -30)], .017, 6), INKM, ao=False)
        h.cut(spike(.030, .034, .010), INKM, tr(x, .184 + r * 1.2, -.040), ao=False)
    h(vm.tube([(.060, .170, -.040), (.066, .240, -.034), (.100, .290, -.020), (.142, .284, .000)], .017, 6, radii=[.018, .018, .020, .022]), INKM, ao=False)
    h(vm.loft([(0, .026, .022, 2.2), (.040, .024, .018, 2.2), (.070, .014, .010, 2.0)], 8, .5, .5), INKM, tr(.136, .284, -.002) @ rot(z=-100), ao=False)
    h(ball(.007, segs=5, rings=4), PAPERM, tr(.156, .298, .018), ao=False)
    h.beacon(BRASSM, .300, 0, -.040, .110)
    h.back(-.112, .020)
