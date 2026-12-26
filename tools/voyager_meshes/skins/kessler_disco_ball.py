"""Disco Ball (Dock): Kessler."""

import math

from skinkit import Skin, shape
from vm import Matrix, tr


TILES = ("F7F9FFm", "A8ACE0m", "FFB0E8m", "8FE8FFm")


def build(b):
    s = Skin(b, __file__)
    s.body(change=lambda p: p.update(color=foil) if p["node"] == "_foil" else None)
    s.draft()
    # The back of the ball: the design only tiled the side its picture shows.
    for row, tilt in enumerate((40, 20, 0, -20, -40)):
        t = math.radians(tilt)
        for i, turn in enumerate(range(120, 241, 20)):
            a = math.radians(turn)
            at = (.24 * math.cos(t) * math.sin(a), .03 - .24 * math.sin(t), .24 * math.cos(t) * math.cos(a))
            tile, flat = shape("box", (.045, .045, .012))
            s.on("head").add(tile, TILES[(i + row * 3) % 4], tr(*at) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Rotation(t, 4, "X"), flat)


def foil(co):
    """Dance floor lights caught in her heat blanket."""
    x = .5 + .5 * math.sin(co.x * 21 + co.y * 13)
    return (.80 + .18 * x, .62 + .22 * (1 - x), .95)
