"""The Galaxy Eater ward: one star, to be polite. Made by Opus 5.6 (Dec 2026).

A tilted spiral galaxy with a black mouth at its center, the lens looking out of
it, and a few swallowed stars still on the rim.
"""

from npcs._flagwards import *

VOID, MAG, VIO, PINK, STARQ = "181028", "D85AC8", "7A4AE0", "FFC0F0", "FFF0B0"


def build(b):
    stand(b, VIO, VOID, PINK, "ring", "cord", "wavy", "claw")
    h = Head(b)
    h(ball(.112, segs=12, rings=8), VOID)
    h(hoop(.106, .012, 20, 5), PINK, tr(0, 0, .052), ao=False)
    h.eye(MAG, .116, 0, .060)
    tilt = rot(x=22, z=-12)
    for arm in range(4):
        pts, radii = [], []
        for i in range(9):
            t = i / 8
            a = math.radians(90 * arm + 150 * t)
            q = .112 + .132 * t
            pts.append((math.cos(a) * q, 0, math.sin(a) * q))
            radii.append(.036 * (1 - t) ** .7 + .004)
        h(vm.moved(vm.tube(pts, .03, 6, radii=radii), scl(1, .42, 1)), MAG if arm % 2 else VIO, tilt, ao=False)
        for i in (3, 5, 7):
            p = pts[i]
            h.mark(ball(.009 if i != 5 else .012, segs=5, rings=4), STARQ if i == 5 else PINK, tilt @ tr(p[0] * 1.03, .012, p[2] * 1.03), ao=False)
    for x, y, z, s in ((-.130, .180, .020, .030), (.150, .150, -.040, .024), (.060, .210, .010, .020)):
        h.cut(starry(5, s, s * .45, .012), STARQ, tr(x, y, z) @ rot(z=x * 200), ao=False)
    for a in range(-40, 41, 20):  # teeth, or possibly light
        h.cut(vm.moved(spike(.022, .034, .010, 0), rot(z=180)), PINK, tr(math.sin(math.radians(a)) * .086, .000 + math.cos(math.radians(a)) * .118, .088) @ rot(z=-a), ao=False)
    h.beacon(VIO, .300, 0, -.030, .100)
    h.back(-.120, 0, .070)
