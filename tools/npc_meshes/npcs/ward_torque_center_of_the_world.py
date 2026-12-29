"""The Center Of The World ward: he dug until it got bright. Made by Opus 5.6 (Dec 2026).

A ball of cracked crust with molten rock showing between the plates, the lens in
the hottest gap and a yellow drill boring out through the top.
"""

from npcs._flagwards import *

CRUSTC, SOIL, MOLTEN, HOTC, YELLOWC, STEELC, GREENC = "5C463C", "7A5A44", "F47A24", "FFCE5A", "F2B430", "B4BCC8", "5E9A48"


def build(b):
    stand(b, YELLOWC, "3A3634", STEELC, "cog", "screw", "strut", "pad")
    h = Head(b)
    h(ball(.122, segs=10, rings=7), MOLTEN, ao=False)
    n = 14
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996 + .5
        q = math.sqrt(1 - y * y)
        v = vm.Vector((q * math.cos(a), y, q * math.sin(a)))
        if v.z > .70 or y > .9:
            continue
        m = k.place(v * .128, v) @ rot(z=40 * i)
        h.cut(vm.slab([(p[0] * (1 + .16 * math.sin(i + j * 2)), p[1] * (1 + .16 * math.cos(i * 2 + j))) for j, p in enumerate(ngon(6, .056))], .034, .006, 1), CRUSTC if i % 2 else SOIL, m, ao=False)
        if i % 3 == 0:
            h(ball(.034, .030, .010, 7, 4), GREENC, m @ tr(0, 0, .018), ao=False)
    h(hoop(.080, .016, 16, 5), CRUSTC, tr(0, 0, .096))
    h.eye(HOTC, .110, 0, .060)
    d = tr(0, .096, -.010)
    h(vm.cylinder(.066, .062, .036, 12, .006), YELLOWC, d @ tr(0, .010, 0))
    for i, s in enumerate(spin(6)):
        h.mark(k.bar(.012, .020, .006), "2A2826", d @ s @ tr(0, .030, .064), ao=False)
    h(vm.lathe([(.052, .044), (.040, .090), (.022, .140), (.003, .186)], 10), STEELC, d)
    pts = [(math.cos(a) * vm.lerp(.054, .006, t), .046 + .130 * t, math.sin(a) * vm.lerp(.054, .006, t)) for t, a in ((i / 20, i * .80) for i in range(21))]
    h(vm.tube(pts, .008, 4), YELLOWC, d, ao=False)
    for a, y in ((50, .150), (140, .200), (250, .170), (320, .210)):
        h(rock(.018, .016, .018, a, 7), SOIL, rot(y=a) @ tr(0, y, .130), flat=True, ao=False)
    h.beacon(YELLOWC, .306, -.080, -.050, .110)
    h.back(-.170, -.010, .070)
