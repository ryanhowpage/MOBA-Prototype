"""Pool Float (Dock): Sharkbite."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("hips", (0, .145, -.02), .32, thick=.02)
