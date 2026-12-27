"""Ugly Duckling (Flagship): Flyby."""

from skinkit import Skin


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.body()
