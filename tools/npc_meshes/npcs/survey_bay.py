"""One bay of Meridian's Fence, 0.8 m long with its range pole on the left: two
taut lines of light, a team ribbon with a slack in it and a checkered
swallowtail on the top line. Open between, because shots pass over it.
Made by Opus 5.6 (Dec 2026)."""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from npcs._survey import BRASS, NAVY, PALE, stake
from npcs._walls import METAL, PLAIN, Pen, decals


def build(b):
    p = Pen(b)
    stake(p, -.4)
    for y in (.35, .95):
        p.lit(k.bar(.70, .034, .034), "part:Line", tr(0, y, 0))
    # The ribbon sags and turns a little, so it catches the eye from above.
    pts, secs = [], []
    for i in range(7):
        t = i / 6
        dip = 4 * t * (1 - t)
        a = .35 * math.sin(t * math.pi * 2)
        u, n = Vector((math.cos(a), math.sin(a))), Vector((-math.sin(a), math.cos(a)))
        pts.append((lerp(-.365, .365, t), .665 - .035 * dip, 0))
        secs.append([tuple(u * x + n * z) for x, z in ((-.060, -.010), (.060, -.010), (.060, .010), (-.060, .010))])
    p.lit(k.sweep(pts, (0, 1, 0), secs), "part:Tape")
    # One checkered swallowtail a bay, on both faces of the fence.
    w, h = .15, .17
    for turn in (0, 180):
        m = rot(y=turn) @ tr(0, .955, .040) @ rot(x=-8)
        p(vm.slab([(-w, .02), (-w, -2 * h), (0, -1.45 * h), (w, -2 * h), (w, .02)], .012, 0), NAVY, m, PLAIN, ao=False)
        p(decals([[(-w, 0), (-w, -h), (0, -h), (0, 0)], [(0, -h), (0, -1.45 * h), (w, -2 * h), (w, -h)]]), PALE, m @ tr(0, 0, .008), PLAIN, ao=False)
        p(k.bar(.34, .040, .030), BRASS, m @ tr(0, .015, .006), METAL)
