"""Umbrella (Dock): Umbra."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso")
    s.band("head", (0, .555, -.05), .705, turn=(-6, 0, 6), thick=.014)
