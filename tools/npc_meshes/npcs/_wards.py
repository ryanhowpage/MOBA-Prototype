"""Shared by the wards that come with a Flagship skin (ward_<skin id>.py).

They hang on the plain ward's nodes and keep what players read it by: a tripod,
a head that sweeps, one big lens in the team's light and a lit tip, inside the
plain ward's outline. Only the lens, the tip and small team marks glow.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import PIT, Kit

UP = rot(x=-13)  # the head looks up a little, so the match camera sees the lens
FOOT = tr(0, -.392, 0) @ rot(x=-28)  # lies flat once a leg is splayed


class Leg(Kit):
    """Without baked shade: the bake sees the legs folded together, which would
    leave them dark once they stand."""

    def __call__(self, *piece, **kw):
        super().__call__(*piece, **{"ao": False, **kw})


def legs(b):
    """The three folding legs: +Z is out, the foot is at FOOT."""
    return [Leg(b, "Leg%d" % i) for i in range(3)]


def knuckle(g, c, r=.030, w=.084):
    g(vm.moved(vm.tube([(0, 0, 0), (0, w, 0)], r, 8), tr(-w / 2, -.030, 0) @ rot(z=-90)), c, flat=True)


def lens(h, rim, r=.062, at=(0, 0, .104), rim_w=.012, rim_z=0, lean=UP):
    """The team-lit eye in its ring, with a dark pupil."""
    m = lean @ tr(*at)
    h(vm.moved(vm.torus(r * 1.16, rim_w, 16, 5), m @ tr(0, 0, rim_z) @ rot(x=90)), rim)
    h.lit(vm.ellipsoid(r, r, r * .8, 12, 8), "Lens", m)
    h.mark(vm.ellipsoid(r * .34, r * .34, .012, 8, 5), PIT, m @ tr(0, 0, r * .77))


def horn(points, r0, r1, segs=7):
    """A tapering curved horn through `points`."""
    n = len(points)
    return vm.tube(points, r0, segs, radii=[vm.lerp(r0, r1, (i / (n - 1)) ** 1.2) for i in range(n)])


def curve(a, c, d, n=6):
    """n + 1 points on the bend from a to d pulled toward c."""
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * s for p, q, s in zip(a, c, d)))
    return out


def spike(w, h, depth, bevel=.004):
    """A flat blade standing on the origin, tip up."""
    return vm.slab([(-w / 2, 0), (w / 2, 0), (w * .16, h * .7), (0, h), (-w * .16, h * .7)], depth, bevel, 1)


def ring(n, r, phase=0.0):
    """n places round Z at radius r, each with +Y pointing out."""
    return [rot(z=phase + 360 * i / n) @ tr(0, r, 0) for i in range(n)]


def star4(r, depth):
    return vm.slab([(math.sin(math.pi * i / 4) * (r if i % 2 == 0 else r * .3), math.cos(math.pi * i / 4) * (r if i % 2 == 0 else r * .3)) for i in range(8)][::-1], depth, 0, 1)
