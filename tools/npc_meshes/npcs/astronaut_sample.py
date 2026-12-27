"""Astronaut's field sample, afloat. Made by Opus 5.6 (Dec 2026).

One of the lit vials from his chest strap, full size: a glass tube of nebula
between two knurled brass caps, three orange-tipped guard rods round it, a
carrying ring on top and his paper specimen tag on a string.

Nodes: the root only (it bobs and turns whole).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, spin

BRASS, GRAY, CREAM, ORANGE, PAPER, INK = "C99A3F", "4A5160", "F3EEE2", "D8662E", "EFE6CF", "3A4152"


def build(b):
    g = Kit(b)
    g.lit(vm.lathe([(.104, -.236), (.124, -.200), (.128, .0), (.124, .200), (.104, .236)], 20), "Glass")
    # The sample: a knot of bright gas, two arms of it and a few sparks.
    g.lit(vm.ellipsoid(.058, .078, .058, 14, 10), "Core", rot(z=18))
    for m, h in ((rot(), 1), (rot(y=180), -1)):
        arm = [(.050 * math.cos(a) * (1 - .10 * i), h * (.012 + .030 * i), .072 * math.sin(a)) for i, a in enumerate([.45 * j for j in range(6)])]
        g.lit(vm.tube(arm, .02, 6, [.030, .027, .022, .016, .010, .004]), "Core", m)
    for x, y, z, r in ((.070, .130, .020, .013), (-.060, -.140, .040, .011), (.010, .184, -.050, .009), (.040, -.186, -.045, .010)):
        g.lit(vm.ellipsoid(r, r, r, 6, 4), "Core", tr(x, y, z))
    # Caps, top and bottom.
    for s in (1, -1):
        m = tr(0, .228 * s, 0) @ (rot() if s > 0 else rot(x=180))
        g.metal(vm.lathe([(.122, -.010), (.146, -.004), (.146, .026), (.156, .034), (.156, .078), (.146, .092), (.082, .100)], 20), BRASS, m)
        for q in spin(10):  # knurls to grip in thick gloves
            g.metal(k.bar(.022, .034, .012), GRAY, m @ q @ tr(0, .056, .157))
        g.lit(vm.band(.004, .022, .153, .153, 2, .012, 20), "Team", m)
    # A window in the lid, so the glow shows from above.
    g.lit(vm.ellipsoid(.082, .030, .082, 16, 8), "Core", tr(0, .326, 0))
    g(vm.moved(vm.torus(.088, .012, 18, 5), tr(0, .332, 0)), CREAM)
    for q in spin(3, 30):
        g(vm.cylinder(.0125, .0125, .400, 6), CREAM, q @ tr(0, -.200, .146))
        for y in (-.150, .110):
            g(vm.cylinder(.0150, .0150, .040, 6), ORANGE, q @ tr(0, y, .146))
    # Carrying ring, and the specimen tag tied to it.
    g.metal(vm.moved(vm.torus(.050, .010, 14, 5), rot(x=90)), BRASS, tr(0, .386, 0))
    g(vm.tube([(.040, .372, .0), (.110, .352, .030), (.176, .290, .050)], .006, 4), ORANGE)
    tag = tr(.196, .220, .056) @ rot(y=25) @ rot(z=10)
    g(vm.slab([(-.046, -.080), (.046, -.080), (.046, .046), (.024, .070), (-.024, .070), (-.046, .046)], .010, .002, 1), PAPER, tag, flat=True)
    for z in (-.0065, .0065):
        for y, w in ((.004, .060), (-.024, .048), (-.050, .056)):
            g(k.bar(w, .010, .003), INK, tag @ tr(0, y, z))
        g(k.bar(.092, .016, .003), ORANGE, tag @ tr(0, .032, z))
