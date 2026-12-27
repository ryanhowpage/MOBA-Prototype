"""Sailor Knot (Orbit): Hawser."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .155, 0), .218, turn=(-6, 0, 0), thick=.016)
    s.band("head", (0, .235, 0), .262, turn=(-6, 0, 8), thick=.014)
