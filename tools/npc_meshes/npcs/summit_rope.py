"""The rope that runs off Summit's pack when she dies. Made by Opus 5.6 (Dec
2026). Red laid rope: three loose turns at the origin and a snaking end out
along +Z, bound in gold. The model stretches it along Z as it runs out.

Nodes: the root only.
"""

import vm
from vm import tr

from npcs._gear import Kit, bent, coil, twist
from npcs._summit import GOLD


def build(b):
    g = Kit(b)
    red = twist("D0402F", "8E2219", 34)
    g(coil(.150, .105, lambda u: .0 + .034 * u, 3, .017, .012, 16, 6), red)
    snake = [(.105, .030, .0), (.110, .004, .120), (.020, .002, .220), (-.080, .002, .330), (-.040, .002, .460), (.070, .002, .560), (.090, .002, .690), (-.010, .002, .800), (-.040, .002, .920), (.0, .002, 1.0)]
    g(bent(snake, .017, 6), red)
    g(vm.lathe([(.022, -.024), (.022, .024)], 8), GOLD, tr(.0, .004, .985) @ vm.rot(x=90))
