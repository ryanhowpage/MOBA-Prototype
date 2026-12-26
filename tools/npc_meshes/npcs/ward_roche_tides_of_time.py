"""The Tides Of Time ward: the tide came to ask about it. Made by Opus 5.6 (Dec 2026).

A cracked stone moon in two halves that no longer line up, a ring of its own
rubble, and two waves curling up to it.
"""

from npcs._flagwards import *

MOONR, CRATER, WAVE, FOAMR, GLOWR = "D8DCEA", "A4ACC4", "2F9C92", "E4FAFF", "8A9AF0"


def build(b):
    stand(b, WAVE, "1C5A58", FOAMR, "cloud", "cord", "wavy", "ball")
    h = Head(b)
    for s, m in ((-1, tr(-.012, -.014, 0) @ rot(z=8)), (1, tr(.016, .030, -.004) @ rot(z=-10))):
        half = vm.deform(ball(.134, .134, .130, 12, 8), lambda v, s=s: vm.Vector((v.x if v.x * s > .004 else .004 * s + .012 * math.sin(v.y * 60 + v.z * 40), v.y, v.z)))
        h(half, MOONR, m, ao=False)
        for x, y, z, q in ((.090, .070, .060, .022), (.110, -.040, .040, .017), (.060, .100, -.060, .020), (.090, -.050, -.080, .026)):
            n = vm.Vector((x * s, y, z)).normalized()
            h.mark(ball(q, q, .005, 7, 4), CRATER, m @ k.place(n * .131, n), ao=False)
    h(ball(.060, .118, .110, 6, 5), GLOWR, tr(.002, .008, 0), ao=False)
    h.eye(FOAMR, .114, .004, .058)
    ringt = rot(x=14, z=-12)
    for i in range(11):
        a = math.tau * i / 11
        q = .014 + .010 * ((i * 5) % 4) / 3
        h(rock(q, q * .8, q, i, 7), MOONR if i % 2 else CRATER, ringt @ tr(math.cos(a) * (.206 + .012 * (i % 3)), .040, math.sin(a) * (.206 + .012 * (i % 3))), flat=True, ao=False)
    for s in (-1, 1):
        c = [(.040 * s, -.140, .050), (.130 * s, -.130, .050), (.186 * s, -.060, .040), (.184 * s, .010, .030), (.144 * s, .034, .030), (.126 * s, .006, .030)]
        h(vm.tube(c, .03, 7, radii=[.034, .038, .032, .024, .016, .006]), WAVE, ao=False)
        for i in (3, 5):
            h(ball(.014, segs=6, rings=4), FOAMR, tr(c[i][0], c[i][1] + .016, c[i][2] + .010), ao=False)
    h.beacon(MOONR, .300, -.040, -.030, .110)
    h.back(-.142, -.010, .070)
