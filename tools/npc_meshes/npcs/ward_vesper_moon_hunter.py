"""The Moon Hunter ward: a scope under a crescent moon. Made by Opus 5.6 (Dec 2026).

A midnight blue hood with a silver scope for an eye, antlers over it and the
moon behind, standing on three arrows shot into the ground. From above: a pale
crescent with antlers across it.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import DARK, Kit, dome, spin
from npcs._wards import FOOT, UP, curve, horn, knuckle, legs, lens, spike, star4

BLUE, DEEP, SILVER, MOON, SHADE, GOLD = "2E4688", "1A2548", "C9D3E4", "F4F6FF", "B4C2E6", "D9B25C"


def crescent(r, inner, shift, depth):
    """A moon open to the upper right."""
    n = 16
    a0 = math.acos(max(-1, min(1, (r * r + shift * shift - inner * inner) / (2 * r * shift))))
    out = [(r * math.cos(a), r * math.sin(a)) for a in (vm.lerp(a0, 2 * math.pi - a0, i / n) for i in range(n + 1))]
    tip = math.atan2(out[0][1], out[0][0] - shift)
    back = [(shift + inner * math.cos(a), inner * math.sin(a)) for a in (vm.lerp(2 * math.pi - tip, tip, i / n) for i in range(1, n))]
    return vm.slab(out + back, depth, .006, 1)


def build(b):
    r = Kit(b)
    r(vm.lathe([(.050, .285), (.094, .300), (.106, .328), (.100, .392), (.080, .414), (.050, .420)], 12), DEEP)
    r(vm.band(.336, .366, .114, .114, 2, .014, 12), SILVER)
    r(vm.cylinder(.040, .034, .400, 10), DEEP, tr(0, .405, 0))
    for y in (.460, .600):  # a grip bound in silver cord
        for i in range(4):
            r(vm.band(y + i * .020, y + i * .020 + .012, .046, .046, 2, .012, 8), SILVER if i % 3 == 0 else BLUE)
    r.lit(vm.band(.728, .744, .052, .052, 2, .016, 12), "Tip")
    r(vm.lathe([(.036, .750), (.072, .782), (.072, .804), (.040, .820)], 12), SILVER)
    for g in legs(b):
        knuckle(g, SILVER)
        g(vm.tube([(0, 0, 0), (0, .330, 0)], .015, 5), SILVER, tr(0, -.360, 0))
        # The head is in the ground; the fletching is by the hub.
        g(k.block(.052, .060, .024, .006, (1.7, 1.2)), DEEP, tr(0, -.372, 0), flat=True)
        g(vm.lathe([(.056, -.016), (.052, .004), (.018, .016)], 8), DEEP, FOOT)
        for a in (0, 120, 240):
            g(vm.slab([(.008, -.200), (.058, -.150), (.058, -.070), (.008, -.090)], .008, 0, 1), MOON if a == 0 else BLUE, rot(y=a + 90), flat=True)
        g(vm.band(-.222, -.206, .020, .020, 2, .010, 7), GOLD)

    h = Kit(b, "Head")
    # Hood and mask, the scope through it.
    h(vm.ellipsoid(.128, .126, .132, 12, 7), DEEP, UP)
    h(dome(.150, .150, .156, .02, .97, 4, 12), BLUE, UP @ tr(0, .006, -.012) @ rot(x=-24))
    h(vm.moved(dome(.140, .110, .146, .20, .96, 3, 12), rot(z=180)), BLUE, UP @ tr(0, -.010, -.010) @ rot(x=16))
    h(vm.moved(vm.cylinder(.070, .080, .070, 14, .008), rot(x=90)), SILVER, UP @ tr(0, 0, .080))
    lens(h, GOLD, .064, (0, 0, .150), .010)
    h(vm.moved(vm.cylinder(.022, .026, .100, 8), rot(x=90)), SILVER, UP @ tr(.094, .062, .040))
    h.mark(star4(.034, .008), MOON, UP @ tr(0, .134, .074) @ rot(x=-52), flat=True, ao=False)
    # The moon.
    back = UP @ tr(0, .104, -.178) @ rot(x=-12) @ rot(z=44)
    h(crescent(.196, .162, .078, .030), MOON, back, flat=True)
    for x, y, s in ((-.160, .034, .016), (-.148, -.060, .012), (-.108, .118, .011), (-.094, -.128, .013)):
        for z in (-.016, .016):
            h.mark(vm.ellipsoid(s, s, .004, 6, 3), SHADE, back @ tr(x, y, z), ao=False)
    # Antlers.
    for s in (-1, 1):
        def at(*pts):
            return [(p[0] * s * .82, p[1] * .88 + .012, p[2]) for p in pts]
        main = curve((.056, .116, -.020), (.190, .190, -.040), (.170, .350, -.010), 6)
        h(horn(at(*main), .018, .005, 5), SILVER, UP)
        for i, tip in ((2, (.092, .262, .030)), (3, (.232, .246, .020)), (4, (.118, .336, .020))):
            h(horn(at(main[i], tuple((p + q) / 2 for p, q in zip(main[i], tip)), tip), .012, .003, 4), SILVER, UP)
    h.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tr(0, .290, -.060))
    h(vm.cylinder(.010, .007, .160, 6), DEEP, tr(0, .125, -.060))
    h.lit(k.bar(.090, .018, .012), "Tip", UP @ tr(0, -.030, -.212), flat=True)
