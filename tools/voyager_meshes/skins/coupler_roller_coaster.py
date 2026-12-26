"""Roller Coaster (Orbit): Coupler."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, .45, .42), .44, turn=(90, 0, 0), thick=.024)
    s.light("torso", (.36, .80, -.62), .34, (0, -90, 0))
    s.light("torso", (-.36, .80, -.62), .34, (0, 90, 0))
