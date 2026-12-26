"""Barber (Orbit): Shear."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, -.02, 0), .365, thick=.018)
