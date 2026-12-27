"""The North Star ward: follow her home. Made by Opus 5.6 (Dec 2026).

An iron street lantern with the lens for its flame, one great eight-pointed
star standing behind it and a ring of little candles on its collar.
"""

from npcs._flagwards import *

IRONL, GOLDL, GLOWL, PALEL, WAX = "34406A", "F0C050", "FFEFB4", "FFFBE8", "F8F4E6"


def build(b):
    stand(b, IRONL, "20284A", GOLDL, "ring", "fluted", "wavy", "disc")
    h = Head(b)
    h.cut(starry(4, .250, .050, .020), GOLDL, tr(0, .040, -.076))
    h.cut(starry(4, .170, .050, .016), PALEL, tr(0, .040, -.070) @ rot(z=45))
    h.cut(starry(8, .110, .070, .018), GLOWL, tr(0, .040, -.060))
    h(prism([(-.110, .066), (-.090, .092), (.080, .116), (.096, .110)], 6, 0, 0), GLOWL, flat=True)
    for i in range(6):
        a = math.tau * i / 6
        h(vm.tube([(math.sin(a) * .094, -.092, math.cos(a) * .094), (math.sin(a) * .120, .086, math.cos(a) * .120)], .010, 4), IRONL)
    h(prism([(.084, .134), (.100, .134), (.160, .050), (.172, .030)], 6, 0, 0), IRONL, flat=True)
    h(prism([(-.128, .050), (-.112, .100), (-.092, .104)], 6, 0, 0), IRONL, flat=True)
    h.eye(GOLDL, .114, 0, .060, .013)
    for i, m in enumerate(spin(6, 30)):
        p = m @ tr(0, .100, .122)
        h(vm.cylinder(.012, .012, .036, 6), WAX, p, ao=False)
        h(vm.moved(vm.lathe([(.002, 0), (.009, .010), (.001, .030)], 5), tr(0, .036, 0)), GOLDL, p, ao=False)
    h.beacon(IRONL, .316, 0, 0, .170)
    h.back(-.094, .040, .070)
