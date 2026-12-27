"""One shard of Oort's Belt: a cut double crystal like the ones on the
gauntlet, deep blue inside and frost white at the points, with a leather and
steel band round its waist that carries the team light."""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._props import GLOW, INK, METAL, PLAIN, TEAM, Pen

ICE, TIP, LEATHER, STEEL, BRASS = "1F93C4", "EAFAFF", "5A463A", "8D9CA8", "C99B45"


def spike(length, r, sides=6, lean=0.0):
    return vm.moved(k.crystal(length, r, sides, lean, .10), rot(x=-90)), k.fade(ICE, TIP, length * .15, length * 1.0, 1)


def build(b):
    p = Pen(b, "")
    y = -.10
    for up, n, r in ((0, .310, .098), (180, .390, .098)):
        bm, c = spike(n, r)
        p(bm, c, tr(0, y, 0) @ rot(x=up), INK)
    # Smaller crystals growing off the root, each its own size.
    for yaw, tilt, n, r in ((20, 34, .200, .044), (140, 40, .170, .040), (265, 30, .220, .046), (80, 146, .180, .040), (200, 150, .220, .044), (320, 143, .160, .038)):
        bm, c = spike(n, r, 5)
        p(bm, c, tr(0, y, 0) @ rot(y=yaw) @ rot(x=tilt) @ tr(0, .050, 0), INK)
    # Cold light in the cracks between them.
    for yaw, tilt in ((80, 34), (205, 36), (325, 34), (140, 146), (260, 146), (20, 146)):
        bm, _ = spike(.165, .024, 4)
        p.lit(bm, GLOW, tr(0, y, 0) @ rot(y=yaw) @ rot(x=tilt) @ tr(0, .060, 0))
    # The band, with a lamp front and back.
    p(vm.band(y - .030, y + .030, .112, .112, 2, .016, 12), LEATHER, None, INK, False)
    for e in (-1, 1):
        p(vm.band(y + .026 * e - .006, y + .026 * e + .006, .117, .117, 2, .012, 12), STEEL, None, METAL, False)
    for a in range(0, 360, 90):
        f = rot(y=a) @ tr(0, y, .112)
        p(k.block(.070, .064, .024, .006), BRASS, f, PLAIN)
        p.lit(k.block(.046, .040, .020, .005), TEAM, f @ tr(0, 0, .010))
