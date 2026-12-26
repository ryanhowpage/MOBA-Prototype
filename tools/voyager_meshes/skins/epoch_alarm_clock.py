"""Alarm Clock (Dock): Epoch."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .02, 0), .33, turn=(90, 0, 0), thick=.024)
