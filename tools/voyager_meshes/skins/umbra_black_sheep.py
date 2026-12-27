"""Black Sheep (Orbit): Umbra."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .25, -.49), .5)
    s.band("head", (0, .30, 0), .16, thick=.014)
