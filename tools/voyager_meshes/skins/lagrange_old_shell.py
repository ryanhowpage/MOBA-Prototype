"""Old Shell (Orbit): Lagrange."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .1, -.755), .5, (22, 0, 0))
