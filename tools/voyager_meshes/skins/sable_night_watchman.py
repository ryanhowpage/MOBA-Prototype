"""Night Watchman (Orbit): Sable."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .165, -.01), .214, thick=.014)
