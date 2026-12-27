"""The Master Builder ward: he is on page two. Made by Opus 5.6 (Dec 2026).

A small castle, stone on one side and only blue lines on the other, with
scaffolding up the finished tower and the lens in the gatehouse.
"""

from npcs._flagwards import *

STONEB, SHADEB, ROOFB, LINEB, PLANB, POLE = "EDE4D4", "A89C8C", "D8583C", "8AC4FF", "24509A", "D8A050"


def build(b):
    stand(b, STONEB, PLANB, POLE, "block", "truss", "plank", "pad")
    h = Head(b)
    h.cut(k.block(.300, .022, .200, .006), PLANB, tr(0, -.128, -.010))
    h.cut(k.block(.140, .170, .110, .006), STONEB, tr(-.010, -.040, .000))
    for i in range(4):
        h.cut(k.bar(.026, .026, .110), STONEB, tr(-.066 + i * .038, .056, .000))
    h(vm.cylinder(.048, .046, .250, 10), STONEB, tr(-.116, -.118, -.010))
    h.cut(vm.lathe([(.060, 0), (.034, .060), (.002, .120)], 10), ROOFB, tr(-.116, .130, -.010))
    h(vm.torus(.050, .008, 12, 4), SHADEB, tr(-.116, .124, -.010))
    h(vm.cylinder(.040, .038, .270, 9), STONEB, tr(-.030, -.110, -.080))
    h.cut(vm.lathe([(.050, 0), (.026, .056), (.002, .104)], 9), ROOFB, tr(-.030, .160, -.080))
    for x, y in ((-.116, .050), (-.116, -.030)):
        h.mark(k.bar(.014, .030, .006), PLANB, tr(x, y, .038), ao=False)
    # The half that is still a drawing.
    ln = lambda *p: h(vm.tube(list(p), .005, 4), LINEB, ao=False)
    x0, x1, z0, z1 = .076, .160, -.060, .030
    for y in (-.116, -.020, .070, .150):
        ln((x0, y, z1), (x1, y, z1)); ln((x1, y, z1), (x1, y, z0)); ln((x1, y, z0), (x0, y, z0)); ln((x0, y, z0), (x0, y, z1))
    for x in (x0, x1):
        for z in (z0, z1):
            ln((x, -.116, z), (x, .150, z)); ln((x, .150, z), ((x0 + x1) / 2, .250, (z0 + z1) / 2))
    ln((x0, -.116, z1), (x1, -.020, z1)); ln((x0, -.020, z1), (x1, .070, z1))
    for i, (x, y, z) in enumerate(((.080, -.090, .000), (.090, -.060, -.040), (.130, .200, .040), (.180, .130, -.010))):
        h.cut(k.block(.032, .022, .024, .003), STONEB, tr(x, y, z) @ rot(z=20 * i), ao=False)
    h.cut(vm.slab([(-.064, -.110), (.064, -.110), (.064, .020), (.036, .056), (-.036, .056), (-.064, .020)], .020, .004, 1), SHADEB, tr(-.004, 0, .056))
    h.eye(POLE, .070, -.026, .058, .012)
    for z in (-.066, .046):
        h(vm.cylinder(.006, .006, .260, 5), POLE, tr(-.184, -.120, z), ao=False)
    for y in (-.040, .040, .110):
        h.cut(k.bar(.040, .008, .130), POLE, tr(-.178, y, -.010), ao=False)
    h.beacon(PLANB, .316, .010, -.030, .060, .008)
    h.back(-.126, -.040)
