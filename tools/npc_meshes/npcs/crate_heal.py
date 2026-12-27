"""Capcom's heal crate: a lit cross, and an air bottle strapped to each side."""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import DEEP, GLOW, GOLD, INK, ORANGE, PLAIN, crate, cross


def bottles(p):
    for s in (-1, 1):
        m = tr(.318 * s, .300, 0) @ rot(x=90)
        p(vm.loft([(-.150, .030, .030, 2), (-.128, .050, .050, 2), (.110, .050, .050, 2), (.138, .028, .028, 2)], 12, cap0=.3, cap1=0), "EDF3EE", m, INK, False)
        p(vm.lathe([(.020, .136), (.020, .160), (.030, .164), (.030, .180)], 8, False, True), ORANGE, m, PLAIN, False)
        p.lit(vm.band(-.020, .016, .0525, .0525, 2, .006, 12), GLOW, m, False)
        for y in (-.080, .070):
            p(vm.band(y - .014, y + .014, .056, .056, 2, .010, 12), DEEP, m, PLAIN, False)
        p(k.bar(.016, .060, .180), GOLD, tr(.292 * s, .300, 0))


def build(b):
    crate(b, cross, bottles)
