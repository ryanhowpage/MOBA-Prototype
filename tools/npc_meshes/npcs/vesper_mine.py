"""Vesper's Proximity Mine where it lands. Made by Opus 5.6 (Dec 2026).

The one at her feet at working size: an ivory cap with three olive plates over an
iron body, a ring of team light on its shoulder, a rose lamp between prongs.
Three iron feet fold out as it lands and bite the deck.

Nodes: the root (drops in, spins to rest), Arm0 to Arm2 (fold out).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, spin

OLIVE, IVORY, STEEL, IRON, BRASS, MARK = "6E7A58", "DDD6C4", "A3ACAF", "3A4245", "C9A24E", "B8487C"


CAP = [(.238, .088), (.236, .108), (.206, .136), (.158, .156), (.112, .164)]


def wedge(yaw, half, lift):
    """A thin plate lying on the cap between two angles."""
    g = []
    for i in range(6):
        a = math.radians(yaw + vm.lerp(-half, half, i / 5))
        g.append([(math.sin(a) * (r + lift * .5), y + lift, math.cos(a) * (r + lift * .5)) for r, y in ((.232, .112), (.206, .136), (.170, .152))])
    return vm.merge(*k.shell(g, .012))


def build(b):
    g = Kit(b)
    g.metal(vm.lathe([(.210, .010), (.268, .016), (.288, .036), (.284, .056), (.264, .070), (.200, .074)], 24), IRON)
    # Team light on the shoulder of the body, seen from every side and above.
    g.lit(vm.lathe([(.274, .058), (.276, .070), (.264, .082), (.236, .090), (.220, .084)], 24), "Team")
    g(vm.lathe([(.225, .074)] + CAP, 24), IVORY)
    for m in range(3):
        g(wedge(120 * m, 27, .007), OLIVE)
        g(k.bar(.056, .026, .014), MARK, rot(y=120 * m) @ tr(0, .152, .192) @ rot(x=33), flat=True)
        g.metal(vm.cylinder(.020, .015, .022, 8), BRASS, rot(y=120 * m + 60) @ tr(0, .134, .206) @ rot(x=33))
    # The lamp, guarded by three low prongs.
    g.metal(vm.lathe([(.116, .154), (.122, .170), (.104, .184), (.084, .184)], 18), IRON)
    g.lit(vm.ellipsoid(.082, .064, .082, 16, 10), "Eye", tr(0, .188, 0))
    for m in spin(3, 60):
        g.metal(k.sweep([(0, .160, .112), (0, .214, .104), (0, .252, .070)], (1, 0, 0), [k.chamfered(.034, .018, .005), k.chamfered(.026, .016, .004), k.chamfered(.012, .010, .003)]), STEEL, m, flat=True)

    for i in range(3):
        a = Kit(b, "Arm%d" % i)  # its node is .07 up, at the center
        a.metal(k.block(.062, .030, .090, .007), IRON, tr(0, -.022, .270), flat=True)
        a.metal(vm.cylinder(.017, .017, .078, 8), BRASS, tr(.039, -.018, .286) @ rot(z=90))
        a.metal(k.sweep([(0, -.014, .286), (0, -.006, .330), (0, -.034, .372), (0, -.066, .388)], (1, 0, 0), [k.chamfered(.050, .026, .006), k.chamfered(.046, .024, .006), k.chamfered(.036, .020, .005), k.chamfered(.010, .008, .002)]), STEEL, flat=True)
