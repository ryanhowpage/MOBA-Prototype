"""Garden Sundial (Orbit): Orrery."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .33, -.05), .13, thick=.012)
