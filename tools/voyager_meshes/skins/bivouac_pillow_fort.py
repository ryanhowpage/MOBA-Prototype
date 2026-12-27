"""Pillow Fort (Orbit): Bivouac."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (.40, .55, -.44), .24, (0, -90, 0))
    s.light("torso", (-.40, .55, -.44), .24, (0, 90, 0))
    s.light("torso", (0, .80, -.64), .40)
