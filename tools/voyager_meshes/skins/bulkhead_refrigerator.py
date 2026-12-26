"""Refrigerator (Dock): Bulkhead."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.light("motion_body", (0, .87, .425), .84, (0, 180, 0))
