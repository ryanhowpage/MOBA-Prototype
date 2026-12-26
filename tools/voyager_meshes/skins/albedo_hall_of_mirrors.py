"""Hall Of Mirrors (Orbit): Albedo."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, .69, 0), .418, thick=.022)
