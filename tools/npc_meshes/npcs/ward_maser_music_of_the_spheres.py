"""The Music Of The Spheres ward: it hums, and it is in tune. Made by Opus 5.6 (Dec 2026).

A golden harp-fork with light strings over the lens and seven small planets on
two curved staves, each one a note.
"""

from npcs._flagwards import *

GILT, DEEPG, PLUMG, STRING, LINEG = "E4B455", "80582C", "4E4668", "FFF4D4", "C8B8DC"
PLANETS = ("D8A05C", "D8774C", "5FA6A0", "C4749C", "E8D088", "9478C4", "D8D6E4")


def build(b):
    stand(b, PLUMG, "302A44", GILT, "ring", "screw", "rod", "disc")
    h = Head(b)
    h(vm.ellipsoid(.086, .078, .084, 10, 7), PLUMG, tr(0, -.030, -.010))
    h(vm.lathe([(.050, -.142), (.066, -.120), (.040, -.092)], 10), GILT)
    for s in (-1, 1):
        h(vm.tube(bend([(.030, -.100, -.010), (.104, -.072, -.014), (.132, .010, -.020), (.126, .110, -.030), (.092, .196, -.040), (.056, .218, -.040)], s), .020, 8, radii=[.018, .022, .021, .019, .016, .020]), GILT)
        h(vm.tube(bend(curve((.128, -.040, .000), (.200, -.060, .020), (.262, .000, .000), 6), s), .005, 4), LINEG, ao=False)
        h(vm.tube(bend(curve((.130, .020, -.020), (.200, .000, .000), (.258, .066, -.020), 6), s), .005, 4), LINEG, ao=False)
        h(vm.tube(bend(curve((.122, .090, -.030), (.190, .070, -.010), (.236, .136, -.030), 6), s), .005, 4), LINEG, ao=False)
    h.cut(k.block(.216, .014, .018, .003), GILT, tr(0, .184, -.040))
    for i in range(7):
        x = -.075 + i * .025
        h(vm.tube([(x, .182, -.040), (x, .060 + abs(i - 3) * .004, -.028)], .0035, 3), STRING, ao=False)
    for i, (x, y, z, r) in enumerate(((-.232, -.034, .010, .024), (-.196, .014, .000, .030), (-.226, .104, -.022, .022), (.176, -.044, .016, .022), (.224, .030, -.008, .030), (.180, .088, -.018, .024), (0, .236, -.040, .022))):
        h(ball(r, segs=8, rings=6), PLANETS[i], tr(x, y, z), ao=False)
        if i in (0, 3, 6):
            h(vm.torus(r * .98, r * .10, 8, 3), GILT, tr(x, y, z) @ rot(z=14), ao=False)
        if i in (1, 4):
            h(vm.torus(r * 1.6, .005, 14, 3), STRING, tr(x, y, z) @ rot(x=20, z=-16), ao=False)
    h(hoop(.080, .010, 16, 4), GILT, tr(0, -.020, .058))
    h.eye(STRING, .076, -.020, .060)
    h.beacon(GILT, .300, 0, -.040, .250)
    h.back(-.104, -.030)
