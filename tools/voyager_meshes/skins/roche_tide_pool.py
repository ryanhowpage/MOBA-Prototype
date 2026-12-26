"""Tide Pool (Orbit): Roche."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, -.07, 0), .285, thick=.016)
