"""The Null Buoy: a jammer that blinds wards. Made by Opus 5.6 (Dec 2026).

The ward's dark twin, heavier in every part: a black ball with its eye shut to
a lit slit, struck through by a violet bar (the shop icon's crossed-out eye),
on a finned drum. A big upright ring turns round it, four lit emitters pointing
in. From above: a black ball in a wide violet and black ring.

Nodes: root (drum), Head (sweeps), NullHalo (turns), Leg0..2 (fold).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import PIT, Kit, dome, sentry_legs, spin, stripe

BLACK, COAL, VIOLET, PALE = "56526B", "34313F", "9A6BD6", "D6CCEC"


def build(b):
    r = Kit(b)
    r(vm.lathe([(.070, .235), (.130, .250), (.150, .280), (.150, .420), (.134, .446), (.070, .456)], 12), COAL)
    r(vm.band(.318, .384, .162, .162, 2, .022, 12), VIOLET)
    for m in spin(6, 30):  # cooling fins
        r(k.bar(.020, .150, .040), BLACK, m @ tr(0, .350, .160), flat=True)
    r(vm.lathe([(.088, .450), (.088, .560), (.062, .580), (.062, .700), (.092, .728), (.092, .752), (.060, .765)], 14), BLACK)
    for y in (.482, .518):
        r.mark(vm.band(y, y + .016, .092, .092, 2, .010, 14), PALE)
    sentry_legs(b, BLACK, COAL, VIOLET, 1.35)

    h = Kit(b, "Head")
    h.mark(vm.ellipsoid(.168, .160, .168, 12, 6), PIT)
    h(dome(.192, .186, .192, .13, .97, 4, 14), BLACK)
    h(vm.moved(dome(.192, .186, .192, .13, .97, 4, 14), rot(z=180)), BLACK)
    h.lit(vm.band(-.017, .017, .180, .180, 2, .020, 20), "Lens")
    # The bar that strikes the eye out, right round the ball.
    lean = rot(z=-42)
    h(vm.moved(vm.band(-.030, .030, .212, .212, 2, .034, 18), lean), VIOLET, flat=True)
    for i in range(6):
        a = math.radians(60 * i + 30)
        h.bolt(lean @ rot(y=math.degrees(a)) @ tr(0, 0, .211), .011, PALE)
    h(vm.lathe([(.040, .176), (.040, .206), (.022, .222)], 10), COAL, tr(-.0, 0, -.0))
    h(vm.cylinder(.012, .008, .100, 6), PALE, tr(-.0, .210, -.0))
    h.lit(vm.ellipsoid(.028, .028, .028, 8, 6), "Tip", tr(-.080, .320, -.050) @ tr(.080, 0, .050))

    # The halo: a squared hoop in the XY plane with violet inlays.
    n, R = 24, .600
    o = Kit(b, "NullHalo")
    o(k.sweep([(R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n), 0) for i in range(n)], (0, 0, 1),
              [(-.040, -.022), (.040, -.022), (.040, .010), (.022, .028), (-.022, .028), (-.040, .010)], close=True), VIOLET, flat=True)
    for j in range(4):
        m = rot(z=90 * j)
        o(k.block(.120, .130, .122, .014), COAL, m @ tr(R, 0, 0), flat=True)
        # A prong pointing in at the eye, its tip lit.
        o(vm.slab([(-.055, -.034), (-.055, .034), (-.150, .013), (-.150, -.013)], .040, .005, 1), COAL, m @ tr(R, 0, 0), flat=True)
        o.lit(vm.ellipsoid(.040, .026, .034, 6, 5), "Pip", m @ tr(R - .160, 0, 0))
        for s in (-1, 1):  # team light on both faces and the rim
            o.lit(k.bar(.044, .070, .012), "Pip", m @ tr(R, 0, .062 * s), flat=True)
        o.lit(k.bar(.012, .070, .056), "Pip", m @ tr(R + .058, 0, 0), flat=True)
        for q in (-1, 1):
            t = rot(z=90 * j + 27 * q)
            for s in (-1, 1):
                o.mark(k.bar(.030, .130, .006), PALE, t @ tr(R, 0, .029 * s), ao=False)
