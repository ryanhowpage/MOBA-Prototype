"""Lighthouse (Orbit): Drydock."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, 1.13, -.02), .565, thick=.022)
