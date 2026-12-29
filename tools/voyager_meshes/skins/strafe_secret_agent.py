"""Secret Agent (Orbit): Strafe."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("hips", (0, .05, 0), .24, (1, .8), thick=.014)
