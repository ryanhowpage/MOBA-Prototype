"""Survey Drone's scan probe. Made by Opus 5.6 (Dec 2026).

A flat white saucer hung between two ducted fans, looking down through one
large eye. A dark hoop with three lit sensors turns round it. From above: two
round fans either side of a white disc, unlike anything that stands on legs.

Nodes: root (saucer), FanL and FanR (origin on the fan's axle), BladesL and
BladesR (hub and blades alone, turning round Y in the duct), Gimbal (turns).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import BRASS, DARK, PIT, STEEL, WHITE, Kit, dome, spin

ORANGE = "E8964A"


def build(b):
    r = Kit(b)
    r(dome(.205, .120, .205, .06, .97, 4, 18), WHITE, tr(0, .012, 0))
    r(vm.moved(dome(.200, .130, .200, .10, .90, 4, 18), rot(z=180)), DARK, tr(0, -.014, 0))
    r.lit(vm.band(-.020, .022, .214, .214, 2, .024, 20), "Team")
    # Roof: an orange hatch with a team light, and three panel seams.
    r(vm.lathe([(.086, .112), (.086, .134), (.066, .146)], 12), ORANGE)
    r.lit(vm.cylinder(.044, .038, .016, 10), "Team", tr(0, .142, 0))
    for m in spin(3, 60):
        r.mark(k.bar(.008, .008, .078), PIT, m @ tr(0, .092, .140) @ rot(x=33), ao=False)
    # The eye: a steel barrel, a brass ring and the lens.
    r(vm.lathe([(.120, -.112), (.112, -.150), (.092, -.168)], 16), STEEL)
    r(vm.torus(.092, .014, 16, 5), BRASS, tr(0, -.166, 0))
    r.lit(vm.ellipsoid(.080, .052, .080, 14, 8), "Lens", tr(0, -.172, 0))
    # A nose camera and a tail boom, so its front reads.
    r(k.block(.074, .050, .060, .010), DARK, tr(0, .030, .204), flat=True)
    r.lit(vm.ellipsoid(.020, .020, .012, 8, 6), "Lens", tr(0, .032, .236))
    r(vm.tube([(0, .030, -.190), (0, .050, -.300), (0, .066, -.350)], .014, 6, [.020, .013, .010]), STEEL)
    r(vm.slab([(-.075, -.010), (.0, -.028), (.075, -.010), (.056, .020), (-.056, .020)], .012, .003, 1), ORANGE, tr(0, .070, -.340) @ rot(x=90), flat=True)

    for s, node in ((1, "FanL"), (-1, "FanR")):
        f = Kit(b, node)
        f(k.block(.130, .034, .058, .008), DARK, tr(-.120 * s, -.006, 0), flat=True)
        f(vm.lathe([(.100, -.034), (.118, -.040), (.126, -.018), (.122, .026), (.108, .034), (.098, .024)], 18, False, False), WHITE)
        f(vm.moved(vm.lathe([(.099, .024), (.095, -.030), (.100, -.034)], 18, False, False), rot()), DARK)
        # The motor under the hub, on one strut across the duct.
        f(k.block(.196, .009, .016, .002), DARK, tr(0, -.030, 0), flat=True)
        f(vm.cylinder(.020, .018, .012, 8), STEEL, tr(0, -.030, 0))
        p = Kit(b, "Blades" + node[-1])
        p(vm.lathe([(.026, -.016), (.028, .008), (.014, .026)], 8), ORANGE)
        for m in spin(3, 90 * s):
            p(k.block(.034, .007, .068, .002), STEEL, m @ tr(0, .004, .053) @ rot(z=24), flat=True)
        f.lit(k.block(.052, .014, .010, .003), "Team", rot(y=90 * s) @ tr(0, -.006, .126), flat=True)

    g = Kit(b, "Gimbal")
    n = 28
    g(k.sweep([(.335 * math.cos(2 * math.pi * i / n), -.105, .335 * math.sin(2 * math.pi * i / n)) for i in range(n)], (0, 1, 0),
              k.chamfered(.036, .024, .007), close=True), DARK, flat=True)
    for m in spin(3, 90):
        g(k.block(.074, .062, .052, .010), STEEL, m @ tr(0, -.105, .335), flat=True)
        g.lit(vm.ellipsoid(.026, .026, .018, 8, 6), "Pip", m @ tr(0, -.105, .364))
        g.lit(k.block(.040, .010, .030, .003), "Pip", m @ tr(0, -.072, .335), flat=True)
        g(rod_in(), DARK, m)


def rod_in():
    """The spoke that carries the hoop."""
    return vm.tube([(0, -.105, .320), (0, -.110, .200), (0, -.100, .120)], .009, 5)
