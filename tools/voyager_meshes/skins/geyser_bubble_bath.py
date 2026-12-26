"""Bubble Bath (Dock): Geyser."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .15, .03), .278, thick=.022)
