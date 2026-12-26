"""Barrel Drop (Orbit): Drogue."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, .40, 0), .458, thick=.024)
    s.band("head", (0, .72, -.15), .70, thick=.018)
