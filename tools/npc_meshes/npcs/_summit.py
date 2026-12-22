"""Summit's gear off her body: the same shapes, paints and sizes as in
tools/voyager_meshes/voyagers/summit.py, so what she drops is what she wore."""

import vm
from vm import rot, tr
from voyagers import o6kit as k

SLATE, CREAM, GOLD, RED = "5A606A", "EAD9B2", "E8AC3E", "C4362B"
STEEL, IRON, BLACK = "B9C2CC", "444A53", "26282E"


def lamp(g, m):
    """The caged beacon lamp; the pole's top is at the origin."""
    m = m @ tr(0, -.325, 0)
    g.metal(vm.lathe([(.022, .325), (.050, .345), (.056, .362), (.056, .378), (.046, .386)], 12), IRON, m)
    g.lit(vm.cylinder(.036, .036, .118, 12), "Lamp", m @ tr(0, .384, 0))
    for i in range(4):
        g.metal(vm.tube([(0, .378, .048), (0, .44, .053), (0, .504, .048)], .0065, 5), IRON, m @ rot(y=45 + 90 * i))
    g(vm.lathe([(.052, .498), (.058, .506), (.056, .520), (.030, .546), (.012, .552), (.010, .580)], 12), GOLD, m)
    g.lit(vm.band(.352, .372, .061, .061, 2, .008, 14), "Team", m)


def pennant(u, t):
    """A point on the survey pennant flying back along -Z."""
    import math
    half = vm.lerp(.070, .012, u)
    return (.022 * math.sin(u * 6.5), vm.lerp(half, -half, t) - .020 * u, -.262 * u)
