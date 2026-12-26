"""Suitcase Monster (Orbit): Stowaway."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .56, -.46), .50)
    s.light("head", (0, .385, -.32), .50, (-24, 0, 0))
    s.light("head", (0, .435, -.02), .44, (66, 0, 0))
