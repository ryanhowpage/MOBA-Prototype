"""Clay Shooter (Dock): Vesper."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (0, .145, -.01), .245, turn=(6, 0, 0), thick=.012)
