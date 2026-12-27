"""The Mother Lode ward: it was in him the whole time. Made by Opus 5.6 (Dec 2026).

A split geode, rough gray outside and violet crystal inside, with the lens in
the hollow and an old miner's lamp and pick on top.
"""

from npcs._flagwards import *

CRUST, INNER, GEM, GEML, BRASSG = "6C6468", "4A2A78", "9A5AE8", "E0B8FF", "D8A648"


def build(b):
    stand(b, CRUST, "48424A", GEM, "rock", "crystal", "plank", "stone")
    h = Head(b)
    for s in (-1, 1):
        m = tr(.040 * s, .010, -.010) @ rot(y=26 * s)
        rows = []
        for j in range(6):
            p = math.radians(-70 + 28 * j)
            rows.append([(s * math.cos(p) * math.sin(math.radians(a)) * .150 * (1 + .05 * math.sin(a * .2 + j * 2)), math.sin(p) * .158, math.cos(p) * math.cos(math.radians(a)) * .140) for a in range(10, 191, 30)][::s])
        out, lining = k.shell(rows, .034)
        h(out, CRUST, m, flat=True, ao=False)
        h(lining, INNER, m, ao=False)
    h(ball(.092, .110, .070, 10, 7), INNER, tr(0, .010, -.010))
    for i, m in enumerate(ring(13, .070)):
        l = .070 + .030 * ((i * 5) % 4) / 3
        h.cut(gem(l, .020, 5), GEM if i % 2 else GEML, tr(0, .010, .036) @ m @ rot(x=-52), ao=False)
    h.eye(GEML, .102, .008, .058)
    for x, y, z, l in ((-.110, .130, -.040, .100), (-.070, .150, -.060, .130), (.100, .130, -.060, .110), (.150, -.020, -.060, .080), (-.160, -.010, -.050, .080)):
        h.cut(gem(l, .020, 5), GEML if l > .1 else GEM, tr(x, y, z) @ rot(z=-x * 260) @ rot(x=-90), ao=False)
    p = tr(.060, .214, .000) @ rot(z=34)
    h(vm.cylinder(.010, .011, .230, 6), WOOD, p @ tr(0, -.120, 0), ao=False)
    h(vm.tube([(-.100, .078, 0), (-.050, .104, 0), (0, .110, 0), (.050, .104, 0), (.100, .078, 0)], .012, 5, radii=[.004, .013, .016, .013, .004]), STEEL, p, ao=False)
    h(vm.cylinder(.026, .030, .030, 9), BRASSG, tr(-.010, .150, .030))
    h(disc(.022, .012, 9), "FFE8A0", tr(-.010, .166, .054), ao=False)
    h.beacon(BRASSG, .300, -.010, -.030, .130)
    h.back(-.170, .010, .070)
