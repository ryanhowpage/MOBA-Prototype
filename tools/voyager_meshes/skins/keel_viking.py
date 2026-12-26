"""Viking (Orbit): Keel."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .115, 0), .232, thick=.016)
    s.band("torso", (.42, .12, .34), .30, turn=(90, 24, 0), thick=.012)
