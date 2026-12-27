"""Compass Rose (Orbit): Lodestar."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("hips", (0, .02, 0), .25, (1, .8), thick=.014)
