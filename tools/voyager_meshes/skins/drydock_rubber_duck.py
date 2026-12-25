"""Rubber Duck (Dock): Drydock as a bath toy."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["cab"])
    s.draft()
