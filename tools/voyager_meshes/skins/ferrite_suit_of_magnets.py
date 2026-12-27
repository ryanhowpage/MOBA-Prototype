"""Suit Of Magnets (Orbit): Ferrite."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    # The four big magnet ends.
    for x in (-1, 1):
        s.band("torso", (.811 * x, 1.20, 0), .112, turn=(0, 0, -20 * x), thick=.024)
        s.band("torso", (.435 * x, 1.335, 0), .112, turn=(0, 0, -20 * x), thick=.024)
