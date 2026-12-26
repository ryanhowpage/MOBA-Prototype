"""Accretor's debris, third of three: a snapped solar panel, a nut and a stone."""

from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import BOLT, HULLGOLD, INK, METAL, SOLAR, STONE, Pen, ember, nut, stone, vm


def build(b):
    ember(b)
    p = [Pen(b, "Piece%d" % i) for i in range(3)]
    m = rot(x=-60, y=-16)
    o = [(-.13, -.09), (.13, -.09), (.13, .02), (.07, .05), (.09, .09), (-.13, .09)]
    p[0](k.plate(o, .018, .004), SOLAR, m, INK)
    p[0](vm.merge(*[vm.moved(k.bar(.007, .172, .022), tr(x, 0, 0)) for x in (-.065, 0, .062)], vm.moved(k.bar(.254, .007, .022), tr(0, -.030, 0)), vm.moved(k.bar(.190, .007, .022), tr(-.03, .032, 0))), BOLT, m)
    p[0](vm.tube([(-.12, 0, 0), (-.165, .01, 0), (-.190, .040, 0)], .011, 5), BOLT, m, METAL, False)
    p[1](nut(.094, .066), HULLGOLD, rot(x=-35, y=30), INK)
    p[2](stone(17, (.090, .105, .092)), STONE, None, INK)
