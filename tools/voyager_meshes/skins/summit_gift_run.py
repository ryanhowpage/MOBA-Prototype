"""Gift Run (Orbit): Summit."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("_pack", (.05, .2, -.81), .42)
