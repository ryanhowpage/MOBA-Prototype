"""Vacuum Cleaner (Dock): Zerus."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("hips")
    s.band("torso", (0, .35, -.36), .325, (1, .85), thick=.018)
