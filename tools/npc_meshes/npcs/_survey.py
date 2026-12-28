"""Meridian's survey gear: range poles banded pale and navy, brass fittings and
checkered pennants, like his staff (tools/voyager_meshes/voyagers/meridian.py)."""

import vm
from vm import tr
from voyagers import o6kit as k

from npcs._walls import METAL, TEAM, rod

NAVY, DEEP, PALE = "33415F", "222C44", "E4ECF3"
BRASS, OLD_BRASS, CHART, RED = "E2AE5A", "B9863F", "EBDCB2", "E8503F"


def stake(p, x):
    """A range pole with a lantern cap, on a splayed brass foot."""
    m = tr(x, 0, 0)
    p(k.shard([(-.115, 0, -.115), (.115, 0, -.115), (.115, 0, .115), (-.115, 0, .115), (-.045, .11, -.045), (.045, .11, -.045), (.045, .11, .045), (-.045, .11, .045)], 0), OLD_BRASS, m)
    for i in range(4):
        y = .09 + .225 * i
        p(rod(y, y + .225, .042, 6, ends=i == 3), NAVY if i % 2 == 0 else PALE, m, flat=False)
    p.lit(rod(.79, .87, .052, 6), TEAM, m, flat=False)
    for y in (.35, .95):
        p(rod(y - .032, y + .032, .060, 6), BRASS, m, METAL, flat=False)
    p(rod(.985, 1.045, .050, 6, .088), BRASS, m, flat=False)
    p.lit(rod(1.045, 1.125, .078, 6, .066), "part:Cap", m, flat=False)
    p(rod(1.120, 1.170, .058, 6, .012), PALE, m, flat=False)


def checker(at, cols, rows, thick=.012):
    """A flag from its surface at(u, v), in two sets of squares."""
    sets = ([], [])
    for c in range(cols):
        for r in range(rows):
            g = [[tuple(at((c + i) / cols, (r + j) / rows)) for j in range(2)] for i in range(2)]
            face, rear = k.shell(g, thick)
            sets[(c + r) % 2].extend((face, rear))
    return vm.merge(*sets[0]), vm.merge(*sets[1])
