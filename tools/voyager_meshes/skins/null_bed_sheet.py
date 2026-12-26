"""Bed Sheet Ghost (Dock): Null."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, -.50, -.02), .425, (1, .85))
    s.band("head", (0, -.13, -.02), .322, (1, .87), thick=.016)
