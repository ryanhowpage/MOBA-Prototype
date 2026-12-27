"""The Double Trouble ward: the second time, the train stopped for her. Made by Opus 5.6 (Dec 2026).

An outlaw's hat over a red bandana, the lens between them, with a gold revolver
floating on each side and an ace in the hatband.
"""

from npcs._flagwards import *

HAT, BAND, BANDANA, GILTT, DARKT, CARD = "6E4430", "E8B448", "D0343C", "F0C04C", "2A2028", "FFFAF0"


def build(b):
    stand(b, HAT, DARKT, GILTT, "ring", "cord", "strut", "boot")
    h = Head(b)
    h(ball(.112, .118, .106, 12, 8), DARKT)
    up = tr(0, .034, -.016)
    h(vm.deform(vm.lathe([(.040, .070), (.190, .078), (.196, .088), (.090, .096)], 20), lambda v: vm.Vector((v.x, v.y + .062 * abs(v.x / .19) ** 2.4 - .012 * abs(v.z / .19) ** 2, v.z * (.78 if v.z > 0 else .92)))), HAT, up)
    h(vm.loft([(.082, .096, .092, 2.1), (.140, .088, .084, 2.1), (.200, .078, .070, 2.2), (.226, .050, .040, 2.2)], 12, 0, -.3), HAT, up)
    h(vm.band(.092, .118, .100, .096, 2.1, .012, 14), BAND, up)
    h.cut(k.bar(.044, .062, .005), CARD, up @ tr(.062, .138, .078) @ rot(x=-10, y=30) @ rot(z=-16), ao=False)
    h.mark(vm.slab([(0, -.014), (.010, 0), (0, .014), (-.010, 0)], .008, 0, 1), BANDANA, up @ tr(.062, .138, .079) @ rot(x=-10, y=30) @ rot(z=-16), ao=False)
    h(vm.loft([(-.060, .112, .112, 2.0), (-.020, .120, .116, 2.0)], 14, 0, 0), BANDANA, tr(0, -.022, 0))
    h.cut(vm.slab([(-.104, 0), (.104, 0), (0, -.104)], .022, .004, 1), BANDANA, tr(0, -.066, .102) @ rot(x=14))
    for x, y in ((-.050, -.086), (.050, -.086), (0, -.086), (-.024, -.112), (.024, -.112), (0, -.138)):
        h.mark(ball(.007, segs=5, rings=3), CARD, tr(x, y, .104 - (y + .066) * -.1) @ tr(0, 0, .010), ao=False)
    h.eye(GILTT, .128, .012, .058)
    for s in (-1, 1):
        g = tr(.202 * s, -.030, .010) @ rot(y=-18 * s) @ rot(x=-18)
        h(vm.moved(vm.cylinder(.012, .012, .140, 8), rot(x=90)), GILTT, g @ tr(0, .016, .000), ao=False)
        h(vm.moved(vm.cylinder(.024, .024, .046, 8), rot(x=90)), BAND, g @ tr(0, .006, -.040), flat=True, ao=False)
        h.cut(k.block(.022, .046, .070, .005), GILTT, g @ tr(0, .002, -.040))
        h.cut(k.block(.024, .084, .034, .006), CARD, g @ tr(0, -.050, -.080) @ rot(x=26))
        h(vm.moved(vm.torus(.016, .004, 9, 4), rot(z=90)), GILTT, g @ tr(0, -.030, -.040), ao=False)
        h.cut(k.bar(.008, .018, .010), GILTT, g @ tr(0, .034, -.074) @ rot(x=-30), ao=False)
    h.beacon(BAND, .322, 0, -.030, .220)
    h.back(-.112, -.010)
