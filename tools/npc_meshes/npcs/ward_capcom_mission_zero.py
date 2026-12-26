"""The Mission Zero ward: one screen, one headset, one coffee. Made by Opus 5.6 (Dec 2026).

A cream console monitor with the lens for its picture, a headset over the top
and rows of lit-looking buttons under it.
"""

from npcs._flagwards import *

CASE, EDGE, SCREEN, GREEN, RED, PAD = "E8E0CC", "A89C84", "1C3A34", "6CE0A0", "E0503C", "343A44"


def build(b):
    stand(b, CASE, PAD, GREEN, "block", "post", "twin", "pad")
    h = Head(b)
    h.cut(k.block(.250, .230, .170, .022, (.94, .86)), CASE, tr(0, .000, -.020))
    h.cut(k.block(.150, .150, .080, .016), EDGE, tr(0, .000, -.130))
    h.cut(k.block(.200, .160, .020, .014), SCREEN, tr(0, .022, .072))
    for y in (-.030, .074):
        h.mark(k.bar(.170, .004, .006), GREEN, tr(0, y, .083), ao=False)
    h.mark(vm.tube([(-.084, .022, .084), (-.076, .022, .084), (-.070, .044, .084)], .004, 4), GREEN, ao=False)
    h.mark(vm.tube([(.070, .000, .084), (.076, .022, .084), (.084, .022, .084)], .004, 4), GREEN, ao=False)
    h.eye(CASE, .076, .022, .058, .012)
    for i in range(6):
        h.cut(k.bar(.022, .018, .014), (RED, GOLD, GREEN)[i % 3], tr(-.075 + i * .030, -.086, .074))
    # The headset, and its little microphone.
    h(vm.tube([(math.sin(math.radians(a)) * .150, .020 + math.cos(math.radians(a)) * .146, -.010) for a in range(-84, 85, 14)], .014, 6), PAD)
    for s in (-1, 1):
        h(vm.moved(vm.cylinder(.050, .046, .040, 12, .006), tr(.126 * s, .010, -.010) @ rot(z=-90 * s)), PAD)
        h(vm.moved(vm.cylinder(.030, .026, .012, 10), tr(.166 * s, .010, -.010) @ rot(z=-90 * s)), RED)
    h(vm.tube(curve((-.150, -.020, .000), (-.170, -.110, .060), (-.090, -.120, .120)), .006, 5), PAD, ao=False)
    h(ball(.016, .014, .020, 7, 5), PAD, tr(-.086, -.120, .124))
    # One satellite, close enough to touch.
    h.cut(k.block(.036, .036, .036, .005), GOLD, tr(.100, .226, -.030) @ rot(z=20))
    h(vm.tube([(.070, .130, -.030), (.096, .210, -.030)], .005, 4), EDGE, ao=False)
    for s in (-1, 1):
        h.cut(k.bar(.056, .034, .006), "3E6FC0", tr(.100, .226, -.030) @ rot(z=20) @ tr(.050 * s, 0, 0))
    h.beacon(PAD, .300, -.060, -.040, .130)
    h.back(-.174, .000)
