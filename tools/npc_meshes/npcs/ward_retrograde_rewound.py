"""The Rewound ward: a dial that runs the other way. Made by Opus 5.6 (Dec 2026).

A whole gold ring round a clock face with the lens for its middle, while pieces of
a second, cracked dial slide back into place on the left.
"""

from npcs._flagwards import *

GILT, IVORYR, PLUMR, SLATER, CRACK, DEEPR = "E2B65A", "F0E6D4", "7E6A9C", "6A6878", "FFE4A0", "332C44"


def build(b):
    stand(b, SLATER, DEEPR, GILT, "cog", "truss", "twin", "ball")
    h = Head(b)
    h.cut(disc(.146, .050, 24), DEEPR, tr(0, 0, -.040))
    h(hoop(.156, .017, 26, 6), GILT, tr(0, 0, .010))
    h.cut(disc(.138, .012, 24), IVORYR, tr(0, 0, .010), ao=False)
    for i in range(12):
        h.cut(k.bar(.010 if i % 3 else .016, .022 if i % 3 else .032, .006), PLUMR, rot(z=30 * i) @ tr(0, .116, .025), ao=False)
    for a, l, c in ((62, .110, DEEPR), (-48, .086, GILT)):
        h.cut(vm.slab([(-.010, .040), (.010, .040), (.004, l + .010), (-.004, l + .010)], .008, 0, 1), c, rot(z=a) @ tr(0, 0, .032), ao=False)
    # The old one: four broken pieces on their way home.
    for a, r, t, c in ((58, .226, 9, SLATER), (90, .250, -7, PLUMR), (124, .232, 12, SLATER), (24, .240, -14, PLUMR)):
        m = rot(z=a) @ tr(0, r, -.050) @ rot(z=t, x=t)
        h.cut(vm.slab([(-.044, -.030), (.030, -.036), (.050, .010), (.010, .036), (-.040, .026)], .024, .004, 1), c, m)
        h.cut(k.bar(.034, .007, .006), CRACK, m @ tr(0, -.004, .014) @ rot(z=30), ao=False)
    for i in range(3):  # and small arrows that point back
        h.cut(vm.slab([(.022, -.026), (.022, -.008), (-.012, .010), (.022, .028), (.022, .046), (-.034, .010)], .014, 0, 1), GILT, rot(z=-64 - i * 17) @ tr(0, .208, -.010) @ rot(z=8), ao=False)
    h.eye(GILT, .046, 0, .062, .014)
    h(vm.torus(.022, .008, 10, 5), GILT, tr(0, .196, 0) @ rot(x=90))
    h.beacon(GILT, .278, 0, -.020, .160)
    h.back(-.046, -.020)
