"""Drydock's yard gear: the same yellow beams, dark brackets, hazard paint and
lit webs as his gantry (tools/voyager_meshes/voyagers/drydock.py)."""

from vm import tr
from voyagers import o6kit as k

from npcs._walls import METAL, PLAIN, TEAM, both, dots

YELLOW, OLIVE, DARK, BLACK = "EDBB2A", "8A8B50", "3A3B30", "1D1E18"
STEEL, IRON, BONE, WOOD = "B9BCB2", "62645A", "DDD4BA", "B58A55"


def scaffold_post(p, x):
    """A scaffold standard: a yellow beam on a foot plate, lit front and back."""
    m = tr(x, 0, 0)
    p(k.block(.24, .06, .32, .012), DARK, m @ tr(0, .03, 0))
    p(k.block(.105, 1.88, .125, .014), YELLOW, m @ tr(0, 1.0, 0), ao=False)
    p.lit(k.bar(.042, .62, .139), TEAM, m @ tr(0, 1.32, 0))
    for y in (.50, .92, 1.72):
        p(k.bar(.140, .066, .160), DARK, m @ tr(0, y, 0), PLAIN)
        both(p, lambda: dots([(-.040, 0), (.040, 0)], .013, 5), STEEL, y, .082, x, METAL)
    p(k.block(.150, .07, .170, .012), DARK, m @ tr(0, 1.965, 0))
