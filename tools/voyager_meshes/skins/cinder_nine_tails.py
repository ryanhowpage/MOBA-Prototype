"""Nine Tails (Orbit): Cinder."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("hips", (0, -.13, -.36), .4, (-20, 0, 0))
