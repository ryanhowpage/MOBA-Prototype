"""Bumblebee (Dock): Drone Druid."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
