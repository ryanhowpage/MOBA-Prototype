"""Jazz Singer (Orbit): Cadence."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.band("hips", (0, -.87, 0), .418, thick=.024)
    s.band("hips", (0, -.20, 0), .278, thick=.022)
