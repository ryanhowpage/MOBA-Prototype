"""The Wish ward: he would like to talk about it. Made by Opus 5.6 (Dec 2026).

A white starlight horse with a lilac mane, the lens in a silver star on its
chest and a paper star on its brow.
"""

from npcs._flagwards import *

COAT, SHADE, MANE, LILAC, SILVER, STAR = "F8F6FF", "D4CCF0", "B79CF0", "8E6ED8", "C9D3E4", "FFE48A"


def build(b):
    stand(b, COAT, LILAC, SILVER, "cloud", "cord", "beast", "hoof")
    h = Head(b)
    h(vm.loft([(-.150, .080, .078, 2.0), (-.050, .108, .094, 2.0, 0, .004), (.040, .084, .086, 2.0, 0, -.014), (.130, .058, .074, 2.0, 0, -.022), (.200, .054, .070, 2.0, 0, -.008)], 9), COAT)
    h(vm.loft([(-.050, .054, .056, 2.2), (.030, .050, .056, 2.2), (.100, .036, .040, 2.2), (.150, .034, .034, 2.2)], 10, .5, .6), COAT, tr(0, .214, .000) @ rot(x=112))
    h(ball(.030, .022, .020, 8, 5), SHADE, tr(0, .160, .148))
    for s in (-1, 1):
        h.mark(ball(.008, .012, .012, 6, 4), PIT, tr(.050 * s, .222, .046), ao=False)
        h.mark(ball(.005, segs=5, rings=4), LILAC, tr(.018 * s, .166, .164), ao=False)
        h.cut(spike(.032, .070, .018), COAT, tr(.036 * s, .256, -.030) @ rot(z=-14 * s))
        h.cut(spike(.018, .044, .020), MANE, tr(.036 * s, .262, -.026) @ rot(z=-14 * s))
    h.cut(starry(4, .096, .040, .020), SILVER, tr(0, -.012, .086) @ rot(z=45))
    h.cut(starry(4, .122, .036, .016), SILVER, tr(0, -.012, .084))
    h.eye(SILVER, .100, -.012, .054, .011)
    for i in range(5):  # the mane, streaming back
        t = i / 4
        p = (0, .270 - .300 * t, -.040 - .050 * math.sin(t * 3))
        for s in (-1, 1):
            q = curve(p, (.050 * s, p[1] + .020, p[2] - .070), (.040 * s + .030 * s * (i % 2), p[1] - .060, p[2] - .130 + .040 * t), 3)
            h(horn(q, .028, .004, 5), MANE if (i + s) % 3 else LILAC, ao=False)
    h.cut(starry(5, .030, .013, .012), STAR, tr(0, .262, .062) @ rot(x=-30))
    for s in (-1, 1):
        h(horn(bend(curve((.060, -.080, -.070), (.170, -.060, -.140), (.200, .060, -.150), 5), s), .020, .003, 5), MANE, ao=False)
    h.beacon(SILVER, .346, 0, -.030, .270, .007)
    h.back(-.200, -.020, .070)
