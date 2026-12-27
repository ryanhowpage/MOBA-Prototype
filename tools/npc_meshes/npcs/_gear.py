"""Shared by the gear Voyagers place or drop (visuals/placed_gear.gd).

These are small and several can stand at once, so every paint shares one white
surface colored per vertex, and every metal another.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node, painted by hex color."""

    def __init__(self, b, node="", base=None):
        self.b, self.at, self.bone, self.base = b, node, b.bone(node), base

    def __call__(self, bm, hexa, local=None, role=PAINT, **kw):
        if self.base:
            local = self.base @ local if local else self.base
        self.b.add(bm, role, self.bone, at=self.at, local=local, color=flat(hexa) if isinstance(hexa, str) else hexa, **kw)

    def metal(self, bm, hexa, local=None, **kw):
        self(bm, hexa, local, METAL, **kw)

    def lit(self, bm, part, local=None, **kw):
        """A piece in the glow (or glass) of the model's part `part`."""
        if self.base:
            local = self.base @ local if local else self.base
        self.b.add(bm, "part:" + part, self.bone, at=self.at, local=local, ao=False, **kw)


def spin(n, phase=0.0):
    """n turns round Y, evenly spread."""
    return [rot(y=phase + 360.0 * i / n) for i in range(n)]


def ngon(r, n=6, phase=90.0):
    return [(r * math.cos(math.radians(phase + 360.0 * i / n)), r * math.sin(math.radians(phase + 360.0 * i / n))) for i in range(n)]


def bent(points, radius, segs=6, radii=None, steps=3):
    """A tube on a smooth curve through `points`."""
    pts = [Vector(p) for p in points]
    out, rr = [pts[0]], [radii[0] if radii else radius]
    for i in range(len(pts) - 1):
        a, p, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(1, steps + 1):
            t = j / steps
            out.append(.5 * (2 * p + (c - a) * t + (2 * a - 5 * p + 4 * c - d) * t * t + (3 * p - a - 3 * c + d) * t ** 3))
            rr.append(vm.lerp(radii[i], radii[i + 1], t) if radii else radius)
    return vm.tube(out, radius, segs, rr)


def coil(r0, r1, y, turns, wire, wobble=.0, per=14, segs=5, squash=1.0):
    """A rope wound round Y from radius r0 to r1, rising `wire` a turn or so."""
    pts = []
    for i in range(int(turns * per) + 1):
        a, u = 2 * math.pi * i / per, i / (turns * per)
        r = vm.lerp(r0, r1, u) + wobble * math.sin(a * 2.5)
        pts.append((r * math.cos(a), y(u) if callable(y) else y, r * math.sin(a) * squash))
    return vm.tube(pts, wire, segs)


def twist(light, dark, pitch=26.0):
    """Two-tone laid rope, painted by position."""
    a, b = tuple(k.srgb(light)), tuple(k.srgb(dark))
    return lambda co: a if (math.atan2(co.z, co.x) * 7 + (co.x + co.y + co.z) * pitch) % math.pi < 2.0 else b
