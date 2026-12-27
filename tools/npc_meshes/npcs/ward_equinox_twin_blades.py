"""The Twin Blades ward: they fought to a draw. Made by Opus 5.6 (Dec 2026).

A head split down the middle, white on one side and ink on the other, with two
crossed swords behind it, each with the other's hilt.
"""

from npcs._flagwards import *

LIGHT, INK, STEEL_L, RED, PALE = "F6F2EA", "24232C", "D4DCE8", "C8383A", "A8A4B0"


def build(b):
    stand(b, LIGHT, INK, RED, "ring", "bamboo", "wavy", "ball")
    h = Head(b)
    for s, c in ((-1, LIGHT), (1, INK)):
        half = vm.deform(ball(.142, .142, .136, 16, 10), lambda v, s=s: vm.Vector((v.x if v.x * s > 0 else 0, v.y, v.z)))
        h(half, c, ao=False)
        h(ball(.026, segs=8, rings=6), INK if s < 0 else LIGHT, tr(.074 * s, .086, .092), ao=False)
        # One brush stroke each, in the other's color.
        h(horn(bend(curve((.020, -.128, .070), (.120, -.110, .110), (.146, .020, .060), 6), s), .012, .003, 5), INK if s < 0 else LIGHT, ao=False)
    h(vm.moved(vm.torus(.143, .007, 26, 4), rot(z=90)), RED, ao=False)
    h.eye(RED, .112, 0, .058)
    for s in (-1, 1):
        m = tr(0, .070, -.146 - .018 * (s > 0)) @ rot(z=-42 * s)
        c = LIGHT if s > 0 else INK
        h.cut(vm.slab(mirrored([(-.012, -.060), (.014, -.060), (.018, .120), (.002, .236), (-.016, .130)], s), .010, .002, 1), STEEL_L if s > 0 else "4A4A5A", m)
        h.cut(vm.slab(ngon(8, .032), .014, 0, 1), RED, m @ tr(0, -.064, 0) @ rot(x=90))
        h(vm.cylinder(.013, .013, .110, 7), c, m @ tr(0, -.176, 0))
        for i in range(4):
            h.mark(k.bar(.029, .007, .029), RED, m @ tr(0, -.160 + i * .024, 0) @ rot(z=20), ao=False)
    for i, (x, y, s) in enumerate(((-.040, .150, .018), (.030, .160, .014))):
        h(ball(s, segs=7, rings=5), INK if i else LIGHT, tr(x, y, .020), ao=False)
    h.beacon(RED, .300, 0, -.030, .130)
    h.back(-.180, .030, .070)
