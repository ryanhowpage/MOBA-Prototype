"""Beekeeper (Orbit): Zerus."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso")
    s.band("head", (0, .20, 0), .238, thick=.018)
    s.band("torso", (0, -.10, 0), .285, thick=.018)
