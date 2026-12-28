"""Ski Jump (Orbit): Comet."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("head")
    s.band("head", (0, .02, -.05), .478, (1, 1.29), thick=.024)
