"""Beach Kite (Dock): Kite."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .42, -.50), .40)
