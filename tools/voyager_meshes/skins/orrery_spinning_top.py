"""Spinning Top (Dock): Orrery."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("_hoops", (0, -.01, 0), .555, thick=.022)
