"""The Hammer Of Stars ward: they ran out of planet. Made by Opus 5.6 (Dec 2026).

A square-faced war hammer standing head up, a small sun set in its cheek round
the lens, and bright runes on its iron.
"""

from npcs._flagwards import *

IRONV, STEELV, RUNE, SUNV, HOTV, HIDE = "5A6070", "C4CAD6", "FFC24A", "F6902C", "FFE49A", "7A4A30"


def build(b):
    stand(b, HIDE, IRONV, RUNE, "block", "cord", "strut", "stone")
    h = Head(b)
    h.cut(k.block(.170, .180, .170, .012), IRONV, tr(0, .010, -.030))
    for s in (-1, 1):
        h.cut(k.block(.060, .200, .190, .010), STEELV, tr(.112 * s, .010, -.030))
        h.cut(k.block(.050, .236, .226, .018), IRONV, tr(.164 * s, .010, -.030))
        h.cut(k.block(.020, .200, .190, .014), STEELV, tr(.194 * s, .010, -.030))
        for y in (-.060, .010, .080):
            h.mark(k.bar(.020, .010, .006), RUNE, tr(.112 * s, y, .068) @ rot(z=30 if y else -30), ao=False)
            h.mark(k.bar(.008, .030, .006), RUNE, tr(.112 * s, y + .004, .068), ao=False)
    h(disc(.092, .034, 16), SUNV, tr(0, .010, .050), ao=False)
    for i, m in enumerate(ring(12, .080)):
        h.cut(spike(.032, .050 if i % 2 else .034, .012), HOTV if i % 2 else SUNV, tr(0, .010, .070) @ m, ao=False)
    h.eye(HOTV, .098, .010, .060)
    h.cut(k.block(.080, .044, .110, .010, (.7, .7)), STEELV, tr(0, .122, -.030))
    h(vm.cylinder(.026, .020, .040, 8), HIDE, tr(0, .140, -.030))
    h(ball(.026, segs=8, rings=5), RUNE, tr(0, .188, -.030))
    for a, y in ((20, .210), (140, .226), (260, .200)):  # chips of the last planet
        h(rock(.020, .018, .020, a, 8), STEELV, rot(y=a) @ tr(0, y, .100), flat=True, ao=False)
    h.beacon(IRONV, .300, 0, -.030, .200)
    h.back(-.120, .010)
