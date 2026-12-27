"""The Every Door ward: a door ajar, and somebody looking out. Made by Opus 5.6 (Dec 2026).

A round-topped door frame with the lens in the opening, its own door swung wide
and four more doors, no two alike, in a fan behind it.
"""

from npcs._flagwards import *

FRAME, NIGHT, OAKD, TEALD, PLUMD, OCHRE, CREAMD, KNOB = "D8B46A", "263238", "8A5E40", "4C8478", "7A5688", "C08A48", "EADFC8", "FFE08A"


def build(b):
    stand(b, OAKD, NIGHT, FRAME, "block", "fluted", "plank", "boot")
    h = Head(b)

    def door(w, l, top=8):
        return [(-w, 0), (w, 0), (w, l - w)] + [(w * math.cos(math.pi * i / top), l - w + w * math.sin(math.pi * i / top)) for i in range(1, top)] + [(-w, l - w)]
    for a, c, l, sharp in ((-74, PLUMD, .150, 2), (-36, TEALD, .180, 4), (36, OCHRE, .180, 2), (74, CREAMD, .150, 4)):
        m = tr(0, -.010, -.060) @ rot(z=a) @ tr(0, .070, 0)
        h.cut(vm.slab(door(.050, l, sharp), .024, .004, 1), FRAME, m)
        h.cut(vm.slab(door(.038, l - .024, sharp), .018, .003, 1), c, m @ tr(0, .010, .008))
        h(ball(.008, segs=6, rings=4), KNOB, m @ tr(.022, l * .42, .022), ao=False)
        h.cut(k.bar(.040, .008, .006), FRAME, m @ tr(0, l * .62, .018), ao=False)
    h.cut(vm.slab(door(.108, .250), .070, .010, 1), FRAME, tr(0, -.130, -.010))
    h.cut(vm.slab(door(.086, .220), .066, .004, 1), NIGHT, tr(0, -.120, .004))
    d = tr(.100, -.120, .036) @ rot(y=-64)
    h.cut(vm.slab([(x + .084, y) for x, y in door(.082, .214)], .018, .004, 1), OAKD, d)
    for y, q in ((.040, .060), (.128, .050)):
        for z in (-.011, .011):
            h.cut(k.block(.100, q, .006, .002), WOOD, d @ tr(.084, y + .014, z), ao=False)
    h(ball(.013, segs=7, rings=5), KNOB, d @ tr(.146, .092, .016), ao=False)
    for x, y in ((-.056, .040), (.052, .058), (-.050, -.090), (.054, -.080)):
        h(ball(.006, segs=5, rings=3), KNOB, tr(x, y, .040), ao=False)
    h.cut(k.block(.250, .020, .110, .005), CREAMD, tr(0, -.140, .010))
    h.eye(FRAME, .062, -.014, .060)
    h.beacon(FRAME, .270, 0, -.020, .110)
    h.back(-.082, -.040)
