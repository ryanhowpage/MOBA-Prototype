"""The Eye Of The Storm ward: one of the nine is not small. Made by Opus 5.6 (Dec 2026).

A gray storm cloud wound round the lens like an eyelid, with a white flock of
little clouds on top and a shepherd's crook standing in it.
"""

from npcs._flagwards import *

STORM, DEEPS, PALEC, WHITEC, CROOK, WIND = "8292AC", "56657F", "BFD0E4", "FFFFFF", "A8703F", "DCE8F4"


def build(b):
    stand(b, STORM, DEEPS, WHITEC, "cloud", "cord", "wavy", "ball")
    h = Head(b)
    h(ball(.110, .106, .100, 8, 6), DEEPS)
    for i, m in enumerate(ring(11, .108)):
        h(ball(.052 + .010 * (i % 3), .048, .050, 7, 5), STORM if i % 2 else PALEC, m @ tr(0, 0, .034))
    for i, m in enumerate(ring(6, .080, 20)):
        h(ball(.060, .056, .050, 7, 5), STORM if i % 2 else DEEPS, m @ tr(0, 0, -.060))
    pts = []
    for i in range(20):  # one line of wind that never quite closes
        a = i * math.tau / 12
        pts.append((math.cos(a) * (.090 + i * .0050), math.sin(a) * (.084 + i * .0046), .098 - i * .0030))
    h(vm.tube(pts, .008, 4, radii=[.010 - .0003 * i for i in range(20)]), WIND, ao=False)
    h.eye(WHITEC, .110, 0, .062, .013)
    for x, y, z, s in ((-.090, .150, -.010, 1), (.014, .166, -.010, .9)):
        m = tr(x, y, z) @ scl(s, s, s)
        for dx, dy, q in ((0, 0, .034), (-.030, -.006, .024), (.030, -.004, .026), (.004, .022, .024)):
            h(ball(q, q * .9, q, 6, 4), WHITEC, m @ tr(dx, dy, 0), ao=False)
    h(vm.tube([(.120, -.100, -.080), (.120, .230, -.080), (.126, .290, -.080), (.160, .310, -.080), (.188, .284, -.080), (.180, .256, -.080)], .010, 6), CROOK)
    h.beacon(CROOK, .290, .050, -.060, .120)
    h.back(-.118, -.010, .070)
