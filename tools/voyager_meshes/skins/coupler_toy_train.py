"""Toy Train (Dock): Coupler."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft(skip=(2, 3, 4))  # the design's puffs: real steam does it in the game
