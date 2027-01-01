"""The cannon minion, super minion look (see _uparmor.py)."""

from npcs import _uparmor, minion_cannon


def build(b):
    minion_cannon.build(b)
    _uparmor.cannon(b, "super")
