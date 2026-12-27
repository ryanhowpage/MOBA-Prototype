"""Slot Car (Dock): Tachyon."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .10, -.58), .44)
