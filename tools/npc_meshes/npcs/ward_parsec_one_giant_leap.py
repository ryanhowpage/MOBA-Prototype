"""The One Giant Leap ward: he has cleared it. Made by Opus 5.6 (Dec 2026).

A gold medal with the lens in the middle on a striped ribbon, a high-jump bar
across the top and a small spiral galaxy for a footprint.
"""

from npcs._flagwards import *

GOLDP, DEEPP, BLUEP, WHITEP, REDP, STARP = "F0BE4A", "A87420", "2E5AC8", "F8F8FC", "E0483C", "C8B8FF"


def build(b):
    stand(b, WHITEP, BLUEP, REDP, "block", "striped", "strut", "boot")
    h = Head(b)
    h(disc(.136, .050, 20), GOLDP, tr(0, -.014, .000))
    h(hoop(.130, .014, 20, 5), DEEPP, tr(0, -.014, .050))
    for i, m in enumerate(ring(16, .106)):
        h.mark(ball(.008, segs=5, rings=3), WHITEP, tr(0, -.014, .052) @ m, ao=False)
    h.eye(DEEPP, .074, -.014, .060)
    for s in (-1, 1):
        r = tr(.056 * s, .172, -.014) @ rot(z=-24 * s)
        for i, c in enumerate((BLUEP, WHITEP, REDP)):
            h.cut(k.bar(.026, .180, .012), c, r @ tr((i - 1) * .026, 0, 0), ao=False)
        h(vm.cylinder(.012, .012, .400, 7), WHITEP, tr(.206 * s, -.110, -.070))
        for y in (-.030, .080, .190):
            h(vm.cylinder(.014, .014, .044, 7), REDP, tr(.206 * s, y, -.070), ao=False)
        h.cut(k.bar(.034, .010, .034), DEEPP, tr(.206 * s, .254, -.066))
    for i in range(7):
        h(vm.moved(vm.cylinder(.011, .011, .062, 7), tr(-.031, 0, 0) @ rot(z=-90)), REDP if i % 2 else WHITEP, tr(-.186 + i * .062, .270, -.066), ao=False)
    g = tr(0, -.010, -.050)
    h(ball(.026, .026, .014, 8, 5), WHITEP, g, ao=False)
    for a in (0, 120, 240):
        h(horn([(math.cos(math.radians(t * 28)) * (.024 + t * .018), math.sin(math.radians(t * 28)) * (.024 + t * .018), 0) for t in range(6)], .016, .003, 5), STARP, g @ rot(z=a), ao=False)
    h.beacon(WHITEP, .330, 0, -.066, .270, .007)
    h.back(-.076, .010, .060)
