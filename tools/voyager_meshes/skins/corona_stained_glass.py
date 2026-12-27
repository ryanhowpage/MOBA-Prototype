"""Stained Glass (Orbit): Corona."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .12, -.32), .33, turn=(90, 0, 0), thick=.03)
