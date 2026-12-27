"""The Davy's Locker ward: the owner is still in there. Made by Opus 5.6 (Dec 2026).

A wet old sea chest with its lid up, gold spilling over the front, the lens in
its lock and a pale green ghost looking out from under the lid.
"""

from npcs._flagwards import *

CHEST, IRONS, GILTS, GHOSTS, WEED = "8A5636", "46525A", "F0C04C", "A8F4DC", "3E8A5A"


def build(b):
    stand(b, CHEST, IRONS, GILTS, "tub", "cord", "plank", "disc")
    h = Head(b)
    h.cut(k.block(.270, .140, .190, .008, (1.06, 1.06)), CHEST, tr(0, -.060, -.020))
    for x in (-.104, .104):
        h.cut(k.block(.030, .148, .204, .004, (1.06, 1.06)), IRONS, tr(x, -.060, -.020))
    h.cut(k.bar(.290, .018, .212), IRONS, tr(0, .004, -.020))
    lid = tr(0, .010, -.118) @ rot(x=-62)
    prof = [(-.100 * math.cos(math.radians(a)), .066 * math.sin(math.radians(a))) for a in range(0, 181, 30)][::-1]
    h.cut(vm.moved(vm.slab(prof, .282, .004, 1), rot(y=90)), CHEST, lid @ tr(0, 0, .100))
    for x in (-.110, .110):
        h.cut(vm.moved(vm.slab([(p[0] * 1.06, p[1] * 1.1) for p in prof], .028, 0, 1), rot(y=90)), IRONS, lid @ tr(x, 0, .100))
    for i in range(16):
        x = -.110 + .220 * ((i * 7) % 16) / 15
        z = -.080 + .150 * ((i * 5) % 16) / 15
        h(vm.cylinder(.020, .020, .008, 7), GILTS, tr(x, .012 + .012 * (i % 3), z) @ rot(20 * (i % 4) - 30, 0, 25 * (i % 3) - 25), flat=True, ao=False)
    for x, y in ((-.070, -.010), (.080, -.024)):
        h(disc(.020, .008, 8), GILTS, tr(x, y, .088) @ rot(x=-12), ao=False)
    h(disc(.074, .014, 14), IRONS, tr(0, -.050, .078))
    h.eye(GILTS, .092, -.050, .058, .012)
    h(vm.lathe([(.056, .010), (.062, .070), (.054, .120), (.026, .150), (.004, .156)], 11), GHOSTS, tr(0, 0, -.050), ao=False)
    for s in (-1, 1):
        h.mark(ball(.010, .014, .008, 6, 4), IRONS, tr(.020 * s, .100, .002), ao=False)
        h(horn(bend(curve((.050, .060, -.040), (.110, .060, -.010), (.120, .120, .010), 4), s), .017, .008, 5), GHOSTS, ao=False)
    h.mark(ball(.008, .011, .006, 6, 4), IRONS, tr(0, .074, .012), ao=False)
    h(vm.tube([(.142, .010, .040), (.150, -.050, .050), (.140, -.110, .050), (.150, -.160, .046)], .008, 4), WEED, ao=False)
    h.beacon(GILTS, .310, .100, -.090, .010)
    h.back(-.128, -.060)
