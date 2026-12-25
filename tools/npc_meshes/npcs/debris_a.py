"""Accretor's debris, first of three: a torn gold hull plate, a bolt and a stone."""

from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import BOLT, HULLGOLD, INK, IRON, METAL, STONE, Pen, ember, screw, stone, torn, vm


def build(b):
    ember(b)
    p = [Pen(b, "Piece%d" % i) for i in range(3)]
    m = rot(x=-58, y=20)
    p[0](torn(.260, .210, .024, .30), HULLGOLD, m, INK)
    p[0](k.bar(.150, .030, .030), IRON, m @ tr(-.02, .040, .004))
    p[0](vm.merge(*[vm.moved(vm.cylinder(.012, .010, .012, 6), tr(x, y, .018) @ rot(x=90)) for x in (-.10, .055) for y in (-.075, .075)]), BOLT, m, METAL)
    p[1](screw(.090), BOLT, rot(x=30, z=52), INK)
    p[2](stone(3, (.105, .085, .095)), STONE, None, INK)
