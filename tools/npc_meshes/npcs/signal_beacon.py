"""The Signal Beacon: a planted Signal Cell. Made by Opus 5.6 (Dec 2026).

A radio mast: three weighted outriggers, a lattice of cream and teal bands
that narrows to the top, two dishes, and the lit cell caged between four
reflector petals that open like a flower. From above: a teal flower with a
lit heart. It is the tallest of the gear, and the only one that is a tower.

Nodes: root, Petal0..3 (hinged at their foot; +Z is out).
"""

import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._shared import BRASS, DARK, PIT, STEEL, Kit, arc, prism, rod, spin

CREAM, TEAL, SLATE = "EFE8D6", "4C9E97", "37414A"


def build(b):
    r = Kit(b)
    r(prism([(.0, .36), (.05, .37), (.15, .33), (.22, .25)], 6, .014), SLATE, flat=True)
    for i, m in enumerate(spin(3)):
        r(vm.slab([(.14, .06), (.44, .0), (.50, .0), (.50, .05), (.40, .10), (.20, .30), (.14, .30)], .100, .010, 1), CREAM, m @ rot(y=-90), flat=True)
        r(k.block(.150, .046, .130, .012, (.75, .75)), SLATE, m @ tr(0, .023, .450), flat=True)
        r.mark(vm.moved(vm.cylinder(.020, .020, .118, 8), rot(z=90)), BRASS, m @ tr(.059, .070, .400), flat=True)
    # The lit collar: whose beacon it is.
    r(prism([(.22, .22), (.40, .22)], 6, .01), SLATE, flat=True)
    r.lit(prism([(.40, .285), (.415, .30), (.565, .30), (.58, .285)], 6, 0), "Team", flat=True)
    r(prism([(.375, .315), (.41, .315)], 6, .008), SLATE, flat=True)
    r(prism([(.57, .315), (.61, .315)], 6, .008), SLATE, flat=True)

    # The mast: three rails and lacing, in bands of cream and teal.
    def rail(i, y):
        w = vm.lerp(.205, .085, (y - .60) / 1.60)
        return spin(3, 60)[i] @ Vector((0, y, w))
    ys = [.60, .98, 1.33, 1.65, 1.94, 2.20]
    for j, (y0, y1) in enumerate(zip(ys, ys[1:])):
        c = TEAL if j % 2 else CREAM
        for i in range(3):
            r(rod(rail(i, y0), rail(i, y1), .030 - .002 * j, 5), c, ao=False)
            r(rod(rail(i, y0), rail((i + 1) % 3, y1), .014, 4), c, ao=False)
        y = y1
        r(prism([(y - .022, vm.lerp(.205, .085, (y - .60) / 1.60) + .045), (y + .022, vm.lerp(.205, .085, (y - .60) / 1.60) + .043)], 3, .008, 1 / 6), SLATE, flat=True)
    r(vm.tube([(0, .60, 0), (0, 2.22, 0)], .030, 6), DARK)
    # Two dishes, one each side.
    for a, y in ((70, 1.30), (250, 1.62)):
        m = rot(y=a) @ tr(0, y, .165) @ rot(x=-14)
        bowl = [(.030, .000), (.110, .022), (.165, .062), (.176, .066), (.170, .082), (.110, .046), (.0, .026)]
        r(vm.moved(vm.lathe(bowl, 14, True, False), rot(x=90)), CREAM, m @ tr(0, 0, .02))
        r(rod((0, 0, .03), (0, 0, .145), .008, 4), STEEL, m)
        r.lit(vm.ellipsoid(.024, .024, .024, 6, 5), "Lamp", m @ tr(0, 0, .150))
        r(k.block(.050, .060, .120, .008), SLATE, m @ tr(0, 0, -.045), flat=True)
    # The cell in its cage.
    r(vm.lathe([(.090, 2.20), (.150, 2.235), (.170, 2.270), (.170, 2.310), (.110, 2.330)], 12), SLATE)
    r.lit(vm.lathe([(.060, 2.32), (.115, 2.38), (.130, 2.52), (.115, 2.66), (.060, 2.72)], 8), "Lamp", flat=True)
    for m in spin(4):
        r(vm.tube([(0, 2.30, .140), (0, 2.52, .172), (0, 2.735, .110)], .013, 5), STEEL, m)
    r(vm.lathe([(.120, 2.705), (.150, 2.725), (.140, 2.765), (.050, 2.800)], 12), CREAM)
    r(vm.cylinder(.012, .008, .080, 6), STEEL, tr(0, 2.80, 0))
    r.lit(vm.ellipsoid(.030, .030, .030, 6, 5), "Lamp", tr(0, 2.885, 0))
    for i in range(4):
        p = Kit(b, "Petal%d" % i)
        g = []
        for x in range(5):
            u = x / 2 - 1
            g.append([(u * w * .5, y, z - abs(u) ** 2 * d) for y, z, w, d in ((.02, .165, .130, .01), (.11, .285, .250, .03), (.20, .405, .300, .045), (.265, .495, .220, .04), (.285, .530, .090, .01))])
        out, lining = k.shell(g, .018)
        p(out, CREAM)
        p(lining, TEAL)
        p(k.block(.070, .036, .050, .007), SLATE, tr(0, .012, .160), flat=True)
