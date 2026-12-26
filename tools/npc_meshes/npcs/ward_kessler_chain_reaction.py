"""The Chain Reaction ward: she still has the bolt. Made by Opus 5.6 (Dec 2026).

One very large hex bolt, head on, with the lens in the middle of it, blue panel
scraps and bent plates circling behind and a cracked ring.
"""

from npcs._flagwards import *

STEEL_K, DARK_K, PANEL, FOILK, SCRAP, ORANGE = "C4CCD8", "5A6478", "2E5CB8", "E8B448", "8C96A8", "F0843C"


def build(b):
    stand(b, STEEL_K, DARK_K, ORANGE, "drum", "screw", "twin", "disc")
    h = Head(b)
    h.cut(vm.slab(ngon(6, .140), .090, .014, 1), STEEL_K, tr(0, 0, .030))
    h(disc(.112, .012, 16), SCRAP, tr(0, 0, .072))
    h(vm.moved(vm.cylinder(.066, .062, .150, 10), rot(x=-90)), DARK_K, tr(0, 0, -.010))
    for z in (-.050, -.080, -.110, -.140):
        h(hoop(.066, .010, 12, 4), STEEL_K, tr(0, 0, z) @ rot(y=5))
    h.eye(ORANGE, .092, 0, .060, .012)
    for a in range(3):
        h.mark(k.bar(.030, .008, .006), DARK_K, rot(z=60 + 120 * a) @ tr(0, .098, .086), ao=False)
    m = tr(0, .010, -.050) @ rot(x=66, z=18)
    for a0 in (20, 150, 262):  # the ring city, in pieces
        c = [(math.cos(math.radians(a0 + i * 14)) * .218, 0, math.sin(math.radians(a0 + i * 14)) * .218) for i in range(6)]
        h(k.sweep(c, (0, 1, 0), [(-.020, -.008), (.020, -.008), (.020, .008), (-.020, .008)]), SCRAP, m, flat=True, ao=False)
        for p in c[1:5]:
            h.mark(k.bar(.012, .012, .026), FOILK, m @ tr(*p), ao=False)
    for i, (a, r, y) in enumerate(((0, .200, .110), (52, .210, .170), (120, .220, .020), (180, .200, -.090), (235, .214, .080), (300, .206, .200))):
        p = tr(math.sin(math.radians(a)) * r, y, -.070 + math.cos(math.radians(a)) * .060) @ rot(30 * i, 50 * i, 20 * i)
        if i % 3 == 0:
            h.cut(k.bar(.056, .036, .006), PANEL, p, ao=False)
            h.mark(k.bar(.004, .036, .010), STEEL_K, p, ao=False)
        elif i % 3 == 1:
            h.cut(vm.slab([(-.024, -.018), (.020, -.026), (.030, .010), (-.006, .026)], .010, 0, 1), FOILK, p, ao=False)
        else:
            h.cut(vm.slab(ngon(6, .020), .016, 0, 1), STEEL_K, p, ao=False)
    h.beacon(STEEL_K, .300, 0, -.030, .110)
    h.back(-.166, 0, .070)
