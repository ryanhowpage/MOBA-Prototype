"""Orrery's amber world, set loose, with its two rings."""

from vm import rot
import vm

from npcs._props import INK, IVORY, PLAIN, Pen, belt, globe


def build(b):
    p = globe(b)
    for lat, wide, color in ((40, 7, "B5662F"), (0, 6, "C97E42"), (-40, 8, "B5662F")):
        belt(p, lat, wide, color, 20)
    r = Pen(b, "Ring")
    for r0, r1, color, role in ((.200, .236, IVORY, PLAIN), (.244, .272, "C08A4C", INK)):
        r(vm.lathe([(r0, -.004), (r1, -.004), (r1, .004), (r0, .004), (r0, -.004)], 28, False, False), color, rot(x=20, z=8), role)
