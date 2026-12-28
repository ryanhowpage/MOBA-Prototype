"""The Thousand Cuts ward: they came back for the slipper. Made by Opus 5.6 (Dec 2026).

One glass slipper on a velvet cushion, the lens in the cushion's button, and a
fan of broken panes standing behind like wings.
"""

from npcs._flagwards import *

GLASS_P, CLEAR, DEEPG, VELVET, CORD = "BFE4F8", "F2FBFF", "6EA8DC", "5A3A8E", "E8C46A"


def build(b):
    stand(b, GLASS_P, DEEPG, CORD, "ice", "crystal", "shard", "ball")
    h = Head(b)
    h(vm.loft([(-.120, .070, .066, 3.0), (-.080, .136, .112, 3.4), (-.010, .150, .124, 3.6), (.050, .130, .106, 3.4), (.076, .080, .066, 3.0)], 12), VELVET)
    for s in (-1, 1):
        for z in (-1, 1):
            h(ball(.018, .026, .018, 6, 4), CORD, tr(.142 * s, -.026, .108 * z - .006))
    h(vm.moved(vm.torus(.142, .009, 16, 4), scl(1, 1, .82)), CORD, tr(0, -.020, 0))
    h.eye(CORD, .118, -.016, .056)
    # The slipper, toe forward and a little to the side.
    m = tr(-.010, .092, -.010) @ rot(y=-78) @ scl(1.5, 1.5, 1.3)
    h(vm.loft([(-.090, .024, .030, 2.2, 0, -.062), (-.030, .030, .026, 2.4, 0, -.034), (.030, .038, .016, 2.6, 0, .000), (.090, .030, .012, 2.4, 0, .004), (.124, .010, .008, 2.0, 0, .004)], 10, .3, .4), GLASS_P, m @ rot(x=90), ao=False)
    h(vm.cylinder(.006, .013, .070, 6), CLEAR, m @ tr(0, -.006, -.086), ao=False)
    h(vm.torus(.028, .007, 12, 4), CLEAR, m @ tr(0, .078, -.062) @ rot(x=26), ao=False)
    h.cut(starry(4, .022, .008, .008), CORD, m @ tr(0, .026, .064) @ rot(x=-50))
    for s in (-1, 1):
        for i, (a, l, w) in enumerate(((16, .250, .052), (40, .270, .060), (66, .220, .054), (94, .170, .046))):
            f = tr(.050 * s, .000, -.120 - .006 * i) @ rot(y=18 * s) @ rot(z=-a * s)
            h.cut(vm.slab(mirrored([(-w * .2, .040), (w * .3, .050), (w * .56, l * .6), (w * .1, l), (-w * .5, l * .7)], s), .010, .002, 1), (CLEAR, GLASS_P, DEEPG, CLEAR)[i], f, ao=False)
    h.beacon(CORD, .320, 0, -.110, .040)
    h.back(-.136, -.050)
