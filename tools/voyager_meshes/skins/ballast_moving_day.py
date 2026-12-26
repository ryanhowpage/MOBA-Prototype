"""Moving Day (Orbit): Ballast."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("torso", (0, .52, -.86), .60)
    s.light("torso", (.05, 1.24, -.86), .44, (0, 6, 0))
