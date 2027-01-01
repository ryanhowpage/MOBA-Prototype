"""The Transcontinental ward: leaves at noon, ready or not. Made by Opus 5.6 (Dec 2026).

The front of a black and gold express: the lens for a headlamp, a funnel with a
curl of steam, a bell and a cowcatcher, on small rail wheels.
"""

from npcs._flagwards import *

BLACK, IRON, GILT, RED, STEAM = "2C2C38", "4C5060", "E8B448", "B8303A", "F4F0F8"


def build(b):
    stand(b, BLACK, IRON, GILT, "drum", "post", "twin", "wheel")
    h = Head(b)
    h(vm.moved(vm.cylinder(.120, .120, .240, 14, .008), tr(0, .010, -.150) @ rot(x=90)), BLACK)
    for z in (-.120, -.030, .066):
        h(vm.moved(vm.band(0, .016, .126, .126, 2, .012, 14), tr(0, .010, z) @ rot(x=90)), GILT)
    h(disc(.104, .014, 16), IRON, tr(0, .010, .086))
    for m in ring(6, .092):
        h(ball(.008, segs=5, rings=4), GILT, tr(0, .010, .100) @ m, ao=False)
    h.eye(GILT, .110, .014, .058, .014)
    h.cut(k.block(.270, .040, .050, .006), RED, tr(0, -.106, .070))
    for s in (-1, 1):
        h(disc(.024, .016, 10), GILT, tr(.108 * s, -.106, .092))
    # Cowcatcher.
    for i in range(-4, 5):
        h(vm.tube([(i * .026, -.112, .096), (i * .036, -.186, .170 - abs(i) * .016)], .007, 4), GILT, ao=False)
    h(vm.tube([(-.146, -.186, .104), (0, -.188, .174), (.146, -.186, .104)], .009, 4), RED, ao=False)
    # Funnel, bell and steam.
    h(vm.lathe([(.030, .110), (.030, .170), (.056, .214), (.056, .230), (.034, .232)], 12), BLACK, tr(0, 0, .030))
    h(vm.torus(.055, .009, 12, 4), GILT, tr(0, .222, .030))
    h(vm.lathe([(.034, .126), (.026, .160), (.010, .176)], 10), GILT, tr(0, 0, -.060))
    h.cut(k.block(.130, .090, .070, .010, (1.1, 1.2)), RED, tr(0, .110, -.140))
    for x, y, z, r in ((-.020, .262, .020, .034), (-.060, .284, -.010, .040), (-.110, .284, -.050, .034), (-.150, .266, -.080, .022)):
        h(ball(r, segs=7, rings=5), STEAM, tr(x, y, z), ao=False)
    h.beacon(GILT, .310, .080, -.120, .150)
    h.back(-.182, .100)
