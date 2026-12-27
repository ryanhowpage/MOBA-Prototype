"""Weather Girl (Orbit): Gyre."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso")
