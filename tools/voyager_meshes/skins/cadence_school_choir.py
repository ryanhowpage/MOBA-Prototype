"""School Choir (Dock): Cadence."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("torso", (0, -.16, 0), .302, thick=.022)
    s.band("torso", (0, .34, 0), .262)
