"""Ice Cube (Dock): Glass."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("head", (.08, .33, -.02), .335, turn=(0, 0, -16), thick=.016)
