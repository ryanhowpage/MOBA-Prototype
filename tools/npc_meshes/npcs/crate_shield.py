"""Capcom's shield crate: a lit shield, and thick hex plates on its sides."""

import math

from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import GLOW, INK, METAL, NAVY, STEEL, crate, shield


def hexa(r):
    return [(math.sin(math.pi / 3 * i) * r, math.cos(math.pi / 3 * i) * r) for i in range(6)][::-1]


def plates(p):
    for s in (-1, 1):
        f = tr(.292 * s, .285, 0) @ rot(y=90 * s)
        for x, y, r in ((0, .010, .118), (-.138, .068, .066), (.138, .068, .066), (-.138, -.052, .066), (.138, -.052, .066)):
            p(k.plate(hexa(r), .040, .010), "6F7F9C" if r > .1 else NAVY, f @ tr(x, y, .012), INK)
        p.lit(k.plate(hexa(.060), .014, .003), GLOW, f @ tr(0, .010, .036))
        for i in range(6):
            a = math.pi / 3 * i
            p(k.bar(.018, .018, .012), STEEL, f @ tr(math.sin(a) * .090, .010 + math.cos(a) * .090, .036), METAL)


def build(b):
    crate(b, shield, plates)
