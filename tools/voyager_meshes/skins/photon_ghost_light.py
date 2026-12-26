"""Ghost Light (Dock): Photon."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("_cape", (-.05, -.8, -.25), .5, (14, 0, 0))
