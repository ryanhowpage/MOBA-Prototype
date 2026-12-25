"""The outer shell of Summit's pack, dropped in Second Wind. Made by Opus 5.6
(Dec 2026).

The cream bag she wears (the same loft, lid, straps, pocket, team band and
Highpoint mark) with its mat, now off her back, so it also shows what was
hidden: the open slate back with its frame sheet and the two loose buckles.

Nodes: the root only; its origin is the pack's, as on her body.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, bent
from npcs._summit import BLACK, CREAM, GOLD, IRON, RED, SLATE, STEEL


def build(b):
    g = Kit(b)
    ring = [(-.335, .150, .098, 3.4), (-.30, .176, .116, 3.6), (-.14, .184, .124, 3.6), (.10, .188, .128, 3.6), (.26, .182, .120, 3.6), (.335, .166, .108, 3.4)]
    g(vm.loft([(y, rx, rz, n, 0, -.146) for y, rx, rz, n in ring], 20, cap0=0, cap1=0), CREAM)
    g(vm.loft([(.272, .196, .134, 3.6, 0, -.148), (.300, .202, .140, 3.6, 0, -.148), (.350, .194, .132, 3.4, 0, -.146), (.378, .166, .108, 3.4, 0, -.144)], 20, cap0=0, cap1=0), CREAM)
    g.lit(vm.band(.262, .284, .203, .141, 3.6, .018, 20, cz=-.148), "Team")
    g(vm.band(.338, .360, .200, .138, 3.5, .018, 20, cz=-.145), GOLD)
    for s in (-1, 1):
        x = .105 * s
        g(vm.ribbon([(x, .300, -.292), (x, .20, -.281), (x, .0, -.283), (x, -.20, -.279), (x, -.32, -.255)], [(0, 0, -1)] * 5, .034, .012), SLATE)
        g.metal(k.block(.052, .036, .022, .005), STEEL, tr(x, .205, -.284), flat=True)
        # The side that lay on the inner pack: strap ends and open buckles.
        g(bent([(.150 * s, .180, -.030), (.176 * s, .120, .014), (.168 * s, .040, .036), (.186 * s, -.030, .024)], .013, 5), SLATE)
        g.metal(k.block(.052, .040, .018, .005), STEEL, tr(.188 * s, -.046, .022) @ rot(z=12 * s), flat=True)
    g(k.block(.300, .560, .024, .010), SLATE, tr(0, .0, -.022), flat=True)
    for x in (-.075, .075):
        g.metal(k.block(.022, .500, .016, .004), IRON, tr(x, .0, -.006), flat=True)
    g(k.block(.250, .200, .050, .018), CREAM, tr(0, -.165, -.285), flat=True)
    g(k.block(.258, .040, .060, .010), GOLD, tr(0, -.078, -.287), flat=True)
    peak = [(-.105, -.050), (-.030, .070), (.012, .004), (.040, .040), (.100, -.050)]
    g.lit(k.sweep([(-x * .92, -.172 + y * .92, -.314) for x, y in peak], (0, 0, 1), k.chamfered(.020, .022, .004)), "Team", flat=True)
    mat = tr(-.200, -.392, -.150) @ rot(z=-90)
    g(vm.lathe([(.066, 0), (.066, .200), (.066, .400)], 12), SLATE, mat)
    for y in (.085, .290):
        g(vm.band(y - .015, y + .015, .072, .072, 2, .012, 12), RED, mat)
    for y in (-.001, .401):
        g(vm.moved(vm.torus(.040, .006, 10, 4), tr(0, y, 0)), GOLD, mat)
    # The haul loop on the lid.
    g(bent([(-.050, .374, -.140), (-.040, .418, -.140), (.040, .418, -.140), (.050, .374, -.140)], .012, 5), BLACK)
