"""The Repair Node. Made by Opus 5.6 (Dec 2026).

A flush service bay: a six-sided deck of mint tiles in a dark rim, and three
jointed repair arms leaning in over a lit cross that hangs between their
tools. When the node is spent the cross goes and the arms hold nothing. It is
by far the widest of the gear, and the only one that lies flat on the floor.

Nodes: root (deck), Core (the cross), Arm0..2 (shoulders; +Z is out), Fore0..2
(elbows, children of the arms).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import DARK, PIT, STEEL, WHITE, Kit, hoop, prism, spin

MINT, DECK, SLATE, SAFETY = "A9CFC4", "D8E2DE", "37424A", "E9A83A"


def tile(r0, r1, gap=.022):
    """One of six deck tiles between two radii, its flat side out (+Z)."""
    t = math.tan(math.pi / 6)
    return [(-(r0 * t - gap), r0), (r0 * t - gap, r0), (r1 * t - gap, r1), (-(r1 * t - gap), r1)]


def build(b):
    r = Kit(b)
    r(prism([(.0, 1.50), (.035, 1.52), (.085, 1.46), (.100, 1.40)], 6, .012), SLATE, flat=True)
    for i, m in enumerate(spin(6)):
        r(vm.slab([(x, -z) for x, z in tile(.40, .84)][::-1], .040, .008, 1), DECK if i % 2 else MINT, m @ tr(0, .108, 0) @ rot(x=-90) @ rot(z=0), flat=True)
        r(vm.slab([(x, -z) for x, z in tile(.88, 1.10)][::-1], .036, .008, 1), MINT if i % 2 else DECK, m @ tr(0, .106, 0) @ rot(x=-90), flat=True)
        for x in (-.52, .52):
            r.bolt(m @ tr(x, .126, .985) @ rot(x=-90), .024, SLATE)
        # Lights and grip strips along the rim.
        r.lit(k.block(.420, .022, .034, .005), "Lamp", m @ tr(0, .104, 1.195), flat=True)
    # The hub under the cross: a stepped pedestal and an emitter dish.
    r(vm.lathe([(.390, .110), (.370, .200), (.300, .240), (.290, .300), (.240, .330)], 14), SLATE)
    r.lit(vm.band(.215, .262, .345, .345, 2, .040, 14), "Lamp")
    r(vm.lathe([(.250, .320), (.262, .360), (.225, .372), (.120, .335), (.0, .330)], 14, True, False), STEEL)
    r.lit(vm.cylinder(.110, .090, .020, 12), "Lamp", tr(0, .335, 0))

    for i in range(3):
        a = Kit(b, "Arm%d" % i)
        # Shoulder turret, then a boom out to the elbow (which sits at .62, .78).
        a(vm.lathe([(.150, -.055), (.160, .020), (.130, .070), (.090, .080)], 10), SLATE, tr(0, 0, .600))
        for s in (-1, 1):
            a(vm.slab([(-.075, .0), (.075, .0), (.050, .150), (-.050, .150)], .034, .007, 1), SAFETY, tr(.075 * s, .050, .600) @ rot(y=90), flat=True)
        a(k.sweep([(0, .130, .590), (0, .330, .700), (0, .620, .780)], (1, 0, 0), [k.chamfered(.105, .120, .024), k.chamfered(.100, .110, .024), k.chamfered(.085, .085, .020)]), DECK, flat=True)
        a.lit(k.sweep([(0, .270, .735), (0, .400, .782), (0, .540, .820)], (1, 0, 0), k.chamfered(.040, .022, .004)), "Lamp", flat=True)
        a(vm.tube([(.070, .100, .660), (.085, .260, .760), (.070, .520, .820), (.055, .620, .800)], .015, 5), SAFETY)
        a(vm.moved(vm.cylinder(.070, .070, .170, 10), tr(-.085, 0, 0) @ rot(z=-90)), SLATE, tr(0, .620, .780), flat=True)
        f = Kit(b, "Fore%d" % i)
        # Forearm from the elbow up and in to a tool just clear of the cross.
        f(k.sweep([(0, .010, -.010), (0, .230, -.140), (0, .360, -.300)], (1, 0, 0), [k.chamfered(.080, .080, .018), k.chamfered(.070, .070, .016), k.chamfered(.050, .055, .012)]), MINT, flat=True)
        f.lit(k.sweep([(0, .110, -.020), (0, .262, -.112), (0, .370, -.225)], (1, 0, 0), k.chamfered(.030, .018, .003)), "Lamp", flat=True)
        f(vm.ellipsoid(.052, .052, .052, 8, 5), SLATE, tr(0, .365, -.310))
        tool = tr(0, .365, -.310) @ rot(x=-10)
        if i == 0:  # gripper
            for s in (-1, 1):
                f(k.sweep([(.030 * s, 0, -.030), (.070 * s, 0, -.080), (.028 * s, 0, -.140)], (0, 1, 0), k.chamfered(.050, .024, .006)), STEEL, tool, flat=True)
        elif i == 1:  # welder
            f(vm.moved(vm.lathe([(.040, .030), (.040, .080), (.020, .100), (.014, .145)], 10), rot(x=-90)), SAFETY, tool)
        else:  # sprayer
            f(k.block(.090, .034, .060, .007), SAFETY, tool @ tr(0, 0, -.075), flat=True)
            for s in (-1, 0, 1):
                f(vm.moved(vm.cylinder(.012, .009, .040, 6), rot(x=-90)), STEEL, tool @ tr(.030 * s, 0, -.100))

    c = Kit(b, "Core")
    # A solid cross with an arm along every axis: a plus from any side.
    w = .185
    for m in (tr(), rot(z=90), rot(x=90)):
        c.lit(k.block(w, .600, w, .030), "Core", m, flat=True)
