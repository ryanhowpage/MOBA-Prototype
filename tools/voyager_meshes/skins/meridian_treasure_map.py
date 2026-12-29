"""Treasure Map (Orbit): Meridian."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .45, -.36), .44)
