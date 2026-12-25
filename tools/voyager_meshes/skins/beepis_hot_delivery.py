"""Hot Delivery (Dock): Beepis."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("motion_body", (0, .66, -.595), .44)
