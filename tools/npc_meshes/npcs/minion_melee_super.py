"""The melee minion, super minion look (see _uparmor.py)."""

from npcs import _uparmor, minion_melee


def build(b):
    minion_melee.build(b)
    _uparmor.melee(b, "super")
