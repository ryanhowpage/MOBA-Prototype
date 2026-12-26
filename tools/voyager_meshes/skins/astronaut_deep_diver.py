"""Deep Diver (Orbit): Astronaut."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, .61, 0), .445, thick=.024)
