"""The Recon Satellite (drawn 1.5 times this size). Made by Opus 5.6 (Dec 2026).

A gold-foil bus with white end plates between two long solar wings, each three
framed panels of teal cells. The camera sees it from above, so its gold
top deck carries the detail: a white radiator, two star trackers and a relay dish. The
scanning dish hangs below and a pair of thrusters sits at the tail (-Z).

Nodes: root, Lamp (kept plain; the game blinks it), WingL and WingR (roots of
the wings, turn on X), Dish.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import DARK, PIT, STEEL, WHITE, Kit, prism, spin

FOIL, FOIL2, SLATE = "D9A548", "B9822F", "343A46"


def build(b):
    b.keep_part("Lamp")
    r = Kit(b)
    r(k.block(1.060, 1.000, 1.420, .080), FOIL, flat=True)
    # Crinkled foil blankets on the sides, white plates at the ends.
    for s in (-1, 1):
        for y in (-.27, .27):
            r(k.shard([(.03, -.19, -.30), (.05, .16, -.31), (.03, .19, .02), (.06, -.17, .05), (.0, -.21, -.33), (.0, .21, -.33), (.0, .21, .08), (.0, -.21, .08)], .010), FOIL2,
              tr(.525 * s, y, -.24) @ rot(y=0 if s > 0 else 180) @ tr(0, 0, 0 if s > 0 else -.20), flat=True)
        r(prism([(0, .30), (.09, .27)], 8, .014), SLATE, tr(.52 * s, 0, 0) @ rot(z=-90 * s), flat=True)
    for z in (-1, 1):
        r(k.block(1.140, 1.080, .120, .030), WHITE, tr(0, 0, .700 * z), flat=True)
    r(k.block(1.160, .150, 1.560, .030), SLATE, tr(0, .300, 0), flat=True)
    # Front: the main camera.
    r(vm.moved(vm.lathe([(.300, .0), (.300, .110), (.250, .150), (.235, .110), (.0, .090)], 16, True, False), rot(x=90)), SLATE, tr(0, -.080, .750))
    r.lit(vm.ellipsoid(.150, .150, .070, 12, 7), "Eye", tr(0, -.080, .850))
    # Tail: two thrusters.
    for s in (-1, 1):
        r(vm.moved(vm.lathe([(.080, .0), (.090, .060), (.170, .220), (.150, .220), (.070, .080)], 12, True, False), rot(x=-90)), STEEL, tr(.250 * s, -.080, -.740))
    # Top deck: radiator, trackers, relay dish; the blinking lamp stands in the middle at .75.
    r(k.block(1.020, .060, 1.300, .020), FOIL, tr(0, .520, 0), flat=True)
    r(k.block(.760, .030, .340, .010), WHITE, tr(0, .552, .412), flat=True)
    r(vm.lathe([(.190, .540), (.190, .590), (.120, .620), (.060, .690)], 14), SLATE)
    for j in range(4):
        r.mark(k.bar(.640, .020, .040), SLATE, tr(0, .572, .300 + .075 * j), ao=False)
    for s in (-1, 1):
        r(vm.cylinder(.110, .090, .170, 10), SLATE, tr(.300 * s, .540, .100) @ rot(z=-22 * s, x=16))
        r.lit(vm.cylinder(.066, .060, .012, 10), "Eye", tr(.300 * s, .540, .100) @ rot(z=-22 * s, x=16) @ tr(0, .168, 0))
    m = tr(-.180, .600, -.400) @ rot(x=-24, z=14)
    r(vm.lathe([(.040, .0), (.150, .040), (.235, .110), (.250, .112), (.242, .132), (.150, .072), (.0, .050)], 12, True, False), WHITE, m)
    r(vm.tube([(0, .05, 0), (0, .200, 0)], .012, 5), STEEL, m)
    r(vm.ellipsoid(.030, .030, .030, 7, 5), FOIL, m @ tr(0, .205, 0))
    r(vm.tube([(.330, .540, -.480), (.340, .800, -.560), (.345, 1.000, -.620)], .012, 5), STEEL)

    for s, node in ((1, "WingL"), (-1, "WingR")):
        w = Kit(b, node)
        w(k.block(.300, .100, .160, .020), SLATE, tr(.090 * s, 0, 0), flat=True)
        w(vm.tube([(.100 * s, 0, 0), (3.360 * s, 0, 0)], .042, 6), STEEL)
        for j in range(3):
            c = tr((.780 + 1.050 * j) * s, 0, 0)
            # Frame, then the cells in a grid standing just proud on both faces.
            for z in (-1, 1):
                w(k.bar(1.000, .080, .060), WHITE, c @ tr(0, 0, .600 * z), flat=True)
                w(k.bar(.060, .080, 1.140), WHITE, c @ tr(.485 * z, 0, 0), flat=True)
            w(k.bar(.940, .036, 1.160), DARK, c, flat=True)
            for x in range(2):
                for z in range(3):
                    w.lit(k.bar(.420, .056, .345), "Cells", c @ tr((x - .5) * .455, 0, (z - 1) * .378), flat=True)
        w(k.block(.050, .100, .300, .012), FOIL, tr(3.360 * s, 0, 0), flat=True)

    d = Kit(b, "Dish")
    d(vm.lathe([(.110, .200), (.110, .0), (.200, -.020), (.480, -.120), (.700, -.290), (.725, -.290), (.715, -.330), (.460, -.180), (.0, -.080)], 16, False, False), WHITE)
    for q in spin(3):
        d(vm.tube([(0, -.250, .560), (0, -.480, .060)], .016, 4), STEEL, q)
    d.lit(vm.ellipsoid(.085, .100, .085, 10, 7), "Eye", tr(0, -.480, 0))
