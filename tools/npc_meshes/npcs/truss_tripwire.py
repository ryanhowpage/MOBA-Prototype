"""Tripwire: the mine Truss throws. Made by Opus 5.6 (Dec 2026).

A dinner plate of a mine with three amber claws that bite the deck. Its white
shell carries warning chevrons; in the middle a drum wound with orange trip
wire holds up the lit eye. A wire runs from the drum out through each claw.

Nodes: root (shell), Claw0..2 (hinges), Spool (drum, wire and eye).
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._truss import AMBER, BRIGHT, DARK, HOSE, PIT, STEEL, TEAM, WHITE, arc, body, chevron, light, mark, rod

EYE = "part:Eye"


def build(b):
    r = b.bone("")
    body(b, vm.lathe([(.0, .0), (.262, .0), (.272, .010), (.272, .028), (.258, .036), (.0, .036)], 30, False, False), DARK, r)
    # Shell: three white plates with a slot for each claw.
    for i in range(3):
        a = 60 + 120 * i
        body(b, arc(.196, .0, a - 41, a + 41, [(.030, .060), (.042, .062), (.074, .020), (.084, -.030), (.084, -.075), (.030, -.075)], 9), WHITE, r, flat=True)
        light(b, arc(.262, .044, a - 30, a + 30, [(-.009, -.006), (.009, -.006), (.009, .006), (-.009, .006)], 6), TEAM, r, flat=True)
        # A chevron pointing at the eye.
        mark(b, chevron(.110, .046, .022, .004), PIT, r, local=rot(y=a) @ tr(0, .0825, .186) @ rot(x=-90 + 11), ao=False, flat=True)
        for s in (-1, 1):
            mark(b, vm.cylinder(.010, .008, .008, 6), STEEL, r, local=rot(y=a + 33 * s) @ tr(0, .083, .150), flat=True)
    for i in range(3):
        at = "Claw%d" % i
        c = b.bone(at)
        body(b, vm.moved(vm.cylinder(.026, .026, .066, 12, .004), tr(-.033, 0, 0) @ rot(z=-90)), STEEL, c, at)
        body(b, k.sweep([(0, .002, -.030), (0, .020, .020), (0, .004, .080), (0, -.064, .108)], (1, 0, 0),
                        [[(-w, -t), (w, -t), (w * .7, t), (-w * .7, t)] for w, t in ((.026, .012), (.030, .015), (.024, .013), (.006, .005))]), AMBER, c, at, flat=True)
        mark(b, k.bar(.010, .006, .050), PIT, c, at, tr(0, .032, .036) @ rot(x=14), ao=False)
    at = "Spool"
    s = b.bone(at)
    body(b, vm.lathe([(.0, -.05), (.090, -.05), (.090, .030), (.0, .030)], 20, False, False), DARK, s, at)
    body(b, vm.lathe([(.108, .0), (.118, .006), (.118, .014), (.104, .019)], 24, False, False), STEEL, s, at)
    for j in range(3):
        body(b, vm.torus(.096, .0085, 24, 6), HOSE, s, at, tr(0, .020 + .0125 * j, 0))
    body(b, vm.lathe([(.0, .044), (.106, .044), (.110, .050), (.104, .060), (.074, .068), (.0, .068)], 24, False, False), WHITE, s, at)
    body(b, vm.band(.060, .078, .086, .086, 2.0, .018, 22), DARK, s, at)
    light(b, vm.ellipsoid(.070, .046, .070, 18, 8), EYE, s, at, tr(0, .068, 0))
    for j in range(3):  # a guard bar over the eye, open at the claws
        a = 60 + 120 * j
        body(b, vm.tube([(0, .062, .086), (0, .100, .072), (0, .122, .034), (0, .126, .0)], .006, 5), BRIGHT, s, at, rot(y=a))
        # The wire, from the drum down through the claw's eyelet.
        mark(b, rod((0, .032, .098), (0, .030, .175), .0042, 4), HOSE, s, at, rot(y=120 * j))
