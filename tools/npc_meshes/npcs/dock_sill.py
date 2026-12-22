"""An eighth of the Dry Dock's sill: a low steel track bent to its circle, with
warning marks and two keel blocks inside it. The ring of light lies on it.
Made by Opus 5.6 (Dec 2026)."""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._dock import DARK, IRON, WOOD, YELLOW
from npcs._walls import PLAIN, Pen, decals

R = 5.0


def arc(r, y, n, a0=-22.5, a1=22.5):
    return [(r * math.sin(math.radians(lerp(a0, a1, i / n))), y, r * math.cos(math.radians(lerp(a0, a1, i / n)))) for i in range(n + 1)]


def build(b):
    p = Pen(b)
    n = 5
    p(k.sweep(arc(R, 0, n), (0, 1, 0), [(0, -.27), (.09, -.22), (.09, .22), (0, .27)]), DARK)
    # Yellow warning blocks along both edges of the track.
    for r in (R - .185, R + .185):
        marks = []
        for i in range(5):
            a = lerp(-19, 19, i / 4)
            q = [(rr * math.sin(math.radians(t)), -rr * math.cos(math.radians(t))) for rr, t in ((r - .034, a - 1.7), (r - .034, a + 1.7), (r + .034, a + 1.7), (r + .034, a - 1.7))]
            marks.append(q)
        p(decals(marks), YELLOW, tr(0, .0925, 0) @ rot(x=-90), PLAIN, ao=False)
    for a in (-9, 9):
        m = rot(y=a) @ tr(0, 0, R - .48)
        p(k.block(.44, .24, .24, .0, (.9, .8)), WOOD, m @ tr(0, .10, 0))
        p(k.bar(.07, .20, .25), IRON, m @ tr(0, .10, 0), PLAIN)
