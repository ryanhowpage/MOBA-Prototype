"""Ice Cream (Dock): Rime."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .22, -.035), .215, thick=.018)
