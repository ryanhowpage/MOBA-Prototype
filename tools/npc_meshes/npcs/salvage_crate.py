"""The salvage the last drone drops. Made by Opus 5.6 (Dec 2026).

A battered ochre cargo crate that was never quite shut: ribbed sides with a
lit gold slot, dark corner castings, a ratchet strap round it, and scrap (a
gear, a pipe, a bent plate) wedged under a lid that sits crooked. It hangs on
one corner in the air, so all six sides are finished.

Nodes: root (box), Lid.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import PIT, STEEL, Kit, spin, stripe

OCHRE, WORN, IRON, RUST, STRAP = "C89A4E", "A97E3C", "433D38", "A8603A", "5D7078"


def build(b):
    r = Kit(b)
    r(k.block(.820, .740, .820, .012), WORN, tr(0, -.050, 0), flat=True)
    for i, m in enumerate(spin(4)):
        # Two ribbed panels a side with the gold slot between them.
        for s in (-1, 1):
            r(k.block(.250, .600, .034, .010), OCHRE, m @ tr(.250 * s, -.040, .422), flat=True)
            for y in (-.20, -.06, .08):
                r(k.bar(.170, .044, .022), WORN, m @ tr(.250 * s, y, .444), flat=True)
        r(k.block(.190, .540, .030, .008), IRON, m @ tr(0, -.040, .420), flat=True)
        r.lit(k.block(.126, .460, .024, .006), "Lamp", m @ tr(0, -.040, .434), flat=True)
        for y in (-.115, .035):
            r.mark(k.bar(.160, .022, .016), IRON, m @ tr(0, y, .446), ao=False)
        for x in (-.31, -.25, -.19, .19, .25, .31):
            r.mark(stripe(.030, .066, .036), PIT, m @ tr(x, .205, .441), ao=False)
        # Corner posts and castings.
        c = m @ rot(y=45)
        r(k.block(.120, .640, .070, .014), IRON, c @ tr(0, -.040, .572), flat=True)
        for y in (-.390, .300):
            r(k.block(.170, .120, .170, .018), IRON, m @ tr(.390, y, .390), flat=True)
            r.mark(k.bar(.056, .056, .010), PIT, m @ tr(.390, y, .476), ao=False)
        r(k.block(.640, .076, .060, .010), IRON, m @ tr(0, -.400, .425), flat=True)
    # Underside: skids and a lit hatch.
    for s in (-1, 1):
        r(k.block(.120, .050, .760, .010), IRON, tr(.200 * s, -.440, 0), flat=True)
    r.lit(k.block(.180, .020, .300, .005), "Lamp", tr(0, -.424, 0), flat=True)
    # The ratchet strap.
    for s in (-1, 1):
        r(k.block(.070, .700, .016, .004), STRAP, tr(.115, -.060, .462 * s), flat=True)
    r(k.block(.110, .120, .050, .010), STEEL, tr(.115, .020, .480), flat=True)
    # Scrap sticking out under the lid.
    r(k.gear(.235, .080, 9, .060, .042), RUST, tr(-.300, .350, .330) @ rot(x=62, z=10), flat=True)
    r(vm.tube([(.10, .30, -.30), (.36, .41, -.46), (.52, .47, -.55)], .046, 8), STEEL)
    r(vm.torus(.046, .014, 10, 4), IRON, tr(.52, .47, -.55) @ rot(z=-60, y=30))
    r(k.block(.200, .016, .240, .004), STRAP, tr(-.330, .365, -.330) @ rot(x=16, z=22), flat=True)

    q = Kit(b, "Lid")
    lie = tr(.015, .030, -.010) @ rot(x=3.5, z=-4.5)
    q(k.block(.860, .070, .860, .016), OCHRE, lie, flat=True)
    for m in spin(4):
        q(k.block(.900, .096, .080, .014), IRON, lie @ m @ tr(0, 0, .410), flat=True)
    for s in (-1, 1):
        q(k.block(.250, .024, .620, .008), WORN, lie @ tr(.235 * s, .042, 0), flat=True)
        for z in (-.18, 0, .18):
            q(k.bar(.170, .020, .050), OCHRE, lie @ tr(.235 * s, .058, z), flat=True)
    q(k.block(.150, .020, .620, .006), IRON, lie @ tr(0, .040, 0), flat=True)
    q.lit(k.block(.110, .020, .540, .005), "Lamp", lie @ tr(0, .052, 0), flat=True)
    q(k.block(.070, .014, .880, .004), STRAP, lie @ tr(.105, .068, 0), flat=True)
