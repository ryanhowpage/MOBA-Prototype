"""The Silent Film ward: rolling, and not a word. Made by Opus 5.6 (Dec 2026).

A black and cream film camera with two reels on top, a brass barrel round the
lens, a crank and a loop of film running down its side.
"""

from npcs._flagwards import *

BODY, GRAY, CREAM, SILVER, FILM = "24242A", "6A6A74", "F0EADC", "BEC2CC", "3A3A44"


def build(b):
    stand(b, CREAM, BODY, SILVER, "drum", "post", "plank", "pad")
    h = Head(b)
    h.cut(k.block(.180, .190, .200, .014), BODY, tr(0, -.020, -.020))
    for y in (-.090, .054):
        h.cut(k.bar(.186, .012, .206), CREAM, tr(0, y, -.020))
    h(vm.moved(vm.lathe([(.060, 0), (.060, .030), (.078, .034), (.080, .056)], 14), rot(x=90)), SILVER, tr(0, -.010, .070))
    h.eye(CREAM, .122, -.010, .060)
    for y, z, r in ((.160, .062, .084), (.166, -.104, .090)):  # the reels
        m = tr(0, y, z) @ rot(y=90)
        for x in (-.026, .026):
            h.cut(vm.moved(vm.cylinder(r, r, .008, 14), rot(x=90)), SILVER, m @ tr(0, 0, x - .004))
            for a in ring(5, r * .58, 20):
                h.mark(disc(r * .24, .012, 7), BODY, m @ tr(0, 0, x - .006) @ a, ao=False)
        h(vm.moved(vm.cylinder(r * .84, r * .84, .046, 12), rot(x=90)), FILM, m @ tr(0, 0, -.023))
    for i in range(6):  # film coming off, holes and all
        t = i / 5
        m = tr(.106, .060 - .180 * t, -.050 + .030 * math.sin(t * 5)) @ rot(x=26 * math.cos(t * 5))
        h.cut(k.bar(.008, .040, .050), FILM, m, ao=False)
        h.mark(k.bar(.010, .024, .026), CREAM if i % 2 else GRAY, m, ao=False)
    h(vm.tube([(-.090, -.020, -.040), (-.130, -.020, -.040), (-.130, -.080, -.020), (-.170, -.080, -.020)], .008, 5), SILVER, ao=False)
    h(ball(.018, segs=7, rings=5), CREAM, tr(-.176, -.080, -.020))
    h.beacon(SILVER, .300, 0, -.020, .070)
    h.back(-.128, -.020)
