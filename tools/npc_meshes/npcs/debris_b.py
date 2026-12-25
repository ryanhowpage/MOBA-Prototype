"""Accretor's debris, second of three: a copper gear, a pipe elbow and a stone."""

from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import BOLT, COPPER, INK, METAL, RUST, STONE, Pen, ember, hard, stone, vm


def build(b):
    ember(b)
    p = [Pen(b, "Piece%d" % i) for i in range(3)]
    m = rot(x=-62, y=14)
    p[0](hard(k.gear(.122, .046, 9, .044, .026, .5)), COPPER, m)
    p[0](vm.band(-.029, .029, .060, .060, 2, .020, 12), "E0A070", m @ rot(x=90))
    m = rot(x=20, y=40, z=-20)
    p[1](vm.tube([(-.10, -.03, 0), (-.03, -.03, 0), (.018, -.014, 0), (.034, .034, 0), (.034, .085, 0)], .034, 9), RUST, m, INK, False)
    p[1](vm.merge(vm.moved(vm.cylinder(.054, .054, .022, 9), tr(-.100, -.03, 0) @ rot(z=90)), vm.moved(vm.cylinder(.054, .054, .022, 9), tr(.034, .072, 0))), BOLT, m, METAL)
    p[2](stone(11, (.095, .090, .110)), STONE, None, INK)
