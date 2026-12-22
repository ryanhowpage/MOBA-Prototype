"""The Power Cell. Made by Opus 5.6 (Dec 2026).

A heavy six-sided battery: yellow end blocks with black warning stripes and
brass terminals, an amber crystal caged between them, and a lit lightning bolt
on both ends so it reads from above. The Signal Cell is round and pale.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._cell import core
from npcs._shared import BRASS, DARK, PIT, Kit, hoop, prism, spin, stripe

YELLOW = "F0AE36"
BOLT = [(-.030, -.150), (.090, .035), (.022, .035), (.062, .150), (-.030, .150), (-.080, -.020), (-.012, -.020)]


def build(b):
    r = Kit(b)
    core(r, 3)
    for s in (1, -1):
        end = tr() if s > 0 else rot(z=180)
        r(prism([(.345, .300), (.365, .325), (.445, .325), (.470, .295)], 6, .012), YELLOW, end, flat=True)
        r(prism([(.462, .235), (.482, .225)], 6, .006), PIT, end, flat=True)
        r.lit(vm.slab(BOLT, .020, 0, 1), "Core", end @ tr(0, .488, 0) @ rot(x=-90), flat=True)
        for m in spin(6):
            for x in (-.080, 0, .080):
                r.mark(stripe(.036, .070, .040), PIT, end @ m @ tr(x, .405, .283), ao=False)
        for m in spin(3, 60):  # terminals on the corners
            r(k.block(.074, .150, .060, .010), DARK, end @ m @ rot(y=30) @ tr(0, .390, .318), flat=True)
            r(vm.cylinder(.022, .022, .030, 8), BRASS, end @ m @ rot(y=30) @ tr(0, .465, .318))
    # A carrying handle on one side.
    r(vm.tube([(0, .385, .270), (0, .350, .372), (0, .200, .395), (0, -.200, .395), (0, -.350, .372), (0, -.385, .270)], .022, 6), DARK, rot(y=180))
    r(vm.tube([(0, .140, .395), (0, -.140, .395)], .034, 7), YELLOW, rot(y=180))
