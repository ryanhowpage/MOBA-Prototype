"""Bath Time Captain (Dock): Keel."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("_anchor", (0, -.20, .19), .56, (0, 180, 0))
    s.light("head", (0, .235, .115), .30, (0, 198, 0))
    s.light("torso", (0, .50, -.30), .30)
