"""Capcom's speed crate: lit arrows, and a pair of thrusters on its sides."""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import DEEP, GLOW, INK, METAL, ORANGE, STEEL, chevrons, crate


def jets(p):
    for s in (-1, 1):
        m = tr(.318 * s, .270, .010) @ rot(x=90)
        p(vm.loft([(.150, .012, .012, 2), (.120, .034, .034, 2), (.040, .050, .050, 2), (-.090, .048, .048, 2), (-.110, .036, .036, 2)], 12, cap0=0, cap1=0), ORANGE, m, INK, False)
        p(vm.lathe([(.030, -.100), (.034, -.126), (.052, -.176), (.044, -.176), (.030, -.140)], 12, False, False), STEEL, m, METAL, False)
        p.lit(vm.lathe([(.040, -.160), (.022, -.150)], 12, False, True), GLOW, m, False)
        fin = [(-.10, 0), (.05, 0), (-.04, .085), (-.12, .085)]
        p(k.plate([(-x, y) for x, y in fin][::-1], .014, .004), DEEP, tr(.334 * s, .312, -.02) @ rot(z=-24 * s) @ rot(y=90), INK)


def build(b):
    crate(b, chevrons, jets)
