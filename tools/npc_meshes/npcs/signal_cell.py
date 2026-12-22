"""The Signal Cell. Made by Opus 5.6 (Dec 2026).

The relay cell that becomes a beacon: a round pale canister with teal rims,
two antenna horns folded up over its lid and lit signal waves on both ends,
round where the Power Cell is six-sided.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._cell import core
from npcs._shared import DARK, PIT, STEEL, Kit, arc, spin

PALE, TEAL, SLATE = "E4ECEB", "4C9E97", "2F4A50"


def build(b):
    r = Kit(b)
    core(r, 4, PALE)
    for s in (1, -1):
        end = tr() if s > 0 else rot(z=180)
        r(vm.lathe([(.250, .340), (.300, .355), (.312, .385), (.312, .425), (.285, .455), (.240, .465)], 20), PALE, end)
        r(vm.band(.380, .420, .326, .326, 2, .030, 20), TEAL, end)
        r(vm.lathe([(.232, .455), (.232, .474)], 18), PIT, end)
        r.lit(vm.cylinder(.040, .034, .020, 10), "Core", end @ tr(0, .472, -.105))
        for q in (.115, .195, .275):
            r.lit(vm.moved(arc(q, 0, -38, 38, [(-.008, -.016), (.008, -.016), (.008, .016), (-.008, .016)], 6), tr(0, .482, -.105)), "Core", end, flat=True)
    for s in (-1, 1):  # antenna horns
        r(k.block(.060, .120, .070, .010), SLATE, tr(.325 * s, .370, 0), flat=True)
        r(vm.tube([(.335 * s, .400, 0), (.400 * s, .480, 0), (.395 * s, .600, 0), (.330 * s, .680, 0)], .016, 6, [.020, .018, .015, .011]), STEEL)
        r.lit(vm.ellipsoid(.030, .030, .030, 8, 6), "Core", tr(.322 * s, .690, 0))
        r(vm.tube([(.330 * s, .330, .0), (.345 * s, .0, .0), (.330 * s, -.330, .0)], .016, 6), SLATE)
