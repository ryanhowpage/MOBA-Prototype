"""The Mirror Queen ward: the mirror on the wall, off the wall. Made by Opus 5.6 (Dec 2026).

A silver oval in a gilt frame with a crown on top, black thorns climbing both
sides. The lens looks out of the glass.
"""

from npcs._flagwards import *

GILT, SILVER, SHINE, THORN, ROSE = "E3B04B", "C4D2E4", "F4F8FF", "2C2438", "B83A5E"


def build(b):
    stand(b, GILT, THORN, SILVER, "ring", "fluted", "wavy", "claw")
    h = Head(b)
    h(disc(.150, .040, 18), GILT, tr(0, .030, -.030) @ scl(1, 1.22, 1))
    h(disc(.128, .014, 18), SILVER, tr(0, .030, .008) @ scl(1, 1.22, 1), ao=False)
    h(vm.moved(vm.torus(.146, .017, 20, 5), tr(0, .030, .008) @ scl(1, 1.22, 1) @ rot(x=90)), GILT)
    for i in range(10):
        a = math.tau * (i + .5) / 10
        h(ball(.017, segs=6, rings=4), SHINE if i % 2 else GILT, tr(math.sin(a) * .154, .030 + math.cos(a) * .188, .014))
    h.mark(vm.slab([(-.090, .080), (-.070, .070), (-.010, .150), (-.034, .158)], .004, 0, 1), SHINE, tr(0, 0, .025), ao=False)
    h.mark(vm.slab([(.060, -.110), (.072, -.104), (.108, -.020), (.100, -.016)], .004, 0, 1), SHINE, tr(0, 0, .025), ao=False)
    h.eye(GILT, .058, .024, .062, .011)
    for i, x in enumerate((-.072, -.038, 0, .038, .072)):
        h.cut(spike(.036, .066 + .024 * (2 - abs(i - 2)), .018), GILT, tr(x, .196 + .012 * (2 - abs(i - 2)), -.010) @ rot(z=-x * 260))
        h(ball(.011, segs=6, rings=4), ROSE, tr(x * 1.1, .222 + .012 * (2 - abs(i - 2)), .006))
    for s in (-1, 1):
        v = curve((.050, -.160, -.010), (.250, -.090, .010), (.196, .150, .010), 8)
        h(vm.tube(bend(v, s), .012, 5), THORN)
        for i in range(1, 8, 2):
            p = v[i]
            h(vm.cylinder(.009, .001, .036, 4), THORN, tr(p[0] * s, p[1], p[2]) @ rot(z=(-100 if i % 4 == 1 else 70) * s), flat=True, ao=False)
        h(ball(.022, segs=8, rings=5), ROSE, tr(.196 * s, .158, .012))
    h(disc(.122, .014, 16), THORN, tr(0, .030, -.044) @ scl(1, 1.22, 1))
    h.beacon(GILT, .350, 0, -.030, .200)
    h.back(-.050, .010)
